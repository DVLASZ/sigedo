/*
================================================================================
  SIGEDO — FastDelivery S.A.
  Archivo : FD_00_Setup.sql
  Ejecutar: Conectado como SYS con rol SYSDBA dentro de la PDB  (PASO 1)
  Propósito: Crear usuario propietario del esquema y usuarios de aplicación
             + permisos sobre tablas y vistas.
================================================================================
  ORDEN DE EJECUCIÓN CORRECTO
  ────────────────────────────
  1. FD_00_Setup.sql          ← este archivo  (SYS/SYSDBA)  — usuarios + tablas
  2. FD_01_DDL.sql            (PROYECTO_DELIVERY) — tablas, secuencias, vistas
  3. FD_02_DML.sql            (PROYECTO_DELIVERY) — datos iniciales y semilla
  4. FD_03_Paquetes.sql       (PROYECTO_DELIVERY) — 6 paquetes PL/SQL
  5. FD_04_Triggers.sql       (PROYECTO_DELIVERY) — 5 triggers
  6. FD_06_Permisos.sql       (SYS/SYSDBA)        — GRANT EXECUTE sobre paquetes
  7. FD_05_Consultas_Pruebas.sql  (PROYECTO_DELIVERY, SET SERVEROUTPUT ON)

  NOTA: FD_06_Permisos.sql debe ejecutarse DESPUÉS de FD_03_Paquetes.sql
        porque los paquetes deben existir antes de otorgar permisos sobre ellos.
================================================================================
*/

-- ============================================================================
-- Limpieza previa
-- ============================================================================
DROP USER PROYECTO_DELIVERY  CASCADE;
DROP USER USR_CLIENTE        CASCADE;
DROP USER USR_REPARTIDOR     CASCADE;
DROP USER USR_ADMINISTRADOR  CASCADE;
DROP USER USR_DBA_DELIVERY   CASCADE;

-- ============================================================================
-- Usuario propietario del esquema
-- ============================================================================
CREATE USER PROYECTO_DELIVERY IDENTIFIED BY delivery2026;
GRANT CONNECT, RESOURCE TO PROYECTO_DELIVERY;
GRANT CREATE VIEW     TO PROYECTO_DELIVERY;
GRANT CREATE SEQUENCE TO PROYECTO_DELIVERY;
GRANT CREATE TRIGGER  TO PROYECTO_DELIVERY;
ALTER USER PROYECTO_DELIVERY QUOTA UNLIMITED ON USERS;

-- ============================================================================
-- USR_CLIENTE — usuario final de la plataforma (acceso de lectura/creación)
-- ============================================================================
CREATE USER USR_CLIENTE IDENTIFIED BY cliente123;
GRANT CONNECT TO USR_CLIENTE;
ALTER USER USR_CLIENTE QUOTA 0 ON USERS;

GRANT SELECT, INSERT ON PROYECTO_DELIVERY.PEDIDO            TO USR_CLIENTE;
GRANT SELECT, INSERT ON PROYECTO_DELIVERY.PEDIDO_PRODUCTO   TO USR_CLIENTE;
GRANT SELECT, INSERT ON PROYECTO_DELIVERY.DIRECCION_ENTREGA TO USR_CLIENTE;
GRANT SELECT, INSERT ON PROYECTO_DELIVERY.PAGO              TO USR_CLIENTE;
GRANT SELECT          ON PROYECTO_DELIVERY.PRODUCTO         TO USR_CLIENTE;
GRANT SELECT          ON PROYECTO_DELIVERY.ENTREGA          TO USR_CLIENTE;
GRANT SELECT          ON PROYECTO_DELIVERY.CUENTA           TO USR_CLIENTE;
GRANT UPDATE (telefono) ON PROYECTO_DELIVERY.CLIENTE        TO USR_CLIENTE;

-- ============================================================================
-- USR_REPARTIDOR — personal de logística
-- ============================================================================
CREATE USER USR_REPARTIDOR IDENTIFIED BY repartidor123;
GRANT CONNECT TO USR_REPARTIDOR;
ALTER USER USR_REPARTIDOR QUOTA 0 ON USERS;

GRANT SELECT ON PROYECTO_DELIVERY.ENTREGA           TO USR_REPARTIDOR;
GRANT SELECT ON PROYECTO_DELIVERY.PEDIDO            TO USR_REPARTIDOR;
GRANT SELECT ON PROYECTO_DELIVERY.PEDIDO_PRODUCTO   TO USR_REPARTIDOR;
GRANT SELECT ON PROYECTO_DELIVERY.PRODUCTO          TO USR_REPARTIDOR;
GRANT SELECT ON PROYECTO_DELIVERY.DIRECCION_ENTREGA TO USR_REPARTIDOR;
GRANT SELECT ON PROYECTO_DELIVERY.CLIENTE           TO USR_REPARTIDOR;
GRANT UPDATE (ent_estado, observaciones, intentos) ON PROYECTO_DELIVERY.ENTREGA TO USR_REPARTIDOR;

-- ============================================================================
-- USR_ADMINISTRADOR — gestión operativa completa
-- ============================================================================
CREATE USER USR_ADMINISTRADOR IDENTIFIED BY admin123;
GRANT CONNECT TO USR_ADMINISTRADOR;
ALTER USER USR_ADMINISTRADOR QUOTA 0 ON USERS;

GRANT SELECT, INSERT, UPDATE, DELETE ON PROYECTO_DELIVERY.CLIENTE           TO USR_ADMINISTRADOR;
GRANT SELECT, INSERT, UPDATE, DELETE ON PROYECTO_DELIVERY.REPARTIDOR        TO USR_ADMINISTRADOR;
GRANT SELECT, INSERT, UPDATE, DELETE ON PROYECTO_DELIVERY.PRODUCTO          TO USR_ADMINISTRADOR;
GRANT SELECT, INSERT, UPDATE, DELETE ON PROYECTO_DELIVERY.PEDIDO            TO USR_ADMINISTRADOR;
GRANT SELECT, INSERT, UPDATE, DELETE ON PROYECTO_DELIVERY.PEDIDO_PRODUCTO   TO USR_ADMINISTRADOR;
GRANT SELECT, INSERT, UPDATE, DELETE ON PROYECTO_DELIVERY.PAGO              TO USR_ADMINISTRADOR;
GRANT SELECT, INSERT, UPDATE, DELETE ON PROYECTO_DELIVERY.ENTREGA           TO USR_ADMINISTRADOR;
GRANT SELECT, INSERT, UPDATE, DELETE ON PROYECTO_DELIVERY.DIRECCION_ENTREGA TO USR_ADMINISTRADOR;
GRANT SELECT, INSERT, UPDATE, DELETE ON PROYECTO_DELIVERY.CUENTA            TO USR_ADMINISTRADOR;
-- Vistas (existen después de FD_01_DDL.sql — se pueden otorgar aquí si las vistas
-- ya fueron creadas, o mover a FD_06_Permisos.sql si se ejecuta todo junto)
GRANT SELECT ON PROYECTO_DELIVERY.VW_PEDIDOS_COMPLETO     TO USR_ADMINISTRADOR;
GRANT SELECT ON PROYECTO_DELIVERY.VW_RESUMEN_REPARTIDORES TO USR_ADMINISTRADOR;
GRANT SELECT ON PROYECTO_DELIVERY.VW_CATALOGO_ACTIVO      TO USR_ADMINISTRADOR;
-- NOTA: los GRANT EXECUTE sobre paquetes están en FD_06_Permisos.sql
--       porque los paquetes deben crearse primero (FD_03_Paquetes.sql)

-- ============================================================================
-- USR_DBA_DELIVERY — superusuario / DBA del sistema
-- ============================================================================
CREATE USER USR_DBA_DELIVERY IDENTIFIED BY dba_delivery2026;
GRANT DBA TO USR_DBA_DELIVERY;
GRANT SELECT ANY TABLE       TO USR_DBA_DELIVERY;
GRANT EXECUTE ANY PROCEDURE  TO USR_DBA_DELIVERY;
