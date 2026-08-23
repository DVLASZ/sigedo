# Arquitectura — SIGEDO · FastDelivery S.A.

**Version:** 2.0
**Fecha:** Mayo 2026
**Stack:** Java 21 · Spring Boot 4.0.6 · Oracle XE 21c · Thymeleaf 3 · Bootstrap 5.3.3

---

## 1. Vision general

SIGEDO es una aplicacion web MVC de gestion de pedidos y entregas para FastDelivery S.A.
Toda la logica de negocio reside en la base de datos Oracle (paquetes PL/SQL, triggers);
Spring Boot actua como capa de presentacion y orquestacion, **no reimplementa reglas
de negocio en Java** — con las excepciones documentadas en la seccion 1.1.

```
Navegador (HTML / Thymeleaf + Bootstrap 5.3.3 + Chart.js 4.4.3)
        |  HTTP GET/POST
        v
+-------------------------------+
|   Spring Boot 4  MVC          |
|  +----------+  +-----------+  |
|  |Controller|->|  Service  |  |
|  +----------+  +-----+-----+  |
|  AuthInterceptor (sesion/rol)  |
|                      |        |
|               +------v------+ |
|               |     DAO     | |
|               | JdbcTemplate| |
|               +------+------+ |
+----------------------|---------+
                       | JDBC / CallableStatement
                       v
              +-----------------+
              |   Oracle XE 21c |
              | PROYECTO_DELIVERY|
              | Paquetes PL/SQL |
              | Triggers        |
              | Vistas          |
              +-----------------+
```

### 1.1 Excepciones: logica implementada en Java

A pesar de la arquitectura Oracle-first, hay tres casos donde la logica reside en Java:

| Caso | Clase Java | Razon |
|------|------------|-------|
| Validacion de monto exacto de pago | EntregaService.registrarPago() | Permite mensaje de error preciso antes de llamar a Oracle |
| Seleccion automatica de direccion en asignacion | EntregaService.asignarRepartidor() | Consulta JdbcTemplate directa (no es un procedimiento Oracle) |
| Generacion del rango de 7 dias para reportes | AdminController.reporteGraficos() | Evita CONNECT BY de Oracle para calculo simple en Java |

---

## 2. Tecnologias y versiones

| Componente        | Version       | Uso                                          |
|-------------------|---------------|----------------------------------------------|
| Java              | 21 (LTS)      | Lenguaje principal                           |
| Spring Boot       | 4.0.6         | Framework principal                          |
| Spring MVC        | (incluido)    | Controladores web                            |
| Spring JDBC       | (incluido)    | JdbcTemplate / CallableStatement             |
| Thymeleaf         | 3 (incluido)  | Motor de plantillas HTML                     |
| Spring Validation | (incluido)    | Validaciones de formularios (@Valid)         |
| Lombok            | (incluido)    | Reduccion de boilerplate Java                |
| Oracle JDBC       | ojdbc11       | Driver para Oracle 21c / XE                  |
| HikariCP          | (incluido)    | Pool de conexiones                           |
| Oracle XE         | 21c           | Base de datos                                |
| Bootstrap         | 5.3.3 (CDN)   | Framework CSS responsive                     |
| Bootstrap Icons   | 1.11.3 (CDN)  | Iconografia vectorial                        |
| Chart.js          | 4.4.3 (CDN)   | Graficos en reportes de administrador        |
| Google Fonts Inter| (CDN)         | Tipografia principal                         |
| Maven             | 3.x           | Gestor de dependencias y build               |
| IntelliJ IDEA     | 2024+         | IDE de desarrollo                            |

---

## 3. Estructura de paquetes Java

```
com.sigedo.sigedo
|
+-- SigedoApplication.java              <- clase main (@SpringBootApplication)
|
+-- config/
|   +-- DatabaseConfig.java             <- bean JdbcTemplate
|   +-- WebConfig.java                  <- registro de interceptores
|
+-- interceptor/
|   +-- AuthInterceptor.java            <- control de sesion y roles por URL prefix
|
+-- model/                              <- entidades Java (espejo de tablas Oracle)
|   +-- Cliente.java
|   +-- Repartidor.java                 <- incluye fechaIngreso
|   +-- Producto.java
|   +-- Pedido.java
|   +-- PedidoProducto.java
|   +-- Entrega.java
|   +-- Pago.java
|   +-- DireccionEntrega.java           <- columna "activa" (no "activo")
|   +-- Cuenta.java
|   +-- DominioTipoVehiculo.java
|
+-- model/dto/                          <- objetos de transferencia de datos
|   +-- LoginRequest.java
|   +-- RegistroClienteRequest.java     <- incluye campo ciudad
|   +-- ProductoForm.java
|   +-- PedidoForm.java
|   +-- EntregaAsignacionForm.java      <- solo idPedido + idRepartidor (sin idDireccion)
|   +-- PagoForm.java
|
+-- dao/                                <- acceso a datos (llama Oracle via JDBC)
|   +-- AuthDao.java
|   +-- ClienteDao.java
|   +-- DireccionDao.java
|   +-- DominioDao.java
|   +-- EntregaDao.java
|   +-- PedidoDao.java
|   +-- ProductoDao.java
|   +-- RepartidorDao.java              <- listarTodosConFecha() (consulta directa con fecha_ingreso)
|
+-- service/                            <- logica de coordinacion
|   +-- AuthService.java
|   +-- ClienteService.java             <- registrar() es @Transactional
|   +-- ProductoService.java
|   +-- PedidoService.java
|   +-- RepartidorService.java          <- listarConFecha() expone listarTodosConFecha del DAO
|   +-- EntregaService.java             <- registrarPago() valida monto exacto; asignarRepartidor() auto-selecciona direccion
|
+-- controller/                         <- controladores MVC (@Controller)
    +-- AuthController.java
    +-- CatalogoController.java
    +-- ProductoController.java
    +-- PedidoController.java
    +-- RepartidorController.java       <- usa listarConFecha() para mostrar fecha_ingreso
    +-- EntregaController.java
    +-- AdminController.java            <- reporteGraficos() genera rango de 7 dias en Java
```

---

## 4. Estructura de recursos (src/main/resources)

```
src/main/resources/
|
+-- application.yaml                    <- configuracion (datasource, server, etc.)
|
+-- templates/                          <- vistas Thymeleaf (.html)
|   +-- layout/
|   |   +-- master.html                 <- layout base (navbar Bootstrap 5 + footer)
|   +-- auth/
|   |   +-- login.html                  <- standalone, fondo degradado oscuro
|   |   +-- registro.html               <- standalone, 6 campos (incluye ciudad)
|   +-- catalogo/
|   |   +-- index.html                  <- grid de productos, SIN boton "Pedir" por tarjeta
|   +-- pedido/
|   |   +-- nuevo.html                  <- checkbox+cantidad, scripts DENTRO de <main>
|   |   +-- historial.html              <- tabla Bootstrap con badges de estado
|   |   +-- detalle.html                <- layout 3 tarjetas (datos, productos, pago)
|   |   +-- pago-form.html              <- formulario de pago exacto (cliente)
|   +-- admin/
|   |   +-- dashboard.html              <- tarjetas de metricas + tabla repartidores
|   |   +-- productos.html              <- tabla CRUD con ajuste de stock inline
|   |   +-- producto-form.html          <- formulario crear/editar producto
|   |   +-- repartidores.html           <- tabla con fecha_ingreso
|   |   +-- repartidor-form.html        <- formulario con select tipo vehiculo
|   |   +-- entregas.html               <- lista entregas, SIN boton "Confirmar pago"
|   |   +-- entrega-asignar.html        <- 2 campos: pedido + repartidor (sin direccion)
|   |   +-- pedido-detalle.html         <- detalle de pedido desde admin (3 tarjetas)
|   |   +-- pago-form.html              <- formulario de pago desde admin
|   |   +-- reporte-graficos.html       <- Chart.js, TODOS los scripts dentro de <main>
|   |   +-- reporte-historial.html      <- tabla con <tfoot> totalizador
|   |   +-- reporte-populares.html      <- barras de progreso + medallas top 3
|   +-- repartidor/
|   |   +-- mis-entregas.html           <- tabla de entregas + acordeon Bootstrap para fallos
|   +-- error/
|       +-- error.html                  <- standalone Bootstrap, mismo degradado que login
|
+-- static/                             <- CSS, JS estaticos
    +-- css/
    |   +-- styles.css                  <- variables CSS custom + clases de badge
    +-- js/
```

---

## 5. Capas de la aplicacion

### 5.1 Controller (@Controller)

- Recibe peticiones HTTP (GET/POST), llama al Service, devuelve el nombre de la vista Thymeleaf o un redirect.
- No contiene logica de negocio.
- Captura DataAccessException para traducir errores ORA-20xxx a mensajes en espanol.
- AdminController.reporteGraficos() es el unico controller con calculo de datos (rango de fechas y ticket promedio), justificado por ser presentacion pura.

### 5.2 Service (@Service)

- Coordina llamadas al DAO.
- Puede combinar multiples llamadas DAO en un mismo flujo.
- **EntregaService.registrarPago()**: valida monto exacto ANTES de llamar a Oracle. Lanza IllegalArgumentException si monto != valorTotal.
- **EntregaService.asignarRepartidor()**: ejecuta consulta JdbcTemplate directa para auto-seleccionar la direccion, luego llama entregaDao.asignarRepartidor().
- **ClienteService.registrar()**: anotada con @Transactional. Llama clienteDao.registrar() (→ PKG_CLIENTE.registrar), luego jdbc.update() para INSERT INTO DIRECCION_ENTREGA.
- **RepartidorService.listarConFecha()**: delega a repartidorDao.listarTodosConFecha().

### 5.3 DAO (@Repository)

- Toda llamada a Oracle via JdbcTemplate + CallableStatement.
- Cada metodo llama exactamente un procedimiento / funcion / vista de Oracle.
- Excepciones: RepartidorDao.listarTodosConFecha() usa jdbcTemplate.query() directo sobre la tabla REPARTIDOR (porque PKG_REPARTIDOR.consultar_todos no retorna fecha_ingreso).
- Mapea ResultSet a POJO o coleccion.

### 5.4 Interceptor de sesion (AuthInterceptor)

- Implementa HandlerInterceptor.
- preHandle(): verifica que haya sesion HTTP activa con el objeto Cuenta bajo la clave "usuario".
- Si no hay sesion, redirige a /login.
- Verifica el rol del usuario contra el prefijo de la URL solicitada.
- Configurado en WebConfig para excluir /login, /registro, /css/**, /js/**, /error.

---

## 6. Seguridad y sesiones

No se usa Spring Security. La autenticacion es manual:

1. PKG_CUENTA.login valida credenciales y devuelve datos del usuario via SYS_REFCURSOR.
2. Se guarda un objeto Cuenta en HttpSession con clave "usuario".
3. AuthInterceptor verifica la sesion en cada peticion y controla el acceso por rol.

### Mapa de roles y rutas protegidas

| Prefijo URL         | Rol requerido  | Descripcion                             |
|---------------------|----------------|-----------------------------------------|
| /admin/**           | ADMINISTRADOR  | Todo el panel de administracion         |
| /repartidor/**      | REPARTIDOR     | Mis entregas, marcar entregado          |
| /catalogo/**        | CLIENTE        | Ver catalogo de productos               |
| /pedidos/**         | CLIENTE        | Crear pedido, historial, pagar          |
| /login              | publico        | Pagina de inicio de sesion              |
| /registro           | publico        | Registro de nuevos clientes             |
| /error              | publico        | Pagina de error generica                |

---

## 7. Flujo de pago (ACTUALIZADO — sin confirmacion manual)

### Flujo ACTUAL (correcto)

```
Cliente ingresa monto exacto
        |
        v
EntregaService.registrarPago()
        |
        +-- Consulta valor_total de PEDIDO (JdbcTemplate)
        |
        +-- monto == valorTotal?
        |       |
        |    NO +---------> lanza IllegalArgumentException
        |                   Controller muestra error al cliente
        |    SI
        |       |
        v       v
entregaDao.registrarPago()          <- llama PKG_ENTREGA.registrar_pago (estado PENDIENTE)
        |
        v
jdbc.update("UPDATE PAGO SET estado_pago='PAGADO' WHERE id_pedido=?")
        |
        v
Pago queda inmediatamente en estado PAGADO
```

### Flujo ANTIGUO (INCORRECTO — no implementado)

~~Cliente paga → Pago queda PENDIENTE → Admin confirma pago → Admin asigna repartidor~~

**No existe boton "Confirmar pago" en la interfaz de administrador.**

---

## 8. Flujo de asignacion de entrega (ACTUALIZADO — sin seleccion de direccion)

### Flujo ACTUAL (correcto)

```
Admin selecciona:
  - Pedido (solo pedidos con pago PAGADO y estado RECIBIDO)
  - Repartidor (solo repartidores DISPONIBLES)
        |
        v
EntregaService.asignarRepartidor(idPedido, idRepartidor)
        |
        +-- Auto-selecciona direccion:
        |   SELECT D.id_direccion
        |   FROM DIRECCION_ENTREGA D
        |   JOIN PEDIDO P ON P.id_cliente = D.id_cliente
        |   WHERE P.id_pedido = ? AND D.activa = 'S'
        |   FETCH FIRST 1 ROW ONLY
        |
        v
entregaDao.asignarRepartidor(idPedido, idRepartidor, idDireccion, observaciones)
        |
        v
PKG_ENTREGA.asignar_repartidor (4 parametros)
        |
        v
PEDIDO.ped_estado → EN_CAMINO
REPARTIDOR.estado_operativo → OCUPADO
INSERT INTO ENTREGA
```

### Formulario admin/entrega-asignar.html

El formulario tiene **SOLO 2 campos**:
- `select[name=idPedido]` — lista de pedidos RECIBIDO con pago PAGADO
- `select[name=idRepartidor]` — lista de repartidores DISPONIBLES

**No hay campo de seleccion de direccion.**

### EntregaAsignacionForm (DTO)

```java
public class EntregaAsignacionForm {
    private Long idPedido;       // campo del formulario
    private Long idRepartidor;   // campo del formulario
    // SIN idDireccion — se auto-selecciona en el Service
}
```

---

## 9. Flujo de registro de cliente (ACTUALIZADO — con DIRECCION_ENTREGA)

```
Visitante completa formulario (6 campos):
  nombre, telefono, ciudad, direccion, username, password
        |
        v
@Transactional ClienteService.registrar(form)
        |
        +-- clienteDao.registrar(nombre, telefono, direccion, username, password)
        |       -> PKG_CLIENTE.registrar (crea CLIENTE + CUENTA)
        |
        +-- jdbc.update(
        |       "INSERT INTO DIRECCION_ENTREGA (id_direccion, id_cliente, calle, ciudad, activa)
        |        VALUES (SEQ_DIRECCION.NEXTVAL, ?, ?, ?, 'S')",
        |       idClienteNuevo, form.getDireccion(), form.getCiudad()
        |   )
        |
        v
Redirect a /login con mensaje de exito
```

La columna en DIRECCION_ENTREGA es `activa` (con 'a' final), no `activo`.

---

## 10. Fecha de ingreso de repartidores (ACTUALIZADO)

PKG_REPARTIDOR.consultar_todos **NO retorna la columna fecha_ingreso**.
Para mostrar fecha_ingreso en la tabla de administrador, se usa:

```java
// RepartidorDao.listarTodosConFecha()
public List<Repartidor> listarTodosConFecha() {
    return jdbc.query(
        "SELECT id_repartidor, nombre, telefono, estado_laboral, estado_operativo, " +
        "tipo_vehiculo, fecha_ingreso FROM REPARTIDOR ORDER BY nombre",
        (rs, rowNum) -> {
            Repartidor r = new Repartidor();
            r.setIdRepartidor(rs.getLong("id_repartidor"));
            r.setNombre(rs.getString("nombre"));
            r.setTelefono(rs.getString("telefono"));
            r.setEstadoLaboral(rs.getString("estado_laboral"));
            r.setEstadoOperativo(rs.getString("estado_operativo"));
            r.setTipoVehiculo(rs.getString("tipo_vehiculo"));
            r.setFechaIngreso(rs.getDate("fecha_ingreso") != null
                ? rs.getDate("fecha_ingreso").toLocalDate() : null);
            return r;
        }
    );
}
```

```java
// RepartidorService.listarConFecha()
public List<Repartidor> listarConFecha() {
    return repartidorDao.listarTodosConFecha();
}
```

```java
// RepartidorController.listar()
@GetMapping
public String listar(Model model) {
    model.addAttribute("repartidores", repartidorService.listarConFecha());
    return "admin/repartidores";
}
```

---

## 11. Patron de llamada a Oracle PL/SQL

```java
// Procedimiento sin retorno
jdbcTemplate.execute(
    (Connection con) -> con.prepareCall("{call PKG_CLIENTE.registrar(?,?,?,?,?)}"),
    (CallableStatement cs) -> {
        cs.setString(1, nombre);
        cs.setString(2, telefono);
        cs.setString(3, direccion);
        cs.setString(4, username);
        cs.setString(5, password);
        cs.execute();
        return null;
    }
);

// Procedimiento con SYS_REFCURSOR de retorno (lista)
List<Cliente> clientes = jdbcTemplate.execute(
    (Connection con) -> con.prepareCall("{call PKG_CLIENTE.consultar_todos(?)}"),
    (CallableStatement cs) -> {
        cs.registerOutParameter(1, OracleTypes.CURSOR);
        cs.execute();
        ResultSet rs = (ResultSet) cs.getObject(1);
        List<Cliente> lista = new ArrayList<>();
        while (rs.next()) {
            Cliente c = new Cliente();
            c.setIdCliente(rs.getLong("id_cliente"));
            c.setNombre(rs.getString("nombre"));
            lista.add(c);
        }
        return lista;
    }
);

// Procedimiento con OUT param numerico (retorna ID generado)
long idPedido = jdbcTemplate.execute(
    (Connection con) -> con.prepareCall("{call PKG_PEDIDO.insertar(?,?)}"),
    (CallableStatement cs) -> {
        cs.setLong(1, idCliente);
        cs.registerOutParameter(2, Types.NUMERIC);
        cs.execute();
        return cs.getLong(2);
    }
);
```

Ver `docs/procedimientos-oracle.md` para la firma completa de cada procedimiento.

---

## 12. Manejo de errores Oracle (ORA-20xxx)

```java
try {
    clienteDao.registrar(...);
} catch (DataAccessException ex) {
    SQLException cause = (SQLException) ex.getCause();
    if (cause != null && cause.getErrorCode() == 20003) {
        model.addAttribute("error", "El nombre de usuario ya existe");
        return "auth/registro";
    }
    throw ex;
}
```

### Tabla de codigos de error

| Codigo    | Paquete / Contexto                 | Significado                             |
|-----------|------------------------------------|-----------------------------------------|
| ORA-20001 | PKG_CUENTA.login                   | Credenciales invalidas                  |
| ORA-20003 | PKG_CUENTA / PKG_CLIENTE.registrar | Username ya existe                      |
| ORA-20101 | PKG_CLIENTE, PKG_REPARTIDOR        | Telefono con formato invalido           |
| ORA-20202 | PKG_PEDIDO.agregar_producto        | Stock insuficiente para la cantidad     |
| ORA-20302 | PKG_PEDIDO.insertar                | Cliente ya tiene pedido activo (RECIBIDO/EN_CAMINO) |
| ORA-20501 | PKG_ENTREGA.marcar_entregado       | Pago no esta en estado PAGADO           |
| ORA-20502 | PKG_ENTREGA.asignar_repartidor     | Repartidor no esta DISPONIBLE           |
| ORA-20503 | PKG_ENTREGA                        | Pedido no encontrado                    |
| ORA-20504 | PKG_ENTREGA.registrar_pago         | El pedido ya tiene un pago registrado   |
| ORA-20505 | PKG_ENTREGA                        | El monto debe ser mayor a 0             |
| ORA-20508 | PKG_ENTREGA.asignar_repartidor     | Estado de pedido incorrecto para asignar|

---

## 13. Arquitectura CSS

### 13.1 Variables CSS personalizadas (styles.css)

```css
:root {
    --brand:      #4f46e5;   /* indigo — color principal */
    --brand-dark: #312e81;   /* indigo oscuro — hover */
    --brand-nav:  #1e1b4b;   /* indigo muy oscuro — navbar */
    --success:    #059669;   /* verde — estados exitosos */
    --warning:    #d97706;   /* ambar — estados intermedios */
    --danger:     #dc2626;   /* rojo — estados de error/cancelacion */
}
```

### 13.2 Clases de badge de estado

Definidas en styles.css y usadas en todas las plantillas con Thymeleaf:

```css
.badge-recibido  { background: #fef3c7; color: #92400e; }   /* amarillo */
.badge-en_camino { background: #dbeafe; color: #1e40af; }   /* azul */
.badge-entregado { background: #d1fae5; color: #065f46; }   /* verde */
.badge-cancelado { background: #fee2e2; color: #991b1b; }   /* rojo */
.badge-pagado    { background: #d1fae5; color: #065f46; }   /* verde */
.badge-pendiente { background: #fef3c7; color: #92400e; }   /* amarillo */
.badge-disponible{ background: #d1fae5; color: #065f46; }   /* verde */
.badge-ocupado   { background: #fef3c7; color: #92400e; }   /* amarillo */
```

Uso en Thymeleaf (para estado dinamico):
```html
<span th:class="'badge ' + 'badge-' + ${pedido.pedEstado.toLowerCase()}"
      th:text="${pedido.pedEstado}">RECIBIDO</span>
```

### 13.3 Clase main-content

Todas las plantillas que usan el layout maestro tienen su contenido principal dentro de `<main class="main-content">`. El CSS de styles.css define el padding y margin para esta clase.

### 13.4 Integracion con Bootstrap 5

Bootstrap 5.3.3 se carga desde CDN en el `<head>` del layout/master.html y de las paginas standalone. Se usa el sistema de grillas (col-md-*, col-lg-*), los componentes Card, Table, Badge, Accordion, Modal, Navbar, Collapse, Alert, Button, Select, Input.

---

## 14. ADVERTENCIA CRITICA: Scripts deben estar dentro de `<main>`

### El problema

El layout de Thymeleaf usa esta directiva:

```html
th:replace="~{layout/master :: layout(~{::title}, ~{::main})}"
```

Esto significa que **solo el contenido dentro del elemento `<main>` de la plantilla hija llega al navegador**. Cualquier elemento fuera de `<main>` (incluyendo etiquetas `<script>` al final del `<body>`) es **silenciosamente descartado** por el motor de Thymeleaf.

### La consecuencia

Un script `<script>` colocado fuera de `<main>` en una plantilla nunca se ejecuta en el navegador. No hay error visible; simplemente no funciona.

### La solucion

**SIEMPRE colocar los scripts al final de `<main>`, nunca fuera de el:**

```html
<!-- CORRECTO -->
<main class="main-content">
    <!-- ... contenido de la pagina ... -->

    <script>
        // Este script SI llega al navegador
        document.addEventListener('DOMContentLoaded', function() { ... });
    </script>
</main>

<!-- INCORRECTO — este script es descartado por el layout -->
<main class="main-content">
    <!-- contenido -->
</main>
<script>
    // Este script NUNCA llega al navegador
</script>
```

Esto afecta especialmente a:
- **pedido/nuevo.html**: scripts de calculo de subtotal y total en tiempo real
- **admin/reporte-graficos.html**: inicializacion de graficos Chart.js

---

## 15. Flujo de una peticion tipica

```
1. POST /pedidos/nuevo
2. AuthInterceptor: verifica sesion + rol CLIENTE  → OK
3. PedidoController.crear(@Valid PedidoForm, BindingResult, HttpSession)
4.   -> PedidoService.crearPedido(idCliente, items)
5.      -> PedidoDao.insertar(idCliente)   → PKG_PEDIDO.insertar → retorna idPedido
6.      -> PedidoDao.agregarProducto(idPedido, idProducto, cant) x N items
7.         Oracle: TRG_PEDIDO_TOTAL recalcula valor_total automaticamente
8.   Controller: redirect:/pedidos/{idPedido}
9. GET /pedidos/{idPedido}
10.  PedidoController.detalle() → PedidoDao.porId() → VW_PEDIDOS_COMPLETO
11.  Thymeleaf renderiza pedido/detalle.html
```

---

## 16. Base de datos

- **Esquema:** PROYECTO_DELIVERY
- **Password:** delivery2026
- **Scripts:** docs/db/ (ordenados FD_00 a FD_06)
- **Orden de ejecucion:** FD_00 (SYSTEM) → FD_01 → FD_02 → FD_03 → FD_04 (PROYECTO_DELIVERY) → FD_06 (SYSTEM)
- Ver `docs/configuracion-bd.md` para instrucciones completas de configuracion.

---

*SIGEDO - Arquitectura v2.0 - Mayo 2026*
