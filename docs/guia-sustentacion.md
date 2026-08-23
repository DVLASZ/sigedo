# Guía de Sustentación — SIGEDO
## Orden de lectura y preparación para la defensa del proyecto

**FastDelivery S.A. · Mayo 2026**  
**Equipo:** Edward · Ivan · Duvan · Laura · Sindy

---

## ¿Para qué sirve este archivo?

Este documento tiene dos propósitos:

1. **Decirte exactamente en qué orden leer los archivos de documentación** para entender el proyecto desde cero, sin tener que abrir el código.
2. **Prepararte para las preguntas del docente** — el tipo de preguntas que hacen en una sustentación técnica y dónde encontrar la respuesta exacta.

> **Regla de oro:** Si el docente pregunta algo y no recuerdas la respuesta, no improvises. Di la sección del documento donde está y abrela. La documentación fue diseñada precisamente para que no tengas que memorizar el código.

---

## Orden de lectura recomendado

Lee los archivos en este orden. Cada uno construye sobre el anterior.

---

### 📘 LECTURA 1 — `docs/srs.md`
**Tiempo estimado: 60–90 minutos**  
**Propósito: Entender QUÉ hace el sistema y POR QUÉ está construido así**

Es el documento más completo. Contiene todo: qué hace cada módulo, qué reglas de negocio existen, cómo fluye un pedido de inicio a fin, quién hace qué, y qué errores puede lanzar Oracle.

**Lo que debes poder responder después de leerlo:**
- ¿Qué hace SIGEDO y a quién sirve?
- ¿Cuáles son los tres roles del sistema?
- ¿Cuál es el flujo completo de un domicilio?
- ¿Por qué el pago se confirma automáticamente?
- ¿Por qué el administrador no escoge la dirección de entrega?
- ¿Cuáles son las 12 reglas de negocio (BR-01 a BR-12)?

---

### 📗 LECTURA 2 — `docs/arquitectura.md`
**Tiempo estimado: 30–45 minutos**  
**Propósito: Entender CÓMO está construido técnicamente**

Explica la arquitectura en capas (Controller → Service → DAO → Oracle), los flujos técnicos de pago y asignación en código, el sistema de sesiones, los interceptores, y la advertencia crítica sobre los scripts de Thymeleaf.

**Lo que debes poder responder después de leerlo:**
- ¿Qué tecnologías usa el proyecto y en qué versión?
- ¿Qué hace cada capa (Controller, Service, DAO)?
- ¿Cómo funciona el control de acceso por rol?
- ¿Qué pasa exactamente cuando un cliente paga?

---

### 📙 LECTURA 3 — `docs/estructura-proyecto.md`
**Tiempo estimado: 45–60 minutos**  
**Propósito: Saber DÓNDE está cada cosa en el código**

Muestra el árbol completo de archivos, la firma de cada método Java en cada capa, y qué hace cada plantilla HTML. Es el mapa del proyecto.

**Lo que debes poder responder después de leerlo:**
- ¿Dónde está la clase que maneja el login?
- ¿Qué método del Service registra un pago?
- ¿Qué DTO usa el formulario de asignación de repartidor?
- ¿Dónde está la plantilla que muestra el catálogo?

---

### 📕 LECTURA 4 — `docs/procedimientos-oracle.md`
**Tiempo estimado: 30 minutos**  
**Propósito: Entender cómo Java llama a Oracle**

Muestra el patrón exacto de CallableStatement para cada tipo de procedimiento (sin retorno, con cursor, con OUT numérico), la firma de cada SP, y las notas sobre casos especiales como la fecha de ingreso de repartidores.

**Lo que debes poder responder después de leerlo:**
- ¿Cómo se llama un procedimiento que retorna un cursor?
- ¿Cómo se obtiene un ID generado por Oracle desde Java?
- ¿Por qué `consultar_todos` de repartidores no usa el paquete?

---

### 🔶 LECTURA 5 — `docs/db-oracle-explicado.md` ← ÉNFASIS DEL DOCENTE
**Tiempo estimado: 60–90 minutos**  
**Propósito: Demostrar dominio de los objetos Oracle — el punto más exigido en BD 2**

Este archivo responde exactamente lo que el docente de Bases de Datos pide: cómo, dónde y por qué se usa cada objeto Oracle en el proyecto. Cubre en detalle con código real:

| Objeto | Lo que verás |
|--------|-------------|
| **5 Triggers** | Evento exacto, lógica completa, por qué en BD y no en Java, conexión con la app |
| **Tipos RECORD** | Los 7 tipos `t_xxx_rec`, sus campos con `%TYPE`, dónde se usan |
| **TABLE OF RECORD** | `t_producto_tab`, `t_stats_tab`, cómo se llenan y pasan como OUT |
| **3 Patrones de cursor** | Patrón A (FOR IN), B (OPEN/FETCH/WHILE), C (parametrizado) — código real |
| **SAVEPOINT** | Los 5 procedimientos que los usan, por qué no usar ROLLBACK completo |
| **SELECT FOR UPDATE NOWAIT** | Los 6 usos, el escenario de concurrencia que previene |
| **%ROWTYPE** | Los 4 usos reales en tabla y cursor |
| **PRAGMA EXCEPTION_INIT** | Cómo se declara, cómo viaja hasta Java |
| **Llamadas entre paquetes** | Mapa completo de dependencias inter-paquete |
| **LISTAGG** | En `PKG_ENTREGA.consultar_por_repartidor`, por qué en Oracle y no en Java |
| **COMPOUND TRIGGER** | Solución a ORA-04091, estructura interna |

**Lo que debes poder responder después de leerlo:**
- ¿Por qué TRG_PEDIDO_TOTAL es un COMPOUND TRIGGER y no un trigger normal?
- ¿Qué es un tipo RECORD y por qué usar `%TYPE` en sus campos?
- ¿Cuál es la diferencia entre los tres patrones de cursor del proyecto?
- ¿Por qué se usa SAVEPOINT en lugar de ROLLBACK en PKG_CLIENTE.registrar?
- ¿Qué problema previene SELECT FOR UPDATE NOWAIT?
- ¿Cómo llama PKG_PEDIDO al stock de PKG_PRODUCTO? ¿Qué ocurre en cadena?

> **Atención:** Este archivo también tiene la sección "Preguntas frecuentes del docente"
> con respuestas listas para las preguntas de mayor dificultad técnica.

---

### 📒 LECTURA 6 — `docs/configuracion-bd.md`
**Tiempo estimado: 15 minutos**  
**Propósito: Entender el esquema Oracle y cómo configurarlo**

Explica el orden de ejecución de los scripts SQL, cómo verificar que la BD quedó bien configurada, las 11 tablas del esquema, y las cuentas de prueba seed.

---

### 📓 LECTURA 7 — `docs/manual-usuario.md`
**Tiempo estimado: 20 minutos**  
**Propósito: Conocer la experiencia del usuario final**

Describe lo que ve y hace cada rol en la pantalla. Útil para la demo en vivo durante la sustentación.

---

### 📔 LECTURA 8 — `docs/guia-inicio-rapido.md`
**Tiempo estimado: 10 minutos**  
**Propósito: Levantar el proyecto en cualquier máquina**

Si el docente pide ejecutar el proyecto durante la sustentación, este archivo te dice exactamente qué hacer paso a paso.

---

### 📃 LECTURA 9 — `docs/convenciones.md`
**Tiempo estimado: 15 minutos**  
**Propósito: Explicar las decisiones de nomenclatura y estilo del código**

Útil si el docente pregunta por qué los métodos se llaman de cierta forma, por qué se usa BigDecimal, o por qué los scripts están dentro de `<main>`.

---

## Mapa de ubicación del código — "¿Dónde está X?"

Esta sección responde directamente la pregunta del docente: *"¿Dónde está ese método/clase/archivo?"*

### Clases Java — ubicación exacta

| ¿Qué busco? | Archivo |
|-------------|---------|
| Clase principal que arranca la app | `src/main/java/com/sigedo/sigedo/SigedoApplication.java` |
| Configuración del JdbcTemplate | `src/.../config/DatabaseConfig.java` |
| Registro de interceptores | `src/.../config/WebConfig.java` |
| Control de sesión y roles | `src/.../interceptor/AuthInterceptor.java` |
| Modelo del usuario en sesión | `src/.../model/Cuenta.java` |
| Modelo con fecha de ingreso | `src/.../model/Repartidor.java` |
| DTO con solo 2 campos (sin dirección) | `src/.../model/dto/EntregaAsignacionForm.java` |
| DTO con campo ciudad | `src/.../model/dto/RegistroClienteRequest.java` |
| Login / logout | `src/.../controller/AuthController.java` |
| Dashboard admin + reportes | `src/.../controller/AdminController.java` |
| Catálogo de productos | `src/.../controller/CatalogoController.java` |
| Crear pedido / pagar | `src/.../controller/PedidoController.java` |
| CRUD de productos | `src/.../controller/ProductoController.java` |
| CRUD de repartidores | `src/.../controller/RepartidorController.java` |
| Asignar repartidor / mis entregas | `src/.../controller/EntregaController.java` |
| Llamadas a PKG_CUENTA | `src/.../dao/AuthDao.java` |
| Llamadas a PKG_CLIENTE | `src/.../dao/ClienteDao.java` |
| Llamadas a PKG_REPARTIDOR + query directa fecha | `src/.../dao/RepartidorDao.java` |
| Llamadas a PKG_PEDIDO | `src/.../dao/PedidoDao.java` |
| Llamadas a PKG_ENTREGA + UPDATE PAGO | `src/.../dao/EntregaDao.java` |
| Llamadas a PKG_PRODUCTO | `src/.../dao/ProductoDao.java` |
| Consulta DIRECCION_ENTREGA | `src/.../dao/DireccionDao.java` |
| Consulta DOMINIO_TIPO_VEHICULO | `src/.../dao/DominioDao.java` |
| Validación monto exacto de pago | `src/.../service/EntregaService.java` — método `registrarPago()` |
| Auto-selección de dirección | `src/.../service/EntregaService.java` — método `asignarRepartidor()` |
| Creación atómica cliente + dirección | `src/.../service/ClienteService.java` — método `registrar()` anotado con `@Transactional` |
| Lista de repartidores con fecha | `src/.../service/RepartidorService.java` — método `listarConFecha()` |

### Plantillas HTML — ubicación exacta

| ¿Qué busco? | Archivo |
|-------------|---------|
| Layout base (navbar + Bootstrap) | `src/main/resources/templates/layout/master.html` |
| Pantalla de login | `src/main/resources/templates/auth/login.html` |
| Formulario de registro (6 campos) | `src/main/resources/templates/auth/registro.html` |
| Catálogo de productos (grilla de tarjetas) | `src/main/resources/templates/catalogo/index.html` |
| Nuevo pedido (tabla checkbox+cantidad) | `src/main/resources/templates/pedido/nuevo.html` |
| Historial de pedidos del cliente | `src/main/resources/templates/pedido/historial.html` |
| Detalle de pedido (3 tarjetas) | `src/main/resources/templates/pedido/detalle.html` |
| Formulario de pago exacto | `src/main/resources/templates/pedido/pago-form.html` |
| Dashboard admin (KPIs + tabla) | `src/main/resources/templates/admin/dashboard.html` |
| Lista y CRUD de productos | `src/main/resources/templates/admin/productos.html` |
| Lista de repartidores con fecha | `src/main/resources/templates/admin/repartidores.html` |
| Lista de entregas (sin "Confirmar pago") | `src/main/resources/templates/admin/entregas.html` |
| Asignación repartidor (2 campos) | `src/main/resources/templates/admin/entrega-asignar.html` |
| Gráficos de reportes (Chart.js) | `src/main/resources/templates/admin/reporte-graficos.html` |
| Mis entregas (repartidor + acordeón) | `src/main/resources/templates/repartidor/mis-entregas.html` |
| Página de error (standalone) | `src/main/resources/templates/error/error.html` |

### Archivos de configuración y recursos

| ¿Qué busco? | Archivo |
|-------------|---------|
| URL de Oracle, puerto, usuario | `src/main/resources/application.yaml` |
| Variables CSS, badges de estado | `src/main/resources/static/css/styles.css` |
| Dependencias Maven (Spring Boot, ojdbc11) | `pom.xml` (raíz del proyecto) |
| Scripts SQL de la base de datos | `docs/db/FD_00_Setup.sql` a `FD_06_Permisos.sql` |

---

## Preguntas frecuentes en sustentación — con respuestas

Esta sección cubre el tipo de preguntas que hacen los docentes en una sustentación técnica. Está dividida por tema.

---

### BLOQUE 1 — Arquitectura y tecnología

**P: ¿Qué patrón arquitectónico usa el proyecto?**  
R: MVC (Model-View-Controller) con tres capas adicionales: Controller recibe la petición HTTP, Service coordina la lógica, DAO accede a Oracle vía JdbcTemplate. El modelo de datos vive en Oracle.

**P: ¿Por qué no usaron JPA/Hibernate?**  
R: El proyecto exige llamar directamente los procedimientos almacenados Oracle (PL/SQL). JPA no tiene soporte nativo para SYS_REFCURSOR ni para CallableStatement con múltiples parámetros OUT de Oracle. Se usa JdbcTemplate porque permite llamar `{call PKG_PEDIDO.insertar(?,?)}` y registrar parámetros OUT con `Types.NUMERIC` y `OracleTypes.CURSOR`.

**P: ¿Por qué no usaron Spring Security?**  
R: El proyecto es académico y se optó por un `HandlerInterceptor` manual que verifica la sesión y el rol en cada petición. Se implementó en `AuthInterceptor.java`. El interceptor está registrado en `WebConfig.java`.

**P: ¿Qué versión de Spring Boot usan?**  
R: Spring Boot 4.0.6 con Java 21 LTS.

**P: ¿Qué es Thymeleaf y cómo lo usan?**  
R: Es el motor de plantillas HTML del lado del servidor. El servidor genera el HTML completo y lo envía al navegador (SSR). Se usa `th:text`, `th:each`, `th:if`, `th:action`, `th:field`. Las variables del modelo se acceden con `${variable}`.

**P: ¿Cómo funciona el pool de conexiones?**  
R: HikariCP (incluido en Spring Boot) gestiona un pool de hasta 10 conexiones a Oracle. Se configura en `application.yaml`. El bean `JdbcTemplate` se declara en `DatabaseConfig.java` y Spring lo inyecta donde sea necesario con `@Autowired`.

---

### BLOQUE 2 — Base de datos Oracle

**P: ¿Cuántas tablas tiene el esquema y cuáles son?**  
R: 11 tablas: CLIENTE, REPARTIDOR, PRODUCTO, CUENTA, DOMINIO_TIPO_VEHICULO, PEDIDO, PEDIDO_PRODUCTO, PAGO, ENTREGA, DIRECCION_ENTREGA, LOG_STOCK_ALERTA. Ver sección 18 del SRS.

**P: ¿Cuántos paquetes PL/SQL tiene el proyecto?**  
R: 6 paquetes: PKG_CUENTA, PKG_CLIENTE, PKG_PRODUCTO, PKG_PEDIDO, PKG_REPARTIDOR, PKG_ENTREGA.

**P: ¿Cuántos triggers tiene y qué hace cada uno?**  
R: 5 triggers:
- `TRG_PEDIDO_TOTAL` — COMPOUND TRIGGER que recalcula `valor_total` del PEDIDO cada vez que se modifica PEDIDO_PRODUCTO; usa un tipo interno `t_ids` para evitar ORA-04091 (tabla mutante)
- `TRG_STOCK_MINIMO` — clasifica el stock en SIN_STOCK / CRITICO / NORMAL; desactiva el producto si llega a 0, lo reactiva si sube, e inserta en LOG_STOCK_ALERTA en los dos primeros casos
- `TRG_ENTREGA_ESTADO` — cuando una entrega cambia a ENTREGADO, pasa el PEDIDO a ENTREGADO y el REPARTIDOR a DISPONIBLE; cuando se CANCELA, propaga la cancelación y libera al repartidor
- `TRG_AUDITORIA_CLIENTE` — emite a DBMS_OUTPUT un log de auditoría cuando cambian campos sensibles del cliente (cli_estado, nombre, correo, teléfono); usa `USER` para registrar qué usuario de BD hizo el cambio
- `TRG_CUENTA_BAJA` — cuando una CUENTA se desactiva (`activa: 'S'→'N'`), propaga la baja al CLIENTE o REPARTIDOR asociado; la reactivación NO es automática (requiere acción del admin)

**P: ¿Qué es SYS_REFCURSOR y cómo lo manejan desde Java?**  
R: Es el tipo Oracle para retornar un conjunto de filas desde un procedimiento almacenado. Desde Java se registra como parámetro OUT con `cs.registerOutParameter(n, OracleTypes.CURSOR)` y se obtiene como `(ResultSet) cs.getObject(n)`. Luego se itera con `while(rs.next())`.

**P: ¿Por qué el campo se llama `activa` y no `activo` en DIRECCION_ENTREGA?**  
R: Porque Oracle distingue el nombre exacto de la columna. La columna fue creada en el DDL como `activa` (femenino, concordando con "dirección"). Si en Java se usa `rs.getString("activo")`, Oracle lanza ORA-00904: invalid identifier. Ver sección 18.2 del SRS.

**P: ¿Cómo se genera el valor_total del pedido?**  
R: Automáticamente mediante el trigger `TRG_PEDIDO_TOTAL`. Cada vez que se inserta una fila en PEDIDO_PRODUCTO, el trigger recalcula `valor_total = SUM(cantidad × precio_captura)` para ese pedido y actualiza la columna en PEDIDO.

**P: ¿Por qué `PKG_REPARTIDOR.consultar_todos` no retorna la fecha de ingreso?**  
R: Porque el cursor del procedimiento almacenado no la incluye en su SELECT. Para resolverlo sin modificar el paquete PL/SQL, se creó el método `listarTodosConFecha()` en `RepartidorDao.java` que ejecuta una query directa: `SELECT id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo, fecha_ingreso FROM REPARTIDOR ORDER BY nombre`.

---

### BLOQUE 2B — Base de Datos: Objetos Avanzados ← ÉNFASIS DEL DOCENTE BD 2

> Estas preguntas cubren específicamente el uso de triggers, RECORDs, cursores y control
> de transacciones en PL/SQL. El docente de Bases de Datos pone especial énfasis en este bloque.
> Para todas las respuestas con código, ver `docs/db-oracle-explicado.md`.

**P: ¿Por qué TRG_PEDIDO_TOTAL es un COMPOUND TRIGGER y no un trigger FOR EACH ROW normal?**  
R: Un trigger FOR EACH ROW que intente hacer SELECT o UPDATE sobre PEDIDO mientras se modifica PEDIDO_PRODUCTO causaría ORA-04091 (tabla mutante). El COMPOUND TRIGGER divide el trabajo en dos fases: AFTER EACH ROW solo guarda el `id_pedido` en una colección interna `TYPE t_ids IS TABLE OF ... INDEX BY PLS_INTEGER`, y AFTER STATEMENT recalcula el total cuando el DML original ya terminó y la tabla ya no está mutante.

**P: ¿Qué es un tipo RECORD en PL/SQL y dónde se usa en este proyecto?**  
R: Es una estructura que agrupa campos relacionados en una sola variable, similar a un DTO de Java. Hay 7 tipos RECORD definidos en los SPECs de los paquetes: `t_cuenta_rec`, `t_cliente_rec`, `t_producto_rec`, `t_linea_rec`, `t_repartidor_rec`, `t_stats_rec`, `t_entrega_rec`. Todos sus campos usan `%TYPE` (p. ej. `id_cliente CLIENTE.id_cliente%TYPE`) para que el tipo se ancle automáticamente al tipo real de la columna en BD.

**P: ¿Qué es `TYPE t_cliente_tab IS TABLE OF t_cliente_rec INDEX BY PLS_INTEGER`?**  
R: Es un arreglo asociativo (tabla PL/SQL) que almacena múltiples instancias del RECORD en memoria. Se usa en `PKG_PRODUCTO.cargar_catalogo_memoria` (carga todos los productos activos usando FOR IN sobre `cur_activos`) y en `PKG_REPARTIDOR.cargar_estadisticas` (lee de `VW_RESUMEN_REPARTIDORES`). Equivale a una `List<T>` en Java pero vive completamente en PL/SQL.

**P: ¿Cuántos patrones de cursor distintos usa el proyecto?**  
R: Tres. **Patrón A** — cursor nombrado con `FOR reg IN cursor LOOP`: se usa en `cargar_catalogo_memoria` con `cur_activos`, y en `consultar_por_id` con `cur_lineas`. **Patrón B** — OPEN / FETCH / WHILE %FOUND / CLOSE: se usa en `PKG_CLIENTE.consultar_por_id` para verificar existencia antes de abrir el cursor de salida, y en `PKG_PEDIDO.consultar_por_cliente`. **Patrón C** — cursor parametrizado `CURSOR nombre(param TIPO) IS SELECT...`: se usa en PKG_CUENTA (`cur_por_username`), PKG_CLIENTE (`cur_por_id`), PKG_REPARTIDOR (`cur_por_estado_op`) y PKG_ENTREGA (`cur_por_rep`).

**P: ¿Por qué en el Patrón B siempre hay un `IF cursor%ISOPEN THEN CLOSE cursor; END IF` en el bloque EXCEPTION?**  
R: Para evitar un cursor leak (cursor que queda abierto). Si el cuerpo del procedimiento lanza una excepción después del `OPEN` pero antes del `CLOSE`, el cursor quedaría abierto indefinidamente. Además, intentar hacer RAISE con el cursor abierto causaría un segundo error `ORA-01001: invalid cursor`, enmascarando el error original.

**P: ¿Qué hace SAVEPOINT en PKG_CLIENTE.registrar y por qué no usa un ROLLBACK simple?**  
R: `SAVEPOINT sp_registrar_cliente` marca un punto de retroceso parcial. Si falla la creación de la cuenta en `PKG_CUENTA.crear_cuenta_cliente` (por username duplicado), el `ROLLBACK TO SAVEPOINT sp_registrar_cliente` deshace el INSERT de CLIENTE que ya se había hecho, sin deshacer nada más de la transacción. Un `ROLLBACK` completo desharía toda la transacción incluyendo posibles operaciones anteriores del llamador Java, lo cual es incorrecto. Hay 5 procedimientos con SAVEPOINT: `registrar` (cliente), `ajustar_stock`, `registrar` (repartidor), `agregar_producto`, `asignar_repartidor`.

**P: ¿Qué problema previene `SELECT FOR UPDATE NOWAIT`?**  
R: Previene condiciones de carrera (race conditions). Sin él, dos sesiones podrían leer simultáneamente `disponibilidad = 2`, calcular que hay stock, y ambas descontar — dejando el stock en -2. Con `FOR UPDATE NOWAIT`, la primera sesión bloquea la fila; la segunda recibe `ORA-00054` inmediatamente (NOWAIT) en lugar de esperar, evitando deadlocks. Se usa en 6 lugares: `PKG_CLIENTE.actualizar`, `PKG_PRODUCTO.p_obtener_producto` (llamado por `ajustar_stock`), `PKG_REPARTIDOR.actualizar`, `PKG_ENTREGA.marcar_entregado`, `PKG_ENTREGA.marcar_pagado`, y `PKG_PEDIDO.agregar_producto`.

**P: ¿Para qué se usa `%ROWTYPE` en `PKG_ENTREGA.marcar_entregado`?**  
R: Para cargar toda la fila de ENTREGA en una sola variable: `v_ent ENTREGA%ROWTYPE`. Luego `SELECT * INTO v_ent FROM ENTREGA WHERE id_entrega = p_id_entrega FOR UPDATE NOWAIT`. Esto es más compacto que declarar 8 variables separadas, y si se agrega una columna a la tabla, el código se adapta automáticamente. En el mismo procedimiento se usa `v_ent.ent_estado` y `v_ent.id_pedido` para validar el estado y obtener el pedido relacionado.

**P: ¿Qué hace PRAGMA EXCEPTION_INIT?**  
R: Asocia un nombre legible a un código de error Oracle. Por ejemplo, en PKG_ENTREGA: `e_pago_no_confirmado EXCEPTION; PRAGMA EXCEPTION_INIT(e_pago_no_confirmado, -20501)`. Esto permite que otros paquetes capturen el error por nombre en lugar de por código numérico. El error se lanza con `RAISE_APPLICATION_ERROR(-20501, 'mensaje')` y viaja hasta Java como un `DataAccessException` con código -20501, que el Controller extrae con `sql.getErrorCode()`.

**P: ¿Cómo se llaman los paquetes entre sí?**  
R: Hay 5 dependencias inter-paquete: (1) `PKG_CLIENTE.registrar` → `PKG_CUENTA.fn_username_existe` + `PKG_CUENTA.crear_cuenta_cliente`. (2) `PKG_REPARTIDOR.registrar` → `PKG_CUENTA.fn_username_existe` + `PKG_CUENTA.crear_cuenta_repartidor`. (3) `PKG_PEDIDO.insertar` → `PKG_CLIENTE.fn_cliente_activo`. (4) `PKG_PEDIDO.agregar_producto` → `PKG_PRODUCTO.ajustar_stock` (que a su vez dispara TRG_STOCK_MINIMO). (5) `PKG_ENTREGA.asignar_repartidor` → `PKG_REPARTIDOR.fn_repartidor_disponible` + `PKG_PEDIDO.fn_pedido_existe`.

**P: ¿Para qué se usa LISTAGG en este proyecto?**  
R: En `PKG_ENTREGA.consultar_por_repartidor`, para generar en una sola consulta la lista de productos de cada entrega como cadena: `LISTAGG(PR.nombre || ' x' || PP.cantidad, ', ') WITHIN GROUP (ORDER BY PR.nombre)`. Resultado: `"Hamburguesa x2, Jugo x1"`. Sin esto, Java necesitaría una query adicional por cada entrega para obtener sus productos (problema N+1 queries). `WITHIN GROUP (ORDER BY PR.nombre)` garantiza orden alfabético.

**P: ¿Qué es `p_sincronizar_estado` en PKG_PRODUCTO y por qué existe si TRG_STOCK_MINIMO hace lo mismo?**  
R: Es un procedimiento **privado** (solo en el BODY, no en el SPEC) que actualiza `activo='S'` o `activo='N'` según si `disponibilidad > 0`. Se llama desde `actualizar` y `ajustar_stock` cuando se cambia la disponibilidad directamente por el paquete. El trigger `TRG_STOCK_MINIMO` hace lo mismo pero actúa a nivel de BD (cubre actualizaciones directas sin pasar por el paquete). Tener los dos garantiza consistencia sin importar el camino de actualización.

---

### BLOQUE 3 — Lógica de negocio y flujos

**P: Explique el flujo completo de un pedido.**  
R: (1) Cliente se registra → sistema crea CLIENTE + CUENTA + DIRECCION_ENTREGA de forma atómica. (2) Cliente navega el catálogo y hace un pedido → PEDIDO en estado RECIBIDO, stock reducido, valor_total calculado por trigger. (3) Cliente paga el monto exacto → `EntregaService.registrarPago()` valida que `monto == valor_total`, crea el registro PAGO y lo confirma a PAGADO automáticamente. (4) Admin asigna repartidor → sistema auto-selecciona la dirección del cliente, crea ENTREGA, pedido pasa a EN_CAMINO, repartidor a OCUPADO. (5) Repartidor marca entregado → trigger pasa pedido a ENTREGADO y repartidor a DISPONIBLE.

**P: ¿Por qué el pago se confirma automáticamente?**  
R: Es una decisión de diseño (D08 en el SRS). El flujo original tenía un paso de "Admin confirma pago" pero se eliminó para simplificar. En `EntregaService.registrarPago()`, después de llamar `entregaDao.registrarPago()` (que crea el PAGO en estado PENDIENTE), se ejecuta inmediatamente `UPDATE PAGO SET estado_pago='PAGADO' WHERE id_pedido=?`. El estado PENDIENTE existe microsegundos.

**P: ¿Cómo validan que el monto de pago sea exacto?**  
R: En `EntregaService.registrarPago()` se consulta el `valor_total` del pedido con JdbcTemplate, se convierte a `BigDecimal` y se compara con el monto ingresado usando `monto.compareTo(valorTotal) != 0`. Si no coincide (sea mayor o menor), se lanza `IllegalArgumentException` con un mensaje específico. El Controller captura esa excepción y vuelve al formulario con el error. Se usa `BigDecimal.compareTo()` (no `.equals()`) porque comparar `5.00` con `5.0` con `.equals()` daría `false`.

**P: ¿Por qué el formulario de asignación solo tiene 2 campos?**  
R: Porque la dirección de entrega se selecciona automáticamente en `EntregaService.asignarRepartidor()`. El sistema ejecuta `SELECT D.id_direccion FROM DIRECCION_ENTREGA D JOIN PEDIDO P ON P.id_cliente=D.id_cliente WHERE P.id_pedido=? AND D.activa='S' FETCH FIRST 1 ROW ONLY` para obtener la primera dirección activa del cliente del pedido. El DTO `EntregaAsignacionForm` solo tiene `idPedido` e `idRepartidor`.

**P: ¿Qué pasa si el repartidor intenta marcar una entrega donde el pago no está confirmado?**  
R: Oracle lanza ORA-20501 dentro de `PKG_ENTREGA.marcar_entregado`. En el flujo normal esto nunca ocurre porque el pago se confirma automáticamente antes de asignar el repartidor. Pero si ocurriera, el Controller captura el `DataAccessException`, extrae el código de error con `sql.getErrorCode()` y muestra "El pago no está confirmado".

**P: ¿Cómo se registra automáticamente la dirección al crear una cuenta?**  
R: En `ClienteService.registrar()`, anotado con `@Transactional`. Después de llamar `clienteDao.registrar()` (que invoca `PKG_CLIENTE.registrar` y crea CLIENTE + CUENTA), el método ejecuta `jdbc.update("INSERT INTO DIRECCION_ENTREGA (id_direccion, id_cliente, calle, ciudad, activa) VALUES (SEQ_DIRECCION.NEXTVAL, ?, ?, ?, 'S')", ...)`. Si cualquier paso falla, Spring hace rollback de toda la operación.

---

### BLOQUE 4 — Spring Boot y Java

**P: ¿Qué hace `@Transactional`?**  
R: Envuelve el método en una transacción JDBC. Si cualquier operación dentro del método lanza una excepción, Spring hace rollback de todas las operaciones anteriores en esa misma transacción. En SIGEDO se usa en `ClienteService.registrar()` porque ese método hace dos escrituras: llama al SP de Oracle y luego inserta en DIRECCION_ENTREGA.

**P: ¿Qué hace el `AuthInterceptor` y cuándo se ejecuta?**  
R: Se ejecuta en el método `preHandle()` antes de que la petición llegue al Controller. Verifica que haya un objeto `Cuenta` en `HttpSession["usuario"]`. Si no hay sesión, redirige a `/login`. Si hay sesión, verifica que el rol tenga permiso para el prefijo de la URL solicitada (por ejemplo, solo ADMINISTRADOR puede acceder a `/admin/**`). Está registrado en `WebConfig.java` para todas las rutas excepto `/login`, `/registro`, los recursos estáticos y `/error`.

**P: ¿Cómo se maneja un error de Oracle en el Controller?**  
R: Los errores de Oracle llegan como `DataAccessException`. El Controller los captura con `catch (DataAccessException ex)`, obtiene el `SQLException` subyacente con `ex.getCause()`, lee el código con `sql.getErrorCode()` y, según el código (20001, 20202, 20302, etc.), agrega un mensaje en español al modelo con `model.addAttribute("error", mensaje)`. Luego retorna el nombre de la vista para que el usuario vea el error en el formulario.

**P: ¿Cuál es la diferencia entre `DataAccessException` e `IllegalArgumentException` en este proyecto?**  
R: `DataAccessException` se lanza cuando el error viene de Oracle (errores ORA-20xxx). `IllegalArgumentException` se lanza en Java antes de llamar a Oracle, cuando la validación de negocio falla en la capa Service. En `EntregaService.registrarPago()`, si el monto no es exacto, se lanza `IllegalArgumentException` sin ni siquiera llamar a Oracle. El Controller captura ambas por separado.

**P: ¿Qué es un DTO y cuáles DTOs tiene el proyecto?**  
R: Data Transfer Object — clase Java que recibe los datos del formulario HTML. En SIGEDO hay 6 DTOs en `model/dto/`: `LoginRequest`, `RegistroClienteRequest` (incluye ciudad), `ProductoForm`, `PedidoForm`, `EntregaAsignacionForm` (solo idPedido + idRepartidor, sin idDireccion), `PagoForm`.

**P: ¿Por qué los scripts JavaScript deben estar dentro de `<main>` en las plantillas?**  
R: Por la directiva de Thymeleaf que usa el layout: `th:replace="~{layout/master :: layout(~{::title}, ~{::main})}"`. Esto hace que Thymeleaf solo transfiera el contenido del elemento `<main>` de la plantilla hija al layout maestro. Cualquier `<script>` fuera de `<main>` es descartado silenciosamente, sin ningún error. Por eso en `pedido/nuevo.html` y `admin/reporte-graficos.html` los scripts están dentro del `<main>`.

**P: ¿Qué hace `Lombok @Data`?**  
R: Genera automáticamente en tiempo de compilación: todos los getters, todos los setters, `equals()`, `hashCode()` y `toString()`. Elimina cientos de líneas de boilerplate en las clases de modelo.

---

### BLOQUE 5 — Interfaz y diseño

**P: ¿Qué framework CSS usan y cómo lo cargan?**  
R: Bootstrap 5.3.3 cargado desde jsDelivr CDN en el `<head>` del layout maestro y de las páginas standalone. También se usa Bootstrap Icons 1.11.3 para los iconos (clases `bi bi-*`).

**P: ¿Cómo muestran los badges de estado de forma dinámica?**  
R: Con Thymeleaf se genera la clase CSS dinámicamente según el valor del estado: `th:class="'badge ' + 'badge-' + ${pedido.pedEstado.toLowerCase()}"`. Las clases `.badge-recibido`, `.badge-en_camino`, `.badge-entregado`, etc. están definidas en `styles.css` con colores semánticos.

**P: ¿Qué es un "stat card" en este proyecto?**  
R: Son las tarjetas de KPI (indicador de desempeño) en el dashboard del administrador y en la vista de mis-entregas del repartidor. Tienen un gradiente de color de fondo: indigo para totales, verde para éxitos, ámbar para pendientes, rojo para fallos. Se implementan con las clases CSS `.stat-indigo`, `.stat-green`, etc. definidas en `styles.css`.

**P: ¿Qué es Chart.js y dónde se usa?**  
R: Librería JavaScript para gráficos interactivos. Se usa en `admin/reporte-graficos.html` para el gráfico de barras+línea de actividad semanal y el gráfico de doughnut de productos populares. Los datos se inyectan desde Thymeleaf con `th:inline="javascript"` para que el Controller los pase como variables JavaScript.

---

### BLOQUE 6 — Preguntas trampa frecuentes

**P: ¿El sistema tiene autenticación con Spring Security?**  
R: No. Se implementó un interceptor manual (`AuthInterceptor`) que verifica la sesión en cada petición. Es una decisión de diseño documentada (D01 en el SRS).

**P: ¿El administrador tiene que confirmar el pago del cliente?**  
R: No. El pago se confirma automáticamente cuando el cliente ingresa el monto exacto. No hay ningún botón "Confirmar pago" en el panel del administrador. Esto está documentado en BR-04 y en el flujo 14.2 del SRS.

**P: ¿El administrador escoge la dirección de entrega al asignar un repartidor?**  
R: No. La dirección se selecciona automáticamente por el sistema. El formulario de asignación solo tiene dos campos: pedido y repartidor. El Service toma la primera dirección activa del cliente usando `FETCH FIRST 1 ROW ONLY`. (BR-06 del SRS)

**P: ¿El cliente puede pagar menos del total?**  
R: No. `EntregaService.registrarPago()` compara el monto con `BigDecimal.compareTo()`. Si el monto es menor o mayor, lanza `IllegalArgumentException` y el Controller vuelve al formulario con el mensaje de error específico.

**P: ¿Puede haber dos pedidos activos para el mismo cliente?**  
R: No. `PKG_PEDIDO.insertar` valida que el cliente no tenga un pedido en estado RECIBIDO o EN_CAMINO. Si lo tiene, lanza ORA-20302 y Java lo convierte al mensaje "Ya tienes un pedido en curso".

**P: ¿Cómo saben qué usuario está autenticado dentro de un Controller?**  
R: Inyectando `HttpSession session` como parámetro del método del Controller y obteniendo `(Cuenta) session.getAttribute("usuario")`. El objeto `Cuenta` tiene `idCliente`, `idRepartidor`, `rol` y `nombreActor`.

---

## Flujo de demo recomendado para la sustentación

Si el docente pide una demostración en vivo, hacer el recorrido en este orden:

```
1. Abrir http://localhost:8080
   → Muestra el login

2. Registrar un cliente nuevo
   → /registro — completa los 6 campos (nombre, teléfono, ciudad, dirección, usuario, contraseña)
   → Muestra que redirige al login con mensaje de éxito

3. Iniciar sesión como ese cliente
   → Redirige al catálogo

4. Ver catálogo
   → Muestra la grilla de tarjetas (sin botón "Pedir" por tarjeta)

5. Nuevo Pedido
   → /pedidos/nuevo — marca 2 o 3 productos con checkbox y cantidades
   → Confirmar pedido

6. Pagar el pedido
   → Historial → Ver detalle → Pagar
   → Ingresar un monto INCORRECTO primero (para mostrar la validación)
   → Ingresar el monto exacto → Pago confirmado automáticamente

7. Iniciar sesión como admin (admin / admin123)
   → Dashboard: muestra KPIs + tabla de repartidores

8. Asignar repartidor
   → /admin/entregas/asignar → seleccionar el pedido pagado + un repartidor
   → Pedido pasa a EN_CAMINO

9. Iniciar sesión como repartidor (rep_carlos / rep123)
   → Mis entregas → aparece la entrega asignada
   → Marcar entregado

10. Volver como cliente
    → Historial → pedido ahora dice ENTREGADO
```

---

## Puntos críticos que todos los integrantes deben dominar

Estos son los conceptos que el docente puede preguntar a cualquiera del grupo:

### Arquitectura y Java
- [ ] Saber decir cuántas tablas, paquetes, triggers y vistas tiene el sistema
- [ ] Explicar el flujo completo de un pedido (5 pasos)
- [ ] Saber dónde está la validación del monto exacto de pago
- [ ] Explicar por qué el pago no lo confirma el administrador
- [ ] Saber qué hace `@Transactional` en `ClienteService.registrar()`
- [ ] Saber por qué la columna se llama `activa` y no `activo`
- [ ] Saber por qué `PKG_REPARTIDOR.consultar_todos` no se usa para mostrar fecha_ingreso
- [ ] Explicar qué hace `AuthInterceptor` y cuándo se ejecuta
- [ ] Saber qué hay en cada capa (Controller, Service, DAO)
- [ ] Saber cuántos DTOs hay y qué campo especial tiene cada uno
- [ ] Explicar por qué los scripts JS deben estar dentro de `<main>`
- [ ] Saber en qué archivo está cada parte del código (usar el mapa de esta guía)

### Base de Datos — objetos Oracle (énfasis del docente de BD 2)
- [ ] Decir los nombres exactos de los 5 triggers y qué hace cada uno (**cuidado:** los nombres correctos son `TRG_PEDIDO_TOTAL`, `TRG_STOCK_MINIMO`, `TRG_ENTREGA_ESTADO`, `TRG_AUDITORIA_CLIENTE`, `TRG_CUENTA_BAJA`)
- [ ] Explicar por qué `TRG_PEDIDO_TOTAL` es COMPOUND y qué es ORA-04091
- [ ] Explicar la colección interna `TYPE t_ids IS TABLE OF ... INDEX BY PLS_INTEGER` del trigger
- [ ] Describir los 3 casos que maneja `TRG_STOCK_MINIMO` (SIN_STOCK, CRITICO, NORMAL)
- [ ] Explicar qué es un tipo RECORD y por qué sus campos usan `%TYPE`
- [ ] Decir cuántos tipos RECORD hay y a qué paquete pertenece cada uno (7 en total)
- [ ] Explicar la diferencia entre un RECORD y una TABLE OF RECORD
- [ ] Describir los 3 patrones de cursor del proyecto y dónde se usa cada uno
- [ ] Explicar por qué siempre se cierra el cursor en el bloque EXCEPTION
- [ ] Explicar el rol del SAVEPOINT en `PKG_CLIENTE.registrar` vs un ROLLBACK completo
- [ ] Decir los 5 procedimientos que usan SAVEPOINT y la regla de negocio que cada uno protege
- [ ] Explicar qué problema previene `SELECT FOR UPDATE NOWAIT` y qué error lanza si la fila está bloqueada
- [ ] Explicar `%ROWTYPE` con un ejemplo concreto del proyecto
- [ ] Explicar qué hace `PRAGMA EXCEPTION_INIT` y cómo viaja el error hasta Java
- [ ] Describir las 5 dependencias inter-paquete (quién llama a quién y por qué)
- [ ] Explicar qué hace `LISTAGG` en `consultar_por_repartidor` y por qué es mejor que N+1 queries

---

*SIGEDO — Guía de Sustentación v2.0 — Mayo 2026*
