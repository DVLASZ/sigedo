# Estructura del Proyecto — SIGEDO

Documentacion completa de la organizacion del proyecto: archivos Java, plantillas HTML, DTOs y firmas de metodos clave.

---

## 1. Arbol de archivos completo

```
sigedo/
+-- pom.xml                                   <- dependencias Maven (Spring Boot 4, ojdbc11, Lombok, etc.)
+-- docs/
|   +-- srs.md                                <- Especificacion de Requisitos de Software
|   +-- arquitectura.md                       <- Arquitectura del sistema
|   +-- estructura-proyecto.md                <- Este archivo
|   +-- manual-usuario.md                     <- Manual de usuario (3 roles)
|   +-- guia-inicio-rapido.md                 <- Guia de configuracion y arranque
|   +-- procedimientos-oracle.md              <- Referencia de paquetes PL/SQL
|   +-- configuracion-bd.md                   <- Configuracion de Oracle XE
|   +-- convenciones.md                       <- Convenciones de codigo
|   +-- diagrama-relacional.dbml              <- Diagrama de entidades (formato DBML)
|   +-- db/
|       +-- FD_00_Setup.sql                   <- SYSTEM: crea usuario y permisos
|       +-- FD_01_DDL.sql                     <- tablas, secuencias, vistas
|       +-- FD_02_DML.sql                     <- datos iniciales + parches de deduplicacion
|       +-- FD_03_Paquetes.sql                <- 6 paquetes PL/SQL
|       +-- FD_04_Triggers.sql                <- 5 triggers
|       +-- FD_06_Permisos.sql                <- SYSTEM: GRANT EXECUTE sobre paquetes
|
+-- src/
    +-- main/
    |   +-- java/com/sigedo/sigedo/
    |   |   +-- SigedoApplication.java
    |   |   +-- config/
    |   |   |   +-- DatabaseConfig.java
    |   |   |   +-- WebConfig.java
    |   |   +-- interceptor/
    |   |   |   +-- AuthInterceptor.java
    |   |   +-- model/
    |   |   |   +-- Cliente.java
    |   |   |   +-- Cuenta.java
    |   |   |   +-- DireccionEntrega.java
    |   |   |   +-- DominioTipoVehiculo.java
    |   |   |   +-- Entrega.java
    |   |   |   +-- Pago.java
    |   |   |   +-- Pedido.java
    |   |   |   +-- PedidoProducto.java
    |   |   |   +-- Producto.java
    |   |   |   +-- Repartidor.java
    |   |   |   +-- dto/
    |   |   |       +-- EntregaAsignacionForm.java
    |   |   |       +-- LoginRequest.java
    |   |   |       +-- PagoForm.java
    |   |   |       +-- PedidoForm.java
    |   |   |       +-- ProductoForm.java
    |   |   |       +-- RegistroClienteRequest.java
    |   |   +-- dao/
    |   |   |   +-- AuthDao.java
    |   |   |   +-- ClienteDao.java
    |   |   |   +-- DireccionDao.java
    |   |   |   +-- DominioDao.java
    |   |   |   +-- EntregaDao.java
    |   |   |   +-- PedidoDao.java
    |   |   |   +-- ProductoDao.java
    |   |   |   +-- RepartidorDao.java
    |   |   +-- service/
    |   |   |   +-- AuthService.java
    |   |   |   +-- ClienteService.java
    |   |   |   +-- EntregaService.java
    |   |   |   +-- PedidoService.java
    |   |   |   +-- ProductoService.java
    |   |   |   +-- RepartidorService.java
    |   |   +-- controller/
    |   |       +-- AdminController.java
    |   |       +-- AuthController.java
    |   |       +-- CatalogoController.java
    |   |       +-- EntregaController.java
    |   |       +-- PedidoController.java
    |   |       +-- ProductoController.java
    |   |       +-- RepartidorController.java
    |   +-- resources/
    |       +-- application.yaml
    |       +-- static/
    |       |   +-- css/
    |       |   |   +-- styles.css
    |       |   +-- js/
    |       +-- templates/
    |           +-- layout/
    |           |   +-- master.html
    |           +-- auth/
    |           |   +-- login.html
    |           |   +-- registro.html
    |           +-- catalogo/
    |           |   +-- index.html
    |           +-- pedido/
    |           |   +-- nuevo.html
    |           |   +-- historial.html
    |           |   +-- detalle.html
    |           |   +-- pago-form.html
    |           +-- admin/
    |           |   +-- dashboard.html
    |           |   +-- productos.html
    |           |   +-- producto-form.html
    |           |   +-- repartidores.html
    |           |   +-- repartidor-form.html
    |           |   +-- entregas.html
    |           |   +-- entrega-asignar.html
    |           |   +-- pedido-detalle.html
    |           |   +-- pago-form.html
    |           |   +-- reporte-graficos.html
    |           |   +-- reporte-historial.html
    |           |   +-- reporte-populares.html
    |           +-- repartidor/
    |           |   +-- mis-entregas.html
    |           +-- error/
    |               +-- error.html
    +-- test/
        +-- java/com/sigedo/sigedo/
            +-- SigedoApplicationTests.java
```

---

## 2. Clases Java — descripcion y proposito

### 2.1 SigedoApplication.java

Clase principal. Contiene `main()` y la anotacion `@SpringBootApplication`.

```java
@SpringBootApplication
public class SigedoApplication {
    public static void main(String[] args) {
        SpringApplication.run(SigedoApplication.class, args);
    }
}
```

### 2.2 config/DatabaseConfig.java

Expone el bean `JdbcTemplate` configurado con el datasource de HikariCP.

```java
@Configuration
public class DatabaseConfig {
    @Bean
    public JdbcTemplate jdbcTemplate(DataSource dataSource) {
        return new JdbcTemplate(dataSource);
    }
}
```

### 2.3 config/WebConfig.java

Registra el `AuthInterceptor` en el ciclo de peticiones de Spring MVC.

```java
@Configuration
public class WebConfig implements WebMvcConfigurer {
    @Autowired
    private AuthInterceptor authInterceptor;

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(authInterceptor)
                .addPathPatterns("/**")
                .excludePathPatterns("/login", "/registro", "/css/**", "/js/**", "/error");
    }
}
```

### 2.4 interceptor/AuthInterceptor.java

Verifica sesion HTTP y acceso por rol antes de cada peticion. Redirige a /login si no hay sesion.

```java
@Component
public class AuthInterceptor implements HandlerInterceptor {
    @Override
    public boolean preHandle(HttpServletRequest req,
                             HttpServletResponse res,
                             Object handler) throws Exception {
        HttpSession session = req.getSession(false);
        String path = req.getRequestURI();

        // Rutas publicas
        if (path.endsWith("/login") || path.endsWith("/registro")) {
            return true;
        }

        if (session == null || session.getAttribute("usuario") == null) {
            res.sendRedirect(req.getContextPath() + "/login");
            return false;
        }

        Cuenta usuario = (Cuenta) session.getAttribute("usuario");
        String rol = usuario.getRol();

        // Verificar acceso por prefijo de URL
        if (path.contains("/admin/") && !"ADMINISTRADOR".equals(rol)) {
            res.sendRedirect(req.getContextPath() + "/login");
            return false;
        }
        if (path.contains("/repartidor/") && !"REPARTIDOR".equals(rol)) {
            res.sendRedirect(req.getContextPath() + "/login");
            return false;
        }
        if ((path.contains("/catalogo") || path.contains("/pedidos"))
                && !"CLIENTE".equals(rol)) {
            res.sendRedirect(req.getContextPath() + "/login");
            return false;
        }

        return true;
    }
}
```

---

## 3. Modelos (model/)

### Cliente.java
```
campos: idCliente (Long), nombre, telefono, direccion, correo, cliEstado, fechaRegistro (LocalDate)
```

### Repartidor.java
```
campos: idRepartidor (Long), nombre, telefono, estadoLaboral, estadoOperativo, tipoVehiculo, fechaIngreso (LocalDate)
```
Nota: `fechaIngreso` es necesario para la vista de administrador. Ver seccion de RepartidorDao.

### Producto.java
```
campos: idProducto (Long), nombre, descripcion, precioUnitario (BigDecimal), disponibilidad (Integer), stockMinimo (Integer), activo (String)
```

### Pedido.java
```
campos: idPedido (Long), idCliente (Long), pedEstado, valorTotal (BigDecimal), fechaSolicitud (LocalDate)
        + campos de JOIN (nombreCliente, nombreRepartidor, etc.) para vistas
```

### PedidoProducto.java
```
campos: idPedido (Long), idProducto (Long), cantidad (Integer), precioUnit (BigDecimal)
        + campos de JOIN (nombreProducto para mostrar en detalle)
```

### Entrega.java
```
campos: idEntrega (Long), idPedido (Long), idRepartidor (Long), idDireccion (Long),
        entEstado, observaciones, intentos (Integer), fechaAsignacion (LocalDate), fechaEntrega (LocalDate)
        + campos de JOIN (nombreCliente, direccionCompleta, nombreRepartidor)
```

### Pago.java
```
campos: idPago (Long), idPedido (Long), monto (BigDecimal), estadoPago, fechaPago (LocalDate)
```

### DireccionEntrega.java
```
campos: idDireccion (Long), idCliente (Long), calle, ciudad, activa (String)
```
Nota critica: el campo Java es `activa` (String 'S'/'N'), mapeado a la columna Oracle `activa`.

### Cuenta.java
```
campos: idCuenta (Long), username, rol, idCliente (Long), idRepartidor (Long), nombreActor
```
Almacenada en HttpSession["usuario"]. `nombreActor` es el nombre del cliente o repartidor.

### DominioTipoVehiculo.java
```
campos: tipo (String), activo (String)
```

---

## 4. DTOs (model/dto/)

### LoginRequest.java

```java
@Data
public class LoginRequest {
    @NotBlank(message = "El usuario es obligatorio")
    private String username;

    @NotBlank(message = "La contrasena es obligatoria")
    private String password;
}
```

### RegistroClienteRequest.java

Incluye el campo `ciudad` (agregado en la version actual):

```java
@Data
public class RegistroClienteRequest {
    @NotBlank(message = "El nombre es obligatorio")
    private String nombre;

    private String telefono;

    @NotBlank(message = "La ciudad es obligatoria")
    private String ciudad;

    @NotBlank(message = "La direccion es obligatoria")
    private String direccion;

    @NotBlank(message = "El usuario es obligatorio")
    @Size(min = 4, message = "El usuario debe tener al menos 4 caracteres")
    private String username;

    @NotBlank(message = "La contrasena es obligatoria")
    @Size(min = 6, message = "La contrasena debe tener al menos 6 caracteres")
    private String password;
}
```

### EntregaAsignacionForm.java

**Solo 2 campos** — sin campo idDireccion (la direccion se auto-selecciona en el Service):

```java
@Data
public class EntregaAsignacionForm {
    @NotNull(message = "Debe seleccionar un pedido")
    private Long idPedido;

    @NotNull(message = "Debe seleccionar un repartidor")
    private Long idRepartidor;

    // SIN idDireccion — se selecciona automaticamente en EntregaService.asignarRepartidor()
}
```

### ProductoForm.java

```java
@Data
public class ProductoForm {
    private Long idProducto;           // null para creacion, != null para edicion

    @NotBlank(message = "El nombre es obligatorio")
    private String nombre;

    private String descripcion;

    @NotNull(message = "El precio es obligatorio")
    @DecimalMin(value = "0.01", message = "El precio debe ser mayor a 0")
    private BigDecimal precioUnitario;

    @NotNull(message = "La disponibilidad es obligatoria")
    @Min(value = 0, message = "La disponibilidad no puede ser negativa")
    private Integer disponibilidad;
}
```

### PedidoForm.java

```java
@Data
public class PedidoForm {
    // Lista de pares (idProducto, cantidad) para los items del pedido
    private List<Long> idProductos;
    private List<Integer> cantidades;
}
```

### PagoForm.java

```java
@Data
public class PagoForm {
    @NotNull(message = "El ID del pedido es obligatorio")
    private Long idPedido;

    @NotNull(message = "El monto es obligatorio")
    @DecimalMin(value = "0.01", message = "El monto debe ser mayor a 0")
    private BigDecimal monto;
}
```

---

## 5. DAOs (dao/) — firmas de metodos

### AuthDao.java
```java
public Cuenta login(String username, String password)
// Llama PKG_CUENTA.login. Lanza DataAccessException si ORA-20001.
```

### ClienteDao.java
```java
public void registrar(String nombre, String telefono, String direccion, String username, String password)
// Llama PKG_CLIENTE.registrar. Lanza DataAccessException si ORA-20003 o ORA-20101.

public List<Cliente> listarTodos()
// Llama PKG_CLIENTE.consultar_todos. Retorna todos los clientes.

public Cliente buscarPorId(Long idCliente)
// Llama PKG_CLIENTE.consultar_por_id.

public void actualizar(Long idCliente, String nombre, String telefono, String direccion)
// Llama PKG_CLIENTE.actualizar.
```

### DireccionDao.java
```java
public List<DireccionEntrega> listarPorCliente(Long idCliente)
// Consulta directa sobre DIRECCION_ENTREGA WHERE id_cliente = ?
```

### DominioDao.java
```java
public List<String> listarTiposVehiculo()
// Consulta directa: SELECT tipo FROM DOMINIO_TIPO_VEHICULO WHERE activo='S' ORDER BY tipo
```

### ProductoDao.java
```java
public List<Producto> listarTodos()
// Llama PKG_PRODUCTO.consultar_todos (o consulta directa sobre PRODUCTO)

public List<Producto> listarCatalogo()
// Consulta VW_CATALOGO_ACTIVO

public Producto buscarPorId(Long idProducto)
// Llama PKG_PRODUCTO.consultar_por_id

public void insertar(String nombre, String descripcion, BigDecimal precio, Integer disponibilidad)
// Llama PKG_PRODUCTO.insertar

public void actualizar(Long idProducto, String nombre, String descripcion, BigDecimal precio)
// Llama PKG_PRODUCTO.actualizar

public void ajustarStock(Long idProducto, Integer delta)
// Llama PKG_PRODUCTO.ajustar_stock. Lanza DataAccessException si ORA-20202.
```

### PedidoDao.java
```java
public long insertar(Long idCliente)
// Llama PKG_PEDIDO.insertar. Retorna id_pedido generado. Lanza ORA-20302 si cliente tiene pedido activo.

public void agregarProducto(Long idPedido, Long idProducto, Integer cantidad)
// Llama PKG_PEDIDO.agregar_producto. Lanza ORA-20202 si stock insuficiente.

public List<Pedido> listarPorCliente(Long idCliente)
// Llama PKG_PEDIDO.consultar_por_cliente

public Pedido buscarPorId(Long idPedido)
// Llama PKG_PEDIDO.consultar_por_id

public List<Pedido> listarTodos()
// Llama PKG_PEDIDO.consultar_todos

public List<PedidoProducto> listarProductosDePedido(Long idPedido)
// Consulta PEDIDO_PRODUCTO JOIN PRODUCTO WHERE id_pedido = ?
```

### RepartidorDao.java
```java
public void registrar(String nombre, String telefono, String tipoVehiculo, String username, String password)
// Llama PKG_REPARTIDOR.registrar

public void actualizar(Long idRepartidor, String nombre, String telefono, String tipoVehiculo)
// Llama PKG_REPARTIDOR.actualizar

public List<Repartidor> listarTodos()
// Llama PKG_REPARTIDOR.consultar_todos — NO incluye fecha_ingreso

public List<Repartidor> listarTodosConFecha()
// CONSULTA DIRECTA sobre tabla REPARTIDOR con columna fecha_ingreso
// Usar este metodo cuando se necesite mostrar fecha_ingreso (tabla admin)

public List<Repartidor> listarDisponibles()
// Llama PKG_REPARTIDOR.consultar_disponibles

public Repartidor buscarPorId(Long idRepartidor)
// Llama PKG_REPARTIDOR.consultar_por_id
```

**Implementacion de listarTodosConFecha():**
```java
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
            if (rs.getDate("fecha_ingreso") != null) {
                r.setFechaIngreso(rs.getDate("fecha_ingreso").toLocalDate());
            }
            return r;
        }
    );
}
```

### EntregaDao.java
```java
public void registrarPago(Long idPedido, BigDecimal monto)
// Llama PKG_ENTREGA.registrar_pago (crea PAGO con estado PENDIENTE)

public void marcarPagado(Long idPedido)
// Ejecuta: UPDATE PAGO SET estado_pago='PAGADO' WHERE id_pedido=?
// (llamado inmediatamente despues de registrarPago en EntregaService)

public void asignarRepartidor(Long idPedido, Long idRepartidor, Long idDireccion, String observaciones)
// Llama PKG_ENTREGA.asignar_repartidor (4 parametros)

public void marcarEntregado(Long idEntrega)
// Llama PKG_ENTREGA.marcar_entregado

public List<Entrega> listarPorRepartidor(Long idRepartidor)
// Llama PKG_ENTREGA.consultar_por_repartidor

public List<Entrega> listarTodos()
// Llama PKG_ENTREGA.consultar_todos

public List<Entrega> listarPendientesAdmin()
// Llama PKG_ENTREGA.consultar_pendientes_admin
```

---

## 6. Services (service/) — firmas de metodos

### AuthService.java
```java
public Cuenta login(String username, String password)
```

### ClienteService.java
```java
@Transactional
public void registrar(RegistroClienteRequest form)
// 1. clienteDao.registrar(nombre, telefono, direccion, username, password)
// 2. Obtiene id_cliente del nuevo registro
// 3. jdbc.update INSERT INTO DIRECCION_ENTREGA (SEQ_DIRECCION.NEXTVAL, idCliente, form.getDireccion(), form.getCiudad(), 'S')

public List<Cliente> listar()

public Cliente buscarPorId(Long idCliente)
```

### ProductoService.java
```java
public List<Producto> listarTodos()

public List<Producto> listarCatalogo()

public Producto buscarPorId(Long idProducto)

public void crear(ProductoForm form)

public void actualizar(Long idProducto, ProductoForm form)

public void ajustarStock(Long idProducto, Integer delta)
```

### PedidoService.java
```java
public void crearPedido(Long idCliente, List<Long> idProductos, List<Integer> cantidades)
// 1. long idPedido = pedidoDao.insertar(idCliente)
// 2. Para cada par (idProducto, cantidad): pedidoDao.agregarProducto(idPedido, idProducto, cantidad)

public List<Pedido> listarPorCliente(Long idCliente)

public Pedido buscarPorId(Long idPedido)

public List<Pedido> listarTodos()
```

### RepartidorService.java
```java
public List<Repartidor> listarTodos()
// Usa repartidorDao.listarTodos() — SIN fecha_ingreso

public List<Repartidor> listarConFecha()
// Usa repartidorDao.listarTodosConFecha() — CON fecha_ingreso
// Usar este metodo para la vista admin/repartidores.html

public List<Repartidor> listarDisponibles()
// Usa repartidorDao.listarDisponibles()

public Repartidor buscarPorId(Long idRepartidor)

public void registrar(String nombre, String telefono, String tipoVehiculo, String username, String password)

public void actualizar(Long idRepartidor, String nombre, String telefono, String tipoVehiculo)
```

**Nota sobre listarConFecha vs listarTodos:**
- `listarTodos()` → llama PKG_REPARTIDOR.consultar_todos → NO tiene fecha_ingreso
- `listarConFecha()` → llama query directa a tabla REPARTIDOR → SI tiene fecha_ingreso
- `RepartidorController.listar()` usa `listarConFecha()` para mostrar la tabla completa con fecha_ingreso

### EntregaService.java

```java
public void registrarPago(Long idPedido, BigDecimal montoPagado)
// 1. Consulta valor_total de PEDIDO WHERE id_pedido=?
// 2. Si montoPagado.compareTo(valorTotal) != 0 → lanza IllegalArgumentException
//    con mensaje "El monto debe ser exactamente [valorTotal]"
// 3. entregaDao.registrarPago(idPedido, montoPagado)        <- crea PAGO estado PENDIENTE
// 4. entregaDao.marcarPagado(idPedido)                      <- UPDATE estado_pago='PAGADO'

public void asignarRepartidor(Long idPedido, Long idRepartidor, String observaciones)
// 1. Auto-selecciona la direccion activa del cliente del pedido:
//    SELECT D.id_direccion FROM DIRECCION_ENTREGA D
//    JOIN PEDIDO P ON P.id_cliente = D.id_cliente
//    WHERE P.id_pedido = ? AND D.activa = 'S' FETCH FIRST 1 ROW ONLY
// 2. entregaDao.asignarRepartidor(idPedido, idRepartidor, idDireccion, observaciones)

public void marcarEntregado(Long idEntrega)

public List<Entrega> listarPorRepartidor(Long idRepartidor)

public List<Entrega> listarTodos()
```

---

## 7. Controllers (controller/) — rutas y vistas

### AuthController.java
```
GET  /login          → auth/login.html
POST /login          → redirect segun rol
GET  /logout         → redirect /login
GET  /registro       → auth/registro.html
POST /registro       → redirect /login (exito) o auth/registro (error)
```

### CatalogoController.java
```
GET  /catalogo       → catalogo/index.html
     model: "productos" = productoService.listarCatalogo()
```

### PedidoController.java
```
GET  /pedidos/nuevo      → pedido/nuevo.html
     model: "productos" = productoService.listarCatalogo()
POST /pedidos            → redirect /pedidos/{idPedido} (exito) o pedido/nuevo (error)
GET  /pedidos/historial  → pedido/historial.html
     model: "pedidos" = pedidoService.listarPorCliente(idCliente)
GET  /pedidos/{id}       → pedido/detalle.html
     model: "pedido" = pedidoService.buscarPorId(id)
GET  /pedidos/{id}/pagar → pedido/pago-form.html
POST /pedidos/{id}/pagar → redirect /pedidos/{id} (exito) o pago-form (error)
```

### AdminController.java
```
GET  /admin              → admin/dashboard.html
GET  /admin/pedido/{id}  → admin/pedido-detalle.html
GET  /admin/reporte/graficos    → admin/reporte-graficos.html
GET  /admin/reporte/historial   → admin/reporte-historial.html
GET  /admin/reporte/populares   → admin/reporte-populares.html
```
`reporteGraficos()` genera el rango de 7 dias en Java, pre-computa ticketPromedio con BigDecimal.divide(RoundingMode.HALF_UP), y pre-formatea totalSemanaFmt con NumberFormat.getCurrencyInstance().

### ProductoController.java
```
GET  /admin/productos           → admin/productos.html
GET  /admin/productos/nuevo     → admin/producto-form.html
POST /admin/productos           → redirect /admin/productos
GET  /admin/productos/{id}/editar → admin/producto-form.html
POST /admin/productos/{id}      → redirect /admin/productos
POST /admin/productos/{id}/stock → redirect /admin/productos
```

### RepartidorController.java
```
GET  /admin/repartidores            → admin/repartidores.html
     model: "repartidores" = repartidorService.listarConFecha()   ← usa listarConFecha()
GET  /admin/repartidores/nuevo      → admin/repartidor-form.html
POST /admin/repartidores            → redirect /admin/repartidores
GET  /admin/repartidores/{id}/editar → admin/repartidor-form.html
POST /admin/repartidores/{id}       → redirect /admin/repartidores
```

### EntregaController.java
```
GET  /admin/entregas            → admin/entregas.html
GET  /admin/entregas/asignar    → admin/entrega-asignar.html
     model: "pedidos" = pedidoService.listarPendientesDePago()
     model: "repartidores" = repartidorService.listarDisponibles()
POST /admin/entregas/asignar    → redirect /admin/entregas (exito) o entrega-asignar (error)
GET  /admin/pago/{idPedido}     → admin/pago-form.html
POST /admin/pago                → redirect /admin/entregas (exito)
GET  /repartidor/mis-entregas   → repartidor/mis-entregas.html
POST /repartidor/entregas/{id}/entregar → redirect /repartidor/mis-entregas
```

---

## 8. Templates Thymeleaf — descripcion de cada plantilla

### layout/master.html

Layout base compartido por todas las paginas autenticadas.

- Carga Bootstrap 5.3.3 y Bootstrap Icons 1.11.3 via CDN en el `<head>`.
- Carga Google Fonts Inter via CDN.
- Navbar con fondo `#1e1b4b`, logo "FastDelivery", nombre y rol del usuario en sesion, boton Salir.
- Navbar responsive con `data-bs-toggle="collapse"` de Bootstrap 5.
- Footer simple.
- Bloque de contenido: `<main class="main-content">`.

Directiva Thymeleaf para usar el layout desde una plantilla hija:
```html
<html th:replace="~{layout/master :: layout(~{::title}, ~{::main})}">
```

**ADVERTENCIA CRITICA**: solo el contenido dentro de `<main>` en la plantilla hija llega al navegador. Los scripts fuera de `<main>` son descartados por el layout.

### auth/login.html

Pagina standalone (no usa master.html). Fondo: `linear-gradient(135deg, #0f0c29, #302b63, #24243e)`. Carga Bootstrap 5 propio. Formulario centrado con campos username y password, enlace a /registro.

### auth/registro.html

Pagina standalone. Mismo fondo degradado que login. Formulario con 6 campos: nombre, telefono, ciudad, direccion, username, password.

### catalogo/index.html

Usa master.html. Cuadricula de tarjetas Bootstrap (col-md-4 col-lg-3). Cada tarjeta muestra nombre, descripcion, precio y stock. **Sin boton "Pedir" por producto**; el usuario va a Nuevo Pedido desde el menu.

### pedido/nuevo.html

Usa master.html. Tabla de productos con columna de checkbox, nombre, precio, cantidad (input number) y subtotal. Fila de total al pie. Los scripts de calculo dinamico (checkbox → subtotal → total) estan dentro de `<main>`.

### pedido/historial.html

Usa master.html. Tabla Bootstrap con pedidos del cliente. Badges de estado. Columna de acciones con enlace a detalle.

### pedido/detalle.html

Usa master.html. Layout de 3 tarjetas: (1) datos del pedido, (2) lista de productos, (3) informacion de pago y entrega. Muestra boton "Pagar" si el pedido esta RECIBIDO y no tiene pago.

### pedido/pago-form.html

Usa master.html. Formulario con el total del pedido mostrado como referencia y campo para ingresar el monto exacto.

### admin/dashboard.html

Usa master.html. Tarjetas de metricas con iconos de Bootstrap Icons. Tabla de repartidores con badges. Botones de acceso rapido.

### admin/productos.html

Usa master.html. Tabla Bootstrap con todos los productos. Por fila: indicador visual de stock, boton Editar, control inline de ajuste de stock (input + boton).

### admin/producto-form.html

Usa master.html. Formulario create/edit con nombre, descripcion, precio, disponibilidad. Validacion frontend con Bootstrap validated forms.

### admin/repartidores.html

Usa master.html. Tabla con repartidores incluyendo la columna fecha_ingreso. Los datos vienen de `repartidorService.listarConFecha()`.

### admin/repartidor-form.html

Usa master.html. Formulario con nombre, telefono, select de tipo vehiculo (cargado de DominioDao), username, password.

### admin/entregas.html

Usa master.html. Tabla de entregas con estados. **SIN boton "Confirmar pago"** — el pago se confirma automaticamente cuando el cliente paga.

### admin/entrega-asignar.html

Usa master.html. Formulario con **solo 2 campos**: select de pedido (pedidos RECIBIDO con pago PAGADO) y select de repartidor (solo DISPONIBLES). Sin campo de direccion.

### admin/pedido-detalle.html

Usa master.html. Vista detallada de un pedido desde la perspectiva del administrador. 3 tarjetas (datos, productos, pago/entrega).

### admin/pago-form.html

Usa master.html. Formulario de registro de pago desde panel de administrador. ID pedido y monto exacto.

### admin/reporte-graficos.html

Usa master.html. Graficos de barras+linea (actividad semanal) y dona (distribucion de estados). Usa Chart.js 4.4.3. **TODOS los scripts `<script>` estan dentro de `<main>`**.

### admin/reporte-historial.html

Usa master.html. Tabla completa de todos los pedidos del sistema. `<tfoot>` con el total acumulado de todos los pedidos.

### admin/reporte-populares.html

Usa master.html. Top 10 de productos mas vendidos. Medallas (emoji o icono) para los 3 primeros. Barras de progreso Bootstrap con porcentaje relativo al mas popular.

### repartidor/mis-entregas.html

Usa master.html. Tabla de entregas asignadas al repartidor en sesion. Boton "Marcar entregado" para entregas EN_CAMINO. Acordeon Bootstrap para registrar intentos fallidos.

### error/error.html

Pagina standalone (no usa master.html). Mismo fondo degradado oscuro que login. Muestra el mensaje de error de Spring y un boton para volver al inicio.

---

*SIGEDO - Estructura del Proyecto v2.0 - Mayo 2026*
