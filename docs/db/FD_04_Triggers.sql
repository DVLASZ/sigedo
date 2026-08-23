/*
================================================================================
  SIGEDO — FastDelivery S.A.
  Archivo : FD_04_Triggers.sql
  Ejecutar: PROYECTO_DELIVERY — DESPUÉS de FD_03_Paquetes.sql
  Propósito: 5 triggers que cubren reglas de negocio automáticas
================================================================================
  TRIGGERS:
    TRG_PEDIDO_TOTAL      — Recalcula subtotal/total al tocar PEDIDO_PRODUCTO
    TRG_STOCK_MINIMO      — Alerta y desactiva producto cuando stock cae
    TRG_ENTREGA_ESTADO    — Orquesta transiciones al cambiar ent_estado
    TRG_AUDITORIA_CLIENTE — Log a DBMS_OUTPUT cuando cambia cli_estado
    TRG_CUENTA_BAJA       — Desactiva actor asociado cuando cuenta se desactiva
  ─────────────────────────────────────────────────────────────────────────────
  ESTADOS VIGENTES:
    PEDIDO  : RECIBIDO → EN_CAMINO → ENTREGADO | CANCELADO
    ENTREGA : PENDIENTE → EN_CAMINO → ENTREGADO | CANCELADO
    PAGO    : PENDIENTE → PAGADO | RECHAZADO
================================================================================
*/

-- ============================================================================
-- Limpieza previa
-- ============================================================================
BEGIN
    FOR t IN (SELECT trigger_name FROM user_triggers
              WHERE trigger_name IN (
                  'TRG_PEDIDO_TOTAL',
                  'TRG_STOCK_MINIMO',
                  'TRG_ENTREGA_ESTADO',
                  'TRG_AUDITORIA_CLIENTE',
                  'TRG_CUENTA_BAJA'))
    LOOP
        EXECUTE IMMEDIATE 'DROP TRIGGER ' || t.trigger_name;
    END LOOP;
END;
/


-- ============================================================================
-- TRIGGER 1 — TRG_PEDIDO_TOTAL
-- ─────────────────────────────────────────────────────────────────────────────
-- Dispara: AFTER INSERT OR UPDATE OR DELETE en PEDIDO_PRODUCTO
-- Acción : Recalcula PEDIDO.valor_subtotal y PEDIDO.valor_total usando los
--          precios capturados en PEDIDO_PRODUCTO.precio_captura.
--          El valor_total = subtotal (sin cargos adicionales en este alcance).
-- Notas  :
--   • Usa el precio histórico (precio_captura) para que cambios en PRODUCTO
--     no alteren pedidos ya registrados.
--   • NVL(SUM…, 0) protege contra pedidos vacíos después de un DELETE.
-- ============================================================================
-- COMPOUND TRIGGER: evita ORA-04091 (tabla mutante).
-- Recopila los id_pedido afectados en AFTER EACH ROW y
-- calcula el total en AFTER STATEMENT (cuando la tabla ya no muta).
CREATE OR REPLACE TRIGGER TRG_PEDIDO_TOTAL
FOR INSERT OR UPDATE OR DELETE ON PEDIDO_PRODUCTO
COMPOUND TRIGGER

    -- Coleccion para guardar ids de pedidos afectados en el statement
    TYPE t_ids IS TABLE OF PEDIDO_PRODUCTO.id_pedido%TYPE INDEX BY PLS_INTEGER;
    v_ids t_ids;
    v_cnt PLS_INTEGER := 0;

    AFTER EACH ROW IS
    BEGIN
        v_cnt := v_cnt + 1;
        v_ids(v_cnt) := CASE
                            WHEN DELETING THEN :OLD.id_pedido
                            ELSE :NEW.id_pedido
                        END;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_subtotal NUMBER(12,2);
    BEGIN
        -- Recalcular total para cada pedido afectado en el statement
        FOR i IN 1..v_cnt LOOP
            SELECT NVL(SUM(cantidad * NVL(precio_captura, 0)), 0)
            INTO   v_subtotal
            FROM   PEDIDO_PRODUCTO
            WHERE  id_pedido = v_ids(i);

            UPDATE PEDIDO
            SET    valor_subtotal = v_subtotal,
                   valor_total    = v_subtotal
            WHERE  id_pedido = v_ids(i);
        END LOOP;
    EXCEPTION
        WHEN OTHERS THEN NULL;
    END AFTER STATEMENT;

END TRG_PEDIDO_TOTAL;
/


-- ============================================================================
-- TRIGGER 2 — TRG_STOCK_MINIMO
-- ─────────────────────────────────────────────────────────────────────────────
-- Dispara: AFTER UPDATE OF disponibilidad en PRODUCTO
-- Acción :
--   a) Si disponibilidad = 0   → nivel 'SIN_STOCK', activo = 'N'
--   b) Si 0 < disp ≤ stock_min → nivel 'CRITICO',   activo = 'S' (sigue visible)
--   c) Si disp > stock_min     → no registra alerta, garantiza activo = 'S'
-- Notas  :
--   • Inserta en LOG_STOCK_ALERTA solo cuando el nivel cambia o persiste crítico.
--   • La columna activo se sincroniza automáticamente en este trigger;
--     PKG_PRODUCTO.p_sincronizar_estado hace lo mismo desde los paquetes.
-- ============================================================================
CREATE OR REPLACE TRIGGER TRG_STOCK_MINIMO
AFTER UPDATE OF disponibilidad ON PRODUCTO
FOR EACH ROW
DECLARE
    v_nivel PRODUCTO.activo%TYPE;    -- reutilizamos tipo char(1) solo para var
BEGIN
    -- Caso 1: sin stock
    IF :NEW.disponibilidad = 0 THEN
        -- Desactivar producto
        UPDATE PRODUCTO
        SET    activo = 'N'
        WHERE  id_producto = :NEW.id_producto;

        -- Registrar alerta SIN_STOCK
        INSERT INTO LOG_STOCK_ALERTA
            (id_producto, nombre_producto, disponibilidad, stock_minimo, nivel)
        VALUES
            (:NEW.id_producto, :NEW.nombre, :NEW.disponibilidad,
             :NEW.stock_minimo, 'SIN_STOCK');

        DBMS_OUTPUT.PUT_LINE(
            '[ALERTA SIN_STOCK] Producto "' || :NEW.nombre ||
            '" se quedó sin stock. Desactivado automáticamente.');

    -- Caso 2: stock crítico (por encima de 0 pero por debajo del mínimo)
    ELSIF :NEW.disponibilidad <= :NEW.stock_minimo THEN
        -- Mantener activo (aún puede venderse)
        UPDATE PRODUCTO
        SET    activo = 'S'
        WHERE  id_producto = :NEW.id_producto
        AND    activo = 'N';   -- solo re-activa si estaba desactivado

        -- Registrar alerta CRITICO
        INSERT INTO LOG_STOCK_ALERTA
            (id_producto, nombre_producto, disponibilidad, stock_minimo, nivel)
        VALUES
            (:NEW.id_producto, :NEW.nombre, :NEW.disponibilidad,
             :NEW.stock_minimo, 'CRITICO');

        DBMS_OUTPUT.PUT_LINE(
            '[ALERTA CRITICO] Producto "' || :NEW.nombre ||
            '" con stock crítico: ' || :NEW.disponibilidad || ' unidades.');

    -- Caso 3: stock normal → garantizar activo = 'S'
    ELSE
        UPDATE PRODUCTO
        SET    activo = 'S'
        WHERE  id_producto = :NEW.id_producto
        AND    activo = 'N';

        -- Sin alerta; stock recuperado
        IF :OLD.disponibilidad <= :OLD.stock_minimo THEN
            DBMS_OUTPUT.PUT_LINE(
                '[INFO STOCK] Producto "' || :NEW.nombre ||
                '" recuperó stock: ' || :NEW.disponibilidad || ' unidades.');
        END IF;
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        -- El trigger de alerta nunca debe bloquear la transacción principal
        DBMS_OUTPUT.PUT_LINE('[WARN TRG_STOCK_MINIMO] ' || SQLERRM);
END TRG_STOCK_MINIMO;
/


-- ============================================================================
-- TRIGGER 3 — TRG_ENTREGA_ESTADO
-- ─────────────────────────────────────────────────────────────────────────────
-- Dispara: AFTER UPDATE OF ent_estado en ENTREGA
-- Acción :
--   • ent_estado → 'ENTREGADO':
--       - PEDIDO.ped_estado    ← 'ENTREGADO'
--       - ENTREGA.fecha_entrega ← SYSDATE  (si aún NULL)
--       - REPARTIDOR.estado_operativo ← 'DISPONIBLE'
--   • ent_estado → 'CANCELADO':
--       - PEDIDO.ped_estado    ← 'CANCELADO'
--       - REPARTIDOR.estado_operativo ← 'DISPONIBLE'  (liberar repartidor)
-- Notas  :
--   • Actúa como red de seguridad: PKG_ENTREGA también realiza estas
--     actualizaciones, pero el trigger garantiza consistencia si alguien
--     actualiza ENTREGA directamente sin pasar por el paquete.
--   • Solo dispara cuando el estado CAMBIA (OLD <> NEW) para evitar
--     recursividad innecesaria.
-- ============================================================================
CREATE OR REPLACE TRIGGER TRG_ENTREGA_ESTADO
AFTER UPDATE OF ent_estado ON ENTREGA
FOR EACH ROW
WHEN (OLD.ent_estado <> NEW.ent_estado)
BEGIN

    -- ── ENTREGADO ────────────────────────────────────────────────────────────
    IF :NEW.ent_estado = 'ENTREGADO' THEN

        -- Completar el pedido
        UPDATE PEDIDO
        SET    ped_estado = 'ENTREGADO'
        WHERE  id_pedido  = :NEW.id_pedido
        AND    ped_estado <> 'ENTREGADO';   -- idempotente

        -- Registrar fecha de entrega si aún no se asignó
        IF :NEW.fecha_entrega IS NULL THEN
            UPDATE ENTREGA
            SET    fecha_entrega = SYSDATE
            WHERE  id_entrega = :NEW.id_entrega;
        END IF;

        -- Liberar al repartidor
        IF :NEW.id_repartidor IS NOT NULL THEN
            UPDATE REPARTIDOR
            SET    estado_operativo = 'DISPONIBLE'
            WHERE  id_repartidor    = :NEW.id_repartidor
            AND    estado_operativo = 'OCUPADO';    -- idempotente
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            '[TRG] Entrega #' || :NEW.id_entrega ||
            ' marcada ENTREGADO → Pedido #' || :NEW.id_pedido || ' cerrado.');

    -- ── CANCELADO ────────────────────────────────────────────────────────────
    ELSIF :NEW.ent_estado = 'CANCELADO' THEN

        -- Cancelar el pedido asociado
        UPDATE PEDIDO
        SET    ped_estado = 'CANCELADO'
        WHERE  id_pedido  = :NEW.id_pedido
        AND    ped_estado NOT IN ('ENTREGADO','CANCELADO');

        -- Liberar al repartidor
        IF :NEW.id_repartidor IS NOT NULL THEN
            UPDATE REPARTIDOR
            SET    estado_operativo = 'DISPONIBLE'
            WHERE  id_repartidor    = :NEW.id_repartidor
            AND    estado_operativo = 'OCUPADO';
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            '[TRG] Entrega #' || :NEW.id_entrega ||
            ' CANCELADA → Pedido #' || :NEW.id_pedido || ' cancelado.');
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20500,
            'TRG_ENTREGA_ESTADO: error al sincronizar estados — ' || SQLERRM);
END TRG_ENTREGA_ESTADO;
/


-- ============================================================================
-- TRIGGER 4 — TRG_AUDITORIA_CLIENTE
-- ─────────────────────────────────────────────────────────────────────────────
-- Dispara: AFTER UPDATE en CLIENTE
-- Acción : Emite un mensaje de auditoría a DBMS_OUTPUT cuando:
--   a) cli_estado cambia (activo ↔ inactivo)
--   b) correo se modifica (dato sensible)
--   c) nombre se modifica
-- Notas  :
--   • En producción se reemplazaría por INSERT en una tabla AUDITORIA_CLIENTE.
--     Para el alcance SIGEDO, DBMS_OUTPUT cubre la trazabilidad requerida.
--   • USER retorna el usuario de base de datos que disparó el cambio.
-- ============================================================================
CREATE OR REPLACE TRIGGER TRG_AUDITORIA_CLIENTE
AFTER UPDATE ON CLIENTE
FOR EACH ROW
DECLARE
    v_cambios VARCHAR2(500) := '';
BEGIN
    -- Detectar qué campos cambiaron
    IF NVL(:OLD.cli_estado,'?') <> NVL(:NEW.cli_estado,'?') THEN
        v_cambios := v_cambios ||
            ' | estado: ' || NVL(:OLD.cli_estado,'NULL') ||
            ' → ' || NVL(:NEW.cli_estado,'NULL');
    END IF;

    IF NVL(:OLD.nombre,'?') <> NVL(:NEW.nombre,'?') THEN
        v_cambios := v_cambios ||
            ' | nombre: "' || :OLD.nombre || '" → "' || :NEW.nombre || '"';
    END IF;

    IF NVL(:OLD.correo,'?') <> NVL(:NEW.correo,'?') THEN
        v_cambios := v_cambios ||
            ' | correo: ' || NVL(:OLD.correo,'NULL') ||
            ' → ' || NVL(:NEW.correo,'NULL');
    END IF;

    IF NVL(:OLD.telefono,'?') <> NVL(:NEW.telefono,'?') THEN
        v_cambios := v_cambios ||
            ' | teléfono: ' || NVL(:OLD.telefono,'NULL') ||
            ' → ' || NVL(:NEW.telefono,'NULL');
    END IF;

    -- Solo registrar si hubo cambios relevantes
    IF v_cambios IS NOT NULL THEN
        DBMS_OUTPUT.PUT_LINE(
            '[AUDIT CLIENTE] id=' || :NEW.id_cliente ||
            ' | usuario_bd=' || USER ||
            ' | fecha=' || TO_CHAR(SYSDATE, 'DD/MM/YYYY HH24:MI:SS') ||
            v_cambios);
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        -- Nunca bloquear la transacción por la auditoría
        DBMS_OUTPUT.PUT_LINE('[WARN TRG_AUDITORIA_CLIENTE] ' || SQLERRM);
END TRG_AUDITORIA_CLIENTE;
/


-- ============================================================================
-- TRIGGER 5 — TRG_CUENTA_BAJA
-- ─────────────────────────────────────────────────────────────────────────────
-- Dispara: AFTER UPDATE OF activa en CUENTA
-- Acción : Cuando una cuenta se desactiva (activa = 'N'), propaga la baja
--          lógica al actor asociado:
--   • Si id_cliente     IS NOT NULL → CLIENTE.cli_estado = 'inactivo'
--   • Si id_repartidor  IS NOT NULL → REPARTIDOR.estado_laboral = 'inactivo'
--                                   + REPARTIDOR.estado_operativo = 'DISPONIBLE'
--                                     (liberar si estaba asignado)
-- Notas  :
--   • La reactivación (activa = 'S') NO reactiva automáticamente al actor;
--     el administrador debe rehabilitar explícitamente desde el CRUD.
--   • Solo propaga cuando activa CAMBIA de 'S' a 'N'.
-- ============================================================================
CREATE OR REPLACE TRIGGER TRG_CUENTA_BAJA
AFTER UPDATE OF activa ON CUENTA
FOR EACH ROW
WHEN (OLD.activa = 'S' AND NEW.activa = 'N')
BEGIN

    -- Baja de CLIENTE asociado
    IF :NEW.id_cliente IS NOT NULL THEN
        UPDATE CLIENTE
        SET    cli_estado = 'inactivo'
        WHERE  id_cliente = :NEW.id_cliente
        AND    cli_estado = 'activo';

        DBMS_OUTPUT.PUT_LINE(
            '[TRG] Cuenta #' || :NEW.id_cuenta ||
            ' desactivada → Cliente #' || :NEW.id_cliente || ' puesto inactivo.');
    END IF;

    -- Baja de REPARTIDOR asociado
    IF :NEW.id_repartidor IS NOT NULL THEN
        UPDATE REPARTIDOR
        SET    estado_laboral   = 'inactivo',
               estado_operativo = 'DISPONIBLE'   -- liberar si estaba EN asignación
        WHERE  id_repartidor = :NEW.id_repartidor
        AND    estado_laboral = 'activo';

        DBMS_OUTPUT.PUT_LINE(
            '[TRG] Cuenta #' || :NEW.id_cuenta ||
            ' desactivada → Repartidor #' || :NEW.id_repartidor || ' puesto inactivo.');
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20501,
            'TRG_CUENTA_BAJA: error al propagar baja — ' || SQLERRM);
END TRG_CUENTA_BAJA;
/


-- ============================================================================
-- Verificación de compilación
-- ============================================================================
SELECT trigger_name,
       trigger_type,
       triggering_event,
       table_name,
       status
FROM   user_triggers
WHERE  trigger_name IN (
           'TRG_PEDIDO_TOTAL',
           'TRG_STOCK_MINIMO',
           'TRG_ENTREGA_ESTADO',
           'TRG_AUDITORIA_CLIENTE',
           'TRG_CUENTA_BAJA')
ORDER  BY trigger_name;
