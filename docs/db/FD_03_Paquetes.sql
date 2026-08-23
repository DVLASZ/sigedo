/*
================================================================================
  SIGEDO — FastDelivery S.A.
  Archivo : FD_03_Paquetes.sql
  Ejecutar: PROYECTO_DELIVERY — DESPUÉS de FD_02_DML.sql
  Propósito: Los 6 paquetes PL/SQL CRUD del sistema
================================================================================
  PKG_CUENTA     — autenticación login (RF01)
  PKG_CLIENTE    — CRUD clientes (RF02, RF05)
  PKG_PRODUCTO   — CRUD productos + stock (RF03, RF06, RF07)
  PKG_PEDIDO     — CRUD pedidos (RF04, RF05)
  PKG_REPARTIDOR — CRUD repartidores (RF08, RF11)
  PKG_ENTREGA    — asignación y seguimiento (RF09, RF10, RF11, RF12)
================================================================================
  ESTADOS DE PEDIDO (alineados con SRS SIGEDO v1.1):
    RECIBIDO  → pedido creado, esperando pago
    EN_CAMINO → pago aprobado, repartidor asignado
    ENTREGADO → repartidor entregó
    CANCELADO → (uso interno BD, no expuesto en app)
  ESTADOS DE REPARTIDOR:
    estado_laboral   : activo / inactivo  (contractual)
    estado_operativo : DISPONIBLE / OCUPADO  (operacional en tiempo real)
  ESTADO DE PAGO:
    PENDIENTE → PAGADO → (RECHAZADO)
================================================================================
*/

-- ============================================================================
-- PKG_CUENTA — Autenticación (RF01)
-- ============================================================================
CREATE OR REPLACE PACKAGE PKG_CUENTA AS

    TYPE t_cuenta_rec IS RECORD (
        id_cuenta     CUENTA.id_cuenta%TYPE,
        username      CUENTA.username%TYPE,
        rol           CUENTA.rol%TYPE,
        id_cliente    CUENTA.id_cliente%TYPE,
        id_repartidor CUENTA.id_repartidor%TYPE
    );

    e_credenciales_invalidas EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_credenciales_invalidas, -20001);

    -- Valida credenciales y retorna datos de la cuenta
    PROCEDURE login(
        p_username   IN  CUENTA.username%TYPE,
        p_contrasena IN  CUENTA.contrasena%TYPE,
        p_resultado  OUT SYS_REFCURSOR
    );

    -- Crea cuenta vinculada a cliente (registro de cliente)
    PROCEDURE crear_cuenta_cliente(
        p_username    IN  CUENTA.username%TYPE,
        p_contrasena  IN  CUENTA.contrasena%TYPE,
        p_id_cliente  IN  CLIENTE.id_cliente%TYPE,
        p_id_nuevo    OUT CUENTA.id_cuenta%TYPE
    );

    -- Crea cuenta vinculada a repartidor (registro de repartidor)
    PROCEDURE crear_cuenta_repartidor(
        p_username      IN  CUENTA.username%TYPE,
        p_contrasena    IN  CUENTA.contrasena%TYPE,
        p_id_repartidor IN  REPARTIDOR.id_repartidor%TYPE,
        p_id_nuevo      OUT CUENTA.id_cuenta%TYPE
    );

    -- Verifica si un username ya existe
    FUNCTION fn_username_existe(p_username IN CUENTA.username%TYPE) RETURN BOOLEAN;

END PKG_CUENTA;
/

CREATE OR REPLACE PACKAGE BODY PKG_CUENTA AS

    CURSOR cur_por_username(p_usr CUENTA.username%TYPE) IS
        SELECT id_cuenta, username, contrasena, rol,
               id_cliente, id_repartidor, activa
        FROM   CUENTA WHERE username = p_usr;

    PROCEDURE login(
        p_username   IN  CUENTA.username%TYPE,
        p_contrasena IN  CUENTA.contrasena%TYPE,
        p_resultado  OUT SYS_REFCURSOR
    ) IS
        v_rec cur_por_username%ROWTYPE;
    BEGIN
        IF TRIM(p_username) IS NULL OR TRIM(p_contrasena) IS NULL THEN
            RAISE_APPLICATION_ERROR(-20001, 'Usuario y contraseña son obligatorios');
        END IF;

        -- Cursor C parametrizado para verificar existencia
        OPEN cur_por_username(LOWER(TRIM(p_username)));
        FETCH cur_por_username INTO v_rec;
        CLOSE cur_por_username;

        IF v_rec.id_cuenta IS NULL THEN
            RAISE_APPLICATION_ERROR(-20001, 'El usuario no existe');
        END IF;
        IF v_rec.activa = 'N' THEN
            RAISE_APPLICATION_ERROR(-20002, 'La cuenta está desactivada');
        END IF;
        IF v_rec.contrasena <> p_contrasena THEN
            RAISE_APPLICATION_ERROR(-20001, 'Contraseña incorrecta');
        END IF;

        -- Retornar datos completos para la sesión
        OPEN p_resultado FOR
            SELECT C.id_cuenta, C.username, C.rol,
                   C.id_cliente, C.id_repartidor,
                   CASE C.rol
                       WHEN 'CLIENTE'       THEN CL.nombre
                       WHEN 'REPARTIDOR'    THEN R.nombre
                       WHEN 'ADMINISTRADOR' THEN 'Administrador'
                   END AS nombre_actor
            FROM   CUENTA C
            LEFT JOIN CLIENTE    CL ON CL.id_cliente    = C.id_cliente
            LEFT JOIN REPARTIDOR R  ON R.id_repartidor  = C.id_repartidor
            WHERE  C.username = LOWER(TRIM(p_username));

    EXCEPTION
        WHEN OTHERS THEN
            IF cur_por_username%ISOPEN THEN CLOSE cur_por_username; END IF;
            RAISE;
    END login;

    PROCEDURE crear_cuenta_cliente(
        p_username   IN  CUENTA.username%TYPE,
        p_contrasena IN  CUENTA.contrasena%TYPE,
        p_id_cliente IN  CLIENTE.id_cliente%TYPE,
        p_id_nuevo   OUT CUENTA.id_cuenta%TYPE
    ) IS
        v_id CUENTA.id_cuenta%TYPE;
    BEGIN
        IF TRIM(p_username) IS NULL OR TRIM(p_contrasena) IS NULL THEN
            RAISE VALUE_ERROR;
        END IF;
        IF fn_username_existe(LOWER(TRIM(p_username))) THEN
            RAISE_APPLICATION_ERROR(-20003,
                'El username ' || p_username || ' ya está en uso');
        END IF;
        v_id := SEQ_CUENTA.NEXTVAL;
        INSERT INTO CUENTA (id_cuenta, username, contrasena, rol, id_cliente)
        VALUES (v_id, LOWER(TRIM(p_username)), p_contrasena, 'CLIENTE', p_id_cliente);
        p_id_nuevo := v_id;
    EXCEPTION
        WHEN VALUE_ERROR THEN
            RAISE_APPLICATION_ERROR(-20004, 'username y contraseña son obligatorios');
        WHEN DUP_VAL_ON_INDEX THEN
            RAISE_APPLICATION_ERROR(-20003, 'El username ya está en uso');
    END crear_cuenta_cliente;

    PROCEDURE crear_cuenta_repartidor(
        p_username      IN  CUENTA.username%TYPE,
        p_contrasena    IN  CUENTA.contrasena%TYPE,
        p_id_repartidor IN  REPARTIDOR.id_repartidor%TYPE,
        p_id_nuevo      OUT CUENTA.id_cuenta%TYPE
    ) IS
        v_id CUENTA.id_cuenta%TYPE;
    BEGIN
        IF TRIM(p_username) IS NULL OR TRIM(p_contrasena) IS NULL THEN
            RAISE VALUE_ERROR;
        END IF;
        IF fn_username_existe(LOWER(TRIM(p_username))) THEN
            RAISE_APPLICATION_ERROR(-20003,
                'El username ' || p_username || ' ya está en uso');
        END IF;
        v_id := SEQ_CUENTA.NEXTVAL;
        INSERT INTO CUENTA (id_cuenta, username, contrasena, rol, id_repartidor)
        VALUES (v_id, LOWER(TRIM(p_username)), p_contrasena, 'REPARTIDOR', p_id_repartidor);
        p_id_nuevo := v_id;
    EXCEPTION
        WHEN VALUE_ERROR THEN
            RAISE_APPLICATION_ERROR(-20004, 'username y contraseña son obligatorios');
        WHEN DUP_VAL_ON_INDEX THEN
            RAISE_APPLICATION_ERROR(-20003, 'El username ya está en uso');
    END crear_cuenta_repartidor;

    FUNCTION fn_username_existe(p_username IN CUENTA.username%TYPE) RETURN BOOLEAN IS
        v_cnt NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_cnt FROM CUENTA
        WHERE  username = LOWER(TRIM(p_username));
        RETURN (v_cnt > 0);
    END fn_username_existe;

END PKG_CUENTA;
/


-- ============================================================================
-- PKG_CLIENTE — CRUD clientes (RF02, RF05)
-- ============================================================================
CREATE OR REPLACE PACKAGE PKG_CLIENTE AS

    TYPE t_cliente_rec IS RECORD (
        id_cliente     CLIENTE.id_cliente%TYPE,
        nombre         CLIENTE.nombre%TYPE,
        telefono       CLIENTE.telefono%TYPE,
        direccion      CLIENTE.direccion%TYPE,
        correo         CLIENTE.correo%TYPE,
        cli_estado     CLIENTE.cli_estado%TYPE,
        fecha_registro CLIENTE.fecha_registro%TYPE
    );
    TYPE t_cliente_tab IS TABLE OF t_cliente_rec INDEX BY PLS_INTEGER;

    e_telefono_invalido   EXCEPTION;
    e_username_duplicado  EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_telefono_invalido,  -20101);
    PRAGMA EXCEPTION_INIT(e_username_duplicado, -20102);

    -- RF02: registrar cliente + cuenta en una sola operación
    PROCEDURE registrar(
        p_nombre      IN  CLIENTE.nombre%TYPE,
        p_telefono    IN  CLIENTE.telefono%TYPE,
        p_direccion   IN  CLIENTE.direccion%TYPE,
        p_username    IN  CUENTA.username%TYPE,
        p_contrasena  IN  CUENTA.contrasena%TYPE,
        p_id_nuevo    OUT CLIENTE.id_cliente%TYPE
    );

    PROCEDURE actualizar(
        p_id_cliente  IN CLIENTE.id_cliente%TYPE,
        p_nombre      IN CLIENTE.nombre%TYPE    DEFAULT NULL,
        p_telefono    IN CLIENTE.telefono%TYPE  DEFAULT NULL,
        p_direccion   IN CLIENTE.direccion%TYPE DEFAULT NULL
    );

    PROCEDURE consultar_todos(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE consultar_por_id(p_id_cliente IN CLIENTE.id_cliente%TYPE, p_resultado OUT SYS_REFCURSOR);

    -- Función inter-paquete usada por PKG_PEDIDO
    FUNCTION fn_cliente_activo(p_id_cliente IN CLIENTE.id_cliente%TYPE) RETURN BOOLEAN;
    FUNCTION fn_existe_cliente(p_id_cliente IN CLIENTE.id_cliente%TYPE) RETURN BOOLEAN;

END PKG_CLIENTE;
/

CREATE OR REPLACE PACKAGE BODY PKG_CLIENTE AS

    -- Cursor C — parametrizado (patrón C)
    CURSOR cur_por_id(p_id CLIENTE.id_cliente%TYPE) IS
        SELECT cli_estado FROM CLIENTE WHERE id_cliente = p_id;

    PROCEDURE p_validar_telefono(p_tel IN VARCHAR2) IS
    BEGIN
        IF p_tel IS NOT NULL THEN
            IF NOT REGEXP_LIKE(p_tel, '^[0-9]{7,15}$') THEN
                RAISE_APPLICATION_ERROR(-20101,
                    'Teléfono inválido: solo dígitos, mínimo 7 caracteres');
            END IF;
        END IF;
    END;

    PROCEDURE registrar(
        p_nombre      IN  CLIENTE.nombre%TYPE,
        p_telefono    IN  CLIENTE.telefono%TYPE,
        p_direccion   IN  CLIENTE.direccion%TYPE,
        p_username    IN  CUENTA.username%TYPE,
        p_contrasena  IN  CUENTA.contrasena%TYPE,
        p_id_nuevo    OUT CLIENTE.id_cliente%TYPE
    ) IS
        v_id_cli  CLIENTE.id_cliente%TYPE;
        v_id_cta  CUENTA.id_cuenta%TYPE;
    BEGIN
        IF TRIM(p_nombre) IS NULL THEN
            RAISE VALUE_ERROR;
        END IF;
        p_validar_telefono(p_telefono);

        -- Verificar username único ANTES de insertar
        IF PKG_CUENTA.fn_username_existe(p_username) THEN
            RAISE_APPLICATION_ERROR(-20102, 'El username ya está en uso');
        END IF;

        -- TRANSACCIÓN: Registro atómico CLIENTE + CUENTA
        -- Regla de negocio: si falla la creación de la cuenta, el cliente NO debe quedar huérfano
        SAVEPOINT sp_registrar_cliente;

        v_id_cli := SEQ_CLIENTE.NEXTVAL;
        INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, cli_estado, fecha_registro)
        VALUES (v_id_cli, TRIM(p_nombre), p_telefono, p_direccion, 'activo', SYSDATE);

        -- Crear cuenta vinculada (puede fallar por username duplicado)
        PKG_CUENTA.crear_cuenta_cliente(p_username, p_contrasena, v_id_cli, v_id_cta);

        p_id_nuevo := v_id_cli;

    EXCEPTION
        WHEN VALUE_ERROR THEN
            ROLLBACK TO SAVEPOINT sp_registrar_cliente;
            RAISE_APPLICATION_ERROR(-20103, 'El nombre del cliente es obligatorio');
        WHEN OTHERS THEN
            ROLLBACK TO SAVEPOINT sp_registrar_cliente;
            RAISE;
    END registrar;

    PROCEDURE actualizar(
        p_id_cliente  IN CLIENTE.id_cliente%TYPE,
        p_nombre      IN CLIENTE.nombre%TYPE    DEFAULT NULL,
        p_telefono    IN CLIENTE.telefono%TYPE  DEFAULT NULL,
        p_direccion   IN CLIENTE.direccion%TYPE DEFAULT NULL
    ) IS
        v_dummy NUMBER;
    BEGIN
        SELECT id_cliente INTO v_dummy FROM CLIENTE
        WHERE  id_cliente = p_id_cliente FOR UPDATE NOWAIT;

        p_validar_telefono(p_telefono);

        UPDATE CLIENTE
        SET    nombre    = NVL(TRIM(p_nombre),  nombre),
               telefono  = NVL(p_telefono,      telefono),
               direccion = NVL(p_direccion,     direccion)
        WHERE  id_cliente = p_id_cliente;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20104,
                'Cliente id=' || p_id_cliente || ' no existe');
    END actualizar;

    PROCEDURE consultar_todos(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        OPEN p_resultado FOR
            SELECT id_cliente, nombre, telefono, direccion,
                   correo, cli_estado, fecha_registro
            FROM   CLIENTE ORDER BY nombre;
    END;

    PROCEDURE consultar_por_id(
        p_id_cliente IN  CLIENTE.id_cliente%TYPE,
        p_resultado  OUT SYS_REFCURSOR
    ) IS
        v_estado CLIENTE.cli_estado%TYPE;
        v_found  BOOLEAN := FALSE;
    BEGIN
        -- Cursor B: OPEN / FETCH / WHILE %FOUND / CLOSE
        OPEN cur_por_id(p_id_cliente);
        FETCH cur_por_id INTO v_estado;
        WHILE cur_por_id%FOUND LOOP
            v_found := TRUE;
            FETCH cur_por_id INTO v_estado;
        END LOOP;
        CLOSE cur_por_id;

        IF NOT v_found THEN
            RAISE_APPLICATION_ERROR(-20104,
                'Cliente id=' || p_id_cliente || ' no encontrado');
        END IF;

        OPEN p_resultado FOR
            SELECT id_cliente, nombre, telefono, direccion,
                   correo, cli_estado, fecha_registro
            FROM   CLIENTE WHERE id_cliente = p_id_cliente;
    EXCEPTION
        WHEN OTHERS THEN
            IF cur_por_id%ISOPEN THEN CLOSE cur_por_id; END IF;
            RAISE;
    END consultar_por_id;

    FUNCTION fn_cliente_activo(p_id_cliente IN CLIENTE.id_cliente%TYPE) RETURN BOOLEAN IS
        v_estado CLIENTE.cli_estado%TYPE;
    BEGIN
        OPEN cur_por_id(p_id_cliente);
        FETCH cur_por_id INTO v_estado;
        IF cur_por_id%NOTFOUND THEN CLOSE cur_por_id; RETURN FALSE; END IF;
        CLOSE cur_por_id;
        RETURN (v_estado = 'activo');
    END;

    FUNCTION fn_existe_cliente(p_id_cliente IN CLIENTE.id_cliente%TYPE) RETURN BOOLEAN IS
        v_cnt NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_cnt FROM CLIENTE WHERE id_cliente = p_id_cliente;
        RETURN (v_cnt > 0);
    END;

END PKG_CLIENTE;
/


-- ============================================================================
-- PKG_PRODUCTO — CRUD productos + gestión de stock (RF03, RF06, RF07)
-- ============================================================================
CREATE OR REPLACE PACKAGE PKG_PRODUCTO AS

    TYPE t_producto_rec IS RECORD (
        id_producto     PRODUCTO.id_producto%TYPE,
        nombre          PRODUCTO.nombre%TYPE,
        descripcion     PRODUCTO.descripcion%TYPE,
        precio_unitario PRODUCTO.precio_unitario%TYPE,
        disponibilidad  PRODUCTO.disponibilidad%TYPE,
        stock_minimo    PRODUCTO.stock_minimo%TYPE,
        activo          PRODUCTO.activo%TYPE
    );
    TYPE t_producto_tab IS TABLE OF t_producto_rec INDEX BY PLS_INTEGER;

    e_precio_invalido    EXCEPTION;
    e_stock_insuficiente EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_precio_invalido,    -20201);
    PRAGMA EXCEPTION_INIT(e_stock_insuficiente, -20202);

    PROCEDURE insertar(
        p_nombre          IN  PRODUCTO.nombre%TYPE,
        p_descripcion     IN  PRODUCTO.descripcion%TYPE     DEFAULT NULL,
        p_precio_unitario IN  PRODUCTO.precio_unitario%TYPE,
        p_disponibilidad  IN  PRODUCTO.disponibilidad%TYPE  DEFAULT 0,
        p_stock_minimo    IN  PRODUCTO.stock_minimo%TYPE    DEFAULT 5,
        p_id_nuevo        OUT PRODUCTO.id_producto%TYPE
    );

    PROCEDURE actualizar(
        p_id_producto     IN PRODUCTO.id_producto%TYPE,
        p_nombre          IN PRODUCTO.nombre%TYPE          DEFAULT NULL,
        p_descripcion     IN PRODUCTO.descripcion%TYPE     DEFAULT NULL,
        p_precio_unitario IN PRODUCTO.precio_unitario%TYPE DEFAULT NULL,
        p_disponibilidad  IN PRODUCTO.disponibilidad%TYPE  DEFAULT NULL,
        p_stock_minimo    IN PRODUCTO.stock_minimo%TYPE    DEFAULT NULL
    );

    PROCEDURE ajustar_stock(
        p_id_producto IN PRODUCTO.id_producto%TYPE,
        p_delta       IN NUMBER
    );

    PROCEDURE consultar_catalogo(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE consultar_por_id(p_id_producto IN PRODUCTO.id_producto%TYPE, p_resultado OUT SYS_REFCURSOR);

    -- Carga todos los productos activos en memoria (BULK COLLECT)
    PROCEDURE cargar_catalogo_memoria(p_catalogo OUT t_producto_tab);

END PKG_PRODUCTO;
/

CREATE OR REPLACE PACKAGE BODY PKG_PRODUCTO AS

    -- Cursor A — nombrado, productos activos (patrón A: FOR IN)
    CURSOR cur_activos IS
        SELECT id_producto, nombre, descripcion,
               precio_unitario, disponibilidad, stock_minimo, activo
        FROM   PRODUCTO WHERE activo = 'S' ORDER BY nombre;

    PROCEDURE p_obtener_producto(p_id IN PRODUCTO.id_producto%TYPE, p_rec OUT PRODUCTO%ROWTYPE) IS
    BEGIN
        SELECT * INTO p_rec FROM PRODUCTO WHERE id_producto = p_id FOR UPDATE NOWAIT;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20203, 'Producto id=' || p_id || ' no existe');
    END;

    -- [FIX-07] Actualiza automáticamente activo según disponibilidad
    PROCEDURE p_sincronizar_estado(p_id IN PRODUCTO.id_producto%TYPE) IS
        v_disp PRODUCTO.disponibilidad%TYPE;
    BEGIN
        SELECT disponibilidad INTO v_disp FROM PRODUCTO WHERE id_producto = p_id;
        IF v_disp = 0 THEN
            UPDATE PRODUCTO SET activo = 'N' WHERE id_producto = p_id;
        ELSE
            UPDATE PRODUCTO SET activo = 'S' WHERE id_producto = p_id;
        END IF;
    END;

    PROCEDURE insertar(
        p_nombre          IN  PRODUCTO.nombre%TYPE,
        p_descripcion     IN  PRODUCTO.descripcion%TYPE     DEFAULT NULL,
        p_precio_unitario IN  PRODUCTO.precio_unitario%TYPE,
        p_disponibilidad  IN  PRODUCTO.disponibilidad%TYPE  DEFAULT 0,
        p_stock_minimo    IN  PRODUCTO.stock_minimo%TYPE    DEFAULT 5,
        p_id_nuevo        OUT PRODUCTO.id_producto%TYPE
    ) IS
        v_id PRODUCTO.id_producto%TYPE;
    BEGIN
        IF p_precio_unitario <= 0 THEN
            RAISE_APPLICATION_ERROR(-20201, 'El precio debe ser mayor que cero');
        END IF;
        IF p_disponibilidad < 0 THEN
            RAISE_APPLICATION_ERROR(-20202, 'El stock no puede ser negativo');
        END IF;
        IF TRIM(p_nombre) IS NULL THEN RAISE VALUE_ERROR; END IF;

        v_id := SEQ_PRODUCTO.NEXTVAL;
        INSERT INTO PRODUCTO (id_producto, nombre, descripcion, precio_unitario,
                              disponibilidad, stock_minimo, activo)
        VALUES (v_id, TRIM(p_nombre), p_descripcion, p_precio_unitario,
                p_disponibilidad, NVL(p_stock_minimo,5),
                CASE WHEN p_disponibilidad > 0 THEN 'S' ELSE 'N' END);
        p_id_nuevo := v_id;
    EXCEPTION
        WHEN VALUE_ERROR THEN
            RAISE_APPLICATION_ERROR(-20204, 'El nombre del producto es obligatorio');
        WHEN DUP_VAL_ON_INDEX THEN
            RAISE_APPLICATION_ERROR(-20205, 'Ya existe un producto con ese nombre');
    END insertar;

    PROCEDURE actualizar(
        p_id_producto     IN PRODUCTO.id_producto%TYPE,
        p_nombre          IN PRODUCTO.nombre%TYPE          DEFAULT NULL,
        p_descripcion     IN PRODUCTO.descripcion%TYPE     DEFAULT NULL,
        p_precio_unitario IN PRODUCTO.precio_unitario%TYPE DEFAULT NULL,
        p_disponibilidad  IN PRODUCTO.disponibilidad%TYPE  DEFAULT NULL,
        p_stock_minimo    IN PRODUCTO.stock_minimo%TYPE    DEFAULT NULL
    ) IS
        v_rec PRODUCTO%ROWTYPE;
    BEGIN
        p_obtener_producto(p_id_producto, v_rec);

        IF p_precio_unitario IS NOT NULL AND p_precio_unitario <= 0 THEN
            RAISE_APPLICATION_ERROR(-20201, 'El precio debe ser mayor que cero');
        END IF;
        IF p_disponibilidad IS NOT NULL AND p_disponibilidad < 0 THEN
            RAISE_APPLICATION_ERROR(-20202, 'El stock no puede ser negativo');
        END IF;

        UPDATE PRODUCTO
        SET    nombre          = NVL(TRIM(p_nombre),       nombre),
               descripcion     = NVL(p_descripcion,        descripcion),
               precio_unitario = NVL(p_precio_unitario,    precio_unitario),
               disponibilidad  = NVL(p_disponibilidad,     disponibilidad),
               stock_minimo    = NVL(p_stock_minimo,       stock_minimo)
        WHERE  id_producto = p_id_producto;

        -- [FIX-07] Sincronizar estado activo tras actualizar disponibilidad
        IF p_disponibilidad IS NOT NULL THEN
            p_sincronizar_estado(p_id_producto);
        END IF;

    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            RAISE_APPLICATION_ERROR(-20205, 'Ya existe un producto con ese nombre');
    END actualizar;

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
        -- [FIX-07] Sincronizar estado activo
        p_sincronizar_estado(p_id_producto);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO SAVEPOINT sp_ajustar_stock;
            RAISE;
    END ajustar_stock;

    PROCEDURE consultar_catalogo(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        OPEN p_resultado FOR
            SELECT id_producto, nombre, descripcion,
                   precio_unitario, disponibilidad
            FROM   PRODUCTO WHERE activo = 'S' AND disponibilidad > 0
            ORDER  BY nombre;
    END;

    PROCEDURE consultar_por_id(
        p_id_producto IN  PRODUCTO.id_producto%TYPE,
        p_resultado   OUT SYS_REFCURSOR
    ) IS
        -- Cursor B: OPEN / LOOP / EXIT WHEN %NOTFOUND / CLOSE
        CURSOR cur_val IS SELECT id_producto FROM PRODUCTO WHERE id_producto = p_id_producto;
        v_id    PRODUCTO.id_producto%TYPE;
        v_found BOOLEAN := FALSE;
    BEGIN
        OPEN cur_val;
        LOOP
            FETCH cur_val INTO v_id;
            EXIT WHEN cur_val%NOTFOUND;
            v_found := TRUE;
        END LOOP;
        CLOSE cur_val;
        IF NOT v_found THEN
            RAISE_APPLICATION_ERROR(-20203, 'Producto id=' || p_id_producto || ' no existe');
        END IF;
        OPEN p_resultado FOR
            SELECT id_producto, nombre, descripcion,
                   precio_unitario, disponibilidad, stock_minimo, activo
            FROM   PRODUCTO WHERE id_producto = p_id_producto;
    EXCEPTION
        WHEN OTHERS THEN
            IF cur_val%ISOPEN THEN CLOSE cur_val; END IF; RAISE;
    END consultar_por_id;

    PROCEDURE cargar_catalogo_memoria(p_catalogo OUT t_producto_tab) IS
        v_tab t_producto_tab;
        i     PLS_INTEGER := 0;
    BEGIN
        FOR reg IN cur_activos LOOP
            i := i + 1;
            v_tab(i).id_producto     := reg.id_producto;
            v_tab(i).nombre          := reg.nombre;
            v_tab(i).descripcion     := reg.descripcion;
            v_tab(i).precio_unitario := reg.precio_unitario;
            v_tab(i).disponibilidad  := reg.disponibilidad;
            v_tab(i).stock_minimo    := reg.stock_minimo;
            v_tab(i).activo          := reg.activo;
        END LOOP;
        p_catalogo := v_tab;
    END cargar_catalogo_memoria;

END PKG_PRODUCTO;
/


-- ============================================================================
-- PKG_PEDIDO — CRUD pedidos (RF04, RF05)
-- ============================================================================
CREATE OR REPLACE PACKAGE PKG_PEDIDO AS

    TYPE t_linea_rec IS RECORD (
        id_producto     PEDIDO_PRODUCTO.id_producto%TYPE,
        nombre_producto PRODUCTO.nombre%TYPE,
        cantidad        PEDIDO_PRODUCTO.cantidad%TYPE,
        precio_captura  PEDIDO_PRODUCTO.precio_captura%TYPE,
        subtotal        NUMBER
    );
    TYPE t_linea_tab IS TABLE OF t_linea_rec INDEX BY PLS_INTEGER;

    e_pedido_sin_productos EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_pedido_sin_productos, -20301);
    -- ORA-20302 eliminado: se permiten multiples pedidos activos por cliente

    -- RF04: crear pedido + agregar productos
    PROCEDURE insertar(
        p_id_cliente IN  PEDIDO.id_cliente%TYPE,
        p_id_nuevo   OUT PEDIDO.id_pedido%TYPE
    );

    PROCEDURE agregar_producto(
        p_id_pedido   IN PEDIDO_PRODUCTO.id_pedido%TYPE,
        p_id_producto IN PEDIDO_PRODUCTO.id_producto%TYPE,
        p_cantidad    IN PEDIDO_PRODUCTO.cantidad%TYPE
    );

    PROCEDURE consultar_todos(p_resultado OUT SYS_REFCURSOR);

    -- RF05: historial de pedidos de un cliente
    PROCEDURE consultar_por_cliente(
        p_id_cliente IN  PEDIDO.id_cliente%TYPE,
        p_resultado  OUT SYS_REFCURSOR
    );

    PROCEDURE consultar_por_id(
        p_id_pedido IN  PEDIDO.id_pedido%TYPE,
        p_resultado OUT SYS_REFCURSOR
    );

    -- Usado por PKG_ENTREGA
    FUNCTION fn_pedido_existe(p_id_pedido IN PEDIDO.id_pedido%TYPE) RETURN BOOLEAN;
    FUNCTION fn_pedido_estado(p_id_pedido IN PEDIDO.id_pedido%TYPE) RETURN VARCHAR2;

END PKG_PEDIDO;
/

CREATE OR REPLACE PACKAGE BODY PKG_PEDIDO AS

    -- Cursor A — líneas del pedido (nombrado parametrizado)
    CURSOR cur_lineas(p_id PEDIDO_PRODUCTO.id_pedido%TYPE) IS
        SELECT PP.id_producto, PR.nombre,
               PP.cantidad, PP.precio_captura,
               PP.cantidad * PP.precio_captura AS subtotal
        FROM   PEDIDO_PRODUCTO PP
        JOIN   PRODUCTO PR ON PR.id_producto = PP.id_producto
        WHERE  PP.id_pedido = p_id ORDER BY PR.nombre;

    PROCEDURE p_recalcular_total(p_id_pedido IN PEDIDO.id_pedido%TYPE) IS
        v_total NUMBER;
    BEGIN
        SELECT NVL(SUM(cantidad * precio_captura), 0) INTO v_total
        FROM   PEDIDO_PRODUCTO WHERE id_pedido = p_id_pedido;
        UPDATE PEDIDO SET valor_subtotal = v_total, valor_total = v_total
        WHERE  id_pedido = p_id_pedido;
    END;

    PROCEDURE insertar(
        p_id_cliente IN  PEDIDO.id_cliente%TYPE,
        p_id_nuevo   OUT PEDIDO.id_pedido%TYPE
    ) IS
        v_id PEDIDO.id_pedido%TYPE;
    BEGIN
        -- RF-CL1: cliente debe existir y estar activo
        IF NOT PKG_CLIENTE.fn_cliente_activo(p_id_cliente) THEN
            RAISE_APPLICATION_ERROR(-20303,
                'Cliente id=' || p_id_cliente || ' no existe o esta inactivo');
        END IF;

        -- Se permiten multiples pedidos activos por cliente (requerido por negocio)
        v_id := SEQ_PEDIDO.NEXTVAL;
        INSERT INTO PEDIDO (id_pedido, id_cliente, ped_estado,
                            valor_subtotal, valor_total, fecha_solicitud)
        VALUES (v_id, p_id_cliente, 'RECIBIDO', 0, 0, SYSDATE);
        p_id_nuevo := v_id;
    END insertar;

    PROCEDURE agregar_producto(
        p_id_pedido   IN PEDIDO_PRODUCTO.id_pedido%TYPE,
        p_id_producto IN PEDIDO_PRODUCTO.id_producto%TYPE,
        p_cantidad    IN PEDIDO_PRODUCTO.cantidad%TYPE
    ) IS
        v_precio PRODUCTO.precio_unitario%TYPE;
        v_disp   PRODUCTO.disponibilidad%TYPE;
        v_estado PEDIDO.ped_estado%TYPE;
    BEGIN
        SAVEPOINT sp_agr_prod;

        SELECT ped_estado INTO v_estado FROM PEDIDO WHERE id_pedido = p_id_pedido;
        IF v_estado <> 'RECIBIDO' THEN
            RAISE_APPLICATION_ERROR(-20304,
                'Solo se pueden agregar productos a pedidos en estado RECIBIDO');
        END IF;

        -- SELECT FOR UPDATE garantiza concurrencia (RN-PD2)
        SELECT precio_unitario, disponibilidad INTO v_precio, v_disp
        FROM   PRODUCTO
        WHERE  id_producto = p_id_producto AND activo = 'S'
        FOR    UPDATE NOWAIT;

        IF v_disp < p_cantidad THEN
            RAISE_APPLICATION_ERROR(-20202,
                'Stock insuficiente. Disponible: ' || v_disp);
        END IF;

        INSERT INTO PEDIDO_PRODUCTO (id_pedido, id_producto, cantidad, precio_captura)
        VALUES (p_id_pedido, p_id_producto, p_cantidad, v_precio);

        PKG_PRODUCTO.ajustar_stock(p_id_producto, -p_cantidad);
        p_recalcular_total(p_id_pedido);

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK TO SAVEPOINT sp_agr_prod;
            RAISE_APPLICATION_ERROR(-20203, 'Producto id=' || p_id_producto || ' no existe o NO_DISPONIBLE');
        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK TO SAVEPOINT sp_agr_prod;
            RAISE_APPLICATION_ERROR(-20305, 'El producto ya está en el pedido');
        WHEN OTHERS THEN
            ROLLBACK TO SAVEPOINT sp_agr_prod; RAISE;
    END agregar_producto;

    PROCEDURE consultar_todos(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        OPEN p_resultado FOR
            SELECT P.id_pedido, C.nombre AS cliente, P.ped_estado,
                   P.valor_total, P.fecha_solicitud
            FROM   PEDIDO P JOIN CLIENTE C ON C.id_cliente = P.id_cliente
            ORDER  BY P.fecha_solicitud DESC;
    END;

    PROCEDURE consultar_por_cliente(
        p_id_cliente IN  PEDIDO.id_cliente%TYPE,
        p_resultado  OUT SYS_REFCURSOR
    ) IS
        -- Cursor B: OPEN / FETCH / WHILE %FOUND / CLOSE (conteo previo)
        CURSOR cur_ped IS
            SELECT id_pedido, ped_estado, valor_total, fecha_solicitud
            FROM   PEDIDO WHERE id_cliente = p_id_cliente
            ORDER  BY fecha_solicitud DESC;
        v_row cur_ped%ROWTYPE;
        v_cnt PLS_INTEGER := 0;
    BEGIN
        IF NOT PKG_CLIENTE.fn_existe_cliente(p_id_cliente) THEN
            RAISE_APPLICATION_ERROR(-20104, 'Cliente id=' || p_id_cliente || ' no existe');
        END IF;
        OPEN cur_ped;
        FETCH cur_ped INTO v_row;
        WHILE cur_ped%FOUND LOOP v_cnt := v_cnt + 1; FETCH cur_ped INTO v_row; END LOOP;
        CLOSE cur_ped;

        OPEN p_resultado FOR
            SELECT P.id_pedido, P.ped_estado, P.valor_subtotal, P.valor_total,
                   P.fecha_solicitud,
                   (SELECT COUNT(*) FROM PEDIDO_PRODUCTO PP WHERE PP.id_pedido = P.id_pedido) AS num_productos
            FROM   PEDIDO P WHERE P.id_cliente = p_id_cliente
            ORDER  BY P.fecha_solicitud DESC;
    EXCEPTION
        WHEN OTHERS THEN
            IF cur_ped%ISOPEN THEN CLOSE cur_ped; END IF; RAISE;
    END consultar_por_cliente;

    PROCEDURE consultar_por_id(
        p_id_pedido IN  PEDIDO.id_pedido%TYPE,
        p_resultado OUT SYS_REFCURSOR
    ) IS
        v_ped PEDIDO%ROWTYPE;
    BEGIN
        SELECT * INTO v_ped FROM PEDIDO WHERE id_pedido = p_id_pedido;
        -- Cursor A — for in sobre líneas del pedido (validación interna)
        FOR lin IN cur_lineas(p_id_pedido) LOOP NULL; END LOOP;
        OPEN p_resultado FOR
            SELECT PP.id_pedido, PR.nombre AS producto,
                   PP.cantidad, PP.precio_captura,
                   PP.cantidad * PP.precio_captura AS subtotal
            FROM   PEDIDO_PRODUCTO PP
            JOIN   PRODUCTO PR ON PR.id_producto = PP.id_producto
            WHERE  PP.id_pedido = p_id_pedido ORDER BY PR.nombre;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20306, 'Pedido id=' || p_id_pedido || ' no existe');
    END consultar_por_id;

    FUNCTION fn_pedido_existe(p_id_pedido IN PEDIDO.id_pedido%TYPE) RETURN BOOLEAN IS
        v_cnt NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_cnt FROM PEDIDO WHERE id_pedido = p_id_pedido;
        RETURN (v_cnt > 0);
    END;

    FUNCTION fn_pedido_estado(p_id_pedido IN PEDIDO.id_pedido%TYPE) RETURN VARCHAR2 IS
        v_estado PEDIDO.ped_estado%TYPE;
    BEGIN
        SELECT ped_estado INTO v_estado FROM PEDIDO WHERE id_pedido = p_id_pedido;
        RETURN v_estado;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN RETURN NULL;
    END;

END PKG_PEDIDO;
/


-- ============================================================================
-- PKG_REPARTIDOR — CRUD repartidores (RF08, RF11)
-- ============================================================================
CREATE OR REPLACE PACKAGE PKG_REPARTIDOR AS

    TYPE t_repartidor_rec IS RECORD (
        id_repartidor    REPARTIDOR.id_repartidor%TYPE,
        nombre           REPARTIDOR.nombre%TYPE,
        telefono         REPARTIDOR.telefono%TYPE,
        estado_laboral   REPARTIDOR.estado_laboral%TYPE,
        estado_operativo REPARTIDOR.estado_operativo%TYPE,
        tipo_vehiculo    REPARTIDOR.tipo_vehiculo%TYPE
    );
    TYPE t_repartidor_tab IS TABLE OF t_repartidor_rec INDEX BY PLS_INTEGER;

    TYPE t_stats_rec IS RECORD (
        id_repartidor  REPARTIDOR.id_repartidor%TYPE,
        nombre         REPARTIDOR.nombre%TYPE,
        total_entregas NUMBER,
        entregadas     NUMBER,
        pct_exito      NUMBER
    );
    TYPE t_stats_tab IS TABLE OF t_stats_rec INDEX BY PLS_INTEGER;

    e_vehiculo_invalido  EXCEPTION;
    e_repartidor_ocupado EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_vehiculo_invalido,  -20401);
    PRAGMA EXCEPTION_INIT(e_repartidor_ocupado, -20402);

    -- RF08: registrar repartidor + cuenta
    PROCEDURE registrar(
        p_nombre         IN  REPARTIDOR.nombre%TYPE,
        p_telefono       IN  REPARTIDOR.telefono%TYPE      DEFAULT NULL,
        p_tipo_vehiculo  IN  REPARTIDOR.tipo_vehiculo%TYPE DEFAULT NULL,
        p_username       IN  CUENTA.username%TYPE,
        p_contrasena     IN  CUENTA.contrasena%TYPE,
        p_id_nuevo       OUT REPARTIDOR.id_repartidor%TYPE
    );

    PROCEDURE actualizar(
        p_id_repartidor IN REPARTIDOR.id_repartidor%TYPE,
        p_nombre        IN REPARTIDOR.nombre%TYPE         DEFAULT NULL,
        p_telefono      IN REPARTIDOR.telefono%TYPE       DEFAULT NULL,
        p_tipo_vehiculo IN REPARTIDOR.tipo_vehiculo%TYPE  DEFAULT NULL
    );

    PROCEDURE consultar_todos(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE consultar_disponibles(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE consultar_por_id(p_id_repartidor IN REPARTIDOR.id_repartidor%TYPE, p_resultado OUT SYS_REFCURSOR);
    PROCEDURE cargar_estadisticas(p_stats OUT t_stats_tab);

    FUNCTION fn_repartidor_disponible(p_id_repartidor IN REPARTIDOR.id_repartidor%TYPE) RETURN BOOLEAN;

END PKG_REPARTIDOR;
/

CREATE OR REPLACE PACKAGE BODY PKG_REPARTIDOR AS

    -- Cursor A — repartidores activos
    CURSOR cur_activos IS
        SELECT id_repartidor, nombre, telefono, estado_laboral,
               estado_operativo, tipo_vehiculo
        FROM   REPARTIDOR WHERE estado_laboral = 'activo' ORDER BY nombre;

    -- Cursor C — parametrizado por estado_operativo
    CURSOR cur_por_estado_op(p_est REPARTIDOR.estado_operativo%TYPE) IS
        SELECT id_repartidor, nombre, telefono, estado_laboral,
               estado_operativo, tipo_vehiculo
        FROM   REPARTIDOR
        WHERE  estado_operativo = p_est AND estado_laboral = 'activo'
        ORDER  BY nombre;

    PROCEDURE p_validar_vehiculo(p_tipo IN VARCHAR2) IS
    BEGIN
        IF p_tipo NOT IN ('Motocicleta','Bicicleta','Automóvil','A pie') THEN
            RAISE_APPLICATION_ERROR(-20401,
                'Tipo de vehículo inválido. Valores: Motocicleta, Bicicleta, Automóvil, A pie');
        END IF;
    END;

    PROCEDURE registrar(
        p_nombre         IN  REPARTIDOR.nombre%TYPE,
        p_telefono       IN  REPARTIDOR.telefono%TYPE      DEFAULT NULL,
        p_tipo_vehiculo  IN  REPARTIDOR.tipo_vehiculo%TYPE DEFAULT NULL,
        p_username       IN  CUENTA.username%TYPE,
        p_contrasena     IN  CUENTA.contrasena%TYPE,
        p_id_nuevo       OUT REPARTIDOR.id_repartidor%TYPE
    ) IS
        v_id_rep REPARTIDOR.id_repartidor%TYPE;
        v_id_cta CUENTA.id_cuenta%TYPE;
    BEGIN
        IF TRIM(p_nombre) IS NULL THEN RAISE VALUE_ERROR; END IF;
        IF p_tipo_vehiculo IS NOT NULL THEN p_validar_vehiculo(p_tipo_vehiculo); END IF;
        IF PKG_CUENTA.fn_username_existe(p_username) THEN
            RAISE_APPLICATION_ERROR(-20403, 'El username ya está en uso');
        END IF;

        -- TRANSACCIÓN: Registro atómico REPARTIDOR + CUENTA
        -- Regla de negocio: si falla la cuenta, el repartidor no debe quedar sin acceso
        SAVEPOINT sp_registrar_repartidor;

        v_id_rep := SEQ_REPARTIDOR.NEXTVAL;
        INSERT INTO REPARTIDOR (id_repartidor, nombre, telefono, estado_laboral,
                                estado_operativo, tipo_vehiculo, fecha_ingreso)
        VALUES (v_id_rep, TRIM(p_nombre), p_telefono, 'activo',
                'DISPONIBLE', p_tipo_vehiculo, SYSDATE);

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

    PROCEDURE actualizar(
        p_id_repartidor IN REPARTIDOR.id_repartidor%TYPE,
        p_nombre        IN REPARTIDOR.nombre%TYPE         DEFAULT NULL,
        p_telefono      IN REPARTIDOR.telefono%TYPE       DEFAULT NULL,
        p_tipo_vehiculo IN REPARTIDOR.tipo_vehiculo%TYPE  DEFAULT NULL
    ) IS
        v_dummy NUMBER;
    BEGIN
        SELECT id_repartidor INTO v_dummy FROM REPARTIDOR
        WHERE  id_repartidor = p_id_repartidor FOR UPDATE NOWAIT;
        IF p_tipo_vehiculo IS NOT NULL THEN p_validar_vehiculo(p_tipo_vehiculo); END IF;
        UPDATE REPARTIDOR
        SET    nombre        = NVL(TRIM(p_nombre),  nombre),
               telefono      = NVL(p_telefono,      telefono),
               tipo_vehiculo = NVL(p_tipo_vehiculo, tipo_vehiculo)
        WHERE  id_repartidor = p_id_repartidor;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20405, 'Repartidor id=' || p_id_repartidor || ' no existe');
    END actualizar;

    PROCEDURE consultar_todos(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        OPEN p_resultado FOR
            SELECT id_repartidor, nombre, telefono, estado_laboral,
                   estado_operativo, tipo_vehiculo FROM REPARTIDOR ORDER BY nombre;
    END;

    PROCEDURE consultar_disponibles(p_resultado OUT SYS_REFCURSOR) IS
        v_rec cur_por_estado_op%ROWTYPE;
    BEGIN
        -- Cursor C parametrizado: repartidores DISPONIBLES
        OPEN cur_por_estado_op('DISPONIBLE');
        FETCH cur_por_estado_op INTO v_rec;
        CLOSE cur_por_estado_op;

        OPEN p_resultado FOR
            SELECT id_repartidor, nombre, telefono, tipo_vehiculo
            FROM   REPARTIDOR
            WHERE  estado_operativo = 'DISPONIBLE' AND estado_laboral = 'activo'
            ORDER  BY nombre;
    EXCEPTION
        WHEN OTHERS THEN
            IF cur_por_estado_op%ISOPEN THEN CLOSE cur_por_estado_op; END IF; RAISE;
    END consultar_disponibles;

    PROCEDURE consultar_por_id(
        p_id_repartidor IN  REPARTIDOR.id_repartidor%TYPE,
        p_resultado     OUT SYS_REFCURSOR
    ) IS
        v_dummy NUMBER;
    BEGIN
        SELECT id_repartidor INTO v_dummy FROM REPARTIDOR WHERE id_repartidor = p_id_repartidor;
        OPEN p_resultado FOR
            SELECT R.id_repartidor, R.nombre, R.telefono,
                   R.estado_laboral, R.estado_operativo, R.tipo_vehiculo,
                   COUNT(E.id_entrega) AS total_entregas
            FROM   REPARTIDOR R LEFT JOIN ENTREGA E ON E.id_repartidor = R.id_repartidor
            WHERE  R.id_repartidor = p_id_repartidor
            GROUP  BY R.id_repartidor, R.nombre, R.telefono,
                      R.estado_laboral, R.estado_operativo, R.tipo_vehiculo;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20405, 'Repartidor id=' || p_id_repartidor || ' no existe');
    END consultar_por_id;

    PROCEDURE cargar_estadisticas(p_stats OUT t_stats_tab) IS
        v_tab t_stats_tab;
        i     PLS_INTEGER := 0;
    BEGIN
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

    FUNCTION fn_repartidor_disponible(p_id_repartidor IN REPARTIDOR.id_repartidor%TYPE) RETURN BOOLEAN IS
        v_est REPARTIDOR.estado_operativo%TYPE;
        v_lab REPARTIDOR.estado_laboral%TYPE;
    BEGIN
        SELECT estado_operativo, estado_laboral INTO v_est, v_lab
        FROM   REPARTIDOR WHERE id_repartidor = p_id_repartidor;
        RETURN (v_est = 'DISPONIBLE' AND v_lab = 'activo');
    EXCEPTION
        WHEN NO_DATA_FOUND THEN RETURN FALSE;
    END;

END PKG_REPARTIDOR;
/


-- ============================================================================
-- PKG_ENTREGA — asignación y seguimiento de entregas (RF09, RF10, RF11, RF12)
-- ============================================================================
CREATE OR REPLACE PACKAGE PKG_ENTREGA AS

    TYPE t_entrega_rec IS RECORD (
        id_entrega    ENTREGA.id_entrega%TYPE,
        id_pedido     ENTREGA.id_pedido%TYPE,
        id_repartidor ENTREGA.id_repartidor%TYPE,
        ent_estado    ENTREGA.ent_estado%TYPE,
        fecha_asignacion ENTREGA.fecha_asignacion%TYPE,
        fecha_entrega    ENTREGA.fecha_entrega%TYPE
    );

    e_pago_no_confirmado  EXCEPTION;
    e_repartidor_ocupado  EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_pago_no_confirmado, -20501);
    PRAGMA EXCEPTION_INIT(e_repartidor_ocupado, -20502);

    -- RF09: registrar pago (administrador marca PAGADO)
    PROCEDURE registrar_pago(
        p_id_pedido IN PEDIDO.id_pedido%TYPE,
        p_monto     IN PAGO.monto%TYPE,
        p_id_nuevo  OUT PAGO.id_pago%TYPE
    );

    PROCEDURE marcar_pagado(p_id_pago IN PAGO.id_pago%TYPE);

    -- RF10: asignar repartidor + crear entrega
    PROCEDURE asignar_repartidor(
        p_id_pedido     IN  PEDIDO.id_pedido%TYPE,
        p_id_repartidor IN  REPARTIDOR.id_repartidor%TYPE,
        p_id_direccion  IN  DIRECCION_ENTREGA.id_direccion%TYPE,
        p_id_nuevo      OUT ENTREGA.id_entrega%TYPE
    );

    -- RF11: consultar pedidos asignados al repartidor
    PROCEDURE consultar_por_repartidor(
        p_id_repartidor IN  REPARTIDOR.id_repartidor%TYPE,
        p_resultado     OUT SYS_REFCURSOR
    );

    -- RF12: repartidor marca entregado
    PROCEDURE marcar_entregado(
        p_id_entrega  IN ENTREGA.id_entrega%TYPE,
        p_observacion IN ENTREGA.observaciones%TYPE DEFAULT NULL
    );

    PROCEDURE consultar_todos(p_resultado OUT SYS_REFCURSOR);
    PROCEDURE consultar_pendientes_admin(p_resultado OUT SYS_REFCURSOR);

END PKG_ENTREGA;
/

CREATE OR REPLACE PACKAGE BODY PKG_ENTREGA AS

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

    -- RF09: Registrar pago (crea registro en PAGO en estado PENDIENTE)
    PROCEDURE registrar_pago(
        p_id_pedido IN PEDIDO.id_pedido%TYPE,
        p_monto     IN PAGO.monto%TYPE,
        p_id_nuevo  OUT PAGO.id_pago%TYPE
    ) IS
        v_id   PAGO.id_pago%TYPE;
        v_cnt  NUMBER;
    BEGIN
        IF NOT PKG_PEDIDO.fn_pedido_existe(p_id_pedido) THEN
            RAISE_APPLICATION_ERROR(-20503, 'Pedido id=' || p_id_pedido || ' no existe');
        END IF;
        SELECT COUNT(*) INTO v_cnt FROM PAGO WHERE id_pedido = p_id_pedido;
        IF v_cnt > 0 THEN
            RAISE_APPLICATION_ERROR(-20504,
                'El pedido id=' || p_id_pedido || ' ya tiene un pago registrado');
        END IF;
        IF p_monto <= 0 THEN
            RAISE_APPLICATION_ERROR(-20505, 'El monto del pago debe ser mayor que cero');
        END IF;
        v_id := SEQ_PAGO.NEXTVAL;
        INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago)
        VALUES (v_id, p_id_pedido, p_monto, 'PENDIENTE', SYSDATE);
        p_id_nuevo := v_id;
    END registrar_pago;

    -- RF09: Administrador confirma el pago
    PROCEDURE marcar_pagado(p_id_pago IN PAGO.id_pago%TYPE) IS
        v_estado PAGO.estado_pago%TYPE;
    BEGIN
        SELECT estado_pago INTO v_estado FROM PAGO WHERE id_pago = p_id_pago
        FOR    UPDATE NOWAIT;
        IF v_estado = 'PAGADO' THEN
            RAISE_APPLICATION_ERROR(-20506, 'El pago ya está confirmado');
        END IF;
        UPDATE PAGO SET estado_pago = 'PAGADO', fecha_pago = SYSDATE
        WHERE  id_pago = p_id_pago;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20507, 'Pago id=' || p_id_pago || ' no existe');
    END marcar_pagado;

    -- RF10: Asignar repartidor + crear entrega
    -- [FIX aplicado] Verifica pago PAGADO, cambia pedido a EN_CAMINO,
    --                cambia repartidor a OCUPADO
    PROCEDURE asignar_repartidor(
        p_id_pedido     IN  PEDIDO.id_pedido%TYPE,
        p_id_repartidor IN  REPARTIDOR.id_repartidor%TYPE,
        p_id_direccion  IN  DIRECCION_ENTREGA.id_direccion%TYPE,
        p_id_nuevo      OUT ENTREGA.id_entrega%TYPE
    ) IS
        v_id         ENTREGA.id_entrega%TYPE;
        v_estado_ped PEDIDO.ped_estado%TYPE;
        v_estado_pago PAGO.estado_pago%TYPE;
    BEGIN
        -- TRANSACCIÓN: Asignación atómica — INSERT ENTREGA + UPDATE PEDIDO + UPDATE REPARTIDOR
        -- Regla de negocio: si cualquier paso falla, ningún estado debe cambiar parcialmente
        SAVEPOINT sp_asignar_repartidor;

        -- Verificar estado del pedido
        SELECT ped_estado INTO v_estado_ped FROM PEDIDO WHERE id_pedido = p_id_pedido;
        IF v_estado_ped <> 'RECIBIDO' THEN
            RAISE_APPLICATION_ERROR(-20508,
                'El pedido debe estar en estado RECIBIDO para asignar repartidor. Estado actual: '
                || v_estado_ped);
        END IF;

        -- Verificar pago confirmado (HU10-CA06)
        SELECT estado_pago INTO v_estado_pago FROM PAGO WHERE id_pedido = p_id_pedido;
        IF v_estado_pago <> 'PAGADO' THEN
            RAISE_APPLICATION_ERROR(-20501,
                'El pago del pedido no está confirmado. Estado: ' || v_estado_pago);
        END IF;

        -- Verificar repartidor disponible (HU10-CA01, CA05)
        IF NOT PKG_REPARTIDOR.fn_repartidor_disponible(p_id_repartidor) THEN
            RAISE_APPLICATION_ERROR(-20502,
                'El repartidor id=' || p_id_repartidor || ' no está DISPONIBLE');
        END IF;

        v_id := SEQ_ENTREGA.NEXTVAL;
        INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion,
                             ent_estado, fecha_asignacion)
        VALUES (v_id, p_id_pedido, p_id_repartidor, p_id_direccion,
                'EN_CAMINO', SYSDATE);

        -- [FIX] Pedido pasa a EN_CAMINO (HU10-CA02)
        UPDATE PEDIDO SET ped_estado = 'EN_CAMINO' WHERE id_pedido = p_id_pedido;

        -- [FIX] Repartidor pasa a OCUPADO (HU10-CA03)
        UPDATE REPARTIDOR SET estado_operativo = 'OCUPADO'
        WHERE  id_repartidor = p_id_repartidor;

        p_id_nuevo := v_id;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK TO SAVEPOINT sp_asignar_repartidor;
            RAISE_APPLICATION_ERROR(-20509,
                'Pedido id=' || p_id_pedido || ' no tiene pago registrado');
        WHEN OTHERS THEN
            ROLLBACK TO SAVEPOINT sp_asignar_repartidor;
            RAISE;
    END asignar_repartidor;

    -- RF11: Consultar pedidos asignados al repartidor — Cursor C
    PROCEDURE consultar_por_repartidor(
        p_id_repartidor IN  REPARTIDOR.id_repartidor%TYPE,
        p_resultado     OUT SYS_REFCURSOR
    ) IS
        v_rec cur_por_rep%ROWTYPE;
    BEGIN
        OPEN cur_por_rep(p_id_repartidor);
        FETCH cur_por_rep INTO v_rec;
        CLOSE cur_por_rep;

        OPEN p_resultado FOR
            SELECT E.id_entrega, E.id_pedido,
                   C.nombre AS cliente, C.telefono,
                   D.calle || ', ' || NVL(D.barrio,'')||', '|| D.ciudad AS direccion,
                   E.ent_estado, E.fecha_asignacion, E.fecha_entrega,
                   P.valor_total,
                   (SELECT LISTAGG(PR.nombre || ' x' || PP.cantidad, ', ')
                            WITHIN GROUP (ORDER BY PR.nombre)
                    FROM   PEDIDO_PRODUCTO PP
                    JOIN   PRODUCTO PR ON PR.id_producto = PP.id_producto
                    WHERE  PP.id_pedido = E.id_pedido) AS productos
            FROM   ENTREGA E
            JOIN   PEDIDO            P  ON P.id_pedido    = E.id_pedido
            JOIN   CLIENTE           C  ON C.id_cliente   = P.id_cliente
            LEFT JOIN DIRECCION_ENTREGA D ON D.id_direccion = E.id_direccion
            WHERE  E.id_repartidor = p_id_repartidor
            AND    E.ent_estado IN ('EN_CAMINO','ENTREGADO')   -- HU11-CA05
            ORDER  BY E.fecha_asignacion DESC;
    EXCEPTION
        WHEN OTHERS THEN
            IF cur_por_rep%ISOPEN THEN CLOSE cur_por_rep; END IF; RAISE;
    END consultar_por_repartidor;

    -- RF12: Marcar como entregado + liberar repartidor
    PROCEDURE marcar_entregado(
        p_id_entrega  IN ENTREGA.id_entrega%TYPE,
        p_observacion IN ENTREGA.observaciones%TYPE DEFAULT NULL
    ) IS
        v_ent ENTREGA%ROWTYPE;
        v_estado_pago PAGO.estado_pago%TYPE;
    BEGIN
        SELECT * INTO v_ent FROM ENTREGA WHERE id_entrega = p_id_entrega
        FOR    UPDATE NOWAIT;

        IF v_ent.ent_estado <> 'EN_CAMINO' THEN
            RAISE_APPLICATION_ERROR(-20510,
                'Solo se puede marcar ENTREGADO una entrega EN_CAMINO. Estado: ' || v_ent.ent_estado);
        END IF;

        -- HU12-CA07: verificar pago antes de marcar entregado
        SELECT estado_pago INTO v_estado_pago FROM PAGO WHERE id_pedido = v_ent.id_pedido;
        IF v_estado_pago <> 'PAGADO' THEN
            RAISE_APPLICATION_ERROR(-20501,
                'El pago del pedido no está confirmado');
        END IF;

        -- Actualizar entrega
        UPDATE ENTREGA
        SET    ent_estado    = 'ENTREGADO',
               fecha_entrega = SYSDATE,
               observaciones = NVL(p_observacion, observaciones)
        WHERE  id_entrega = p_id_entrega;

        -- Actualizar pedido
        UPDATE PEDIDO SET ped_estado = 'ENTREGADO' WHERE id_pedido = v_ent.id_pedido;

        -- [FIX] Liberar repartidor (HU12-CA03)
        UPDATE REPARTIDOR SET estado_operativo = 'DISPONIBLE'
        WHERE  id_repartidor = v_ent.id_repartidor;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20511, 'Entrega id=' || p_id_entrega || ' no existe o sin pago');
    END marcar_entregado;

    PROCEDURE consultar_todos(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        OPEN p_resultado FOR
            SELECT E.id_entrega, E.id_pedido, R.nombre AS repartidor,
                   C.nombre AS cliente, E.ent_estado,
                   E.fecha_asignacion, E.fecha_entrega
            FROM   ENTREGA E
            LEFT JOIN REPARTIDOR R ON R.id_repartidor = E.id_repartidor
            JOIN   PEDIDO P ON P.id_pedido = E.id_pedido
            JOIN   CLIENTE C ON C.id_cliente = P.id_cliente
            ORDER  BY E.fecha_asignacion DESC;
    END;

    PROCEDURE consultar_pendientes_admin(p_resultado OUT SYS_REFCURSOR) IS
    BEGIN
        -- Panel del administrador: pedidos RECIBIDOS (sin asignar) con pago PAGADO
        OPEN p_resultado FOR
            SELECT P.id_pedido, C.nombre AS cliente, C.telefono,
                   P.valor_total, PA.estado_pago, P.fecha_solicitud
            FROM   PEDIDO  P
            JOIN   CLIENTE C  ON C.id_cliente = P.id_cliente
            LEFT JOIN PAGO PA ON PA.id_pedido = P.id_pedido
            WHERE  P.ped_estado = 'RECIBIDO'
            ORDER  BY P.fecha_solicitud;
    END;

END PKG_ENTREGA;
/
