/*
================================================================================
  SIGEDO — FastDelivery S.A.
  Archivo : FD_05_Consultas_Pruebas.sql
  Ejecutar: PROYECTO_DELIVERY — SET SERVEROUTPUT ON — DESPUÉS de FD_04_Triggers.sql
  Propósito: Consultas avanzadas, diccionario de datos y bloques de prueba
================================================================================
  SECCIONES:
    A. REPORTES PARA CLIENTES  (JOIN + GROUP BY + HAVING — requeridos por la app)
         A1. Historial de pedidos del cliente con detalle de productos y pago
         A2. Ranking de productos más solicitados en el período
    B. CONSULTAS ANALÍTICAS DEL NEGOCIO
         B1. Rentabilidad mensual con variación respecto al mes anterior
         B2. Desempeño de repartidores con pct de éxito
         B3. Clientes con más de 1 pedido y gasto total acumulado
         B4. Productos con stock bajo (JOIN con alertas LOG)
    C. DICCIONARIO DE DATOS
         C1. Estructura de tablas (columnas, tipos, nulabilidad)
         C2. Restricciones (PK, FK, UNIQUE, CHECK)
         C3. Índices y vistas del esquema
         C4. Secuencias disponibles
         C5. Paquetes y triggers compilados
    D. BLOQUES DE PRUEBA PL/SQL (SET SERVEROUTPUT ON)
         D1. PKG_CUENTA   — login válido e inválido
         D2. PKG_CLIENTE  — registrar cliente + cuenta
         D3. PKG_PRODUCTO — insertar, ajustar stock, catálogo
         D4. PKG_PEDIDO   — crear pedido, agregar líneas
         D5. PKG_REPARTIDOR — consultar disponibles
         D6. PKG_ENTREGA  — flujo completo: pago → asignación → entrega
================================================================================
*/
SELECT table_name FROM user_tables ORDER BY 1;
SELECT object_name, object_type FROM user_objects WHERE object_type IN ('PACKAGE','VIEW','TRIGGER') ORDER BY 2,1;


select * from REPARTIDOR;
-- ============================================================================
-- A. REPORTES PARA CLIENTES
-- ============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- A1. Historial de pedidos de un cliente con detalle de productos y pago
--     Uso: pantalla "Mis pedidos" en la app Spring Boot (RF05)
--     Cambia :p_id_cliente por el ID de sesión del cliente logueado
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    P.id_pedido,
    P.fecha_solicitud,
    P.ped_estado,
    P.valor_subtotal,
    P.valor_total,
    PA.estado_pago,
    PA.fecha_pago,
    -- Lista de productos del pedido en una sola columna
    (SELECT LISTAGG(PR.nombre || ' (x' || PP.cantidad || ')', ', ')
            WITHIN GROUP (ORDER BY PR.nombre)
     FROM   PEDIDO_PRODUCTO PP
     JOIN   PRODUCTO PR ON PR.id_producto = PP.id_producto
     WHERE  PP.id_pedido = P.id_pedido)  AS detalle_productos,
    E.ent_estado                         AS estado_entrega,
    D.calle || ', ' || D.ciudad          AS direccion_destino
FROM       PEDIDO             P
INNER JOIN CLIENTE            C  ON C.id_cliente  = P.id_cliente
LEFT JOIN  PAGO               PA ON PA.id_pedido  = P.id_pedido
LEFT JOIN  ENTREGA            E  ON E.id_pedido   = P.id_pedido
LEFT JOIN  DIRECCION_ENTREGA  D  ON D.id_direccion = E.id_direccion
WHERE      P.id_cliente = 1             -- ← reemplazar con :p_id_cliente
ORDER BY   P.fecha_solicitud DESC;


-- ─────────────────────────────────────────────────────────────────────────────
-- A2. Ranking de los 10 productos más solicitados (últimos 90 días)
--     Uso: reporte "Productos populares" — sección cliente o admin
--     JOIN + GROUP BY + HAVING con umbral mínimo de popularidad
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    PR.id_producto,
    PR.nombre                          AS producto,
    PR.precio_unitario,
    PR.disponibilidad                  AS stock_actual,
    COUNT(DISTINCT PP.id_pedido)       AS pedidos_distintos,
    SUM(PP.cantidad)                   AS unidades_vendidas,
    SUM(PP.cantidad * PP.precio_captura) AS ingreso_generado
FROM       PRODUCTO       PR
INNER JOIN PEDIDO_PRODUCTO PP ON PP.id_producto = PR.id_producto
INNER JOIN PEDIDO          P  ON P.id_pedido    = PP.id_pedido
WHERE      P.fecha_solicitud >= SYSDATE - 90
AND        P.ped_estado IN ('EN_CAMINO','ENTREGADO')
GROUP BY   PR.id_producto, PR.nombre, PR.precio_unitario, PR.disponibilidad
HAVING     SUM(PP.cantidad) >= 2        -- solo productos con al menos 2 unidades vendidas
ORDER BY   unidades_vendidas DESC
FETCH FIRST 10 ROWS ONLY;


-- ============================================================================
-- B. CONSULTAS ANALÍTICAS DEL NEGOCIO
-- ============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- B1. Rentabilidad mensual con comparación mes anterior (LAG)
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    TO_CHAR(P.fecha_solicitud, 'YYYY-MM')          AS mes,
    COUNT(P.id_pedido)                              AS total_pedidos,
    COUNT(CASE WHEN P.ped_estado = 'ENTREGADO' THEN 1 END) AS entregados,
    SUM(PA.monto)                                   AS ingresos_totales,
    ROUND(
        LAG(SUM(PA.monto)) OVER (ORDER BY TO_CHAR(P.fecha_solicitud,'YYYY-MM'))
    , 2)                                            AS ingresos_mes_anterior,
    ROUND(
        (SUM(PA.monto) -
         LAG(SUM(PA.monto)) OVER (ORDER BY TO_CHAR(P.fecha_solicitud,'YYYY-MM')))
        * 100.0 /
        NULLIF(LAG(SUM(PA.monto)) OVER (ORDER BY TO_CHAR(P.fecha_solicitud,'YYYY-MM')),0)
    , 1)                                            AS variacion_pct
FROM       PEDIDO P
LEFT JOIN  PAGO   PA ON PA.id_pedido = P.id_pedido
                     AND PA.estado_pago = 'PAGADO'
GROUP BY   TO_CHAR(P.fecha_solicitud, 'YYYY-MM')
ORDER BY   mes;


-- ─────────────────────────────────────────────────────────────────────────────
-- B2. Desempeño por repartidor (JOIN + HAVING para repartidores con ≥ 2 entregas)
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    R.id_repartidor,
    R.nombre                                                       AS repartidor,
    R.tipo_vehiculo,
    R.estado_operativo,
    COUNT(E.id_entrega)                                            AS total_asignadas,
    SUM(CASE WHEN E.ent_estado = 'ENTREGADO' THEN 1 ELSE 0 END)   AS completadas,
    SUM(CASE WHEN E.ent_estado = 'CANCELADO' THEN 1 ELSE 0 END)   AS canceladas,
    ROUND(
        SUM(CASE WHEN E.ent_estado = 'ENTREGADO' THEN 1 ELSE 0 END)
        * 100.0 / NULLIF(COUNT(E.id_entrega), 0)
    , 1)                                                           AS pct_exito,
    ROUND(AVG(E.intentos), 1)                                      AS intentos_promedio
FROM       REPARTIDOR R
INNER JOIN ENTREGA    E ON E.id_repartidor = R.id_repartidor
GROUP BY   R.id_repartidor, R.nombre, R.tipo_vehiculo, R.estado_operativo
HAVING     COUNT(E.id_entrega) >= 2
ORDER BY   pct_exito DESC, completadas DESC;


-- ─────────────────────────────────────────────────────────────────────────────
-- B3. Clientes con más de 1 pedido y su gasto total acumulado (HAVING)
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    C.id_cliente,
    C.nombre                               AS cliente,
    C.telefono,
    COUNT(P.id_pedido)                     AS total_pedidos,
    SUM(CASE WHEN P.ped_estado='ENTREGADO' THEN 1 ELSE 0 END) AS pedidos_entregados,
    SUM(CASE WHEN P.ped_estado='CANCELADO' THEN 1 ELSE 0 END) AS pedidos_cancelados,
    NVL(SUM(PA.monto), 0)                  AS gasto_total_pagado
FROM       CLIENTE C
INNER JOIN PEDIDO  P  ON P.id_cliente = C.id_cliente
LEFT JOIN  PAGO    PA ON PA.id_pedido = P.id_pedido
                      AND PA.estado_pago = 'PAGADO'
GROUP BY   C.id_cliente, C.nombre, C.telefono
HAVING     COUNT(P.id_pedido) > 1
ORDER BY   gasto_total_pagado DESC;


-- ─────────────────────────────────────────────────────────────────────────────
-- B4. Productos con stock bajo — JOIN con la última alerta registrada
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    PR.id_producto,
    PR.nombre                                               AS producto,
    PR.disponibilidad,
    PR.stock_minimo,
    PR.activo,
    LA.nivel                                                AS nivel_alerta,
    LA.fecha_alerta                                         AS ultima_alerta
FROM       PRODUCTO        PR
LEFT JOIN  LOG_STOCK_ALERTA LA ON LA.id_producto = PR.id_producto
                               AND LA.id_alerta = (
                                   SELECT MAX(id_alerta)
                                   FROM   LOG_STOCK_ALERTA
                                   WHERE  id_producto = PR.id_producto)
WHERE      PR.disponibilidad <= PR.stock_minimo
ORDER BY   PR.disponibilidad ASC;


-- ============================================================================
-- C. DICCIONARIO DE DATOS
-- ============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- C1. Estructura de columnas por tabla
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    table_name     AS "TABLA",
    column_id      AS "#",
    column_name    AS "COLUMNA",
    data_type ||
        CASE
            WHEN data_type IN ('VARCHAR2','CHAR')
                THEN '(' || data_length || ')'
            WHEN data_type = 'NUMBER' AND data_precision IS NOT NULL
                THEN '(' || data_precision ||
                     CASE WHEN data_scale > 0
                          THEN ',' || data_scale ELSE '' END || ')'
            ELSE ''
        END        AS "TIPO",
    nullable       AS "NULL?",
    data_default   AS "DEFAULT"
FROM   user_tab_columns
WHERE  table_name IN (
           'CLIENTE','REPARTIDOR','PRODUCTO','CUENTA',
           'PEDIDO','PEDIDO_PRODUCTO','PAGO','ENTREGA',
           'DIRECCION_ENTREGA','LOG_STOCK_ALERTA','DOMINIO_TIPO_VEHICULO')
ORDER  BY table_name, column_id;


-- ─────────────────────────────────────────────────────────────────────────────
-- C2. Restricciones (PK, FK, UNIQUE, CHECK) con columnas afectadas
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    C.table_name     AS "TABLA",
    C.constraint_name AS "RESTRICCION",
    C.constraint_type AS "TIPO",   -- P=PK, R=FK, U=UNIQUE, C=CHECK
    CC.column_name    AS "COLUMNA",
    C.search_condition AS "CONDICION_CHECK",
    C.r_constraint_name AS "REF_CONSTRAINT"
FROM   user_constraints  C
JOIN   user_cons_columns CC
       ON CC.constraint_name = C.constraint_name
       AND CC.table_name     = C.table_name
WHERE  C.table_name IN (
           'CLIENTE','REPARTIDOR','PRODUCTO','CUENTA',
           'PEDIDO','PEDIDO_PRODUCTO','PAGO','ENTREGA',
           'DIRECCION_ENTREGA','LOG_STOCK_ALERTA')
ORDER  BY C.table_name, C.constraint_type, CC.position;


-- ─────────────────────────────────────────────────────────────────────────────
-- C3. Índices del esquema
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    I.index_name    AS "INDICE",
    I.table_name    AS "TABLA",
    I.uniqueness    AS "UNICIDAD",
    I.index_type    AS "TIPO",
    LISTAGG(IC.column_name, ', ')
        WITHIN GROUP (ORDER BY IC.column_position) AS "COLUMNAS"
FROM   user_indexes     I
JOIN   user_ind_columns IC ON IC.index_name = I.index_name
WHERE  I.table_name IN (
           'CLIENTE','REPARTIDOR','PRODUCTO','CUENTA',
           'PEDIDO','PEDIDO_PRODUCTO','PAGO','ENTREGA',
           'DIRECCION_ENTREGA','LOG_STOCK_ALERTA')
GROUP  BY I.index_name, I.table_name, I.uniqueness, I.index_type
ORDER  BY I.table_name, I.index_name;


-- ─────────────────────────────────────────────────────────────────────────────
-- C4. Vistas y su código fuente
-- ─────────────────────────────────────────────────────────────────────────────
SELECT view_name, text_length
FROM   user_views
WHERE  view_name LIKE 'VW_%'
ORDER  BY view_name;


-- ─────────────────────────────────────────────────────────────────────────────
-- C5. Secuencias del esquema
-- ─────────────────────────────────────────────────────────────────────────────
SELECT
    sequence_name  AS "SECUENCIA",
    min_value      AS "DESDE",
    max_value      AS "HASTA",
    increment_by   AS "PASO",
    last_number    AS "PROXIMO_VALOR",
    cache_size     AS "CACHE",
    cycle_flag     AS "CICLO"
FROM   user_sequences
WHERE  sequence_name IN (
           'SEQ_CLIENTE','SEQ_REPARTIDOR','SEQ_PRODUCTO',
           'SEQ_PEDIDO','SEQ_PAGO','SEQ_ENTREGA',
           'SEQ_DIRECCION','SEQ_CUENTA')
ORDER  BY sequence_name;


-- ─────────────────────────────────────────────────────────────────────────────
-- C6. Paquetes y triggers compilados
-- ─────────────────────────────────────────────────────────────────────────────
SELECT object_name AS "OBJETO", object_type AS "TIPO", status AS "ESTADO",
       last_ddl_time AS "ULTIMA_COMPILACION"
FROM   user_objects
WHERE  object_type IN ('PACKAGE','PACKAGE BODY','TRIGGER')
ORDER  BY object_type, object_name;


-- ============================================================================
-- D. BLOQUES DE PRUEBA PL/SQL
-- ============================================================================
-- PREREQUISITO: SET SERVEROUTPUT ON
-- Ejecutar desde PROYECTO_DELIVERY; los datos de prueba usan IDs del DML base.
-- ============================================================================


-- ─────────────────────────────────────────────────────────────────────────────
-- D1. PKG_CUENTA — Login válido y login inválido
-- ─────────────────────────────────────────────────────────────────────────────
DECLARE
    v_cursor      SYS_REFCURSOR;
    -- PKG_CUENTA.login devuelve: id_cuenta, username, rol, id_cliente, id_repartidor, nombre_actor
    v_id_cuenta   NUMBER;
    v_user        VARCHAR2(50);
    v_rol         VARCHAR2(15);
    v_id_cliente  NUMBER;
    v_id_rep      NUMBER;
    v_nombre      VARCHAR2(100);
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== D1: PKG_CUENTA.login ===');

    -- Prueba 1: credenciales correctas (admin)
    DBMS_OUTPUT.PUT_LINE('-- Login admin/admin123:');
    PKG_CUENTA.login('admin', 'admin123', v_cursor);
    FETCH v_cursor INTO v_id_cuenta, v_user, v_rol, v_id_cliente, v_id_rep, v_nombre;
    IF v_cursor%FOUND THEN
        DBMS_OUTPUT.PUT_LINE(
            '  OK → rol=' || v_rol || ', actor=' || NVL(v_nombre,'(sin actor)'));
    ELSE
        DBMS_OUTPUT.PUT_LINE('  FALLO: no encontró la cuenta admin');
    END IF;
    CLOSE v_cursor;

    -- Prueba 2: credenciales incorrectas (debe lanzar excepción, no cursor vacío)
    DBMS_OUTPUT.PUT_LINE('-- Login admin/wrong:');
    BEGIN
        PKG_CUENTA.login('admin', 'wrong', v_cursor);
        IF v_cursor%ISOPEN THEN CLOSE v_cursor; END IF;
        DBMS_OUTPUT.PUT_LINE('  FALLO: debería haber lanzado excepción');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('  OK → error esperado: ' || SQLERRM);
    END;

    -- Prueba 3: cliente existente (id_cuenta=10 → username 'cli_1')
    DBMS_OUTPUT.PUT_LINE('-- Login cli_1/pass_c1:');
    PKG_CUENTA.login('cli_1', 'pass_c1', v_cursor);
    FETCH v_cursor INTO v_id_cuenta, v_user, v_rol, v_id_cliente, v_id_rep, v_nombre;
    IF v_cursor%FOUND THEN
        DBMS_OUTPUT.PUT_LINE(
            '  OK → rol=' || v_rol || ', nombre=' || NVL(v_nombre,'NULL'));
    ELSE
        DBMS_OUTPUT.PUT_LINE('  No encontrado (revisar DML semilla)');
    END IF;
    CLOSE v_cursor;
END;
/


-- ─────────────────────────────────────────────────────────────────────────────
-- D2. PKG_CLIENTE — Registrar nuevo cliente + cuenta
-- ─────────────────────────────────────────────────────────────────────────────
DECLARE
    v_id NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== D2: PKG_CLIENTE.registrar ===');

    -- Registro normal
    PKG_CLIENTE.registrar(
        p_nombre     => 'Luisa Morales',
        p_telefono   => '3001234567',
        p_direccion  => 'Calle 45 # 23-10, Bogotá',
        p_username   => 'luisa_m',
        p_contrasena => 'luisa2026',
        p_id_nuevo   => v_id
    );
    DBMS_OUTPUT.PUT_LINE('  OK → id_cliente=' || v_id);

    -- Intento de username duplicado
    BEGIN
        PKG_CLIENTE.registrar(
            p_nombre     => 'Otro User',
            p_telefono   => '3009999999',
            p_direccion  => 'Dirección cualquiera',
            p_username   => 'luisa_m',   -- ya existe
            p_contrasena => 'pass',
            p_id_nuevo   => v_id
        );
        DBMS_OUTPUT.PUT_LINE('  FALLO: debería haber lanzado error de username duplicado');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('  OK → error esperado: ' || SQLERRM);
    END;

    ROLLBACK;   -- limpiar prueba
END;
/


-- ─────────────────────────────────────────────────────────────────────────────
-- D3. PKG_PRODUCTO — Insertar producto y ajustar stock
-- ─────────────────────────────────────────────────────────────────────────────
DECLARE
    v_id     NUMBER;
    v_cursor SYS_REFCURSOR;
    v_nombre VARCHAR2(100);
    v_precio NUMBER;
    v_stock  NUMBER;
    v_n      PLS_INTEGER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== D3: PKG_PRODUCTO ===');

    -- Insertar producto nuevo
    PKG_PRODUCTO.insertar(
        p_nombre        => 'Proteína Whey 2kg',
        p_descripcion   => 'Suplemento de proteína de suero',
        p_precio        => 185000,
        p_disponibilidad => 30,
        p_id_nuevo      => v_id
    );
    DBMS_OUTPUT.PUT_LINE('  Insertado id=' || v_id);

    -- Ajustar stock hacia abajo (simular venta)
    PKG_PRODUCTO.ajustar_stock(v_id, -28);
    DBMS_OUTPUT.PUT_LINE('  Ajuste -28 aplicado');

    -- Bajar a 0 — debería activar TRG_STOCK_MINIMO (SIN_STOCK)
    PKG_PRODUCTO.ajustar_stock(v_id, -2);
    DBMS_OUTPUT.PUT_LINE('  Ajuste -2 aplicado (stock=0, activo debería ser N)');

    -- Reabastecimiento
    PKG_PRODUCTO.ajustar_stock(v_id, 50);
    DBMS_OUTPUT.PUT_LINE('  Reabastecimiento +50 aplicado');

    -- Catálogo activo  (consultar_catalogo devuelve: id, nombre, descripcion, precio, disponibilidad)
    DBMS_OUTPUT.PUT_LINE('  -- Catálogo activo (primeros 5):');
    DECLARE
        v_desc VARCHAR2(255);
    BEGIN
        PKG_PRODUCTO.consultar_catalogo(v_cursor);
        LOOP
            FETCH v_cursor INTO v_id, v_nombre, v_desc, v_precio, v_stock;
            EXIT WHEN v_cursor%NOTFOUND OR v_n >= 5;
            DBMS_OUTPUT.PUT_LINE(
                '    ' || v_nombre || ' — $' || v_precio || ' | stock=' || v_stock);
            v_n := v_n + 1;
        END LOOP;
        CLOSE v_cursor;
    END;

    ROLLBACK;
END;
/


-- ─────────────────────────────────────────────────────────────────────────────
-- D4. PKG_PEDIDO — Crear pedido y agregar líneas
-- ─────────────────────────────────────────────────────────────────────────────
DECLARE
    v_id_pedido NUMBER;
    v_cursor    SYS_REFCURSOR;
    v_prod      VARCHAR2(100);
    v_cant      NUMBER;
    v_precio    NUMBER;
    v_total     NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== D4: PKG_PEDIDO ===');

    -- Cliente 1 puede tener pedido activo en datos semilla → usar cliente 5
    -- (revisar DML si falla, ajustar id_cliente a uno sin pedidos activos)
    PKG_PEDIDO.insertar(
        p_id_cliente => 5,
        p_id_pedido  => v_id_pedido
    );
    DBMS_OUTPUT.PUT_LINE('  Pedido creado id=' || v_id_pedido);

    -- Agregar 2 productos
    PKG_PEDIDO.agregar_producto(v_id_pedido, 101, 3);   -- Producto id=101, cant=3
    PKG_PEDIDO.agregar_producto(v_id_pedido, 102, 1);   -- Producto id=102, cant=1
    DBMS_OUTPUT.PUT_LINE('  Líneas agregadas');

    -- Consultar líneas del pedido
    PKG_PEDIDO.consultar_lineas(v_id_pedido, v_cursor);
    DBMS_OUTPUT.PUT_LINE('  -- Líneas:');
    LOOP
        FETCH v_cursor INTO v_prod, v_cant, v_precio, v_total;
        EXIT WHEN v_cursor%NOTFOUND;
        DBMS_OUTPUT.PUT_LINE(
            '    ' || v_prod || ' x' || v_cant ||
            ' @ $' || v_precio || ' = $' || v_total);
    END LOOP;
    CLOSE v_cursor;

    -- Intentar segundo pedido para mismo cliente (debe fallar)
    BEGIN
        PKG_PEDIDO.insertar(5, v_id_pedido);
        DBMS_OUTPUT.PUT_LINE('  FALLO: debería rechazar segundo pedido activo');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('  OK → segundo pedido rechazado: ' || SQLERRM);
    END;

    ROLLBACK;
END;
/


-- ─────────────────────────────────────────────────────────────────────────────
-- D5. PKG_REPARTIDOR — Consultar disponibles y estadísticas
-- ─────────────────────────────────────────────────────────────────────────────
DECLARE
    v_cursor SYS_REFCURSOR;
    v_id     NUMBER;
    v_nombre VARCHAR2(100);
    v_vehic  VARCHAR2(20);
    v_estop  VARCHAR2(12);
    v_estlab VARCHAR2(10);
    v_n      PLS_INTEGER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== D5: PKG_REPARTIDOR.consultar_disponibles ===');

    PKG_REPARTIDOR.consultar_disponibles(v_cursor);
    LOOP
        FETCH v_cursor INTO v_id, v_nombre, v_vehic, v_estop, v_estlab;
        EXIT WHEN v_cursor%NOTFOUND;
        DBMS_OUTPUT.PUT_LINE(
            '  [' || v_id || '] ' || v_nombre ||
            ' | ' || v_vehic || ' | ' || v_estop || ' / ' || v_estlab);
        v_n := v_n + 1;
    END LOOP;
    CLOSE v_cursor;
    DBMS_OUTPUT.PUT_LINE('  Total disponibles: ' || v_n);
END;
/


-- ─────────────────────────────────────────────────────────────────────────────
-- D6. PKG_ENTREGA — Flujo completo: pago → asignación → entrega
--     Usa datos del DML: pedido en RECIBIDO sin entrega asignada.
--     Pedido 1011 tiene estado RECIBIDO según DML base (ajustar si es necesario).
-- ─────────────────────────────────────────────────────────────────────────────
DECLARE
    v_id_pago    NUMBER;
    v_id_entrega NUMBER;
    v_id_pedido  NUMBER := 1011;   -- pedido RECIBIDO del DML semilla
    v_id_rep     NUMBER := 901;    -- repartidor DISPONIBLE
    v_id_dir     NUMBER := 501;    -- dirección del cliente 1
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== D6: PKG_ENTREGA — flujo completo ===');

    -- PASO 1: Registrar pago
    PKG_ENTREGA.registrar_pago(v_id_pedido, 85000, v_id_pago);
    DBMS_OUTPUT.PUT_LINE('  Paso 1 OK → id_pago=' || v_id_pago);

    -- PASO 2: Marcar pago como PAGADO (acción del admin)
    PKG_ENTREGA.marcar_pagado(v_id_pago);
    DBMS_OUTPUT.PUT_LINE('  Paso 2 OK → pago PAGADO');

    -- PASO 3: Asignar repartidor
    PKG_ENTREGA.asignar_repartidor(v_id_pedido, v_id_rep, v_id_dir, v_id_entrega);
    DBMS_OUTPUT.PUT_LINE('  Paso 3 OK → id_entrega=' || v_id_entrega ||
                         ' | repartidor #' || v_id_rep || ' ahora OCUPADO');

    -- PASO 4: Marcar entregado
    PKG_ENTREGA.marcar_entregado(v_id_entrega, 'Entregado en portería');
    DBMS_OUTPUT.PUT_LINE('  Paso 4 OK → entrega ENTREGADO | repartidor liberado');

    -- Verificar estados finales
    DECLARE
        v_ped_est VARCHAR2(15);
        v_ent_est VARCHAR2(12);
        v_rep_op  VARCHAR2(12);
    BEGIN
        SELECT ped_estado INTO v_ped_est FROM PEDIDO  WHERE id_pedido   = v_id_pedido;
        SELECT ent_estado INTO v_ent_est FROM ENTREGA WHERE id_entrega  = v_id_entrega;
        SELECT estado_operativo INTO v_rep_op FROM REPARTIDOR WHERE id_repartidor = v_id_rep;
        DBMS_OUTPUT.PUT_LINE('  Estado final → PEDIDO=' || v_ped_est ||
                             ' | ENTREGA=' || v_ent_est ||
                             ' | REPARTIDOR=' || v_rep_op);
    END;

    ROLLBACK;  -- limpiar para no contaminar el esquema de demostración

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('  ERROR en flujo: ' || SQLERRM);
        ROLLBACK;
END;
/


-- ─────────────────────────────────────────────────────────────────────────────
-- D7. Verificación general del estado del esquema post-carga
-- ─────────────────────────────────────────────────────────────────────────────
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== D7: Resumen del esquema ===');

    FOR r IN (
        SELECT table_name, num_rows
        FROM   user_tables
        WHERE  table_name IN (
                   'CLIENTE','REPARTIDOR','PRODUCTO','CUENTA',
                   'PEDIDO','PEDIDO_PRODUCTO','PAGO','ENTREGA',
                   'DIRECCION_ENTREGA','LOG_STOCK_ALERTA')
        ORDER BY table_name
    ) LOOP
        DBMS_OUTPUT.PUT_LINE('  ' || RPAD(r.table_name, 22) ||
                             NVL(TO_CHAR(r.num_rows), '(ANALYZE)') || ' filas');
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('  Objetos inválidos:');
    FOR r IN (
        SELECT object_name, object_type
        FROM   user_objects
        WHERE  status = 'INVALID'
        AND    object_type IN ('PACKAGE','PACKAGE BODY','TRIGGER','VIEW')
    ) LOOP
        DBMS_OUTPUT.PUT_LINE('  [INVALID] ' || r.object_type || ' → ' || r.object_name);
    END LOOP;
END;
/
