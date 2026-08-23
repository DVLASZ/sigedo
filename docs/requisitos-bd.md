# SIGEDO — Requisitos de Base de Datos: Dónde y Cómo se Cumplen

**Archivo:** `docs/requisitos-bd.md`  
**Proyecto:** FastDelivery S.A. — Sistema de Gestión de Domicilios (SIGEDO)  
**Versión:** 2.0  
**Referencia SQL:**  
- `docs/db/FD_01_DDL.sql` — tablas, secuencias, índices, vistas  
- `docs/db/FD_03_Paquetes.sql` — 6 paquetes CRUD  
- `docs/db/FD_04_Triggers.sql` — 5 triggers  
**Referencia Java:**  
- `src/main/java/com/sigedo/sigedo/model/` — 10 modelos  
- `src/main/java/com/sigedo/sigedo/dao/` — 8 DAOs  
- `src/main/java/com/sigedo/sigedo/service/` — 6 Services  
- `src/main/java/com/sigedo/sigedo/interceptor/AuthInterceptor.java`  

---

## Tabla de contenido

1. [10 Entidades Principales](#1-10-entidades-principales)
2. [Generalización (1)](#2-generalización-1)
3. [Exclusividad e Inclusividad (2)](#3-exclusividad-e-inclusividad-2)
4. [Agregación (1)](#4-agregación-1)
5. [Dominios Dinámicos y Estáticos](#5-dominios-dinámicos-y-estáticos)
6. [Programación SQL por Integrante](#6-programación-sql-por-integrante)
   - [Edward — PKG_CLIENTE + TRG_AUDITORIA_CLIENTE](#61-edward-esteban-dávila-salazar)
   - [Ivan — PKG_PRODUCTO + TRG_STOCK_MINIMO](#62-ivan-alexander-lópez-lasso)
   - [Duvan — PKG_PEDIDO + TRG_PEDIDO_TOTAL](#63-duvan-alexis-hoyos-meneses)
   - [Laura — PKG_REPARTIDOR + TRG_CUENTA_BAJA](#64-laura-isabel-sánchez-fernández)
   - [Sindy — PKG_ENTREGA + TRG_ENTREGA_ESTADO](#65-sindy-paola-caicedo-amú)
7. [Resumen ejecutivo por integrante](#7-resumen-ejecutivo-por-integrante)
8. [Cómo se refleja todo en el proyecto Java](#8-cómo-se-refleja-todo-en-el-proyecto-java)
   - [Las 10 entidades → 10 clases Model](#81-las-10-entidades--10-clases-model)
   - [Generalización → Cuenta.java + AuthInterceptor](#82-generalización--cuentajava--authinterceptor)
   - [Exclusividad e Inclusividad → excepciones Oracle en los DAOs](#83-exclusividad-e-inclusividad--excepciones-oracle-en-los-daos)
   - [Agregación → EntregaService.asignarRepartidor()](#84-agregación--entregaserviceasignarrepartidor)
   - [Dominio Dinámico → DominioDao + dropdown HTML](#85-dominio-dinámico--dominiodao--dropdown-html)
   - [Dominio Estático → comparaciones String en Services y badges HTML](#86-dominio-estático--comparaciones-string-en-services-y-badges-html)
   - [Triggers → transparentes para Java, efectos visibles](#87-triggers--transparentes-para-java-efectos-visibles)
   - [Paquetes CRUD → cada DAO llama a su paquete con CallableStatement](#88-paquetes-crud--cada-dao-llama-a-su-paquete-con-callablestatement)
   - [Cursores → SYS_REFCURSOR llega a Java como ResultSet](#89-cursores--sys_refcursor-llega-a-java-como-resultset)
   - [SAVEPOINTs → dos niveles de transacción](#810-savepoints--dos-niveles-de-transacción)

---

## 1. 10 Entidades Principales

El proyecto implementa **11 tablas** en `FD_01_DDL.sql`. Las **10 entidades principales** del modelo de negocio son:

| # | Tabla | Tipo | Descripción |
|---|-------|------|-------------|
| 1 | `CLIENTE` | Independiente | Persona que realiza pedidos |
| 2 | `REPARTIDOR` | Independiente | Persona que entrega pedidos |
| 3 | `PRODUCTO` | Independiente | Artículo disponible para pedidos |
| 4 | `CUENTA` | Autenticación | Credenciales de acceso (supertype) |
| 5 | `DIRECCION_ENTREGA` | Dependiente de CLIENTE | Direcciones de entrega registradas |
| 6 | `PEDIDO` | Dependiente de CLIENTE | Orden de compra |
| 7 | `PAGO` | Dependiente de PEDIDO | Registro de pago asociado al pedido |
| 8 | `ENTREGA` | Agregación | Despacho físico del pedido |
| 9 | `PEDIDO_PRODUCTO` | Relación N:M | Líneas de detalle del pedido |
| 10 | `DOMINIO_TIPO_VEHICULO` | Dominio dinámico | Catálogo de tipos de vehículo |

> **Tabla auxiliar** (no contada como entidad de negocio): `LOG_STOCK_ALERTA` — usada exclusivamente por `TRG_STOCK_MINIMO` para registrar alertas de inventario.

### Dónde verlo en el SQL

```sql
-- FD_01_DDL.sql, sección 1.2 "ENTIDADES INDEPENDIENTES"
CREATE TABLE CLIENTE ( ... );
CREATE TABLE DOMINIO_TIPO_VEHICULO ( ... );
CREATE TABLE REPARTIDOR ( ... );
CREATE TABLE PRODUCTO ( ... );

-- sección 1.3 "CUENTA"
CREATE TABLE CUENTA ( ... );

-- sección 1.4 "ENTIDADES DEPENDIENTES"
CREATE TABLE DIRECCION_ENTREGA ( ... );
CREATE TABLE PEDIDO ( ... );
CREATE TABLE PAGO ( ... );
CREATE TABLE ENTREGA ( ... );  -- también es AGREGACIÓN (ver sección 4)

-- sección 1.5 "TABLA N:M"
CREATE TABLE PEDIDO_PRODUCTO ( ... );
```

---

## 2. Generalización (1)

**¿Qué es?** La generalización modela que entidades distintas comparten atributos comunes de una entidad padre.

### Implementación: `CUENTA` generaliza `CLIENTE` y `REPARTIDOR`

```
           ┌─────────────────────────┐
           │          CUENTA          │  ← Supertype (entidad padre)
           │  id_cuenta, username,    │
           │  contrasena, rol, activa │
           └────────┬────────┬────────┘
                    │        │
         ┌──────────┘        └──────────┐
         ▼                              ▼
   ┌──────────┐                  ┌─────────────┐
   │ CLIENTE  │                  │ REPARTIDOR  │  ← Subtypes
   └──────────┘                  └─────────────┘
```

**Mecanismo en la BD:** `CUENTA` tiene dos FKs opcionales (`id_cliente` y `id_repartidor`) que apuntan a los subtypes. La columna `rol` identifica de qué subtype se trata.

```sql
-- FD_01_DDL.sql — tabla CUENTA
CREATE TABLE CUENTA (
    id_cuenta      NUMBER(10)   PRIMARY KEY,
    username       VARCHAR2(50) NOT NULL UNIQUE,
    contrasena     VARCHAR2(100) NOT NULL,
    rol            VARCHAR2(15) NOT NULL
                                CHECK (rol IN ('CLIENTE','ADMINISTRADOR','REPARTIDOR')),
    id_cliente     NUMBER(10)   REFERENCES CLIENTE(id_cliente),     -- subtype 1
    id_repartidor  NUMBER(10)   REFERENCES REPARTIDOR(id_repartidor), -- subtype 2
    activa         VARCHAR2(1)  DEFAULT 'S' CHECK (activa IN ('S','N')),
    ...
);
```

**Comentario oficial en el DDL:**
```
-- GENERALIZACIÓN / ESPECIALIZACIÓN
-- CUENTA actúa como entidad-padre (supertype "Actor").
-- CLIENTE y REPARTIDOR son las especializaciones (subtypes).
-- La relación se implementa con FKs opcionales desde CUENTA hacia cada subtype.
```

---

## 3. Exclusividad e Inclusividad (2)

Ambas restricciones se implementan directamente en la tabla `CUENTA` mediante **constraints CHECK** nombradas.

### 3.1 Exclusividad (`ck_cuenta_actor`)

**¿Qué significa?** Un actor es CLIENTE **o** REPARTIDOR, **nunca ambos** al mismo tiempo (relación disjunta).

```sql
-- FD_01_DDL.sql — dentro de CREATE TABLE CUENTA
-- EXCLUSIVIDAD: solo uno de los dos FK puede tener valor (disjoint)
CONSTRAINT ck_cuenta_actor CHECK (
    (id_cliente IS NULL OR id_repartidor IS NULL)
)
```

**Ejemplo que viola la restricción:**
```sql
-- Esto lanzaría ORA-02290 (check constraint violated)
INSERT INTO CUENTA (..., rol, id_cliente, id_repartidor)
VALUES (..., 'CLIENTE', 5, 3);  -- ERROR: ambos FK con valor
```

### 3.2 Inclusividad (`ck_cuenta_inclusividad`)

**¿Qué significa?** Participación total: si el rol exige un actor, su FK **debe** tener valor (no puede quedar NULL).

```sql
-- FD_01_DDL.sql — dentro de CREATE TABLE CUENTA
-- INCLUSIVIDAD: participación total — si el rol exige un actor, el FK es obligatorio
CONSTRAINT ck_cuenta_inclusividad CHECK (
    (rol = 'CLIENTE'      AND id_cliente    IS NOT NULL) OR
    (rol = 'REPARTIDOR'   AND id_repartidor IS NOT NULL) OR
    (rol = 'ADMINISTRADOR')  -- admin no requiere actor
)
```

**Ejemplo que viola la restricción:**
```sql
-- Esto lanzaría ORA-02290
INSERT INTO CUENTA (..., rol, id_cliente)
VALUES (..., 'CLIENTE', NULL);  -- ERROR: CLIENTE requiere id_cliente NOT NULL
```

### Resumen visual

| Constraint | Tipo | Regla | Archivo |
|------------|------|-------|---------|
| `ck_cuenta_actor` | Exclusividad | `id_cliente IS NULL OR id_repartidor IS NULL` | FD_01_DDL.sql línea ~147 |
| `ck_cuenta_inclusividad` | Inclusividad | `rol='CLIENTE' → id_cliente NOT NULL` | FD_01_DDL.sql línea ~151 |

---

## 4. Agregación (1)

**¿Qué es?** La agregación modela una entidad que depende de **varias entidades** relacionadas entre sí para existir; "agrega" una relación existente.

### Implementación: `ENTREGA` agrega `PEDIDO` + `REPARTIDOR` + `DIRECCION_ENTREGA`

```
  PEDIDO ─────────┐
                  ▼
  REPARTIDOR ──► ENTREGA  (entidad de agregación)
                  ▲
  DIRECCION ──────┘
```

```sql
-- FD_01_DDL.sql — comentario oficial
-- ENTREGA — agrega PEDIDO + REPARTIDOR + DIRECCION_ENTREGA (Agregación)
CREATE TABLE ENTREGA (
    id_entrega    NUMBER(10)   PRIMARY KEY,
    id_pedido     NUMBER(10)   NOT NULL REFERENCES PEDIDO(id_pedido) UNIQUE,
    id_repartidor NUMBER(10)   REFERENCES REPARTIDOR(id_repartidor),
    id_direccion  NUMBER(10)   REFERENCES DIRECCION_ENTREGA(id_direccion),
    ent_estado    VARCHAR2(12) DEFAULT 'PENDIENTE'
                               CHECK (ent_estado IN ('PENDIENTE','EN_CAMINO','ENTREGADO','CANCELADO')),
    fecha_asignacion DATE      DEFAULT SYSDATE,
    fecha_entrega    DATE
);
```

**¿Por qué es agregación y no solo una tabla dependiente?**  
- `ENTREGA` no puede existir si no hay un `PEDIDO` ya pagado, un `REPARTIDOR` disponible y una `DIRECCION_ENTREGA` válida.
- La **relación** entre PEDIDO y REPARTIDOR (que se concreta en la entrega) es lo que se está "agregando".
- En `PKG_ENTREGA.asignar_repartidor`, los tres actores se verifican **antes** de crear la `ENTREGA`.

---

## 5. Dominios Dinámicos y Estáticos

### 5.1 Dominio Dinámico — `DOMINIO_TIPO_VEHICULO`

**¿Qué es?** Un dominio dinámico se implementa como una **tabla de referencia** cuyos valores pueden cambiar en producción sin alterar la estructura de la BD.

```sql
-- FD_01_DDL.sql
-- DOMINIO DINÁMICO — tabla de referencia gestionable por el administrador
-- Los tipos de vehículo pueden añadirse/desactivarse sin alterar la estructura.
CREATE TABLE DOMINIO_TIPO_VEHICULO (
    tipo        VARCHAR2(20)  PRIMARY KEY,
    descripcion VARCHAR2(100),
    activo      VARCHAR2(1)   DEFAULT 'S' CHECK (activo IN ('S','N'))
);

-- REPARTIDOR referencia el dominio por FK:
CREATE TABLE REPARTIDOR (
    ...
    tipo_vehiculo  VARCHAR2(20) REFERENCES DOMINIO_TIPO_VEHICULO(tipo),
    ...
);
```

**Valores iniciales** (cargados en `FD_02_DML.sql`):

| tipo | descripcion | activo |
|------|-------------|--------|
| Motocicleta | Moto de reparto | S |
| Bicicleta | Bicicleta convencional | S |
| Automóvil | Vehículo de 4 ruedas | S |
| A pie | Sin vehículo | S |

**¿Por qué es dinámico?** El administrador puede `INSERT` un nuevo tipo (ej. "Patineta eléctrica") o desactivarlo (`activo='N'`) sin necesidad de modificar ninguna constraint ni recompilar código.

### 5.2 Dominio Estático — `PEDIDO.ped_estado` (y otros estados)

**¿Qué es?** Un dominio estático se implementa con **`CHECK IN`** directamente en la columna. Los valores son fijos en tiempo de diseño.

```sql
-- FD_01_DDL.sql
-- PEDIDO.ped_estado — dominio estático con 4 valores fijos
CREATE TABLE PEDIDO (
    ...
    ped_estado VARCHAR2(15) DEFAULT 'RECIBIDO'
                            CHECK (ped_estado IN ('RECIBIDO','EN_CAMINO','ENTREGADO','CANCELADO')),
    ...
);
```

**Otros dominios estáticos en el proyecto:**

| Tabla.Columna | Valores permitidos | Tipo |
|---------------|--------------------|------|
| `PEDIDO.ped_estado` | `RECIBIDO, EN_CAMINO, ENTREGADO, CANCELADO` | CHECK IN |
| `ENTREGA.ent_estado` | `PENDIENTE, EN_CAMINO, ENTREGADO, CANCELADO` | CHECK IN |
| `PAGO.estado_pago` | `PENDIENTE, PAGADO, RECHAZADO` | CHECK IN |
| `CLIENTE.cli_estado` | `activo, inactivo` | CHECK IN |
| `REPARTIDOR.estado_laboral` | `activo, inactivo` | CHECK IN |
| `REPARTIDOR.estado_operativo` | `DISPONIBLE, OCUPADO` | CHECK IN |
| `CUENTA.rol` | `CLIENTE, ADMINISTRADOR, REPARTIDOR` | CHECK IN |
| `CUENTA.activa` | `S, N` | CHECK IN |

**¿Por qué es estático?** Los estados del pedido y la entrega son parte del flujo de negocio definido en el SRS; no se espera que cambien sin modificar la aplicación completa.

---

## 6. Programación SQL por Integrante

El proyecto distribuye los componentes SQL de la siguiente manera: cada integrante tiene asignado un **paquete CRUD**, un **trigger**, una **función/procedimiento con cursor** y una **regla de negocio con transacción** (SAVEPOINT).

---

### 6.1 Edward Esteban Dávila Salazar

#### Paquete CRUD: `PKG_CLIENTE`
**Archivo:** `FD_03_Paquetes.sql`, línea ~193  
**Responsabilidad:** RF02 (registrar cliente) y RF05 (consultar cliente)

**Procedimientos y funciones:**

| Subprograma | Tipo | Descripción |
|-------------|------|-------------|
| `registrar` | PROCEDURE | INSERT en CLIENTE + creación de CUENTA en una sola transacción |
| `actualizar` | PROCEDURE | UPDATE de nombre, teléfono y dirección con bloqueo |
| `consultar_todos` | PROCEDURE | SELECT * devuelto como SYS_REFCURSOR |
| `consultar_por_id` | PROCEDURE | Búsqueda por PK con verificación previa |
| `fn_cliente_activo` | FUNCTION | Retorna BOOLEAN; usada por PKG_PEDIDO |
| `fn_existe_cliente` | FUNCTION | Retorna BOOLEAN; usada por PKG_PEDIDO |

#### Trigger: `TRG_AUDITORIA_CLIENTE`
**Archivo:** `FD_04_Triggers.sql`, línea ~271  
**Evento:** `AFTER UPDATE ON CLIENTE FOR EACH ROW`

```sql
CREATE OR REPLACE TRIGGER TRG_AUDITORIA_CLIENTE
AFTER UPDATE ON CLIENTE
FOR EACH ROW
DECLARE
    v_cambios VARCHAR2(500) := '';
BEGIN
    IF NVL(:OLD.cli_estado,'?') <> NVL(:NEW.cli_estado,'?') THEN
        v_cambios := v_cambios ||
            ' | estado: ' || NVL(:OLD.cli_estado,'NULL') ||
            ' → ' || NVL(:NEW.cli_estado,'NULL');
    END IF;
    ...
    IF v_cambios IS NOT NULL THEN
        DBMS_OUTPUT.PUT_LINE(
            '[AUDIT CLIENTE] id=' || :NEW.id_cliente ||
            ' | usuario_bd=' || USER ||           -- función USER() de Oracle
            ' | fecha=' || TO_CHAR(SYSDATE, 'DD/MM/YYYY HH24:MI:SS') ||
            v_cambios);
    END IF;
END TRG_AUDITORIA_CLIENTE;
```

**¿Qué hace?** Detecta cambios en `cli_estado`, `nombre`, `correo` y `teléfono`. Usa la función `USER` de Oracle para saber qué usuario de BD ejecutó el cambio. En producción se reemplazaría por un `INSERT` en tabla de auditoría.

#### Función con Cursor: `cur_por_id` (Patrón C — parametrizado)
**Ubicación:** `PKG_CLIENTE` BODY, línea ~241

```sql
-- Cursor C — parametrizado (patrón C)
CURSOR cur_por_id(p_id CLIENTE.id_cliente%TYPE) IS
    SELECT cli_estado FROM CLIENTE WHERE id_cliente = p_id;
```

**Uso en `consultar_por_id`** (Patrón B: OPEN/FETCH/WHILE/CLOSE):
```sql
OPEN cur_por_id(p_id_cliente);
FETCH cur_por_id INTO v_estado;
WHILE cur_por_id%FOUND LOOP
    v_found := TRUE;
    FETCH cur_por_id INTO v_estado;
END LOOP;
CLOSE cur_por_id;
```

**Uso en `fn_cliente_activo`** (verificación booleana inter-paquete):
```sql
OPEN cur_por_id(p_id_cliente);
FETCH cur_por_id INTO v_estado;
IF cur_por_id%NOTFOUND THEN CLOSE cur_por_id; RETURN FALSE; END IF;
CLOSE cur_por_id;
RETURN (v_estado = 'activo');
```

#### Regla de Negocio con Transacción: `SAVEPOINT sp_registrar_cliente`
**Ubicación:** `PKG_CLIENTE.registrar`, línea ~277

```sql
-- TRANSACCIÓN: Registro atómico CLIENTE + CUENTA
-- Regla de negocio: si falla la creación de la cuenta, el cliente NO debe quedar huérfano
SAVEPOINT sp_registrar_cliente;

v_id_cli := SEQ_CLIENTE.NEXTVAL;
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, cli_estado, fecha_registro)
VALUES (v_id_cli, TRIM(p_nombre), p_telefono, p_direccion, 'activo', SYSDATE);

-- Crear cuenta vinculada (puede fallar por username duplicado)
PKG_CUENTA.crear_cuenta_cliente(p_username, p_contrasena, v_id_cli, v_id_cta);

EXCEPTION
    WHEN VALUE_ERROR THEN
        ROLLBACK TO SAVEPOINT sp_registrar_cliente;  -- deshace el INSERT de CLIENTE
        RAISE_APPLICATION_ERROR(-20103, 'El nombre del cliente es obligatorio');
    WHEN OTHERS THEN
        ROLLBACK TO SAVEPOINT sp_registrar_cliente;
        RAISE;
```

**¿Por qué es importante?** Si `PKG_CUENTA.crear_cuenta_cliente` falla (por ejemplo, username duplicado), el `ROLLBACK TO SAVEPOINT` deshace el `INSERT INTO CLIENTE`, evitando que quede un cliente sin cuenta en el sistema.

---

### 6.2 Ivan Alexander López Lasso

#### Paquete CRUD: `PKG_PRODUCTO`
**Archivo:** `FD_03_Paquetes.sql`, línea ~384  
**Responsabilidad:** RF03 (gestión de productos), RF06 (stock), RF07 (catálogo)

**Procedimientos y funciones:**

| Subprograma | Tipo | Descripción |
|-------------|------|-------------|
| `insertar` | PROCEDURE | INSERT con validación de precio y stock |
| `actualizar` | PROCEDURE | UPDATE con SELECT FOR UPDATE NOWAIT |
| `ajustar_stock` | PROCEDURE | Decrementa/incrementa stock; llamada por PKG_PEDIDO |
| `consultar_catalogo` | PROCEDURE | Solo productos activos con stock > 0 |
| `consultar_por_id` | PROCEDURE | Búsqueda por PK |
| `cargar_catalogo_memoria` | PROCEDURE | Carga t_producto_tab en memoria (TABLE OF RECORD) |

#### Trigger: `TRG_STOCK_MINIMO`
**Archivo:** `FD_04_Triggers.sql`, línea ~109  
**Evento:** `AFTER UPDATE OF disponibilidad ON PRODUCTO FOR EACH ROW`

```sql
CREATE OR REPLACE TRIGGER TRG_STOCK_MINIMO
AFTER UPDATE OF disponibilidad ON PRODUCTO
FOR EACH ROW
DECLARE
    v_nivel PRODUCTO.activo%TYPE;
BEGIN
    -- Caso 1: sin stock → desactivar producto
    IF :NEW.disponibilidad = 0 THEN
        UPDATE PRODUCTO SET activo = 'N' WHERE id_producto = :NEW.id_producto;
        INSERT INTO LOG_STOCK_ALERTA (...) VALUES (..., 'SIN_STOCK');
        DBMS_OUTPUT.PUT_LINE('[ALERTA SIN_STOCK] Producto "' || :NEW.nombre || '" desactivado.');

    -- Caso 2: stock crítico (0 < disp ≤ stock_minimo) → alerta pero sigue activo
    ELSIF :NEW.disponibilidad <= :NEW.stock_minimo THEN
        UPDATE PRODUCTO SET activo = 'S' WHERE id_producto = :NEW.id_producto AND activo = 'N';
        INSERT INTO LOG_STOCK_ALERTA (...) VALUES (..., 'CRITICO');
        DBMS_OUTPUT.PUT_LINE('[ALERTA CRITICO] Producto "' || :NEW.nombre || '" stock crítico.');

    -- Caso 3: stock normal → garantizar activo = 'S'
    ELSE
        UPDATE PRODUCTO SET activo = 'S' WHERE id_producto = :NEW.id_producto AND activo = 'N';
    END IF;
END TRG_STOCK_MINIMO;
```

**¿Qué hace?** Tres casos de negocio en un solo trigger: desactiva el producto si llega a 0, registra alerta CRITICO si está por debajo del `stock_minimo`, o reactiva el producto si el stock se recupera.

#### Función con Cursor: `cur_activos` (Patrón A — FOR IN)
**Ubicación:** `PKG_PRODUCTO` BODY, línea ~437

```sql
-- Cursor A — nombrado, productos activos (patrón A: FOR IN)
CURSOR cur_activos IS
    SELECT id_producto, nombre, descripcion,
           precio_unitario, disponibilidad, stock_minimo, activo
    FROM   PRODUCTO WHERE activo = 'S' ORDER BY nombre;
```

**Uso en `cargar_catalogo_memoria`** (carga completa en colección PL/SQL):
```sql
PROCEDURE cargar_catalogo_memoria(p_catalogo OUT t_producto_tab) IS
    v_tab t_producto_tab;
    i     PLS_INTEGER := 0;
BEGIN
    FOR reg IN cur_activos LOOP      -- Patrón A: FOR IN
        i := i + 1;
        v_tab(i).id_producto     := reg.id_producto;
        v_tab(i).nombre          := reg.nombre;
        ...
    END LOOP;
    p_catalogo := v_tab;
END cargar_catalogo_memoria;
```

#### Regla de Negocio con Transacción: `SAVEPOINT sp_ajustar_stock`
**Ubicación:** `PKG_PRODUCTO.ajustar_stock`, línea ~539

```sql
PROCEDURE ajustar_stock(
    p_id_producto IN PRODUCTO.id_producto%TYPE,
    p_delta       IN NUMBER
) IS
    v_rec PRODUCTO%ROWTYPE;
BEGIN
    -- TRANSACCIÓN: Ajuste de stock con control de concurrencia y rollback
    -- Regla de negocio: el stock nunca puede quedar en negativo
    SAVEPOINT sp_ajustar_stock;

    p_obtener_producto(p_id_producto, v_rec);   -- SELECT FOR UPDATE NOWAIT
    IF (v_rec.disponibilidad + p_delta) < 0 THEN
        ROLLBACK TO SAVEPOINT sp_ajustar_stock;
        RAISE_APPLICATION_ERROR(-20202,
            'Stock insuficiente. Disponible: ' || v_rec.disponibilidad ||
            '  Solicitado: ' || ABS(p_delta));
    END IF;
    UPDATE PRODUCTO SET disponibilidad = disponibilidad + p_delta
    WHERE  id_producto = p_id_producto;
    p_sincronizar_estado(p_id_producto);
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO SAVEPOINT sp_ajustar_stock;
        RAISE;
END ajustar_stock;
```

**¿Por qué es importante?** `ajustar_stock` es llamado por `PKG_PEDIDO.agregar_producto`. Si hay concurrencia (dos usuarios comprando el mismo producto) y el stock no alcanza, el `ROLLBACK TO SAVEPOINT` deshace solo el ajuste de stock, no el pedido completo. El `SELECT FOR UPDATE NOWAIT` bloquea la fila para evitar race conditions.

---

### 6.3 Duvan Alexis Hoyos Meneses

#### Paquete CRUD: `PKG_PEDIDO`
**Archivo:** `FD_03_Paquetes.sql`, línea ~619  
**Responsabilidad:** RF04 (crear pedidos), RF05 (historial de pedidos)

**Procedimientos y funciones:**

| Subprograma | Tipo | Descripción |
|-------------|------|-------------|
| `insertar` | PROCEDURE | Crea pedido en estado RECIBIDO con validación de cliente |
| `agregar_producto` | PROCEDURE | Agrega línea a PEDIDO_PRODUCTO con control de stock |
| `consultar_todos` | PROCEDURE | Lista todos los pedidos (vista admin) |
| `consultar_por_cliente` | PROCEDURE | Historial de un cliente específico |
| `consultar_por_id` | PROCEDURE | Detalle completo del pedido |
| `fn_pedido_existe` | FUNCTION | Retorna BOOLEAN; usada por PKG_ENTREGA |
| `fn_pedido_estado` | FUNCTION | Retorna VARCHAR2 del estado; usada por PKG_ENTREGA |

#### Trigger: `TRG_PEDIDO_TOTAL` (COMPOUND TRIGGER)
**Archivo:** `FD_04_Triggers.sql`, línea ~55  
**Evento:** `FOR INSERT OR UPDATE OR DELETE ON PEDIDO_PRODUCTO`

```sql
-- COMPOUND TRIGGER: evita ORA-04091 (tabla mutante)
CREATE OR REPLACE TRIGGER TRG_PEDIDO_TOTAL
FOR INSERT OR UPDATE OR DELETE ON PEDIDO_PRODUCTO
COMPOUND TRIGGER

    -- Colección interna para guardar ids afectados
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

**¿Por qué COMPOUND?** Un trigger `FOR EACH ROW` normal que hiciera `SELECT FROM PEDIDO_PRODUCTO` provocaría ORA-04091 (tabla mutante). La solución es el trigger compuesto: en `AFTER EACH ROW` solo se colectan los IDs, y en `AFTER STATEMENT` (cuando la tabla ya no muta) se recalcula el total.

#### Función con Cursor: `cur_lineas` (Patrón A parametrizado)
**Ubicación:** `PKG_PEDIDO` BODY, línea ~669

```sql
-- Cursor A — líneas del pedido (nombrado parametrizado)
CURSOR cur_lineas(p_id PEDIDO_PRODUCTO.id_pedido%TYPE) IS
    SELECT PP.id_producto, PR.nombre,
           PP.cantidad, PP.precio_captura,
           PP.cantidad * PP.precio_captura AS subtotal
    FROM   PEDIDO_PRODUCTO PP
    JOIN   PRODUCTO PR ON PR.id_producto = PP.id_producto
    WHERE  PP.id_pedido = p_id ORDER BY PR.nombre;
```

**Uso en `consultar_por_id`** (Patrón A FOR IN para validación):
```sql
-- Cursor A — for in sobre líneas del pedido (validación interna)
FOR lin IN cur_lineas(p_id_pedido) LOOP NULL; END LOOP;
```

**Uso en `consultar_por_cliente`** (Patrón B con `%ROWTYPE`):
```sql
CURSOR cur_ped IS
    SELECT id_pedido, ped_estado, valor_total, fecha_solicitud
    FROM   PEDIDO WHERE id_cliente = p_id_cliente;
v_row cur_ped%ROWTYPE;   -- %ROWTYPE del cursor
...
OPEN cur_ped;
FETCH cur_ped INTO v_row;
WHILE cur_ped%FOUND LOOP v_cnt := v_cnt + 1; FETCH cur_ped INTO v_row; END LOOP;
CLOSE cur_ped;
```

#### Regla de Negocio con Transacción: `SAVEPOINT sp_agr_prod`
**Ubicación:** `PKG_PEDIDO.agregar_producto`, línea ~715

```sql
PROCEDURE agregar_producto(
    p_id_pedido   IN PEDIDO_PRODUCTO.id_pedido%TYPE,
    p_id_producto IN PEDIDO_PRODUCTO.id_producto%TYPE,
    p_cantidad    IN PEDIDO_PRODUCTO.cantidad%TYPE
) IS BEGIN
    SAVEPOINT sp_agr_prod;

    -- Verificar estado del pedido
    SELECT ped_estado INTO v_estado FROM PEDIDO WHERE id_pedido = p_id_pedido;
    IF v_estado <> 'RECIBIDO' THEN
        RAISE_APPLICATION_ERROR(-20304, 'Solo se agregan productos a pedidos RECIBIDO');
    END IF;

    -- SELECT FOR UPDATE garantiza concurrencia (RN-PD2)
    SELECT precio_unitario, disponibilidad INTO v_precio, v_disp
    FROM   PRODUCTO WHERE id_producto = p_id_producto AND activo = 'S'
    FOR    UPDATE NOWAIT;

    IF v_disp < p_cantidad THEN
        RAISE_APPLICATION_ERROR(-20202, 'Stock insuficiente.');
    END IF;

    INSERT INTO PEDIDO_PRODUCTO (...) VALUES (...);
    PKG_PRODUCTO.ajustar_stock(p_id_producto, -p_cantidad);  -- llamada inter-paquete
    p_recalcular_total(p_id_pedido);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO SAVEPOINT sp_agr_prod;
        RAISE_APPLICATION_ERROR(-20203, 'Producto no existe o no disponible');
    WHEN DUP_VAL_ON_INDEX THEN
        ROLLBACK TO SAVEPOINT sp_agr_prod;
        RAISE_APPLICATION_ERROR(-20305, 'El producto ya está en el pedido');
    WHEN OTHERS THEN
        ROLLBACK TO SAVEPOINT sp_agr_prod; RAISE;
END agregar_producto;
```

**¿Por qué es importante?** Protege contra tres posibles fallos: producto inexistente, producto ya en el pedido, y stock insuficiente. Cada fallo hace `ROLLBACK TO SAVEPOINT` para deshacer solo el intento de agregar la línea, sin afectar el pedido ni las líneas anteriores.

---

### 6.4 Laura Isabel Sánchez Fernández

#### Paquete CRUD: `PKG_REPARTIDOR`
**Archivo:** `FD_03_Paquetes.sql`, línea ~835  
**Responsabilidad:** RF08 (registrar repartidores), RF11 (consultar repartidores)

**Procedimientos y funciones:**

| Subprograma | Tipo | Descripción |
|-------------|------|-------------|
| `registrar` | PROCEDURE | INSERT en REPARTIDOR + creación de CUENTA en una transacción |
| `actualizar` | PROCEDURE | UPDATE con SELECT FOR UPDATE NOWAIT |
| `consultar_todos` | PROCEDURE | Lista todos los repartidores |
| `consultar_disponibles` | PROCEDURE | Solo repartidores DISPONIBLES y activos |
| `consultar_por_id` | PROCEDURE | Detalle con conteo de entregas |
| `cargar_estadisticas` | PROCEDURE | Carga t_stats_tab desde VW_RESUMEN_REPARTIDORES |
| `fn_repartidor_disponible` | FUNCTION | Retorna BOOLEAN; usada por PKG_ENTREGA |

#### Trigger: `TRG_CUENTA_BAJA`
**Archivo:** `FD_04_Triggers.sql`, línea ~333  
**Evento:** `AFTER UPDATE OF activa ON CUENTA FOR EACH ROW WHEN (OLD.activa = 'S' AND NEW.activa = 'N')`

```sql
CREATE OR REPLACE TRIGGER TRG_CUENTA_BAJA
AFTER UPDATE OF activa ON CUENTA
FOR EACH ROW
WHEN (OLD.activa = 'S' AND NEW.activa = 'N')   -- solo cuando se DESACTIVA
BEGIN
    -- Baja de CLIENTE asociado
    IF :NEW.id_cliente IS NOT NULL THEN
        UPDATE CLIENTE SET cli_estado = 'inactivo'
        WHERE  id_cliente = :NEW.id_cliente AND cli_estado = 'activo';
        DBMS_OUTPUT.PUT_LINE('[TRG] Cuenta #' || :NEW.id_cuenta ||
            ' desactivada → Cliente #' || :NEW.id_cliente || ' puesto inactivo.');
    END IF;

    -- Baja de REPARTIDOR asociado
    IF :NEW.id_repartidor IS NOT NULL THEN
        UPDATE REPARTIDOR
        SET    estado_laboral   = 'inactivo',
               estado_operativo = 'DISPONIBLE'  -- liberar si estaba asignado
        WHERE  id_repartidor = :NEW.id_repartidor AND estado_laboral = 'activo';
        DBMS_OUTPUT.PUT_LINE('[TRG] Cuenta #' || :NEW.id_cuenta ||
            ' desactivada → Repartidor #' || :NEW.id_repartidor || ' puesto inactivo.');
    END IF;
END TRG_CUENTA_BAJA;
```

**¿Qué hace?** Propaga en cascada la baja lógica: cuando una cuenta se desactiva (`activa='N'`), automáticamente pone al CLIENTE o REPARTIDOR asociado en estado `inactivo`. La cláusula `WHEN` evita ejecuciones innecesarias.

#### Función con Cursor: `cur_por_estado_op` (Patrón C — parametrizado)
**Ubicación:** `PKG_REPARTIDOR` BODY, línea ~897

```sql
-- Cursor C — parametrizado por estado_operativo
CURSOR cur_por_estado_op(p_est REPARTIDOR.estado_operativo%TYPE) IS
    SELECT id_repartidor, nombre, telefono, estado_laboral,
           estado_operativo, tipo_vehiculo
    FROM   REPARTIDOR
    WHERE  estado_operativo = p_est AND estado_laboral = 'activo'
    ORDER  BY nombre;
```

**Uso en `consultar_disponibles`** (validación previa con cursor C):
```sql
PROCEDURE consultar_disponibles(p_resultado OUT SYS_REFCURSOR) IS
    v_rec cur_por_estado_op%ROWTYPE;
BEGIN
    -- Cursor C parametrizado: verificar repartidores DISPONIBLES
    OPEN cur_por_estado_op('DISPONIBLE');
    FETCH cur_por_estado_op INTO v_rec;
    CLOSE cur_por_estado_op;
    -- Luego abre el SYS_REFCURSOR para retornar al cliente Java
    OPEN p_resultado FOR SELECT ... WHERE estado_operativo = 'DISPONIBLE' ...;
END consultar_disponibles;
```

También hay un segundo cursor:
```sql
-- Cursor A — repartidores activos (patrón A FOR IN)
CURSOR cur_activos IS
    SELECT id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo
    FROM   REPARTIDOR WHERE estado_laboral = 'activo' ORDER BY nombre;
```

#### Regla de Negocio con Transacción: `SAVEPOINT sp_registrar_repartidor`
**Ubicación:** `PKG_REPARTIDOR.registrar`, línea ~931

```sql
PROCEDURE registrar(...) IS BEGIN
    ...
    -- TRANSACCIÓN: Registro atómico REPARTIDOR + CUENTA
    -- Regla de negocio: si falla la cuenta, el repartidor no debe quedar sin acceso
    SAVEPOINT sp_registrar_repartidor;

    v_id_rep := SEQ_REPARTIDOR.NEXTVAL;
    INSERT INTO REPARTIDOR (id_repartidor, nombre, telefono, estado_laboral,
                            estado_operativo, tipo_vehiculo, fecha_ingreso)
    VALUES (v_id_rep, TRIM(p_nombre), p_telefono, 'activo', 'DISPONIBLE',
            p_tipo_vehiculo, SYSDATE);

    PKG_CUENTA.crear_cuenta_repartidor(p_username, p_contrasena, v_id_rep, v_id_cta);
    p_id_nuevo := v_id_rep;

EXCEPTION
    WHEN VALUE_ERROR THEN
        ROLLBACK TO SAVEPOINT sp_registrar_repartidor;
        RAISE_APPLICATION_ERROR(-20404, 'El nombre del repartidor es obligatorio');
    WHEN OTHERS THEN
        ROLLBACK TO SAVEPOINT sp_registrar_repartidor;
        RAISE;
END registrar;
```

**¿Por qué es importante?** Misma lógica que `sp_registrar_cliente`: si la cuenta del repartidor falla (username duplicado), el `ROLLBACK TO SAVEPOINT` evita que quede un repartidor sin credenciales de acceso.

---

### 6.5 Sindy Paola Caicedo Amú

#### Paquete CRUD: `PKG_ENTREGA`
**Archivo:** `FD_03_Paquetes.sql`, línea ~1051  
**Responsabilidad:** RF09 (registrar pago), RF10 (asignar repartidor), RF11–RF12 (seguimiento)

**Procedimientos y funciones:**

| Subprograma | Tipo | Descripción |
|-------------|------|-------------|
| `registrar_pago` | PROCEDURE | Crea PAGO en estado PENDIENTE |
| `marcar_pagado` | PROCEDURE | Confirma el pago con SELECT FOR UPDATE NOWAIT |
| `asignar_repartidor` | PROCEDURE | Crea ENTREGA + actualiza PEDIDO y REPARTIDOR en una transacción |
| `consultar_por_repartidor` | PROCEDURE | Entregas del repartidor con LISTAGG |
| `marcar_entregado` | PROCEDURE | Completa la entrega + libera repartidor |
| `consultar_todos` | PROCEDURE | Lista todas las entregas (vista admin) |
| `consultar_pendientes_admin` | PROCEDURE | Entregas pendientes de asignación |

#### Trigger: `TRG_ENTREGA_ESTADO`
**Archivo:** `FD_04_Triggers.sql`, línea ~194  
**Evento:** `AFTER UPDATE OF ent_estado ON ENTREGA FOR EACH ROW WHEN (OLD.ent_estado <> NEW.ent_estado)`

```sql
CREATE OR REPLACE TRIGGER TRG_ENTREGA_ESTADO
AFTER UPDATE OF ent_estado ON ENTREGA
FOR EACH ROW
WHEN (OLD.ent_estado <> NEW.ent_estado)   -- solo cuando realmente cambia
BEGIN
    -- Caso ENTREGADO: completar pedido + liberar repartidor
    IF :NEW.ent_estado = 'ENTREGADO' THEN
        UPDATE PEDIDO SET ped_estado = 'ENTREGADO'
        WHERE  id_pedido = :NEW.id_pedido AND ped_estado <> 'ENTREGADO';

        IF :NEW.fecha_entrega IS NULL THEN
            UPDATE ENTREGA SET fecha_entrega = SYSDATE WHERE id_entrega = :NEW.id_entrega;
        END IF;

        UPDATE REPARTIDOR SET estado_operativo = 'DISPONIBLE'
        WHERE  id_repartidor = :NEW.id_repartidor AND estado_operativo = 'OCUPADO';

    -- Caso CANCELADO: cancelar pedido + liberar repartidor
    ELSIF :NEW.ent_estado = 'CANCELADO' THEN
        UPDATE PEDIDO SET ped_estado = 'CANCELADO'
        WHERE  id_pedido = :NEW.id_pedido
        AND    ped_estado NOT IN ('ENTREGADO','CANCELADO');

        UPDATE REPARTIDOR SET estado_operativo = 'DISPONIBLE'
        WHERE  id_repartidor = :NEW.id_repartidor AND estado_operativo = 'OCUPADO';
    END IF;
END TRG_ENTREGA_ESTADO;
```

**¿Qué hace?** Actúa como red de seguridad: sincroniza el estado del PEDIDO y el REPARTIDOR cuando cambia el estado de la ENTREGA. `PKG_ENTREGA.marcar_entregado` también hace estas actualizaciones, pero el trigger garantiza consistencia si alguien modifica ENTREGA directamente desde SQL Developer.

#### Función con Cursor: `cur_por_rep` (Patrón C — parametrizado)
**Ubicación:** `PKG_ENTREGA` BODY, línea ~1105

```sql
-- Cursor C — parametrizado: entregas por repartidor
CURSOR cur_por_rep(p_id_rep ENTREGA.id_repartidor%TYPE) IS
    SELECT E.id_entrega, E.id_pedido, E.ent_estado,
           E.fecha_asignacion, E.fecha_entrega,
           D.calle || ', ' || D.ciudad AS destino,
           P.valor_total
    FROM   ENTREGA E
    JOIN   PEDIDO            P ON P.id_pedido    = E.id_pedido
    LEFT JOIN DIRECCION_ENTREGA D ON D.id_direccion = E.id_direccion
    WHERE  E.id_repartidor = p_id_rep
    ORDER  BY E.fecha_asignacion DESC;
```

**Uso en `consultar_por_repartidor`** (verificación y luego SYS_REFCURSOR con LISTAGG):
```sql
PROCEDURE consultar_por_repartidor(p_id_repartidor IN ..., p_resultado OUT SYS_REFCURSOR) IS
    v_rec cur_por_rep%ROWTYPE;
BEGIN
    OPEN cur_por_rep(p_id_repartidor);   -- Patrón C: abrir con parámetro
    FETCH cur_por_rep INTO v_rec;
    CLOSE cur_por_rep;

    OPEN p_resultado FOR
        SELECT E.id_entrega, E.id_pedido,
               C.nombre AS cliente, C.telefono,
               D.calle || ', ' || NVL(D.barrio,'') || ', ' || D.ciudad AS direccion,
               E.ent_estado, E.fecha_asignacion, E.fecha_entrega,
               P.valor_total,
               (SELECT LISTAGG(PR.nombre || ' x' || PP.cantidad, ', ')   -- LISTAGG
                        WITHIN GROUP (ORDER BY PR.nombre)
                FROM   PEDIDO_PRODUCTO PP
                JOIN   PRODUCTO PR ON PR.id_producto = PP.id_producto
                WHERE  PP.id_pedido = E.id_pedido) AS productos
        FROM   ENTREGA E
        ...
        WHERE  E.id_repartidor = p_id_repartidor
        AND    E.ent_estado IN ('EN_CAMINO','ENTREGADO');
END consultar_por_repartidor;
```

> **Nota:** `LISTAGG(...) WITHIN GROUP (ORDER BY ...)` concatena los nombres de los productos del pedido en una sola cadena, evitando N+1 queries.

#### Regla de Negocio con Transacción: `SAVEPOINT sp_asignar_repartidor`
**Ubicación:** `PKG_ENTREGA.asignar_repartidor`, línea ~1173

```sql
PROCEDURE asignar_repartidor(
    p_id_pedido     IN  PEDIDO.id_pedido%TYPE,
    p_id_repartidor IN  REPARTIDOR.id_repartidor%TYPE,
    p_id_direccion  IN  DIRECCION_ENTREGA.id_direccion%TYPE,
    p_id_nuevo      OUT ENTREGA.id_entrega%TYPE
) IS BEGIN
    -- TRANSACCIÓN: Asignación atómica — INSERT ENTREGA + UPDATE PEDIDO + UPDATE REPARTIDOR
    -- Regla de negocio: si cualquier paso falla, ningún estado debe cambiar parcialmente
    SAVEPOINT sp_asignar_repartidor;

    -- Verificar estado del pedido (debe ser RECIBIDO)
    SELECT ped_estado INTO v_estado_ped FROM PEDIDO WHERE id_pedido = p_id_pedido;
    IF v_estado_ped <> 'RECIBIDO' THEN RAISE_APPLICATION_ERROR(-20508, ...); END IF;

    -- Verificar pago confirmado
    SELECT estado_pago INTO v_estado_pago FROM PAGO WHERE id_pedido = p_id_pedido;
    IF v_estado_pago <> 'PAGADO' THEN RAISE_APPLICATION_ERROR(-20501, ...); END IF;

    -- Verificar repartidor disponible
    IF NOT PKG_REPARTIDOR.fn_repartidor_disponible(p_id_repartidor) THEN
        RAISE_APPLICATION_ERROR(-20502, ...);
    END IF;

    INSERT INTO ENTREGA (...) VALUES (..., 'EN_CAMINO', SYSDATE);
    UPDATE PEDIDO     SET ped_estado       = 'EN_CAMINO' WHERE id_pedido     = p_id_pedido;
    UPDATE REPARTIDOR SET estado_operativo = 'OCUPADO'   WHERE id_repartidor = p_id_repartidor;

    p_id_nuevo := v_id;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO SAVEPOINT sp_asignar_repartidor;
        RAISE_APPLICATION_ERROR(-20509, 'Pedido no tiene pago registrado');
    WHEN OTHERS THEN
        ROLLBACK TO SAVEPOINT sp_asignar_repartidor;
        RAISE;
END asignar_repartidor;
```

**¿Por qué es importante?** Esta es la transacción más compleja del sistema: involucra 3 UPDATEs sobre 3 tablas distintas y 1 INSERT. Si cualquier operación falla (repartidor no disponible, pago no confirmado, error inesperado), el `ROLLBACK TO SAVEPOINT` garantiza que ninguno de los tres estados cambie parcialmente.

---

## 7. Resumen Ejecutivo por Integrante

| Integrante | Paquete CRUD | Trigger | Cursor Principal | SAVEPOINT | Líneas SQL (~) |
|------------|-------------|---------|-----------------|-----------|---------------|
| **Edward** Dávila | `PKG_CLIENTE` | `TRG_AUDITORIA_CLIENTE` | `cur_por_id` (Patrón C) | `sp_registrar_cliente` | FD_03 ~193, FD_04 ~271 |
| **Ivan** López | `PKG_PRODUCTO` | `TRG_STOCK_MINIMO` | `cur_activos` (Patrón A) | `sp_ajustar_stock` | FD_03 ~384, FD_04 ~109 |
| **Duvan** Hoyos | `PKG_PEDIDO` | `TRG_PEDIDO_TOTAL` (COMPOUND) | `cur_lineas` (Patrón A param.) | `sp_agr_prod` | FD_03 ~619, FD_04 ~55 |
| **Laura** Sánchez | `PKG_REPARTIDOR` | `TRG_CUENTA_BAJA` | `cur_por_estado_op` (Patrón C) | `sp_registrar_repartidor` | FD_03 ~835, FD_04 ~333 |
| **Sindy** Caicedo | `PKG_ENTREGA` | `TRG_ENTREGA_ESTADO` | `cur_por_rep` (Patrón C) | `sp_asignar_repartidor` | FD_03 ~1051, FD_04 ~194 |

### Resumen de requisitos académicos cumplidos

| Requisito | Cantidad requerida | Cumplimiento | Ubicación |
|-----------|--------------------|--------------|-----------|
| Entidades principales | 10 | ✅ 10 tablas de negocio | FD_01_DDL.sql secciones 1.2–1.5 |
| Generalización | 1 | ✅ CUENTA → CLIENTE / REPARTIDOR | FD_01_DDL.sql línea ~44 |
| Exclusividad | 1 | ✅ `ck_cuenta_actor` | FD_01_DDL.sql línea ~147 |
| Inclusividad | 1 | ✅ `ck_cuenta_inclusividad` | FD_01_DDL.sql línea ~151 |
| Agregación | 1 | ✅ ENTREGA agrega PEDIDO + REP + DIR | FD_01_DDL.sql línea ~199 |
| Dominio dinámico | 1 | ✅ `DOMINIO_TIPO_VEHICULO` | FD_01_DDL.sql línea ~96 |
| Dominio estático | 1 | ✅ `PEDIDO.ped_estado` CHECK IN | FD_01_DDL.sql línea ~182 |
| Triggers (1 por integrante) | 5 | ✅ 5 triggers | FD_04_Triggers.sql |
| Paquetes CRUD (1 por integrante) | 5 | ✅ 6 paquetes (PKG_CUENTA extra) | FD_03_Paquetes.sql |
| Cursores (1 por integrante) | 5 | ✅ 8 cursores en total | FD_03_Paquetes.sql |
| Transacciones con SAVEPOINT (1 por integrante) | 5 | ✅ 5 SAVEPOINTs | FD_03_Paquetes.sql |

---

## 8. Cómo se Refleja Todo en el Proyecto Java

Esta sección muestra la correspondencia directa entre cada concepto de la BD Oracle y su contraparte en el código Java Spring Boot. Útil para responder preguntas del tipo: *"¿dónde se ve esto en el proyecto?"*

---

### 8.1 Las 10 Entidades → 10 clases Model

Hay una clase Java por cada tabla principal en `src/main/java/com/sigedo/sigedo/model/`:

| Tabla Oracle | Clase Java | Campos principales |
|-------------|------------|--------------------|
| `CLIENTE` | `Cliente.java` | `idCliente`, `nombre`, `telefono`, `cliEstado`, `fechaRegistro` |
| `REPARTIDOR` | `Repartidor.java` | `idRepartidor`, `nombre`, `estadoLaboral`, `estadoOperativo`, `tipoVehiculo` |
| `PRODUCTO` | `Producto.java` | `idProducto`, `nombre`, `precioUnitario`, `disponibilidad`, `activo` |
| `CUENTA` | `Cuenta.java` | `idCuenta`, `username`, `rol`, `idCliente`, `idRepartidor`, `nombreActor` |
| `DIRECCION_ENTREGA` | `DireccionEntrega.java` | `idDireccion`, `idCliente`, `calle`, `ciudad`, `activa` |
| `PEDIDO` | `Pedido.java` | `idPedido`, `idCliente`, `pedEstado`, `valorTotal`, `fechaSolicitud` |
| `PAGO` | `Pago.java` | `idPago`, `idPedido`, `monto`, `estadoPago` |
| `ENTREGA` | `Entrega.java` | `idEntrega`, `idPedido`, `idRepartidor`, `entEstado`, `fechaEntrega` |
| `PEDIDO_PRODUCTO` | `PedidoProducto.java` | `idPedido`, `idProducto`, `cantidad`, `precioUnit` |
| `DOMINIO_TIPO_VEHICULO` | `DominioTipoVehiculo.java` | `tipo`, `activo` |

> Los campos de JOIN (como `nombreCliente`, `direccionCompleta`) son campos extra en las clases Java para evitar consultas adicionales al mostrar vistas. No corresponden a columnas reales de la tabla.

---

### 8.2 Generalización → `Cuenta.java` + `AuthInterceptor`

**En la BD:** `CUENTA` tiene dos FKs opcionales `id_cliente` e `id_repartidor` y una columna `rol`.

**En Java:** `Cuenta.java` replica exactamente esa estructura:

```java
// model/Cuenta.java
public class Cuenta {
    private Long    idCuenta;
    private String  username;
    private String  rol;           // "CLIENTE", "REPARTIDOR" o "ADMINISTRADOR"
    private Long    idCliente;     // subtype 1 — null si no es CLIENTE
    private Long    idRepartidor;  // subtype 2 — null si no es REPARTIDOR
    private String  nombreActor;   // nombre del cliente o repartidor asociado
}
```

**La generalización se activa en tiempo de ejecución** en `AuthInterceptor.java`. El objeto `Cuenta` guardado en sesión HTTP se usa para enrutar al usuario según su tipo:

```java
// interceptor/AuthInterceptor.java
Cuenta usuario = (Cuenta) session.getAttribute("usuario");
String rol = usuario.getRol();

// Cada subtype tiene su propio espacio de URLs
if (path.contains("/admin/")      && !"ADMINISTRADOR".equals(rol)) → redirige a /login
if (path.contains("/repartidor/") && !"REPARTIDOR".equals(rol))    → redirige a /login
if (path.contains("/catalogo")    && !"CLIENTE".equals(rol))       → redirige a /login
```

**Conclusión:** La generalización es lo que hace funcionar todo el sistema de autenticación y control de acceso. Sin la columna `rol` de CUENTA (el supertype), no habría forma de distinguir qué menú y qué rutas corresponden a cada usuario.

---

### 8.3 Exclusividad e Inclusividad → Excepciones Oracle en los DAOs

**En la BD:** Son constraints CHECK (`ck_cuenta_actor` y `ck_cuenta_inclusividad`) que Oracle valida automáticamente en cada INSERT/UPDATE sobre CUENTA.

**En Java:** No hay código Java que replique estas validaciones porque **Oracle las hace antes de que Java reciba la respuesta**. Si se violan, Oracle lanza `ORA-02290` (check constraint violated), Spring lo convierte en `DataAccessException`, y los DAOs lo propagan hacia arriba.

```
Java llama PKG_CLIENTE.registrar()
    → PL/SQL hace INSERT INTO CUENTA (...)
        → Oracle evalúa ck_cuenta_actor
        → Si viola → ORA-02290
    → Oracle devuelve error
    → Spring: DataAccessException
    → DAO: lanza excepción al Service
    → Service: lanza excepción al Controller
    → Controller: muestra mensaje de error en la vista
```

**Esto demuestra el principio de capas:** las reglas de integridad estructural viven en la BD (Oracle), no en la aplicación (Java). Java solo necesita manejar el error, no reimplementar la regla.

---

### 8.4 Agregación → `EntregaService.asignarRepartidor()`

**En la BD:** `ENTREGA` tiene tres FKs hacia `PEDIDO`, `REPARTIDOR` y `DIRECCION_ENTREGA`. No puede existir sin las tres.

**En Java:** `EntregaService.asignarRepartidor()` es donde la agregación se hace explícita: el Service **primero reúne los tres participantes** y solo entonces crea la entrega:

```java
// service/EntregaService.java
public void asignarRepartidor(Long idPedido, Long idRepartidor, String observaciones) {

    // Paso 1 — obtener la dirección activa del cliente dueño del pedido
    // (la ENTREGA no puede existir sin una dirección de destino)
    Long idDireccion = jdbc.queryForObject(
        "SELECT D.id_direccion FROM DIRECCION_ENTREGA D " +
        "JOIN PEDIDO P ON P.id_cliente = D.id_cliente " +
        "WHERE P.id_pedido = ? AND D.activa = 'S' FETCH FIRST 1 ROW ONLY",
        Long.class, idPedido
    );

    // Paso 2 — solo cuando tiene los tres (pedido + repartidor + dirección)
    //          llama al paquete PL/SQL que crea la ENTREGA
    entregaDao.asignarRepartidor(idPedido, idRepartidor, idDireccion, observaciones);
}
```

El formulario de asignación (`EntregaAsignacionForm.java`) solo tiene dos campos (`idPedido` e `idRepartidor`) porque la dirección la selecciona automáticamente el Service. Esto refleja que la dirección es parte implícita de la agregación — sin ella no hay entrega.

---

### 8.5 Dominio Dinámico → `DominioDao` + dropdown HTML

**En la BD:** `DOMINIO_TIPO_VEHICULO` es una tabla que el administrador puede modificar sin tocar el código.

**En Java:** `DominioDao.java` consulta directamente la tabla de dominio cada vez que se necesita:

```java
// dao/DominioDao.java
public List<String> listarTiposVehiculo() {
    // Consulta directa a la tabla de dominio — NO valores hardcodeados en Java
    return jdbc.queryForList(
        "SELECT tipo FROM DOMINIO_TIPO_VEHICULO WHERE activo = 'S' ORDER BY tipo",
        String.class
    );
}
```

Este resultado llena el `<select>` en el formulario de repartidores (`templates/admin/repartidor-form.html`):

```html
<!-- templates/admin/repartidor-form.html -->
<select name="tipoVehiculo">
    <option th:each="tipo : ${tiposVehiculo}"
            th:value="${tipo}"
            th:text="${tipo}">
    </option>
</select>
```

**Prueba del dinamismo:** Si el administrador ejecuta en SQL Developer:
```sql
INSERT INTO DOMINIO_TIPO_VEHICULO (tipo, descripcion) VALUES ('Patineta eléctrica', 'Vehículo ligero');
```
…la próxima vez que alguien abra el formulario de registro de repartidores, "Patineta eléctrica" aparecerá en el dropdown **sin recompilar ni reiniciar la aplicación**.

---

### 8.6 Dominio Estático → comparaciones String en Services y badges HTML

**En la BD:** Implementados con `CHECK IN` directamente en las columnas (`PEDIDO.ped_estado`, `ENTREGA.ent_estado`, etc.).

**En Java:** Los valores aparecen como literales de texto en comparaciones dentro de los Services:

```java
// service/EntregaService.java
if (!v_estado_pago.equals("PAGADO")) {
    throw new IllegalArgumentException("El pago del pedido no está confirmado");
}
if (!v_estado_ped.equals("RECIBIDO")) {
    throw new IllegalArgumentException("El pedido no está en estado RECIBIDO");
}
```

Y en las vistas HTML se usan para mostrar badges de colores de estado:

```html
<!-- templates/admin/entregas.html -->
<span th:if="${e.entEstado == 'PENDIENTE'}"  class="badge bg-secondary">PENDIENTE</span>
<span th:if="${e.entEstado == 'EN_CAMINO'}"  class="badge bg-warning">EN CAMINO</span>
<span th:if="${e.entEstado == 'ENTREGADO'}"  class="badge bg-success">ENTREGADO</span>
<span th:if="${e.entEstado == 'CANCELADO'}"  class="badge bg-danger">CANCELADO</span>
```

**Diferencia clave con el dominio dinámico:** Si se necesita agregar un nuevo estado (ej. `EN_BODEGA`), habría que modificar el `CHECK IN` en la BD **y** el código Java. En el dominio dinámico solo se modifica la BD.

---

### 8.7 Triggers → Transparentes para Java, Efectos Visibles

Los triggers **no se invocan desde Java** — se disparan automáticamente en Oracle. Pero sus efectos son visibles en las respuestas que Java recibe:

| Trigger | Cuándo se dispara | Efecto que Java "ve" después |
|---------|------------------|------------------------------|
| `TRG_PEDIDO_TOTAL` | Cada INSERT/UPDATE/DELETE en `PEDIDO_PRODUCTO` | Cuando `pedidoDao.agregarProducto()` retorna, `PEDIDO.valor_total` ya está recalculado. Java no lo calculó — Oracle lo hizo. |
| `TRG_STOCK_MINIMO` | UPDATE de `disponibilidad` en `PRODUCTO` | Cuando `productoDao.ajustarStock()` lleva el stock a 0, `PRODUCTO.activo='N'`. El producto desaparece del catálogo (`listarCatalogo()`) sin que Java haga nada extra. |
| `TRG_ENTREGA_ESTADO` | UPDATE de `ent_estado` en `ENTREGA` | Si un admin cambia estado directamente en SQL Developer, `PEDIDO.ped_estado` y `REPARTIDOR.estado_operativo` se sincronizan automáticamente. Es la red de seguridad de la BD. |
| `TRG_AUDITORIA_CLIENTE` | UPDATE en `CLIENTE` | Cuando `clienteDao.actualizar()` hace el UPDATE, Oracle emite el log por DBMS_OUTPUT. Java no implementa auditoría — Oracle la hace. |
| `TRG_CUENTA_BAJA` | UPDATE de `activa` en `CUENTA` | Si el admin desactiva una cuenta, el `CLIENTE` o `REPARTIDOR` asociado queda `inactivo` automáticamente. Java solo hizo `UPDATE CUENTA SET activa='N'`. |

**Punto clave para la sustentación:** *Los triggers son la garantía de que las reglas de negocio se cumplen incluso si alguien modifica la BD directamente sin pasar por la aplicación Java.*

---

### 8.8 Paquetes CRUD → cada DAO llama a su paquete con `CallableStatement`

**En la BD:** 6 paquetes PL/SQL con toda la lógica de negocio encapsulada.

**En Java:** Cada DAO llama a su paquete correspondiente usando `CallableStatement` de JDBC:

| DAO Java | Paquete Oracle | Ejemplo de llamada |
|----------|---------------|-------------------|
| `AuthDao` | `PKG_CUENTA` | `{call PKG_CUENTA.login(?,?,?)}` |
| `ClienteDao` | `PKG_CLIENTE` | `{call PKG_CLIENTE.registrar(?,?,?,?,?,?)}` |
| `ProductoDao` | `PKG_PRODUCTO` | `{call PKG_PRODUCTO.insertar(?,?,?,?,?,?)}` |
| `PedidoDao` | `PKG_PEDIDO` | `{call PKG_PEDIDO.agregar_producto(?,?,?)}` |
| `RepartidorDao` | `PKG_REPARTIDOR` | `{call PKG_REPARTIDOR.registrar(?,?,?,?,?,?)}` |
| `EntregaDao` | `PKG_ENTREGA` | `{call PKG_ENTREGA.asignar_repartidor(?,?,?,?)}` |

La llamada típica en un DAO luce así:

```java
// Ejemplo genérico de cómo cualquier DAO llama a un paquete Oracle
try (Connection conn = dataSource.getConnection();
     CallableStatement cs = conn.prepareCall("{call PKG_CLIENTE.registrar(?,?,?,?,?,?)}")) {

    cs.setString(1, nombre);
    cs.setString(2, telefono);
    cs.setString(3, direccion);
    cs.setString(4, username);
    cs.setString(5, password);
    cs.registerOutParameter(6, Types.NUMERIC); // p_id_nuevo OUT

    cs.execute();
    return cs.getLong(6); // id del nuevo cliente
}
```

**Punto clave:** La lógica de negocio (validaciones, excepciones, transacciones) **no está en Java** — está en los paquetes PL/SQL. Los DAOs son solo el puente de comunicación entre Spring y Oracle.

---

### 8.9 Cursores → `SYS_REFCURSOR` llega a Java como `ResultSet`

**En la BD:** Los procedimientos que retornan datos usan `p_resultado OUT SYS_REFCURSOR`.

**En Java:** El DAO registra el parámetro de salida como cursor Oracle y lo lee como `ResultSet`:

```java
// Así lee cualquier DAO un SYS_REFCURSOR de Oracle
try (Connection conn = dataSource.getConnection();
     CallableStatement cs = conn.prepareCall("{call PKG_CLIENTE.consultar_todos(?)}")) {

    cs.registerOutParameter(1, OracleTypes.CURSOR); // SYS_REFCURSOR
    cs.execute();

    // El cursor PL/SQL llega a Java como un ResultSet normal
    try (ResultSet rs = (ResultSet) cs.getObject(1)) {
        List<Cliente> lista = new ArrayList<>();
        while (rs.next()) {
            Cliente c = new Cliente();
            c.setIdCliente(rs.getLong("id_cliente"));
            c.setNombre(rs.getString("nombre"));
            c.setTelefono(rs.getString("telefono"));
            c.setCliEstado(rs.getString("cli_estado"));
            lista.add(c);
        }
        return lista;
    }
}
```

**El recorrido completo de un cursor:**

```
PL/SQL: CURSOR cur_activos IS SELECT ... FROM PRODUCTO WHERE activo='S'
    ↓ se abre como SYS_REFCURSOR y se pasa a p_resultado OUT
    ↓ JDBC lo recibe como OracleTypes.CURSOR
    ↓ Java lo itera como ResultSet
    ↓ cada fila se convierte en un objeto Producto.java
    ↓ la lista List<Producto> llega al Controller
    ↓ el Controller la pone en el Model de Thymeleaf
    ↓ la plantilla HTML la muestra como tabla o cards
```

**Todos los métodos DAO que retornan `List<X>` están leyendo un `SYS_REFCURSOR` de Oracle** — esa es la prueba visible de los cursores en el proyecto.

---

### 8.10 SAVEPOINTs → Dos niveles de transacción

**En la BD:** 5 SAVEPOINTs en los paquetes para rollback parcial.

**En Java:** `@Transactional` en los Services para rollback total de sesión.

Ambos trabajan juntos en dos capas:

```
┌─────────────────────────────────────────────────────────────────┐
│  CAPA JAVA — @Transactional (Spring)                            │
│  Si el método Service falla completamente → ROLLBACK total      │
│                                                                 │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │  CAPA ORACLE — SAVEPOINT (PL/SQL)                         │  │
│  │  Si un paso interno falla → ROLLBACK parcial              │  │
│  │  (solo deshace lo que hizo el procedimiento, no todo)     │  │
│  └───────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

**Ejemplo concreto — registro de cliente:**

```java
// service/ClienteService.java
@Transactional   // ← CAPA 1: Spring envuelve todo en una transacción
public void registrar(RegistroClienteRequest form) {
    // Llama a PKG_CLIENTE.registrar que internamente usa:
    //   SAVEPOINT sp_registrar_cliente    ← CAPA 2: Oracle controla el parcial
    //   INSERT INTO CLIENTE
    //   PKG_CUENTA.crear_cuenta_cliente   ← si falla aquí...
    //   → ROLLBACK TO SAVEPOINT           ← ...Oracle deshace solo el INSERT CLIENTE
    //   → lanza excepción ORA-20003
    // Spring recibe la excepción y hace ROLLBACK total de la sesión JDBC
    clienteDao.registrar(form.getNombre(), form.getTelefono(),
                         form.getDireccion(), form.getUsername(), form.getPassword());

    // Luego Spring hace otro INSERT en Java (DIRECCION_ENTREGA)
    // Si este falla, @Transactional hace ROLLBACK de todo (incluyendo el cliente)
    jdbc.update("INSERT INTO DIRECCION_ENTREGA ...", ...);
}
```

**Los 5 SAVEPOINTs y su Service `@Transactional` correspondiente:**

| SAVEPOINT en Oracle | Service Java con `@Transactional` | Qué protege |
|--------------------|------------------------------------|-------------|
| `sp_registrar_cliente` | `ClienteService.registrar()` | CLIENTE huérfano sin CUENTA |
| `sp_ajustar_stock` | `PedidoService.crearPedido()` | Stock en negativo por concurrencia |
| `sp_agr_prod` | `PedidoService.crearPedido()` | Línea de pedido con producto inexistente |
| `sp_registrar_repartidor` | `RepartidorService.registrar()` | REPARTIDOR sin CUENTA |
| `sp_asignar_repartidor` | `EntregaService.asignarRepartidor()` | Estados parcialmente actualizados |

---

### Resumen de correspondencia BD ↔ Java

| Concepto BD Oracle | Ubicación en BD | Contraparte en Java | Archivo Java |
|-------------------|-----------------|---------------------|--------------|
| 10 Entidades | FD_01_DDL.sql tablas | 10 clases modelo | `model/*.java` |
| Generalización | `CUENTA` con FKs opcionales | Campos `idCliente`/`idRepartidor` + `rol` | `Cuenta.java` |
| Enrutamiento por rol | — | Verificación `getRol()` | `AuthInterceptor.java` |
| Exclusividad | `ck_cuenta_actor` CHECK | `DataAccessException` (ORA-02290) | Todos los DAOs |
| Inclusividad | `ck_cuenta_inclusividad` CHECK | `DataAccessException` (ORA-02290) | Todos los DAOs |
| Agregación | `ENTREGA` con 3 FKs | Consulta previa de dirección + `asignarRepartidor()` | `EntregaService.java` |
| Dominio dinámico | `DOMINIO_TIPO_VEHICULO` tabla | `listarTiposVehiculo()` → `<select>` HTML | `DominioDao.java` |
| Dominio estático | `CHECK IN (...)` en columnas | Literales `"RECIBIDO"`, `"PAGADO"` en Services | `EntregaService.java`, vistas HTML |
| Triggers | FD_04_Triggers.sql | Transparentes — efectos en datos leídos | Ninguno (automáticos) |
| Paquetes CRUD | FD_03_Paquetes.sql | `CallableStatement("{call PKG_X.proc(...)}")` | `dao/*.java` |
| Cursores / SYS_REFCURSOR | `p_resultado OUT SYS_REFCURSOR` | `OracleTypes.CURSOR` → `ResultSet` → `List<X>` | `dao/*.java` |
| SAVEPOINT (rollback parcial) | En cada procedimiento transaccional | `@Transactional` en Services (rollback total) | `service/*.java` |
