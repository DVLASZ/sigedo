/*
================================================================================
  SIGEDO — FastDelivery S.A.
  Archivo : FD_HOTFIX_01.sql
  Conectate como: PROYECTO_DELIVERY
  Ejecucion:  F5 en SQL Developer para ejecutar todo el archivo
================================================================================
  PASO 1 — Eliminar pedido nulo (sin productos, total $0)
  PASO 2 — Re-ejecutar FD_03_Paquetes.sql completo (quita restriccion ORA-20302)
  PASO 3 — Re-ejecutar FD_04_Triggers.sql completo (corrige ORA-04091)
================================================================================
*/

-- ============================================================================
-- PASO 1: Eliminar el pedido nulo generado por el error ORA-04091 previo
-- Cambia 1020 por el id correcto si es diferente (verificalo en "Mis Pedidos")
-- ============================================================================
DECLARE
    v_pedido PEDIDO.id_pedido%TYPE := 1020;
BEGIN
    DELETE FROM PEDIDO_PRODUCTO WHERE id_pedido = v_pedido;
    DELETE FROM PAGO            WHERE id_pedido = v_pedido;
    DELETE FROM ENTREGA         WHERE id_pedido = v_pedido;
    DELETE FROM PEDIDO          WHERE id_pedido = v_pedido;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('[OK] Pedido #' || v_pedido || ' eliminado correctamente.');
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('[INFO] El pedido #' || v_pedido || ' no existe o ya fue eliminado.');
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('[ERROR] ' || SQLERRM);
END;
/

-- ============================================================================
-- PASO 2: Quitar la restriccion "un solo pedido activo por cliente" (ORA-20302)
-- Abre FD_03_Paquetes.sql y ejecutalo completo con F5.
-- El archivo ya fue corregido: el bloque ORA-20302 fue eliminado de PKG_PEDIDO.
-- ============================================================================

-- ============================================================================
-- PASO 3: Corregir TRG_PEDIDO_TOTAL (ORA-04091 tabla mutante)
-- Abre FD_04_Triggers.sql y ejecutalo completo con F5.
-- El archivo ya fue corregido: TRG_PEDIDO_TOTAL usa COMPOUND TRIGGER.
-- ============================================================================

-- Verificacion final — ejecutar despues de los pasos 2 y 3:
SELECT object_name, object_type, status
FROM   user_objects
WHERE  object_name IN ('PKG_PEDIDO', 'TRG_PEDIDO_TOTAL')
ORDER  BY object_type;
-- Ambos deben mostrar STATUS = VALID / ENABLED
