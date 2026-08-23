/*
================================================================================
  SIGEDO — FastDelivery S.A.
  Archivo : FD_01_DDL.sql
  Ejecutar: PROYECTO_DELIVERY — DESPUÉS de FD_00_Setup.sql
  Propósito: Definición completa de tablas, secuencias, índices y vistas
================================================================================
  TABLAS (11):
    Independientes   : CLIENTE, REPARTIDOR, PRODUCTO
    Autenticación    : CUENTA  (nueva — RF01, RF02, RF08)
    Dependientes     : DIRECCION_ENTREGA, PEDIDO, PAGO, ENTREGA
    Relación N:M     : PEDIDO_PRODUCTO
    Especialización  : PAGO_DETALLE (herencia 1:1 sobre PAGO)
    Auxiliar         : LOG_STOCK_ALERTA (usada por TRG_STOCK_MINIMO)
  ─────────────────────────────────────────────────────────────────────────────
  CAMBIOS RESPECTO A VERSION ANTERIOR (Análisis de Viabilidad v1.0):
    [FIX-01] Nueva tabla CUENTA con username/contrasena/rol  (RF01 bloqueante)
    [FIX-02] REPARTIDOR: columna estado_operativo DISPONIBLE/OCUPADO  (RF08,10,12)
    [FIX-03] PEDIDO.ped_estado: estados renombrados a RECIBIDO/EN_CAMINO/ENTREGADO
    [FIX-04] PRODUCTO: restricción UNIQUE sobre nombre  (RF06-CA07)
    [FIX-05] CLIENTE.correo: nullable (correo es opcional según SRS)
    [FIX-06] Eliminadas CATEGORIA, PRODUCTO_CATEGORIA, CUPON (fuera de alcance SRS)
    [FIX-07] Simplificada PAGO (sin PAGO_DETALLE en el flujo principal del app)
================================================================================
*/

-- ============================================================================
-- 1.1  ELIMINACIÓN (orden inverso por FK)
-- ============================================================================
DROP TABLE LOG_STOCK_ALERTA     CASCADE CONSTRAINTS;
DROP TABLE ENTREGA              CASCADE CONSTRAINTS;
DROP TABLE PAGO                 CASCADE CONSTRAINTS;
DROP TABLE PEDIDO_PRODUCTO      CASCADE CONSTRAINTS;
DROP TABLE PEDIDO               CASCADE CONSTRAINTS;
DROP TABLE DIRECCION_ENTREGA    CASCADE CONSTRAINTS;
DROP TABLE CUENTA               CASCADE CONSTRAINTS;
DROP TABLE REPARTIDOR           CASCADE CONSTRAINTS;
DROP TABLE CLIENTE              CASCADE CONSTRAINTS;
DROP TABLE PRODUCTO             CASCADE CONSTRAINTS;
DROP TABLE DOMINIO_TIPO_VEHICULO CASCADE CONSTRAINTS;


-- ============================================================================
-- ► MAPA DE CONCEPTOS ER IMPLEMENTADOS
-- ─────────────────────────────────────────────────────────────────────────────
--  GENERALIZACIÓN / ESPECIALIZACIÓN
--    CUENTA actúa como entidad-padre (supertype "Actor").
--    CLIENTE y REPARTIDOR son las especializaciones (subtypes).
--    La relación se implementa con FKs opcionales desde CUENTA hacia cada
--    subtype y se controla con dos constraints complementarios:
--
--  EXCLUSIVIDAD  ← ck_cuenta_actor
--    Un ACTOR es CLIENTE o REPARTIDOR, nunca ambos simultáneamente.
--    CHECK: (id_cliente IS NULL OR id_repartidor IS NULL)
--
--  INCLUSIVIDAD  ← ck_cuenta_inclusividad
--    Si el rol es 'CLIENTE'    → id_cliente    DEBE ser NOT NULL.
--    Si el rol es 'REPARTIDOR' → id_repartidor DEBE ser NOT NULL.
--    (Participación total: toda cuenta tipificada debe tener su entidad)
--
--  AGREGACIÓN
--    ENTREGA agrega PEDIDO + REPARTIDOR + DIRECCION_ENTREGA.
--    Un pedido solo puede despacharse si existe un repartidor y una dirección.
--
--  DOMINIO ESTÁTICO
--    Implementado con CHECK IN.  Ejemplo: PEDIDO.ped_estado
--    IN ('RECIBIDO','EN_CAMINO','ENTREGADO','CANCELADO').
--    Los valores son fijos en tiempo de diseño y no cambian en producción.
--
--  DOMINIO DINÁMICO
--    Implementado con tabla de referencia DOMINIO_TIPO_VEHICULO.
--    El administrador puede agregar o desactivar tipos de vehículo sin tocar
--    la estructura de la BD (FK desde REPARTIDOR → DOMINIO_TIPO_VEHICULO).
-- ============================================================================

-- ============================================================================
-- 1.2  ENTIDADES INDEPENDIENTES
-- ============================================================================

-- CLIENTE
CREATE TABLE CLIENTE (
    id_cliente     NUMBER(10)    PRIMARY KEY,
    nombre         VARCHAR2(100) NOT NULL,
    telefono       VARCHAR2(20),
    direccion      VARCHAR2(200),
    correo         VARCHAR2(100) UNIQUE,          -- opcional (nullable)
    cli_estado     VARCHAR2(10)  DEFAULT 'activo'
                                 CHECK (cli_estado IN ('activo','inactivo')),
    fecha_registro DATE          DEFAULT SYSDATE
);

-- ─────────────────────────────────────────────────────────────────────────────
-- DOMINIO DINÁMICO — tabla de referencia gestionable por el administrador
-- Los tipos de vehículo pueden añadirse/desactivarse sin alterar la estructura.
-- ─────────────────────────────────────────────────────────────────────────────
CREATE TABLE DOMINIO_TIPO_VEHICULO (
    tipo        VARCHAR2(20)  PRIMARY KEY,
    descripcion VARCHAR2(100),
    activo      VARCHAR2(1)   DEFAULT 'S' CHECK (activo IN ('S','N'))
);

-- REPARTIDOR
-- [FIX-02] Agregada columna estado_operativo
-- tipo_vehiculo ahora es FK → DOMINIO_TIPO_VEHICULO (dominio dinámico)
CREATE TABLE REPARTIDOR (
    id_repartidor    NUMBER(10)    PRIMARY KEY,
    nombre           VARCHAR2(100) NOT NULL,
    telefono         VARCHAR2(20),
    estado_laboral   VARCHAR2(10)  DEFAULT 'activo'
                                   CHECK (estado_laboral IN ('activo','inactivo')),
    estado_operativo VARCHAR2(12)  DEFAULT 'DISPONIBLE'
                                   CHECK (estado_operativo IN ('DISPONIBLE','OCUPADO')),
    tipo_vehiculo    VARCHAR2(20)  REFERENCES DOMINIO_TIPO_VEHICULO(tipo),
    fecha_ingreso    DATE          DEFAULT SYSDATE
);

-- PRODUCTO
-- [FIX-04] UNIQUE sobre nombre
CREATE TABLE PRODUCTO (
    id_producto     NUMBER(10)    PRIMARY KEY,
    nombre          VARCHAR2(100) NOT NULL UNIQUE,
    descripcion     VARCHAR2(255),
    precio_unitario NUMBER(12,2)  NOT NULL CHECK (precio_unitario > 0),
    disponibilidad  NUMBER(5)     DEFAULT 0 CHECK (disponibilidad >= 0),
    stock_minimo    NUMBER(5)     DEFAULT 5,
    activo          VARCHAR2(1)   DEFAULT 'S' CHECK (activo IN ('S','N'))
);


-- ============================================================================
-- 1.3  CUENTA — autenticación de aplicación  [FIX-01]
-- ─────────────────────────────────────────────────────────────────────────────
-- Una cuenta pertenece a exactamente UN actor (CLIENTE o REPARTIDOR o es ADMIN).
-- El administrador tiene id_cliente e id_repartidor NULL (es la semilla del sistema).
-- CHECK garantiza exclusividad: no puede ser cliente Y repartidor al mismo tiempo.
-- ============================================================================
CREATE TABLE CUENTA (
    id_cuenta      NUMBER(10)   PRIMARY KEY,
    username       VARCHAR2(50) NOT NULL UNIQUE,
    contrasena     VARCHAR2(100) NOT NULL,           -- texto plano (D02 del SRS)
    rol            VARCHAR2(15) NOT NULL
                                CHECK (rol IN ('CLIENTE','ADMINISTRADOR','REPARTIDOR')),
    id_cliente     NUMBER(10)   REFERENCES CLIENTE(id_cliente),
    id_repartidor  NUMBER(10)   REFERENCES REPARTIDOR(id_repartidor),
    activa         VARCHAR2(1)  DEFAULT 'S' CHECK (activa IN ('S','N')),
    -- EXCLUSIVIDAD: solo uno de los dos FK puede tener valor (disjoint)
    CONSTRAINT ck_cuenta_actor CHECK (
        (id_cliente IS NULL OR id_repartidor IS NULL)
    ),
    -- INCLUSIVIDAD: participación total — si el rol exige un actor, el FK es obligatorio
    CONSTRAINT ck_cuenta_inclusividad CHECK (
        (rol = 'CLIENTE'      AND id_cliente    IS NOT NULL) OR
        (rol = 'REPARTIDOR'   AND id_repartidor IS NOT NULL) OR
        (rol = 'ADMINISTRADOR')
    )
);


-- ============================================================================
-- 1.4  ENTIDADES DEPENDIENTES
-- ============================================================================

-- DIRECCION_ENTREGA — depende de CLIENTE
CREATE TABLE DIRECCION_ENTREGA (
    id_direccion  NUMBER(10)    PRIMARY KEY,
    id_cliente    NUMBER(10)    NOT NULL REFERENCES CLIENTE(id_cliente),
    calle         VARCHAR2(100) NOT NULL,
    barrio        VARCHAR2(50),
    ciudad        VARCHAR2(50)  NOT NULL,
    departamento  VARCHAR2(50),
    referencia    VARCHAR2(255),
    activa        VARCHAR2(1)   DEFAULT 'S' CHECK (activa IN ('S','N'))
);

-- PEDIDO — depende de CLIENTE
-- [FIX-03] Estados renombrados: RECIBIDO / EN_CAMINO / ENTREGADO / CANCELADO
--          (D05 del SRS: no cancelado pero lo mantenemos para la BD)
CREATE TABLE PEDIDO (
    id_pedido       NUMBER(10)   PRIMARY KEY,
    id_cliente      NUMBER(10)   NOT NULL REFERENCES CLIENTE(id_cliente),
    ped_estado      VARCHAR2(15) DEFAULT 'RECIBIDO'
                                 CHECK (ped_estado IN ('RECIBIDO','EN_CAMINO','ENTREGADO','CANCELADO')),
    valor_total     NUMBER(12,2) DEFAULT 0,
    valor_subtotal  NUMBER(12,2) DEFAULT 0,
    fecha_solicitud DATE         DEFAULT SYSDATE
);

-- PAGO — depende de PEDIDO (simplificado: sin PAGO_DETALLE para el flujo de app)
-- El administrador marca manualmente como PAGADO (D01 del SRS)
CREATE TABLE PAGO (
    id_pago     NUMBER(10)   PRIMARY KEY,
    id_pedido   NUMBER(10)   NOT NULL REFERENCES PEDIDO(id_pedido) UNIQUE,
    monto       NUMBER(12,2) NOT NULL CHECK (monto > 0),
    fecha_pago  DATE         DEFAULT SYSDATE,
    estado_pago VARCHAR2(10) DEFAULT 'PENDIENTE'
                             CHECK (estado_pago IN ('PENDIENTE','PAGADO','RECHAZADO'))
);

-- ENTREGA — agrega PEDIDO + REPARTIDOR + DIRECCION_ENTREGA (Agregación)
CREATE TABLE ENTREGA (
    id_entrega    NUMBER(10)   PRIMARY KEY,
    id_pedido     NUMBER(10)   NOT NULL REFERENCES PEDIDO(id_pedido) UNIQUE,
    id_repartidor NUMBER(10)   REFERENCES REPARTIDOR(id_repartidor),
    id_direccion  NUMBER(10)   REFERENCES DIRECCION_ENTREGA(id_direccion),
    ent_estado    VARCHAR2(12) DEFAULT 'PENDIENTE'
                               CHECK (ent_estado IN ('PENDIENTE','EN_CAMINO','ENTREGADO','CANCELADO')),
    observaciones VARCHAR2(255),
    intentos      NUMBER(2)    DEFAULT 0 CHECK (intentos >= 0),
    fecha_asignacion DATE      DEFAULT SYSDATE,
    fecha_entrega    DATE
);


-- ============================================================================
-- 1.5  TABLA N:M
-- ============================================================================

-- PEDIDO_PRODUCTO — N:M entre PEDIDO y PRODUCTO
CREATE TABLE PEDIDO_PRODUCTO (
    id_pedido      NUMBER(10)   NOT NULL REFERENCES PEDIDO(id_pedido),
    id_producto    NUMBER(10)   NOT NULL REFERENCES PRODUCTO(id_producto),
    cantidad       NUMBER(5)    NOT NULL CHECK (cantidad >= 1),
    precio_captura NUMBER(12,2),    -- precio histórico al momento del pedido
    PRIMARY KEY (id_pedido, id_producto)
);


-- ============================================================================
-- 1.6  TABLA AUXILIAR — alertas de stock
-- ============================================================================
CREATE TABLE LOG_STOCK_ALERTA (
    id_alerta      NUMBER(10)   GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_producto    NUMBER(10)   NOT NULL,
    nombre_producto VARCHAR2(100),
    disponibilidad NUMBER(5),
    stock_minimo   NUMBER(5),
    nivel          VARCHAR2(20)  CHECK (nivel IN ('CRITICO','SIN_STOCK')),
    fecha_alerta   DATE         DEFAULT SYSDATE
);


-- ============================================================================
-- 2.  SECUENCIAS
-- ============================================================================
BEGIN
    FOR s IN (SELECT sequence_name FROM user_sequences
              WHERE sequence_name IN (
                  'SEQ_CLIENTE','SEQ_REPARTIDOR','SEQ_PRODUCTO',
                  'SEQ_PEDIDO','SEQ_PAGO','SEQ_ENTREGA',
                  'SEQ_DIRECCION','SEQ_CUENTA'))
    LOOP
        EXECUTE IMMEDIATE 'DROP SEQUENCE ' || s.sequence_name;
    END LOOP;
END;
/

-- IDs fijos en DML arrancan desde 1; secuencias después del rango de datos semilla
CREATE SEQUENCE SEQ_CLIENTE    START WITH 20   INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE SEQ_REPARTIDOR START WITH 920  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE SEQ_PRODUCTO   START WITH 120  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE SEQ_PEDIDO     START WITH 1020 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE SEQ_PAGO       START WITH 820  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE SEQ_ENTREGA    START WITH 7020 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE SEQ_DIRECCION  START WITH 520  INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE SEQ_CUENTA     START WITH 100  INCREMENT BY 1 NOCACHE NOCYCLE;


-- ============================================================================
-- 3.  ÍNDICES
-- ============================================================================

-- Consultas frecuentes en la aplicación Spring Boot
CREATE INDEX IDX_PEDIDO_CLIENTE   ON PEDIDO     (id_cliente);
CREATE INDEX IDX_PEDIDO_ESTADO    ON PEDIDO     (ped_estado);
CREATE INDEX IDX_ENTREGA_ESTADO   ON ENTREGA    (ent_estado);
CREATE INDEX IDX_ENTREGA_REP      ON ENTREGA    (id_repartidor);
-- IDX_CUENTA_USERNAME omitido: UNIQUE en username ya crea un indice automatico en Oracle
CREATE INDEX IDX_PROD_ACTIVO      ON PRODUCTO   (activo, disponibilidad);


-- ============================================================================
-- 4.  VISTAS
-- ============================================================================

-- VW_PEDIDOS_COMPLETO: ciclo de vida completo de un pedido (para reportes)
CREATE OR REPLACE VIEW VW_PEDIDOS_COMPLETO AS
SELECT
    P.id_pedido,
    P.ped_estado,
    P.fecha_solicitud,
    P.valor_subtotal,
    P.valor_total,
    C.id_cliente,
    C.nombre                                              AS nombre_cliente,
    C.telefono                                            AS tel_cliente,
    C.direccion                                           AS dir_cliente,
    PA.id_pago,
    PA.monto,
    PA.fecha_pago,
    PA.estado_pago,
    E.id_entrega,
    E.ent_estado                                          AS estado_entrega,
    E.intentos,
    E.fecha_asignacion,
    E.fecha_entrega,
    R.id_repartidor,
    R.nombre                                              AS nombre_repartidor,
    R.tipo_vehiculo,
    R.estado_operativo,
    D.calle || ', ' || D.barrio || ', ' || D.ciudad       AS direccion_destino
FROM        PEDIDO             P
INNER JOIN  CLIENTE            C  ON C.id_cliente    = P.id_cliente
LEFT  JOIN  PAGO               PA ON PA.id_pedido    = P.id_pedido
LEFT  JOIN  ENTREGA            E  ON E.id_pedido     = P.id_pedido
LEFT  JOIN  REPARTIDOR         R  ON R.id_repartidor = E.id_repartidor
LEFT  JOIN  DIRECCION_ENTREGA  D  ON D.id_direccion  = E.id_direccion;


-- VW_RESUMEN_REPARTIDORES: panel de desempeño logístico
CREATE OR REPLACE VIEW VW_RESUMEN_REPARTIDORES AS
SELECT
    R.id_repartidor,
    R.nombre                                                      AS nombre_repartidor,
    R.tipo_vehiculo,
    R.estado_laboral,
    R.estado_operativo,
    COUNT(E.id_entrega)                                           AS total_entregas,
    SUM(CASE WHEN E.ent_estado = 'ENTREGADO' THEN 1 ELSE 0 END)  AS entregadas,
    SUM(CASE WHEN E.ent_estado = 'EN_CAMINO' THEN 1 ELSE 0 END)  AS en_camino,
    SUM(CASE WHEN E.ent_estado = 'CANCELADO' THEN 1 ELSE 0 END)  AS canceladas,
    ROUND(
        CASE WHEN COUNT(E.id_entrega) = 0 THEN 0
             ELSE SUM(CASE WHEN E.ent_estado='ENTREGADO' THEN 1 ELSE 0 END)
                  * 100.0 / COUNT(E.id_entrega)
        END, 1)                                                   AS pct_exito
FROM       REPARTIDOR R
LEFT JOIN  ENTREGA    E ON E.id_repartidor = R.id_repartidor
GROUP BY   R.id_repartidor, R.nombre, R.tipo_vehiculo,
           R.estado_laboral, R.estado_operativo;


-- VW_CATALOGO_ACTIVO: productos disponibles para el cliente (RF03)
-- Solo muestra activos con stock > 0
CREATE OR REPLACE VIEW VW_CATALOGO_ACTIVO AS
SELECT
    id_producto,
    nombre,
    descripcion,
    precio_unitario,
    disponibilidad,
    CASE
        WHEN disponibilidad = 0               THEN 'NO_DISPONIBLE'
        WHEN disponibilidad <= stock_minimo   THEN 'STOCK_CRITICO'
        ELSE 'DISPONIBLE'
    END AS estado_stock
FROM   PRODUCTO
WHERE  activo = 'S'
AND    disponibilidad > 0
ORDER  BY nombre;
