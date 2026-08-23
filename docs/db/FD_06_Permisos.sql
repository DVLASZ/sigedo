/*
================================================================================
  SIGEDO — FastDelivery S.A.
  Archivo : FD_06_Permisos.sql
  Ejecutar: Conectado como SYS con rol SYSDBA dentro de la PDB  (PASO 6 — ÚLTIMO)
  Propósito: Otorgar permisos EXECUTE sobre los paquetes PL/SQL a los
             usuarios de aplicación.

  !! EJECUTAR DESPUÉS DE FD_03_Paquetes.sql !!
  Los paquetes deben existir antes de poder otorgar permisos sobre ellos.

================================================================================
  ORDEN DE EJECUCIÓN CORRECTO
  ────────────────────────────
  1. FD_00_Setup.sql      (SYS/SYSDBA)         — usuarios + permisos de tablas
  2. FD_01_DDL.sql        (PROYECTO_DELIVERY)   — tablas, secuencias, vistas
  3. FD_02_DML.sql        (PROYECTO_DELIVERY)   — datos iniciales
  4. FD_03_Paquetes.sql   (PROYECTO_DELIVERY)   — 6 paquetes PL/SQL
  5. FD_04_Triggers.sql   (PROYECTO_DELIVERY)   — 5 triggers
  6. FD_06_Permisos.sql   (SYS/SYSDBA)          ← este archivo
================================================================================
*/

-- ============================================================================
-- Paquetes existentes:
--   PKG_CUENTA, PKG_CLIENTE, PKG_PRODUCTO,
--   PKG_PEDIDO, PKG_REPARTIDOR, PKG_ENTREGA
-- NOTA: PKG_PAGO NO existe — los pagos están dentro de PKG_ENTREGA
-- ============================================================================

-- USR_ADMINISTRADOR — acceso completo a todos los paquetes
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_CUENTA     TO USR_ADMINISTRADOR;
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_CLIENTE    TO USR_ADMINISTRADOR;
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_PRODUCTO   TO USR_ADMINISTRADOR;
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_PEDIDO     TO USR_ADMINISTRADOR;
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_REPARTIDOR TO USR_ADMINISTRADOR;
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_ENTREGA    TO USR_ADMINISTRADOR;

-- USR_CLIENTE — solo puede autenticarse y operar sus pedidos
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_CUENTA     TO USR_CLIENTE;
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_CLIENTE    TO USR_CLIENTE;
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_PEDIDO     TO USR_CLIENTE;

-- USR_REPARTIDOR — solo puede autenticarse y gestionar sus entregas
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_CUENTA     TO USR_REPARTIDOR;
GRANT EXECUTE ON PROYECTO_DELIVERY.PKG_ENTREGA    TO USR_REPARTIDOR;

-- USR_DBA_DELIVERY ya tiene EXECUTE ANY PROCEDURE desde FD_00_Setup.sql

COMMIT;
