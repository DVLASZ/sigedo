# Base de Datos Oracle — Uso Detallado en SIGEDO

> Este archivo responde la pregunta del docente: **¿cómo, dónde y por qué se usa
> cada objeto de base de datos en el proyecto?**
> Cubre triggers, tipos RECORD, colecciones TABLE OF, cursores, SAVEPOINTs,
> SELECT FOR UPDATE, %ROWTYPE, PRAGMA EXCEPTION_INIT y llamadas entre paquetes.
> Todo el código citado proviene de `docs/db/FD_03_Paquetes.sql` y `docs/db/FD_04_Triggers.sql`.

---

## Tabla de contenido

1. [Triggers (5)](#1-triggers)
2. [Tipos RECORD](#2-tipos-record)
3. [Colecciones TABLE OF RECORD](#3-colecciones-table-of-record)
4. [Patrones de cursor (A, B, C)](#4-patrones-de-cursor)
5. [SAVEPOINT y ROLLBACK TO SAVEPOINT](#5-savepoint-y-rollback-to-savepoint)
6. [SELECT FOR UPDATE NOWAIT](#6-select-for-update-nowait)
7. [%ROWTYPE](#7-rowtype)
8. [PRAGMA EXCEPTION_INIT y excepciones nombradas](#8-pragma-exception_init)
9. [Llamadas entre paquetes (inter-package calls)](#9-llamadas-entre-paquetes)
10. [LISTAGG en PKG_ENTREGA](#10-listagg)
11. [COMPOUND TRIGGER — TRG_PEDIDO_TOTAL](#11-compound-trigger)
12. [Procedimientos privados de paquete](#12-procedimientos-privados)
13. [Preguntas frecuentes del docente](#13-preguntas-frecuentes)

---

## 1. Triggers

El proyecto tiene **5 triggers**. Cada uno se explica con: evento, lógica, justificación de diseño y
conexión con la capa Java.

> **IMPORTANTE:** Los nombres reales en la BD difieren de algunos borradores tempranos.
> Los nombres correctos son los que aparecen a continuación.

---

### TRG_PEDIDO_TOTAL

| Campo         | Valor                                                        |
|---------------|--------------------------------------------------------------|
| Tabla         | `PEDIDO_PRODUCTO`                                            |
| Evento        | `AFTER INSERT OR UPDATE OR DELETE`                           |
| Tipo          | **COMPOUND TRIGGER** (evita tabla mutante ORA-04091)         |
| Archivo       | `FD_04_Triggers.sql`, líneas 55–92                           |

**¿Qué hace?**
Recalcula automáticamente `PEDIDO.valor_subtotal` y `PEDIDO.valor_total` cada vez que
se modifica la tabla `PEDIDO_PRODUCTO` (al agregar, editar o eliminar una línea de pedido).

**¿Por qué COMPOUND y no un simple FOR EACH ROW?**
Un trigger FOR EACH ROW que haga `SELECT` o `UPDATE` sobre `PEDIDO` mientras se modifica
`PEDIDO_PRODUCTO` causaría ORA-04091 (tabla mutante). El patrón COMPOUND TRIGGER resuelve
esto en dos fases:

```sql
CREATE OR REPLACE TRIGGER TRG_PEDIDO_TOTAL
FOR INSERT OR UPDATE OR DELETE ON PEDIDO_PRODUCTO
COMPOUND TRIGGER

    -- Coleccion interna: acumula los id_pedido afectados en este statement
    TYPE t_ids IS TABLE OF PEDIDO_PRODUCTO.id_pedido%TYPE INDEX BY PLS_INTEGER;
    v_ids t_ids;
    v_cnt PLS_INTEGER := 0;

    -- FASE 1: se ejecuta por cada fila modificada
    AFTER EACH ROW IS
    BEGIN
        v_cnt := v_cnt + 1;
        v_ids(v_cnt) := CASE
                            WHEN DELETING THEN :OLD.id_pedido
                            ELSE :NEW.id_pedido
                        END;
    END AFTER EACH ROW;

    -- FASE 2: se ejecuta UNA SOLA VEZ al final del statement completo
    AFTER STATEMENT IS
        v_subtotal NUMBER(12,2);
    BEGIN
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
    END AFTER STATEMENT;

END TRG_PEDIDO_TOTAL;
```

**¿Por qué usa `precio_captura` y no `precio_unitario`?**
`precio_captura` es el precio del producto **en el momento en que se agregó al pedido**.
Si el administrador sube el precio del producto mañana, los pedidos anteriores no cambian.
Esto cumple la regla de negocio BR-07 (precio histórico).

**Conexión con Java:**
`PedidoDao.agregarProducto()` llama a `PKG_PEDIDO.agregar_producto`. Después de ese
`CallableStatement`, el trigger dispara automáticamente y el total del pedido ya está
actualizado en BD. Java no necesita calcular ni actualizar `valor_total`.

---

### TRG_STOCK_MINIMO

| Campo         | Valor                                                        |
|---------------|--------------------------------------------------------------|
| Tabla         | `PRODUCTO`                                                   |
| Evento        | `AFTER UPDATE OF disponibilidad`                             |
| Tipo          | FOR EACH ROW                                                 |
| Archivo       | `FD_04_Triggers.sql`, líneas 109–171                         |

**¿Qué hace?**
Cuando cambia la columna `disponibilidad` de un producto, clasifica el nuevo stock en
tres niveles y actúa en consecuencia:

| Condición                           | Acción                                           |
|-------------------------------------|--------------------------------------------------|
| `disponibilidad = 0`                | `activo = 'N'` + INSERT en `LOG_STOCK_ALERTA` con nivel `'SIN_STOCK'` |
| `0 < disponibilidad <= stock_minimo` | Mantiene `activo = 'S'` (sigue vendible) + INSERT `LOG_STOCK_ALERTA` nivel `'CRITICO'` |
| `disponibilidad > stock_minimo`     | Garantiza `activo = 'S'` (reactiva si estaba 'N') + sin alerta |

```sql
CREATE OR REPLACE TRIGGER TRG_STOCK_MINIMO
AFTER UPDATE OF disponibilidad ON PRODUCTO
FOR EACH ROW
BEGIN
    IF :NEW.disponibilidad = 0 THEN
        UPDATE PRODUCTO SET activo = 'N' WHERE id_producto = :NEW.id_producto;
        INSERT INTO LOG_STOCK_ALERTA (...) VALUES (..., 'SIN_STOCK');

    ELSIF :NEW.disponibilidad <= :NEW.stock_minimo THEN
        UPDATE PRODUCTO SET activo = 'S' WHERE id_producto = :NEW.id_producto
        AND activo = 'N';  -- solo reactiva si estaba desactivado
        INSERT INTO LOG_STOCK_ALERTA (...) VALUES (..., 'CRITICO');

    ELSE
        UPDATE PRODUCTO SET activo = 'S' WHERE id_producto = :NEW.id_producto
        AND activo = 'N';
        -- sin alerta; stock recuperado
    END IF;
END TRG_STOCK_MINIMO;
```

**¿Por qué en un trigger y no en Java?**
La columna `activo` debe estar siempre sincronizada con `disponibilidad` sin importar
quién modifique la BD. Si un DBA ejecuta un UPDATE directamente en SQL Developer,
el trigger igual se dispara. Java solo llama a `PKG_PRODUCTO.ajustar_stock`, que hace
el UPDATE de `disponibilidad`, y el trigger se encarga del resto automáticamente.

**El trigger también protege el excepto WHEN OTHERS → NULL** para que nunca bloquee
la transacción principal (el ajuste de stock no falla por la auditoría de stock).

**Conexión con Java:**
El reporte "Alertas de Stock" en el panel admin lee directamente la tabla `LOG_STOCK_ALERTA`.
Java nunca escribe en esa tabla; solo el trigger lo hace.

---

### TRG_ENTREGA_ESTADO

| Campo         | Valor                                                        |
|---------------|--------------------------------------------------------------|
| Tabla         | `ENTREGA`                                                    |
| Evento        | `AFTER UPDATE OF ent_estado`                                 |
| Condición     | `WHEN (OLD.ent_estado <> NEW.ent_estado)`                    |
| Tipo          | FOR EACH ROW                                                 |
| Archivo       | `FD_04_Triggers.sql`, líneas 194–254                         |

**¿Qué hace?**
Orquesta las transiciones de estado en cascada cuando una entrega cambia de estado:

- **ENTREGADO** →
  - `PEDIDO.ped_estado = 'ENTREGADO'`
  - `ENTREGA.fecha_entrega = SYSDATE` (si aún NULL)
  - `REPARTIDOR.estado_operativo = 'DISPONIBLE'`
- **CANCELADO** →
  - `PEDIDO.ped_estado = 'CANCELADO'`
  - `REPARTIDOR.estado_operativo = 'DISPONIBLE'` (libera el repartidor)

```sql
CREATE OR REPLACE TRIGGER TRG_ENTREGA_ESTADO
AFTER UPDATE OF ent_estado ON ENTREGA
FOR EACH ROW
WHEN (OLD.ent_estado <> NEW.ent_estado)    -- solo si el estado CAMBIA
BEGIN
    IF :NEW.ent_estado = 'ENTREGADO' THEN
        UPDATE PEDIDO SET ped_estado = 'ENTREGADO'
        WHERE id_pedido = :NEW.id_pedido AND ped_estado <> 'ENTREGADO';  -- idempotente

        IF :NEW.fecha_entrega IS NULL THEN
            UPDATE ENTREGA SET fecha_entrega = SYSDATE WHERE id_entrega = :NEW.id_entrega;
        END IF;

        IF :NEW.id_repartidor IS NOT NULL THEN
            UPDATE REPARTIDOR SET estado_operativo = 'DISPONIBLE'
            WHERE id_repartidor = :NEW.id_repartidor AND estado_operativo = 'OCUPADO';
        END IF;
    ELSIF :NEW.ent_estado = 'CANCELADO' THEN
        -- similar para cancelación...
    END IF;
END TRG_ENTREGA_ESTADO;
```

**Cláusula `WHEN`:** El trigger incluye `WHEN (OLD.ent_estado <> NEW.ent_estado)` para
evitar disparos redundantes cuando se actualiza otra columna de ENTREGA (p. ej. observaciones)
sin cambiar el estado. Esto es más eficiente que poner un IF dentro del cuerpo.

**Rol como "red de seguridad":** `PKG_ENTREGA.marcar_entregado` ya hace estas actualizaciones
en código Java. El trigger garantiza consistencia si alguien actualiza ENTREGA directamente
por SQL sin pasar por el paquete.

**Idempotencia:** Los UPDATE usan condiciones de guarda (`AND ped_estado <> 'ENTREGADO'`,
`AND estado_operativo = 'OCUPADO'`) para que ejecutarse dos veces no cause efectos dobles.

---

### TRG_AUDITORIA_CLIENTE

| Campo         | Valor                                                        |
|---------------|--------------------------------------------------------------|
| Tabla         | `CLIENTE`                                                    |
| Evento        | `AFTER UPDATE`                                               |
| Tipo          | FOR EACH ROW                                                 |
| Archivo       | `FD_04_Triggers.sql`, líneas 271–314                         |

**¿Qué hace?**
Genera un mensaje de auditoría a `DBMS_OUTPUT` cuando cambia alguno de los campos
sensibles del cliente: `cli_estado`, `nombre`, `correo`, `telefono`.

```sql
CREATE OR REPLACE TRIGGER TRG_AUDITORIA_CLIENTE
AFTER UPDATE ON CLIENTE
FOR EACH ROW
DECLARE
    v_cambios VARCHAR2(500) := '';
BEGIN
    IF NVL(:OLD.cli_estado,'?') <> NVL(:NEW.cli_estado,'?') THEN
        v_cambios := v_cambios || ' | estado: ' || :OLD.cli_estado || ' → ' || :NEW.cli_estado;
    END IF;
    -- Similar para nombre, correo, telefono...

    IF v_cambios IS NOT NULL THEN
        DBMS_OUTPUT.PUT_LINE('[AUDIT CLIENTE] id=' || :NEW.id_cliente ||
            ' | usuario_bd=' || USER ||
            ' | fecha=' || TO_CHAR(SYSDATE,'DD/MM/YYYY HH24:MI:SS') || v_cambios);
    END IF;
END TRG_AUDITORIA_CLIENTE;
```

**`USER`:** función Oracle que devuelve el nombre del usuario de BD que ejecutó el cambio
(`PROYECTO_DELIVERY` en el contexto normal de la app, otro usuario si fue un DBA).

**NVL para comparación segura:** `NVL(:OLD.cli_estado,'?') <> NVL(:NEW.cli_estado,'?')`
evita que la comparación falle si alguno de los valores es NULL (NULL <> NULL = NULL, no TRUE).

**Nota de escalabilidad:** El trigger está diseñado para `DBMS_OUTPUT` (visible en SQL Developer).
En producción se reemplazaría con un INSERT en una tabla `AUDITORIA_CLIENTE`.

**Conexión con Java:** Java no lee `DBMS_OUTPUT` en producción. Este trigger es transparente
para la aplicación: mejora la trazabilidad sin cambiar ningún contrato de interfaz.

---

### TRG_CUENTA_BAJA

| Campo         | Valor                                                        |
|---------------|--------------------------------------------------------------|
| Tabla         | `CUENTA`                                                     |
| Evento        | `AFTER UPDATE OF activa`                                     |
| Condición     | `WHEN (OLD.activa = 'S' AND NEW.activa = 'N')`               |
| Tipo          | FOR EACH ROW                                                 |
| Archivo       | `FD_04_Triggers.sql`, líneas 333–368                         |

**¿Qué hace?**
Cuando una cuenta se desactiva (`activa = 'N'`), propaga la baja al actor asociado:
- Si la cuenta es de un cliente → `CLIENTE.cli_estado = 'inactivo'`
- Si la cuenta es de un repartidor → `REPARTIDOR.estado_laboral = 'inactivo'` +
  `REPARTIDOR.estado_operativo = 'DISPONIBLE'` (lo libera si estaba asignado)

```sql
CREATE OR REPLACE TRIGGER TRG_CUENTA_BAJA
AFTER UPDATE OF activa ON CUENTA
FOR EACH ROW
WHEN (OLD.activa = 'S' AND NEW.activa = 'N')   -- solo al desactivar
BEGIN
    IF :NEW.id_cliente IS NOT NULL THEN
        UPDATE CLIENTE SET cli_estado = 'inactivo'
        WHERE id_cliente = :NEW.id_cliente AND cli_estado = 'activo';
    END IF;

    IF :NEW.id_repartidor IS NOT NULL THEN
        UPDATE REPARTIDOR SET estado_laboral = 'inactivo', estado_operativo = 'DISPONIBLE'
        WHERE id_repartidor = :NEW.id_repartidor AND estado_laboral = 'activo';
    END IF;
END TRG_CUENTA_BAJA;
```

**¿Por qué la reactivación NO es automática?**
Reactivar un cliente o repartidor implica revisión manual del administrador. La baja
se propaga automáticamente (caso frecuente, poca ambigüedad), pero la rehabilitación
es un acto deliberado del admin desde el CRUD.

**Relación con el modelo de datos:** `CUENTA` es la tabla de generalización que une
`CLIENTE` y `REPARTIDOR`. El trigger mantiene la integridad referencial lógica entre
estas tres tablas sin necesidad de que Java haga múltiples UPDATE.

---

## 2. Tipos RECORD

Cada paquete define uno o más tipos RECORD en su **SPEC** (la interfaz pública).
Sirven para agrupar varios campos relacionados en una sola variable, similar a un DTO en Java.

| Paquete        | Tipo RECORD            | Campos principales                                                  |
|----------------|------------------------|---------------------------------------------------------------------|
| PKG_CUENTA     | `t_cuenta_rec`         | id_cuenta, username, rol, id_cliente, id_repartidor (todos %TYPE)   |
| PKG_CLIENTE    | `t_cliente_rec`        | id_cliente, nombre, telefono, direccion, correo, cli_estado, fecha_registro |
| PKG_PRODUCTO   | `t_producto_rec`       | id_producto, nombre, descripcion, precio_unitario, disponibilidad, stock_minimo, activo |
| PKG_PEDIDO     | `t_linea_rec`          | id_producto, nombre_producto, cantidad, precio_captura, subtotal    |
| PKG_REPARTIDOR | `t_repartidor_rec`     | id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo |
| PKG_REPARTIDOR | `t_stats_rec`          | id_repartidor, nombre, total_entregas, entregadas, pct_exito        |
| PKG_ENTREGA    | `t_entrega_rec`        | id_entrega, id_pedido, id_repartidor, ent_estado, fecha_asignacion, fecha_entrega |

**¿Por qué usar %TYPE en los campos?**
```sql
TYPE t_cuenta_rec IS RECORD (
    id_cuenta     CUENTA.id_cuenta%TYPE,      -- hereda NUMBER(10)
    username      CUENTA.username%TYPE,        -- hereda VARCHAR2(50)
    rol           CUENTA.rol%TYPE,
    id_cliente    CUENTA.id_cliente%TYPE,
    id_repartidor CUENTA.id_repartidor%TYPE
);
```
`%TYPE` ancla el tipo del campo al tipo de la columna real en la BD. Si la columna cambia
de `NUMBER(10)` a `NUMBER(12)`, el RECORD se adapta automáticamente sin necesitar
recompilar el paquete manualmente. Evita errores de asignación por tipo incompatible.

**Ejemplo real de uso:** En `PKG_CUENTA.login`, se usa `v_rec cur_por_username%ROWTYPE`
(no el RECORD del SPEC) para cargar la fila completa con FETCH. El RECORD del SPEC
(`t_cuenta_rec`) está disponible para que otros paquetes o código externo tipifiquen
variables locales si necesitan trabajar con datos de cuenta.

---

## 3. Colecciones TABLE OF RECORD

Son **arreglos asociativos** (tablas PL/SQL) que almacenan múltiples instancias de un RECORD
en memoria. Se usan donde se necesita iterar sobre un conjunto de filas sin mantener
un cursor abierto.

### Definición (en el SPEC)
```sql
TYPE t_producto_tab IS TABLE OF t_producto_rec INDEX BY PLS_INTEGER;
TYPE t_linea_tab    IS TABLE OF t_linea_rec    INDEX BY PLS_INTEGER;
TYPE t_stats_tab    IS TABLE OF t_stats_rec    INDEX BY PLS_INTEGER;
```

`INDEX BY PLS_INTEGER` define una tabla asociativa indexada por entero; es la más eficiente
para índices secuenciales.

### Uso en cargar_catalogo_memoria (PKG_PRODUCTO)

```sql
PROCEDURE cargar_catalogo_memoria(p_catalogo OUT t_producto_tab) IS
    v_tab t_producto_tab;
    i     PLS_INTEGER := 0;
BEGIN
    -- Cursor A (FOR IN) recorre los productos activos
    FOR reg IN cur_activos LOOP
        i := i + 1;
        v_tab(i).id_producto     := reg.id_producto;
        v_tab(i).nombre          := reg.nombre;
        v_tab(i).precio_unitario := reg.precio_unitario;
        -- ... demás campos
    END LOOP;
    p_catalogo := v_tab;  -- devuelve la colección completa como OUT
END cargar_catalogo_memoria;
```

**¿Para qué sirve esto?** Permite que otro procedimiento (o un bloque anónimo de prueba)
obtenga todo el catálogo en una colección en memoria y lo recorra múltiples veces sin
re-ejecutar la consulta SQL. Equivale conceptualmente a una `List<Producto>` Java.

### Uso en cargar_estadisticas (PKG_REPARTIDOR)

```sql
PROCEDURE cargar_estadisticas(p_stats OUT t_stats_tab) IS
    v_tab t_stats_tab;
    i     PLS_INTEGER := 0;
BEGIN
    -- Consulta directa sobre la VISTA VW_RESUMEN_REPARTIDORES
    FOR reg IN (SELECT id_repartidor, nombre_repartidor, total_entregas,
                       entregadas, pct_exito
                FROM   VW_RESUMEN_REPARTIDORES ORDER BY pct_exito DESC) LOOP
        i := i + 1;
        v_tab(i).id_repartidor  := reg.id_repartidor;
        v_tab(i).nombre         := reg.nombre_repartidor;
        v_tab(i).total_entregas := reg.total_entregas;
        v_tab(i).entregadas     := reg.entregadas;
        v_tab(i).pct_exito      := reg.pct_exito;
    END LOOP;
    p_stats := v_tab;
END cargar_estadisticas;
```

Este procedimiento combina:
1. Una **vista** (`VW_RESUMEN_REPARTIDORES`) que agrega datos de múltiples tablas.
2. Un **cursor implícito FOR IN** sobre esa vista.
3. Una **colección TABLE OF RECORD** como salida.

### Colección interna en el COMPOUND TRIGGER

En `TRG_PEDIDO_TOTAL` también se usa una TABLE OF anónima (sin RECORD, solo de un tipo escalar):
```sql
TYPE t_ids IS TABLE OF PEDIDO_PRODUCTO.id_pedido%TYPE INDEX BY PLS_INTEGER;
v_ids t_ids;
```
Esta colección es **local al trigger** (no está en ningún SPEC). Acumula los `id_pedido`
afectados en la fase AFTER EACH ROW para procesarlos en AFTER STATEMENT.

---

## 4. Patrones de cursor

El proyecto usa tres patrones de cursor distintos, cada uno con su propósito:

---

### Patrón A — Cursor nombrado con FOR IN

**Dónde se usa:**
- `PKG_PRODUCTO.cargar_catalogo_memoria` → `cur_activos`
- `PKG_PEDIDO.consultar_por_id` → `cur_lineas(p_id)`
- `PKG_REPARTIDOR.cargar_estadisticas` → cursor anónimo inline

```sql
-- Declaración (en el BODY, como variable de paquete compartida)
CURSOR cur_activos IS
    SELECT id_producto, nombre, precio_unitario, disponibilidad, activo
    FROM   PRODUCTO WHERE activo = 'S' ORDER BY nombre;

-- Uso con FOR IN (abre, lee y cierra automáticamente)
FOR reg IN cur_activos LOOP
    -- reg es de tipo cur_activos%ROWTYPE implícitamente
    v_tab(i).nombre := reg.nombre;
END LOOP;
```

**Ventaja:** El FOR IN maneja automáticamente OPEN, FETCH y CLOSE, incluso ante excepciones.
Ideal cuando se recorren todas las filas secuencialmente sin necesidad de control granular.

---

### Patrón B — OPEN / FETCH / WHILE %FOUND / CLOSE

**Dónde se usa:**
- `PKG_CLIENTE.consultar_por_id` → verifica existencia del cliente antes de abrir el cursor de salida
- `PKG_PEDIDO.consultar_por_cliente` → cuenta pedidos previos

```sql
-- Patrón B en PKG_CLIENTE.consultar_por_id
OPEN cur_por_id(p_id_cliente);
FETCH cur_por_id INTO v_estado;
WHILE cur_por_id%FOUND LOOP
    v_found := TRUE;
    FETCH cur_por_id INTO v_estado;
END LOOP;
CLOSE cur_por_id;

IF NOT v_found THEN
    RAISE_APPLICATION_ERROR(-20104, 'Cliente no encontrado');
END IF;
```

**¿Por qué no simplemente SELECT INTO?**
Usar el cursor parametrizado reutiliza la misma consulta ya declarada en el paquete
(`cur_por_id`). Además, el patrón WHILE %FOUND es más explícito sobre la lógica de
"recorrer hasta que no haya más filas", útil cuando el cursor puede retornar 0 o más filas.

**Precaución:** Siempre cerrar el cursor en el bloque EXCEPTION para evitar cursor leaks:
```sql
EXCEPTION
    WHEN OTHERS THEN
        IF cur_por_id%ISOPEN THEN CLOSE cur_por_id; END IF;
        RAISE;
```

---

### Patrón C — Cursor parametrizado

**Dónde se usa:**
- `PKG_CUENTA` → `cur_por_username(p_usr)` — buscar cuenta por username
- `PKG_CLIENTE` → `cur_por_id(p_id)` — buscar cliente por ID
- `PKG_REPARTIDOR` → `cur_por_estado_op(p_est)` — filtrar por estado_operativo
- `PKG_ENTREGA` → `cur_por_rep(p_id_rep)` — entregas por repartidor

```sql
-- Declaración con parámetro
CURSOR cur_por_username(p_usr CUENTA.username%TYPE) IS
    SELECT id_cuenta, username, contrasena, rol, id_cliente, id_repartidor, activa
    FROM   CUENTA WHERE username = p_usr;

-- Uso: abre el cursor con el valor concreto del parámetro
OPEN cur_por_username(LOWER(TRIM(p_username)));
FETCH cur_por_username INTO v_rec;
CLOSE cur_por_username;
```

**Ventaja frente a un cursor abierto con FOR:** Permite reutilizar la misma definición
de cursor en múltiples procedimientos del mismo paquete (p. ej. `cur_por_id` en
`PKG_CLIENTE` se usa en `consultar_por_id` Y en `fn_cliente_activo`).

**Ejemplo en PKG_REPARTIDOR:**
```sql
CURSOR cur_por_estado_op(p_est REPARTIDOR.estado_operativo%TYPE) IS
    SELECT id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo
    FROM   REPARTIDOR
    WHERE  estado_operativo = p_est AND estado_laboral = 'activo'
    ORDER  BY nombre;

-- En consultar_disponibles — abre y hace un FETCH para validar el cursor
OPEN cur_por_estado_op('DISPONIBLE');
FETCH cur_por_estado_op INTO v_rec;
CLOSE cur_por_estado_op;
```

---

## 5. SAVEPOINT y ROLLBACK TO SAVEPOINT

Cinco procedimientos usan SAVEPOINTs para operaciones atómicas dentro de un bloque.

| Procedimiento                      | SAVEPOINT                    | ¿Cuándo hace ROLLBACK?                         |
|------------------------------------|------------------------------|------------------------------------------------|
| `PKG_CLIENTE.registrar`            | `sp_registrar_cliente`       | Si falla la creación de la cuenta en PKG_CUENTA |
| `PKG_PRODUCTO.ajustar_stock`       | `sp_ajustar_stock`           | Si el stock quedaría negativo, o cualquier error |
| `PKG_REPARTIDOR.registrar`         | `sp_registrar_repartidor`    | Si falla la creación de la cuenta en PKG_CUENTA |
| `PKG_PEDIDO.agregar_producto`      | `sp_agr_prod`                | Si no hay stock, producto duplicado, o error    |
| `PKG_ENTREGA.asignar_repartidor`   | `sp_asignar_repartidor`      | Si repartidor no disponible, pedido no RECIBIDO, o error |

**Ejemplo — PKG_CLIENTE.registrar:**
```sql
SAVEPOINT sp_registrar_cliente;

-- Paso 1: insertar cliente
INSERT INTO CLIENTE (id_cliente, nombre, ...) VALUES (v_id_cli, ...);

-- Paso 2: crear cuenta vinculada (puede lanzar ORA-20003 si username existe)
PKG_CUENTA.crear_cuenta_cliente(p_username, p_contrasena, v_id_cli, v_id_cta);

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO SAVEPOINT sp_registrar_cliente;  -- deshace el INSERT de CLIENTE
        RAISE;
```

**¿Por qué SAVEPOINT y no simplemente ROLLBACK?**
Un `ROLLBACK` completo desharía TODA la transacción, incluyendo cambios que el
llamador Java ya había hecho antes de invocar este procedimiento. El SAVEPOINT
es un punto de retroceso parcial: solo deshace lo que ocurrió después del SAVEPOINT,
no la transacción entera. Esto permite que Spring Boot gestione el commit final.

**Regla de negocio protegida:** En el caso de `registrar`, si el cliente se insertó pero
la creación de la cuenta falla (username duplicado), el cliente no debe quedar "huérfano"
(sin cuenta) en la BD. El ROLLBACK TO SAVEPOINT garantiza que ambas inserciones son
atómicas: o se crean las dos, o no se crea ninguna.

---

## 6. SELECT FOR UPDATE NOWAIT

Patrón de control de concurrencia que bloquea la fila seleccionada para que otro
proceso no la modifique mientras se realiza la operación.

**Dónde se usa:**

| Procedimiento                        | Fila bloqueada       | Propósito                                            |
|--------------------------------------|----------------------|------------------------------------------------------|
| `PKG_CLIENTE.actualizar`             | fila de `CLIENTE`    | Evitar que dos admins actualicen el mismo cliente a la vez |
| `PKG_PRODUCTO.p_obtener_producto`    | fila de `PRODUCTO`   | Control de concurrencia en ajuste de stock           |
| `PKG_REPARTIDOR.actualizar`          | fila de `REPARTIDOR` | Evitar actualizaciones simultáneas de datos del repartidor |
| `PKG_ENTREGA.marcar_entregado`       | fila de `ENTREGA`    | Evitar doble-confirmación de entrega concurrente     |
| `PKG_ENTREGA.marcar_pagado`          | fila de `PAGO`       | Evitar doble-confirmación de pago                    |
| `PKG_PEDIDO.agregar_producto`        | fila de `PRODUCTO`   | Reservar stock antes de descontarlo                  |

```sql
-- En PKG_PRODUCTO.p_obtener_producto
SELECT * INTO p_rec FROM PRODUCTO WHERE id_producto = p_id FOR UPDATE NOWAIT;

-- En PKG_ENTREGA.marcar_entregado
SELECT * INTO v_ent FROM ENTREGA WHERE id_entrega = p_id_entrega FOR UPDATE NOWAIT;
```

**NOWAIT:** Si la fila ya está bloqueada por otra sesión, Oracle lanza `ORA-00054`
inmediatamente en lugar de esperar indefinidamente. Esto evita deadlocks y timeouts
de larga duración en la aplicación web.

**Escenario de concurrencia prevenido:**
Sin `FOR UPDATE NOWAIT`, dos repartidores podrían "comprar" el mismo stock
simultáneamente: ambas sesiones leen `disponibilidad = 2`, ambas calculan que hay
suficiente para 2 unidades, y ambas hacen el decremento. Resultado: stock en -2.
Con `FOR UPDATE NOWAIT`, la segunda sesión recibe un error y debe reintentar.

---

## 7. %ROWTYPE

Declara una variable que tiene exactamente el mismo tipo de todas las columnas de una tabla
o del resultado de un cursor.

**Usos en el proyecto:**

```sql
-- %ROWTYPE de tabla (PKG_PRODUCTO.actualizar y ajustar_stock)
v_rec PRODUCTO%ROWTYPE;
-- Se carga con: SELECT * INTO v_rec FROM PRODUCTO WHERE ... FOR UPDATE NOWAIT;
-- Luego: IF (v_rec.disponibilidad + p_delta) < 0 THEN ...

-- %ROWTYPE de cursor parametrizado (PKG_CUENTA.login)
v_rec cur_por_username%ROWTYPE;
-- Se carga con: FETCH cur_por_username INTO v_rec;
-- Luego: IF v_rec.activa = 'N' THEN ...

-- %ROWTYPE de cursor (PKG_PEDIDO.consultar_por_cliente)
v_row cur_ped%ROWTYPE;
-- FETCH cur_ped INTO v_row;

-- %ROWTYPE de tabla (PKG_ENTREGA.marcar_entregado)
v_ent ENTREGA%ROWTYPE;
-- SELECT * INTO v_ent FROM ENTREGA WHERE id_entrega = p_id FOR UPDATE NOWAIT;
-- Luego: IF v_ent.ent_estado <> 'EN_CAMINO' THEN ...
```

**Ventaja clave:** Si se agrega una columna a la tabla `ENTREGA`, la declaración
`v_ent ENTREGA%ROWTYPE` incluye automáticamente el nuevo campo sin cambiar el código.
Además, `SELECT * INTO v_ent` es más compacto que listar 8 variables individuales.

**Diferencia con RECORD definido manualmente:**
- `%ROWTYPE` → espejo exacto de la tabla o cursor (incluye todas sus columnas)
- `TYPE t_xxx_rec IS RECORD(...)` → subconjunto personalizado de campos

---

## 8. PRAGMA EXCEPTION_INIT

Asocia un nombre descriptivo a un código de error Oracle. Declarado en el SPEC de cada
paquete para que otros paquetes y el código Java puedan referenciar los errores por nombre.

```sql
-- En PKG_CLIENTE (SPEC)
e_telefono_invalido   EXCEPTION;
e_username_duplicado  EXCEPTION;
PRAGMA EXCEPTION_INIT(e_telefono_invalido,  -20101);
PRAGMA EXCEPTION_INIT(e_username_duplicado, -20102);

-- En PKG_PRODUCTO (SPEC)
e_precio_invalido    EXCEPTION;
e_stock_insuficiente EXCEPTION;
PRAGMA EXCEPTION_INIT(e_precio_invalido,    -20201);
PRAGMA EXCEPTION_INIT(e_stock_insuficiente, -20202);

-- En PKG_ENTREGA (SPEC)
e_pago_no_confirmado EXCEPTION;
e_repartidor_ocupado EXCEPTION;
PRAGMA EXCEPTION_INIT(e_pago_no_confirmado, -20501);
PRAGMA EXCEPTION_INIT(e_repartidor_ocupado, -20502);
```

**¿Cómo se lanza el error?** Con `RAISE_APPLICATION_ERROR`:
```sql
RAISE_APPLICATION_ERROR(-20101, 'Teléfono inválido: solo dígitos, mínimo 7 caracteres');
```

**¿Cómo llega a Java?** Spring Boot convierte el `ORA-20101` en una `DataAccessException`.
El Controller captura el código Oracle y muestra el mensaje al usuario:

```java
catch (DataAccessException ex) {
    int code = obtenerCodigoOracle(ex);  // extrae el código ORA-2xxxx
    model.addAttribute("error", mensajeParaCodigo(code));
    return "nombre/vista";
}
```

**Tabla de errores ORA-20xxx** → ver `docs/procedimientos-oracle.md`, sección final.

---

## 9. Llamadas entre paquetes

El proyecto tiene dependencias explícitas entre paquetes. Esto demuestra encapsulamiento
y reutilización de lógica de negocio.

### fn_username_existe (PKG_CUENTA)

Función pública que verifica si un username ya existe en la tabla CUENTA.
**Usada por:** PKG_CLIENTE.registrar y PKG_REPARTIDOR.registrar.

```sql
-- Declarada en PKG_CUENTA SPEC:
FUNCTION fn_username_existe(p_username IN CUENTA.username%TYPE) RETURN BOOLEAN;

-- Implementación en PKG_CUENTA BODY:
FUNCTION fn_username_existe(p_username IN CUENTA.username%TYPE) RETURN BOOLEAN IS
    v_cnt NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_cnt FROM CUENTA WHERE username = LOWER(TRIM(p_username));
    RETURN (v_cnt > 0);
END;

-- Llamada desde PKG_CLIENTE.registrar:
IF PKG_CUENTA.fn_username_existe(p_username) THEN
    RAISE_APPLICATION_ERROR(-20102, 'El username ya está en uso');
END IF;

-- Llamada desde PKG_REPARTIDOR.registrar:
IF PKG_CUENTA.fn_username_existe(p_username) THEN
    RAISE_APPLICATION_ERROR(-20403, 'El username ya está en uso');
END IF;
```

### fn_cliente_activo y fn_existe_cliente (PKG_CLIENTE)

Funciones públicas de PKG_CLIENTE, **usadas por PKG_PEDIDO.insertar**:

```sql
-- En PKG_PEDIDO.insertar:
IF NOT PKG_CLIENTE.fn_cliente_activo(p_id_cliente) THEN
    RAISE_APPLICATION_ERROR(-20303, 'Cliente no existe o está inactivo');
END IF;

-- En PKG_PEDIDO.consultar_por_cliente:
IF NOT PKG_CLIENTE.fn_existe_cliente(p_id_cliente) THEN
    RAISE_APPLICATION_ERROR(-20104, 'Cliente no existe');
END IF;
```

### fn_pedido_existe y fn_pedido_estado (PKG_PEDIDO)

Funciones públicas de PKG_PEDIDO, **usadas por PKG_ENTREGA**:

```sql
-- En PKG_ENTREGA.registrar_pago:
IF NOT PKG_PEDIDO.fn_pedido_existe(p_id_pedido) THEN
    RAISE_APPLICATION_ERROR(-20503, 'Pedido no existe');
END IF;
```

### fn_repartidor_disponible (PKG_REPARTIDOR)

Función pública de PKG_REPARTIDOR, **usada por PKG_ENTREGA.asignar_repartidor**:

```sql
IF NOT PKG_REPARTIDOR.fn_repartidor_disponible(p_id_repartidor) THEN
    RAISE_APPLICATION_ERROR(-20502, 'El repartidor no está DISPONIBLE');
END IF;
```

### PKG_PEDIDO.agregar_producto → PKG_PRODUCTO.ajustar_stock

La llamada más importante entre paquetes: cuando se agrega un producto a un pedido,
se descuenta el stock del producto automáticamente:

```sql
-- En PKG_PEDIDO.agregar_producto:
INSERT INTO PEDIDO_PRODUCTO (id_pedido, id_producto, cantidad, precio_captura)
VALUES (p_id_pedido, p_id_producto, p_cantidad, v_precio);

PKG_PRODUCTO.ajustar_stock(p_id_producto, -p_cantidad);  -- descuenta el stock
p_recalcular_total(p_id_pedido);                          -- actualiza el total
```

**Efecto en cadena:** `ajustar_stock` hace UPDATE en `PRODUCTO.disponibilidad`,
lo cual dispara `TRG_STOCK_MINIMO`. Así, una sola llamada de Java
(`PKG_PEDIDO.agregar_producto`) desencadena: inserción en PEDIDO_PRODUCTO →
ajuste de stock → disparo de trigger → actualización de `activo` → posible log
en `LOG_STOCK_ALERTA`.

### Mapa de dependencias inter-paquete

```
PKG_PEDIDO ──────────────────┐
  ├── usa PKG_CLIENTE.fn_cliente_activo
  ├── usa PKG_CLIENTE.fn_existe_cliente
  └── usa PKG_PRODUCTO.ajustar_stock

PKG_ENTREGA ─────────────────┐
  ├── usa PKG_PEDIDO.fn_pedido_existe
  ├── usa PKG_PEDIDO.fn_pedido_estado
  └── usa PKG_REPARTIDOR.fn_repartidor_disponible

PKG_CLIENTE ─────────────────┐
  └── usa PKG_CUENTA.fn_username_existe
      └── usa PKG_CUENTA.crear_cuenta_cliente

PKG_REPARTIDOR ──────────────┐
  └── usa PKG_CUENTA.fn_username_existe
      └── usa PKG_CUENTA.crear_cuenta_repartidor
```

---

## 10. LISTAGG

Función de agregación Oracle usada en `PKG_ENTREGA.consultar_por_repartidor` para
generar una lista de productos como cadena de texto concatenada.

```sql
-- Dentro del cursor de consultar_por_repartidor:
(SELECT LISTAGG(PR.nombre || ' x' || PP.cantidad, ', ')
         WITHIN GROUP (ORDER BY PR.nombre)
 FROM   PEDIDO_PRODUCTO PP
 JOIN   PRODUCTO PR ON PR.id_producto = PP.id_producto
 WHERE  PP.id_pedido = E.id_pedido) AS productos
```

**Resultado:** Para un pedido con Hamburguesa x2 y Jugo x1, retorna:
`"Hamburguesa x2, Jugo x1"`

**¿Por qué en Oracle y no en Java?**
La alternativa Java sería hacer una consulta separada por cada pedido para obtener
sus productos, lo cual genera N+1 queries. Con `LISTAGG` como subconsulta correlacionada,
se obtiene todo en una sola consulta.

**`WITHIN GROUP (ORDER BY PR.nombre)`:** Garantiza que la lista de productos siempre
aparezca ordenada alfabéticamente, sin importar el orden de inserción.

**Limitación:** `LISTAGG` trunca si la cadena resultante supera 4000 caracteres (límite
de VARCHAR2). Para el alcance del proyecto (máximo ~20 productos por pedido) no es un
problema práctico.

---

## 11. COMPOUND TRIGGER

Explicado en detalle en la sección del trigger [TRG_PEDIDO_TOTAL](#trg_pedido_total).

**Resumen de la estructura:**

```sql
CREATE OR REPLACE TRIGGER nombre_trigger
FOR evento ON tabla
COMPOUND TRIGGER

    -- Variables compartidas entre las secciones (estado global del trigger)
    TYPE t_ids IS TABLE OF tabla.columna%TYPE INDEX BY PLS_INTEGER;
    v_ids t_ids;
    v_cnt PLS_INTEGER := 0;

    -- Sección 1: antes de cada fila (opcional)
    BEFORE EACH ROW IS BEGIN ... END BEFORE EACH ROW;

    -- Sección 2: después de cada fila — recopila datos
    AFTER EACH ROW IS
    BEGIN
        v_cnt := v_cnt + 1;
        v_ids(v_cnt) := :NEW.id_pedido;
    END AFTER EACH ROW;

    -- Sección 3: después de todo el statement — procesa los datos acumulados
    AFTER STATEMENT IS
    BEGIN
        FOR i IN 1..v_cnt LOOP
            -- Ahora la tabla ya NO está mutante → se puede hacer SELECT
            UPDATE ...
        END LOOP;
    END AFTER STATEMENT;

END nombre_trigger;
```

**Por qué el COMPOUND TRIGGER resuelve ORA-04091:**
Oracle prohíbe que un trigger FOR EACH ROW lea o modifique la misma tabla que lo
disparó (tabla mutante). El COMPOUND TRIGGER divide el trabajo: AFTER EACH ROW
solo recolecta IDs (no toca la tabla), y AFTER STATEMENT procesa cuando el DML
original ya terminó y la tabla no está mutante.

---

## 12. Procedimientos privados de paquete

El BODY de algunos paquetes declara procedimientos que **no aparecen en el SPEC**.
Son privados: solo pueden ser llamados desde dentro del mismo paquete.

| Procedimiento privado              | Paquete        | Propósito                                              |
|------------------------------------|----------------|--------------------------------------------------------|
| `p_validar_telefono(p_tel)`        | PKG_CLIENTE    | Valida formato de teléfono con REGEXP_LIKE             |
| `p_obtener_producto(p_id, p_rec)`  | PKG_PRODUCTO   | SELECT * FOR UPDATE NOWAIT; lanza error si no existe   |
| `p_sincronizar_estado(p_id)`       | PKG_PRODUCTO   | Actualiza columna `activo` según `disponibilidad`      |
| `p_validar_vehiculo(p_tipo)`       | PKG_REPARTIDOR | Verifica que el tipo de vehículo sea un valor del dominio |
| `p_recalcular_total(p_id_pedido)`  | PKG_PEDIDO     | Recalcula `valor_subtotal` y `valor_total`             |

**Ejemplo — p_obtener_producto:**
```sql
PROCEDURE p_obtener_producto(p_id IN PRODUCTO.id_producto%TYPE, p_rec OUT PRODUCTO%ROWTYPE) IS
BEGIN
    SELECT * INTO p_rec FROM PRODUCTO WHERE id_producto = p_id FOR UPDATE NOWAIT;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20203, 'Producto id=' || p_id || ' no existe');
END;
```

Este procedimiento centraliza el patrón "obtener + bloquear + verificar existencia"
para que `actualizar` y `ajustar_stock` no dupliquen ese código.

---

## 13. Preguntas frecuentes del docente

### Sobre triggers

**¿Por qué TRG_PEDIDO_TOTAL es COMPOUND y no un trigger normal?**
Porque necesita hacer `SELECT` y `UPDATE` sobre `PEDIDO` desde un trigger que
dispara en `PEDIDO_PRODUCTO`. Si fuera FOR EACH ROW, Oracle lanzaría ORA-04091
(tabla mutante) cuando el SELECT intentara leer `PEDIDO_PRODUCTO` mientras está
siendo modificada.

**¿Qué pasaría si se borra TRG_STOCK_MINIMO?**
El campo `activo` de PRODUCTO dejaría de sincronizarse automáticamente con
`disponibilidad`. Un producto con stock 0 seguiría apareciendo como activo en
el catálogo. `PKG_PRODUCTO.p_sincronizar_estado` hace lo mismo desde el paquete,
pero solo cuando se llama por la app; el trigger cubre actualizaciones directas
en BD.

**¿TRG_ENTREGA_ESTADO es redundante con PKG_ENTREGA.marcar_entregado?**
Parcialmente sí. El paquete hace las actualizaciones, y el trigger las repetiría
si el estado ya fue actualizado. Por eso los UPDATE del trigger usan condiciones
de guarda idempotentes (`AND ped_estado <> 'ENTREGADO'`). El trigger es una "red
de seguridad" para bypass directo de la BD.

**¿Por qué TRG_AUDITORIA_CLIENTE usa DBMS_OUTPUT y no una tabla?**
Para el alcance del proyecto universitario es suficiente. En producción real,
se reemplazaría por INSERT en una tabla `AUDITORIA_CLIENTE` con columnas
`fecha`, `usuario_bd`, `campo_cambiado`, `valor_anterior`, `valor_nuevo`.

### Sobre RECORD y colecciones

**¿Para qué sirve definir t_cliente_rec en el SPEC del paquete?**
Para que código externo al paquete (otro paquete, un bloque anónimo de prueba)
pueda declarar variables del mismo tipo sin duplicar la definición. Ejemplo:
`v_cli PKG_CLIENTE.t_cliente_rec;`

**¿Qué diferencia hay entre TABLE OF RECORD y un SYS_REFCURSOR?**
Un `SYS_REFCURSOR` se retorna a la capa Java y se lee fila a fila desde Java.
Una `TABLE OF RECORD` vive en memoria PL/SQL y se pasa entre procedimientos PL/SQL.
Java no puede recibir directamente una `TABLE OF RECORD` como parámetro OUT.

### Sobre cursores

**¿Por qué algunos procedimientos usan Cursor B (OPEN/FETCH/WHILE) en lugar de un SELECT INTO?**
`SELECT INTO` lanza `NO_DATA_FOUND` si no encuentra filas, lo cual puede ser difícil
de distinguir de otros errores. El Cursor B permite verificar explícitamente si se
encontraron filas con `cur%FOUND` y `v_found`, dando más control sobre el mensaje
de error que se lanza.

**¿Se puede usar un cursor después de cerrarlo?**
No. Por eso en los bloques EXCEPTION se verifica `IF cursor%ISOPEN THEN CLOSE cursor; END IF;`
antes de hacer RAISE, para no lanzar `ORA-01001: invalid cursor` encima del error original.

### Sobre SAVEPOINTs

**¿Por qué PKG_PEDIDO.agregar_producto tiene SAVEPOINT si Java también maneja transacciones?**
Java (Spring Boot con `@Transactional`) controla el commit final. Pero dentro de la misma
transacción, el SAVEPOINT permite deshacer parcialmente si, por ejemplo, el stock es
insuficiente, sin afectar otras operaciones que ya se hicieron en esa transacción.

**¿Cuántos SAVEPOINTs puede tener una transacción?**
Oracle no impone un límite práctico. Cada `SAVEPOINT nombre` crea un marcador; si se
define dos veces el mismo nombre, el anterior desaparece (el segundo "mueve" el marcador).

### Sobre SELECT FOR UPDATE NOWAIT

**¿Qué error lanza NOWAIT si la fila está bloqueada?**
`ORA-00054: resource busy and acquire with NOWAIT specified`. Spring Boot lo convierte
en `DataAccessException` con código -54, que el Controller puede manejar.

**¿Por qué NOWAIT y no WAIT 5?**
En una aplicación web con muchos usuarios concurrentes, esperar 5 segundos bloqueando
el hilo del servidor es inaceptable. NOWAIT falla rápido y permite reintentar
la operación.

---

*SIGEDO — Uso de la Base de Datos Oracle v1.0 — Mayo 2026*
