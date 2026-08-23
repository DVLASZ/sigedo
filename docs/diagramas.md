# Diagramas del Proyecto SIGEDO

> Todos los diagramas están en sintaxis **Mermaid**.
>
> **Cómo visualizarlos:**
> - **VS Code** — extensión "Markdown Preview Mermaid Support"
> - **IntelliJ IDEA** — plugin "Mermaid"
> - **Online** — https://mermaid.live (pegar el bloque de código)
> - **GitHub / GitLab** — se renderizan automáticamente en archivos `.md`

---

## Índice

1. [Diagrama de Casos de Uso](#1-diagrama-de-casos-de-uso)
2. [Diagrama Entidad-Relación — Conceptual](#2-diagrama-entidad-relación--conceptual)
3. [Diagrama Relacional — Modelo Físico](#3-diagrama-relacional--modelo-físico)
4. [Diagrama de Clases UML — Capa de Datos](#4-diagrama-de-clases-uml--capa-de-datos)
5. [Diagrama de Clases UML — Capa de Negocio](#5-diagrama-de-clases-uml--capa-de-negocio)
6. [Diagrama de Secuencia — Login](#6-diagrama-de-secuencia--login)
7. [Diagrama de Secuencia — Crear Pedido](#7-diagrama-de-secuencia--crear-pedido)
8. [Diagrama de Secuencia — Pago y Asignación de Repartidor](#8-diagrama-de-secuencia--pago-y-asignación-de-repartidor)
9. [Diagrama de Secuencia — Marcar Entregado](#9-diagrama-de-secuencia--marcar-entregado)
10. [Diagrama de Actividad — Registro de Cliente](#10-diagrama-de-actividad--registro-de-cliente)
11. [Diagrama de Actividad — Flujo Completo de Domicilio](#11-diagrama-de-actividad--flujo-completo-de-domicilio)
12. [Diagrama de Estados — Pedido](#12-diagrama-de-estados--pedido)
13. [Diagrama de Estados — Entrega](#13-diagrama-de-estados--entrega)
14. [Diagrama de Estados — Pago](#14-diagrama-de-estados--pago)
15. [Diagrama de Componentes — Arquitectura en Capas](#15-diagrama-de-componentes--arquitectura-en-capas)
16. [Diagrama de Despliegue](#16-diagrama-de-despliegue)

---

## 1. Diagrama de Casos de Uso

Tres actores: **Cliente**, **Administrador**, **Repartidor**.

```mermaid
flowchart LR
    CL(["👤 Cliente"])
    AD(["👤 Administrador"])
    RE(["👤 Repartidor"])

    subgraph UC["Casos de Uso — SIGEDO"]
        direction TB
        subgraph PUB["Acceso Público"]
            UC1["RF01 · Iniciar sesión"]
            UC2["RF02 · Registrarse como cliente"]
        end
        subgraph CLI["Módulo Cliente"]
            UC3["RF03 · Ver catálogo de productos"]
            UC4["RF04 · Crear pedido"]
            UC5["RF05 · Ver historial de pedidos"]
            UC6["RF06 · Pagar pedido"]
        end
        subgraph ADM["Módulo Administrador"]
            UC7["RF07 · Gestionar productos (CRUD)"]
            UC8["RF08 · Gestionar repartidores (CRUD)"]
            UC9["RF09 · Asignar repartidor a pedido"]
            UC10["RF10 · Ver dashboard y KPIs"]
            UC11["RF11 · Ver reportes de actividad"]
        end
        subgraph REP["Módulo Repartidor"]
            UC12["RF12 · Ver entregas asignadas"]
            UC13["RF13 · Marcar entrega como entregada"]
        end
    end

    CL --> UC1
    CL --> UC2
    CL --> UC3
    CL --> UC4
    CL --> UC5
    CL --> UC6

    AD --> UC1
    AD --> UC7
    AD --> UC8
    AD --> UC9
    AD --> UC10
    AD --> UC11

    RE --> UC1
    RE --> UC12
    RE --> UC13
```

---

## 2. Diagrama Entidad-Relación — Conceptual

Muestra las entidades principales con sus atributos clave y las cardinalidades de las relaciones.

```mermaid
erDiagram
    CLIENTE {
        number id_cliente PK
        varchar nombre
        varchar telefono
        varchar cli_estado
        date    fecha_registro
    }

    REPARTIDOR {
        number id_repartidor PK
        varchar nombre
        varchar tipo_vehiculo
        varchar estado_laboral
        varchar estado_operativo
        date    fecha_ingreso
    }

    CUENTA {
        number  id_cuenta PK
        varchar username
        varchar rol
        char    activa
        number  id_cliente    FK
        number  id_repartidor FK
    }

    PRODUCTO {
        number  id_producto PK
        varchar nombre
        number  precio_unitario
        number  disponibilidad
        number  stock_minimo
        char    activo
    }

    PEDIDO {
        number id_pedido PK
        number id_cliente FK
        varchar ped_estado
        number  valor_total
        date    fecha_solicitud
    }

    PEDIDO_PRODUCTO {
        number id_pedido    PK
        number id_producto  PK
        number cantidad
        number precio_captura
    }

    PAGO {
        number id_pago PK
        number id_pedido FK
        number monto
        varchar estado_pago
        date    fecha_pago
    }

    ENTREGA {
        number  id_entrega PK
        number  id_pedido     FK
        number  id_repartidor FK
        number  id_direccion  FK
        varchar ent_estado
        date    fecha_asignacion
        date    fecha_entrega
    }

    DIRECCION_ENTREGA {
        number  id_direccion PK
        number  id_cliente   FK
        varchar calle
        varchar ciudad
        char    activa
    }

    LOG_STOCK_ALERTA {
        number  id_alerta PK
        number  id_producto FK
        varchar nivel
        date    fecha_alerta
    }

    DOMINIO_TIPO_VEHICULO {
        number  id_tipo PK
        varchar tipo
        char    activo
    }

    CLIENTE            ||--o{ PEDIDO             : "realiza"
    CLIENTE            ||--o{ DIRECCION_ENTREGA  : "registra"
    CLIENTE            ||--o| CUENTA             : "accede via"
    REPARTIDOR         ||--o| CUENTA             : "accede via"
    REPARTIDOR         }o--|| DOMINIO_TIPO_VEHICULO : "clasifica por"
    PEDIDO             ||--|{ PEDIDO_PRODUCTO    : "contiene"
    PRODUCTO           ||--|{ PEDIDO_PRODUCTO    : "incluido en"
    PEDIDO             ||--o| PAGO               : "tiene"
    PEDIDO             ||--o| ENTREGA            : "genera"
    REPARTIDOR         ||--o{ ENTREGA            : "atiende"
    DIRECCION_ENTREGA  ||--o{ ENTREGA            : "destino de"
    PRODUCTO           ||--o{ LOG_STOCK_ALERTA   : "genera alertas"
```

---

## 3. Diagrama Relacional — Modelo Físico

Muestra todas las tablas con sus columnas, tipos, llaves primarias y foráneas tal como están en Oracle.

```mermaid
erDiagram
    CLIENTE {
        number  id_cliente     PK "SEQ_CLIENTE"
        varchar nombre
        varchar telefono
        varchar direccion
        varchar correo
        varchar cli_estado         "activo / inactivo"
        date    fecha_registro
    }

    REPARTIDOR {
        number  id_repartidor  PK "SEQ_REPARTIDOR"
        varchar nombre
        varchar telefono
        varchar tipo_vehiculo
        varchar estado_laboral     "activo / inactivo"
        varchar estado_operativo   "DISPONIBLE / OCUPADO"
        date    fecha_ingreso
    }

    CUENTA {
        number  id_cuenta      PK "SEQ_CUENTA"
        varchar username
        varchar contrasena
        varchar rol                "CLIENTE / REPARTIDOR / ADMINISTRADOR"
        char    activa             "S / N"
        number  id_cliente    FK
        number  id_repartidor FK
    }

    DOMINIO_TIPO_VEHICULO {
        number  id_tipo  PK
        varchar tipo
        char    activo         "S / N"
    }

    PRODUCTO {
        number  id_producto    PK "SEQ_PRODUCTO"
        varchar nombre
        varchar descripcion
        number  precio_unitario
        number  disponibilidad
        number  stock_minimo
        char    activo             "S / N"
    }

    PEDIDO {
        number  id_pedido      PK "SEQ_PEDIDO"
        number  id_cliente     FK
        varchar ped_estado         "RECIBIDO / EN_CAMINO / ENTREGADO / CANCELADO"
        number  valor_subtotal
        number  valor_total
        date    fecha_solicitud
    }

    PEDIDO_PRODUCTO {
        number  id_pedido   PK "FK"
        number  id_producto PK "FK"
        number  cantidad
        number  precio_captura
    }

    PAGO {
        number  id_pago     PK "SEQ_PAGO"
        number  id_pedido   FK
        number  monto
        varchar estado_pago     "PENDIENTE / PAGADO / RECHAZADO"
        date    fecha_pago
    }

    ENTREGA {
        number  id_entrega     PK "SEQ_ENTREGA"
        number  id_pedido      FK
        number  id_repartidor  FK
        number  id_direccion   FK
        varchar ent_estado         "EN_CAMINO / ENTREGADO / CANCELADO"
        varchar observaciones
        number  intentos
        date    fecha_asignacion
        date    fecha_entrega
    }

    DIRECCION_ENTREGA {
        number  id_direccion  PK "SEQ_DIRECCION"
        number  id_cliente    FK
        varchar calle
        varchar barrio
        varchar ciudad
        char    activa             "S / N — nota: es femenino"
    }

    LOG_STOCK_ALERTA {
        number  id_alerta      PK "SEQ_LOG_STOCK"
        number  id_producto    FK
        varchar nombre_producto
        number  disponibilidad
        number  stock_minimo
        varchar nivel              "SIN_STOCK / CRITICO"
        date    fecha_alerta
    }

    CLIENTE            ||--o{ PEDIDO            : "id_cliente"
    CLIENTE            ||--o{ DIRECCION_ENTREGA : "id_cliente"
    CLIENTE            ||--o| CUENTA            : "id_cliente"
    REPARTIDOR         ||--o| CUENTA            : "id_repartidor"
    PEDIDO             ||--|{ PEDIDO_PRODUCTO   : "id_pedido"
    PRODUCTO           ||--|{ PEDIDO_PRODUCTO   : "id_producto"
    PEDIDO             ||--o| PAGO              : "id_pedido"
    PEDIDO             ||--o| ENTREGA           : "id_pedido"
    REPARTIDOR         ||--o{ ENTREGA           : "id_repartidor"
    DIRECCION_ENTREGA  ||--o{ ENTREGA           : "id_direccion"
    PRODUCTO           ||--o{ LOG_STOCK_ALERTA  : "id_producto"
```

---

## 4. Diagrama de Clases UML — Capa de Datos

Modelos Java y sus DAOs.

```mermaid
classDiagram
    direction TB

    class Cuenta {
        -Long idCuenta
        -String username
        -String rol
        -Long idCliente
        -Long idRepartidor
        -String nombreActor
    }

    class Cliente {
        -Long idCliente
        -String nombre
        -String telefono
        -String direccion
        -String correo
        -String cliEstado
        -LocalDate fechaRegistro
    }

    class Repartidor {
        -Long idRepartidor
        -String nombre
        -String telefono
        -String tipoVehiculo
        -String estadoLaboral
        -String estadoOperativo
        -LocalDate fechaIngreso
    }

    class Producto {
        -Long idProducto
        -String nombre
        -String descripcion
        -BigDecimal precioUnitario
        -Integer disponibilidad
        -Integer stockMinimo
        -String activo
    }

    class Pedido {
        -Long idPedido
        -Long idCliente
        -String pedEstado
        -BigDecimal valorSubtotal
        -BigDecimal valorTotal
        -LocalDate fechaSolicitud
        -String nombreCliente
    }

    class PedidoProducto {
        -Long idPedido
        -Long idProducto
        -Integer cantidad
        -BigDecimal precioCaptura
        -String nombreProducto
    }

    class Entrega {
        -Long idEntrega
        -Long idPedido
        -Long idRepartidor
        -Long idDireccion
        -String entEstado
        -String observaciones
        -Integer intentos
        -LocalDate fechaAsignacion
        -LocalDate fechaEntrega
        -String nombreCliente
        -String direccionCompleta
    }

    class Pago {
        -Long idPago
        -Long idPedido
        -BigDecimal monto
        -String estadoPago
        -LocalDate fechaPago
    }

    class DireccionEntrega {
        -Long idDireccion
        -Long idCliente
        -String calle
        -String ciudad
        -String activa
    }

    class AuthDao {
        +Cuenta login(String username, String password)
    }

    class ClienteDao {
        +void registrar(String nombre, String tel, String dir, String user, String pass)
        +List~Cliente~ listarTodos()
        +Cliente buscarPorId(Long idCliente)
        +void actualizar(Long id, String nombre, String tel, String dir)
    }

    class RepartidorDao {
        +void registrar(String nombre, String tel, String tipo, String user, String pass)
        +void actualizar(Long id, String nombre, String tel, String tipo)
        +List~Repartidor~ listarTodos()
        +List~Repartidor~ listarTodosConFecha()
        +List~Repartidor~ listarDisponibles()
        +Repartidor buscarPorId(Long id)
    }

    class ProductoDao {
        +void insertar(String nombre, String desc, BigDecimal precio, Integer disp)
        +void actualizar(Long id, String nombre, String desc, BigDecimal precio)
        +void ajustarStock(Long idProducto, Integer delta)
        +List~Producto~ listarCatalogo()
        +List~Producto~ listarTodos()
        +Producto buscarPorId(Long id)
    }

    class PedidoDao {
        +long insertar(Long idCliente)
        +void agregarProducto(Long idPedido, Long idProducto, Integer cantidad)
        +List~Pedido~ listarTodos()
        +List~Pedido~ listarPorCliente(Long idCliente)
        +Pedido buscarPorId(Long idPedido)
        +List~PedidoProducto~ listarProductosDePedido(Long idPedido)
    }

    class EntregaDao {
        +void registrarPago(Long idPedido, BigDecimal monto)
        +void marcarPagado(Long idPedido)
        +void asignarRepartidor(Long idPedido, Long idRep, Long idDir, String obs)
        +void marcarEntregado(Long idEntrega)
        +List~Entrega~ listarPorRepartidor(Long idRep)
        +List~Entrega~ listarTodos()
        +List~Entrega~ listarPendientesAdmin()
    }

    class DireccionDao {
        +List~DireccionEntrega~ listarPorCliente(Long idCliente)
    }

    class DominioDao {
        +List~String~ listarTiposVehiculo()
    }

    AuthDao ..> Cuenta
    ClienteDao ..> Cliente
    RepartidorDao ..> Repartidor
    ProductoDao ..> Producto
    PedidoDao ..> Pedido
    PedidoDao ..> PedidoProducto
    EntregaDao ..> Entrega
    EntregaDao ..> Pago
    DireccionDao ..> DireccionEntrega
```

---

## 5. Diagrama de Clases UML — Capa de Negocio

Services, Controllers, DTOs y clases de configuración.

```mermaid
classDiagram
    direction TB

    class LoginRequest {
        +String username
        +String password
    }

    class RegistroClienteRequest {
        +String nombre
        +String telefono
        +String ciudad
        +String direccion
        +String username
        +String password
    }

    class ProductoForm {
        +Long idProducto
        +String nombre
        +String descripcion
        +BigDecimal precioUnitario
        +Integer disponibilidad
    }

    class PedidoForm {
        +List~Long~ idProductos
        +List~Integer~ cantidades
    }

    class EntregaAsignacionForm {
        +Long idPedido
        +Long idRepartidor
    }

    class PagoForm {
        +Long idPedido
        +BigDecimal monto
    }

    class AuthService {
        +Cuenta login(String username, String password)
    }

    class ClienteService {
        +void registrar(RegistroClienteRequest form) @Transactional
        +List~Cliente~ listar()
        +Cliente buscarPorId(Long id)
    }

    class ProductoService {
        +List~Producto~ listarCatalogo()
        +List~Producto~ listarTodos()
        +Producto buscarPorId(Long id)
        +void crear(ProductoForm form)
        +void actualizar(Long id, ProductoForm form)
        +void ajustarStock(Long id, Integer delta)
    }

    class PedidoService {
        +void crearPedido(Long idCliente, List~Long~ ids, List~Integer~ cant)
        +List~Pedido~ listarPorCliente(Long idCliente)
        +Pedido buscarPorId(Long id)
        +List~Pedido~ listarTodos()
    }

    class RepartidorService {
        +List~Repartidor~ listarTodos()
        +List~Repartidor~ listarConFecha()
        +List~Repartidor~ listarDisponibles()
        +Repartidor buscarPorId(Long id)
        +void registrar(String nombre, String tel, String tipo, String user, String pass)
        +void actualizar(Long id, String nombre, String tel, String tipo)
    }

    class EntregaService {
        +void registrarPago(Long idPedido, BigDecimal monto)
        +void asignarRepartidor(Long idPedido, Long idRep, String obs)
        +void marcarEntregado(Long idEntrega)
        +List~Entrega~ listarPorRepartidor(Long idRep)
        +List~Entrega~ listarTodos()
    }

    class AuthController {
        +GET login()
        +POST login(LoginRequest)
        +GET logout()
        +GET registro()
        +POST registro(RegistroClienteRequest)
    }

    class CatalogoController {
        +GET index()
    }

    class PedidoController {
        +GET nuevo()
        +POST crearPedido(PedidoForm)
        +GET historial()
        +GET detalle(Long id)
        +GET pagarForm(Long id)
        +POST pagar(PagoForm)
    }

    class AdminController {
        +GET dashboard()
        +GET pedidoDetalle(Long id)
        +GET reporteGraficos()
        +GET reporteHistorial()
        +GET reportePopulares()
    }

    class ProductoController {
        +GET listar()
        +GET formNuevo()
        +POST crear(ProductoForm)
        +GET formEditar(Long id)
        +POST actualizar(Long id, ProductoForm)
        +POST ajustarStock(Long id, Integer delta)
    }

    class RepartidorController {
        +GET listar()
        +GET formNuevo()
        +POST registrar(RepartidorForm)
        +GET formEditar(Long id)
        +POST actualizar(Long id, RepartidorForm)
    }

    class EntregaController {
        +GET listarAdmin()
        +GET formAsignar()
        +POST asignar(EntregaAsignacionForm)
        +GET misEntregas()
        +POST marcarEntregado(Long idEntrega)
    }

    class AuthInterceptor {
        +boolean preHandle(req, res, handler)
    }

    class DatabaseConfig {
        +JdbcTemplate jdbcTemplate(DataSource)
    }

    class WebConfig {
        +addInterceptors(InterceptorRegistry)
    }

    AuthController --> AuthService
    CatalogoController --> ProductoService
    PedidoController --> PedidoService
    PedidoController --> ProductoService
    AdminController --> PedidoService
    AdminController --> RepartidorService
    AdminController --> EntregaService
    ProductoController --> ProductoService
    RepartidorController --> RepartidorService
    RepartidorController --> DominioDao
    EntregaController --> EntregaService
    EntregaController --> PedidoService
    EntregaController --> RepartidorService

    AuthService --> AuthDao
    ClienteService --> ClienteDao
    ProductoService --> ProductoDao
    PedidoService --> PedidoDao
    RepartidorService --> RepartidorDao
    EntregaService --> EntregaDao
    EntregaService --> PedidoDao

    WebConfig --> AuthInterceptor
```

---

## 6. Diagrama de Secuencia — Login

Flujo completo desde que el usuario ingresa credenciales hasta ser redirigido por rol.

```mermaid
sequenceDiagram
    actor Usuario
    participant Browser
    participant AuthController
    participant AuthService
    participant AuthDao
    participant Oracle as Oracle XE (PKG_CUENTA)
    participant Session as HttpSession

    Usuario->>Browser: Ingresa username y password
    Browser->>AuthController: POST /login {username, password}
    AuthController->>AuthService: login(username, password)
    AuthService->>AuthDao: login(username, password)
    AuthDao->>Oracle: CALL PKG_CUENTA.login(?, ?, cursor_OUT)
    Note over Oracle: Verifica username existe<br/>Verifica activa = 'S'<br/>Verifica password<br/>JOIN CLIENTE / REPARTIDOR<br/>Retorna nombre_actor

    alt Credenciales válidas
        Oracle-->>AuthDao: ResultSet {id_cuenta, username, rol, id_cliente, id_repartidor, nombre_actor}
        AuthDao-->>AuthService: Cuenta objeto
        AuthService-->>AuthController: Cuenta objeto
        AuthController->>Session: setAttribute("usuario", cuenta)
        alt rol = CLIENTE
            AuthController-->>Browser: redirect /catalogo
        else rol = ADMINISTRADOR
            AuthController-->>Browser: redirect /admin
        else rol = REPARTIDOR
            AuthController-->>Browser: redirect /repartidor/mis-entregas
        end
    else Credenciales inválidas (ORA-20001)
        Oracle-->>AuthDao: DataAccessException (ORA-20001)
        AuthDao-->>AuthController: DataAccessException propagada
        AuthController-->>Browser: auth/login.html con error "Credenciales inválidas"
    end
```

---

## 7. Diagrama de Secuencia — Crear Pedido

Incluye la cadena de llamadas inter-paquete y el disparo automático del trigger.

```mermaid
sequenceDiagram
    actor Cliente
    participant PedidoController
    participant PedidoService
    participant PedidoDao
    participant PKG_PEDIDO as Oracle (PKG_PEDIDO)
    participant PKG_PRODUCTO as Oracle (PKG_PRODUCTO)
    participant TRG as TRG_PEDIDO_TOTAL

    Cliente->>PedidoController: POST /pedidos {idProductos[], cantidades[]}
    PedidoController->>PedidoService: crearPedido(idCliente, ids, cantidades)

    PedidoService->>PedidoDao: insertar(idCliente)
    PedidoDao->>PKG_PEDIDO: CALL PKG_PEDIDO.insertar(idCliente, idPedido_OUT)
    Note over PKG_PEDIDO: Llama PKG_CLIENTE.fn_cliente_activo()<br/>INSERT PEDIDO estado=RECIBIDO
    PKG_PEDIDO-->>PedidoDao: idPedido (OUT)
    PedidoDao-->>PedidoService: long idPedido

    loop Para cada producto seleccionado
        PedidoService->>PedidoDao: agregarProducto(idPedido, idProducto, cantidad)
        PedidoDao->>PKG_PEDIDO: CALL PKG_PEDIDO.agregar_producto(?, ?, ?)
        Note over PKG_PEDIDO: SAVEPOINT sp_agr_prod<br/>SELECT precio_unitario, disp FOR UPDATE NOWAIT<br/>Verifica stock suficiente<br/>INSERT PEDIDO_PRODUCTO
        PKG_PEDIDO->>PKG_PRODUCTO: ajustar_stock(idProducto, -cantidad)
        Note over PKG_PRODUCTO: SAVEPOINT sp_ajustar_stock<br/>SELECT * FOR UPDATE NOWAIT<br/>UPDATE disponibilidad
        PKG_PRODUCTO-->>PKG_PEDIDO: (ok)
        PKG_PEDIDO-->>TRG: dispara AFTER INSERT en PEDIDO_PRODUCTO
        Note over TRG: COMPOUND TRIGGER<br/>AFTER EACH ROW: acumula id_pedido<br/>AFTER STATEMENT: UPDATE PEDIDO.valor_total
        TRG-->>PedidoDao: (automático)
        PedidoDao-->>PedidoService: (ok)
    end

    PedidoService-->>PedidoController: (ok)
    PedidoController-->>Cliente: redirect /pedidos/{idPedido}
```

---

## 8. Diagrama de Secuencia — Pago y Asignación de Repartidor

Muestra el pago automático y la auto-selección de dirección.

```mermaid
sequenceDiagram
    actor Cliente
    actor Admin
    participant PedidoController
    participant EntregaController
    participant EntregaService
    participant EntregaDao
    participant JdbcTemplate as JdbcTemplate (directo)
    participant PKG_ENTREGA as Oracle (PKG_ENTREGA)
    participant PKG_REPARTIDOR as Oracle (PKG_REPARTIDOR)

    Note over Cliente,PedidoController: === FLUJO DE PAGO ===
    Cliente->>PedidoController: POST /pedidos/{id}/pagar {monto}
    PedidoController->>EntregaService: registrarPago(idPedido, monto)
    EntregaService->>JdbcTemplate: SELECT valor_total FROM PEDIDO WHERE id_pedido=?
    JdbcTemplate-->>EntregaService: valorTotal (BigDecimal)

    alt monto != valorTotal
        EntregaService-->>PedidoController: IllegalArgumentException "monto incorrecto"
        PedidoController-->>Cliente: pago-form.html con error
    else monto == valorTotal (compareTo)
        EntregaService->>EntregaDao: registrarPago(idPedido, monto)
        EntregaDao->>PKG_ENTREGA: CALL PKG_ENTREGA.registrar_pago(idPedido, monto, id_OUT)
        Note over PKG_ENTREGA: Verifica pedido existe<br/>Verifica no hay pago previo<br/>INSERT PAGO estado=PENDIENTE
        PKG_ENTREGA-->>EntregaDao: idPago (OUT)
        EntregaDao->>JdbcTemplate: UPDATE PAGO SET estado_pago='PAGADO' WHERE id_pedido=?
        Note over JdbcTemplate: Pago confirmado automáticamente
        EntregaService-->>PedidoController: (ok)
        PedidoController-->>Cliente: redirect /pedidos/{id} con estado PAGADO
    end

    Note over Admin,EntregaController: === FLUJO DE ASIGNACIÓN ===
    Admin->>EntregaController: POST /admin/entregas/asignar {idPedido, idRepartidor}
    EntregaController->>EntregaService: asignarRepartidor(idPedido, idRepartidor, obs)
    EntregaService->>JdbcTemplate: SELECT id_direccion FROM DIRECCION_ENTREGA<br/>JOIN PEDIDO WHERE id_pedido=? AND activa='S'<br/>FETCH FIRST 1 ROW ONLY
    Note over JdbcTemplate: Auto-selección de dirección activa
    JdbcTemplate-->>EntregaService: idDireccion
    EntregaService->>EntregaDao: asignarRepartidor(idPedido, idRep, idDir, obs)
    EntregaDao->>PKG_ENTREGA: CALL PKG_ENTREGA.asignar_repartidor(?, ?, ?, id_OUT)
    Note over PKG_ENTREGA: SAVEPOINT sp_asignar_repartidor<br/>Verifica PEDIDO estado=RECIBIDO<br/>Verifica PAGO estado=PAGADO<br/>Llama PKG_REPARTIDOR.fn_repartidor_disponible()<br/>INSERT ENTREGA estado=EN_CAMINO<br/>UPDATE PEDIDO estado=EN_CAMINO<br/>UPDATE REPARTIDOR estado_op=OCUPADO
    PKG_ENTREGA->>PKG_REPARTIDOR: fn_repartidor_disponible(idRep)
    PKG_REPARTIDOR-->>PKG_ENTREGA: boolean
    PKG_ENTREGA-->>EntregaDao: idEntrega (OUT)
    EntregaDao-->>EntregaService: (ok)
    EntregaService-->>EntregaController: (ok)
    EntregaController-->>Admin: redirect /admin/entregas
```

---

## 9. Diagrama de Secuencia — Marcar Entregado

Muestra SELECT FOR UPDATE NOWAIT y el disparo de TRG_ENTREGA_ESTADO.

```mermaid
sequenceDiagram
    actor Repartidor
    participant EntregaController
    participant EntregaService
    participant EntregaDao
    participant PKG_ENTREGA as Oracle (PKG_ENTREGA)
    participant TRG_ENTREGA as TRG_ENTREGA_ESTADO

    Repartidor->>EntregaController: POST /repartidor/entregas/{id}/entregar
    EntregaController->>EntregaService: marcarEntregado(idEntrega)
    EntregaService->>EntregaDao: marcarEntregado(idEntrega)
    EntregaDao->>PKG_ENTREGA: CALL PKG_ENTREGA.marcar_entregado(idEntrega, obs)

    Note over PKG_ENTREGA: SELECT * INTO v_ent FROM ENTREGA<br/>WHERE id_entrega=? FOR UPDATE NOWAIT
    alt fila bloqueada por otra sesión
        PKG_ENTREGA-->>EntregaDao: ORA-00054 (NOWAIT)
        EntregaDao-->>EntregaController: DataAccessException
        EntregaController-->>Repartidor: Error: entrega en uso
    else fila disponible
        Note over PKG_ENTREGA: v_ent.ent_estado debe ser EN_CAMINO<br/>Verifica PAGO.estado_pago = PAGADO<br/>UPDATE ENTREGA estado=ENTREGADO, fecha_entrega=SYSDATE<br/>UPDATE PEDIDO estado=ENTREGADO<br/>UPDATE REPARTIDOR estado_op=DISPONIBLE
        PKG_ENTREGA-->>TRG_ENTREGA: dispara AFTER UPDATE OF ent_estado
        Note over TRG_ENTREGA: WHEN (OLD.ent_estado <> NEW.ent_estado)<br/>Backup: UPDATE PEDIDO=ENTREGADO<br/>UPDATE REPARTIDOR=DISPONIBLE<br/>(idempotente — usa condiciones de guarda)
        TRG_ENTREGA-->>PKG_ENTREGA: (automático)
        PKG_ENTREGA-->>EntregaDao: (ok)
        EntregaDao-->>EntregaService: (ok)
        EntregaService-->>EntregaController: (ok)
        EntregaController-->>Repartidor: redirect /repartidor/mis-entregas
    end
```

---

## 10. Diagrama de Actividad — Registro de Cliente

```mermaid
flowchart TD
    A([Inicio]) --> B[Cliente accede a /registro]
    B --> C[Completa los 6 campos del formulario]
    C --> D{Validacion del formulario OK?}
    D -->|Errores en campos requeridos| C
    D -->|Datos validos| E[ClienteService.registrar - anotado Transactional]
    E --> F{Username ya existe en BD?}
    F -->|Si - ORA-20102| G[Error devuelto al formulario]
    G --> C
    F -->|No| H[SAVEPOINT sp_registrar_cliente]
    H --> I[INSERT CLIENTE via SEQ_CLIENTE.NEXTVAL]
    I --> J["PKG_CUENTA.crear_cuenta_cliente - INSERT CUENTA rol=CLIENTE"]
    J --> K{Fallo al crear la cuenta?}
    K -->|Si - username duplicado| L["ROLLBACK TO SAVEPOINT - deshace el INSERT de CLIENTE"]
    L --> C
    K -->|No| M["INSERT DIRECCION_ENTREGA - activa=S via SEQ_DIRECCION"]
    M --> N{Transaccion completa sin excepciones?}
    N -->|No - excepcion en alguna operacion| O[Spring aplica ROLLBACK total]
    O --> C
    N -->|Si| P[COMMIT automatico al salir del metodo Transactional]
    P --> Q[Redirect a /login con mensaje de exito]
    Q --> Z([Fin])
```

---

## 11. Diagrama de Actividad — Flujo Completo de Domicilio

Desde que el cliente hace el pedido hasta que el repartidor lo entrega.

```mermaid
flowchart TD
    A([Cliente autenticado]) --> B[Navega catalogo en /catalogo]
    B --> C[Selecciona productos y cantidades en /pedidos/nuevo]
    C --> D{Stock disponible?}
    D -->|Stock insuficiente - ORA-20202| C
    D -->|OK| E["PEDIDO creado estado=RECIBIDO - TRG_PEDIDO_TOTAL calcula total - stock descontado"]
    E --> F[Cliente accede al formulario de pago del pedido]
    F --> G[Ingresa el monto a pagar]
    G --> H{Monto igual al valor total del pedido?}
    H -->|No coincide - monto incorrecto| I[Error devuelto al formulario de pago]
    I --> F
    H -->|Exacto - BigDecimal.compareTo| J["INSERT PAGO estado=PENDIENTE - UPDATE estado=PAGADO automatico"]
    J --> K([Admin en panel de asignacion])
    K --> L[Selecciona pedido RECIBIDO con pago PAGADO]
    L --> M[Selecciona repartidor DISPONIBLE]
    M --> N["EntregaService auto-selecciona primera DIRECCION_ENTREGA activa del cliente"]
    N --> O{PKG_ENTREGA.asignar_repartidor}
    O -->|Repartidor no disponible - ORA-20502| M
    O -->|Pedido no en estado RECIBIDO - ORA-20508| L
    O -->|Pago no PAGADO - ORA-20501| K
    O -->|OK| P["INSERT ENTREGA=EN_CAMINO - UPDATE PEDIDO=EN_CAMINO - UPDATE REPARTIDOR=OCUPADO"]
    P --> Q([Repartidor ve entrega asignada en mis-entregas])
    Q --> R[Realiza la entrega fisica al cliente]
    R --> S["POST /repartidor/entregas/:id/entregar"]
    S --> T{PKG_ENTREGA.marcar_entregado - SELECT FOR UPDATE NOWAIT}
    T -->|Fila bloqueada por otra sesion - ORA-00054| S
    T -->|Pago no PAGADO - ORA-20501| Q
    T -->|OK| U["UPDATE ENTREGA=ENTREGADO - UPDATE PEDIDO=ENTREGADO - UPDATE REPARTIDOR=DISPONIBLE"]
    U --> V[TRG_ENTREGA_ESTADO dispara como red de seguridad]
    V --> W([Pedido ENTREGADO - Repartidor DISPONIBLE])
```

---

## 12. Diagrama de Estados — Pedido

```mermaid
stateDiagram-v2
    [*] --> RECIBIDO : PKG_PEDIDO.insertar()\nCliente crea el pedido

    RECIBIDO --> EN_CAMINO : PKG_ENTREGA.asignar_repartidor()\nPago confirmado + repartidor asignado

    EN_CAMINO --> ENTREGADO : PKG_ENTREGA.marcar_entregado()\nRepartidor completa la entrega

    EN_CAMINO --> CANCELADO : (uso interno BD)\nCancelación de entrega

    RECIBIDO --> CANCELADO : (uso interno BD)

    ENTREGADO --> [*]
    CANCELADO --> [*]

    note right of RECIBIDO
        - Pago aún no registrado
        - Stock ya descontado
        - valor_total calculado por TRG_PEDIDO_TOTAL
    end note

    note right of EN_CAMINO
        - PAGO.estado_pago = PAGADO
        - REPARTIDOR.estado_op = OCUPADO
        - ENTREGA registrada
    end note

    note right of ENTREGADO
        - REPARTIDOR.estado_op = DISPONIBLE
        - ENTREGA.fecha_entrega registrada
        - TRG_ENTREGA_ESTADO lo confirma
    end note
```

---

## 13. Diagrama de Estados — Entrega

```mermaid
stateDiagram-v2
    [*] --> EN_CAMINO : PKG_ENTREGA.asignar_repartidor()\nINSERT ENTREGA con estado inicial EN_CAMINO

    EN_CAMINO --> ENTREGADO : PKG_ENTREGA.marcar_entregado()\nSELECT FOR UPDATE NOWAIT\nVerifica PAGO = PAGADO

    EN_CAMINO --> CANCELADO : Cancelación\n(propagado a PEDIDO)

    ENTREGADO --> [*]
    CANCELADO --> [*]

    note right of EN_CAMINO
        Trigger TRG_ENTREGA_ESTADO
        detecta el cambio de estado
        y propaga las actualizaciones
        a PEDIDO y REPARTIDOR
    end note

    note right of ENTREGADO
        - PEDIDO.ped_estado = ENTREGADO
        - REPARTIDOR.estado_op = DISPONIBLE
        - fecha_entrega = SYSDATE
    end note
```

---

## 14. Diagrama de Estados — Pago

```mermaid
stateDiagram-v2
    [*] --> PENDIENTE : PKG_ENTREGA.registrar_pago()\nINSERT PAGO estado=PENDIENTE

    PENDIENTE --> PAGADO : UPDATE PAGO estado=PAGADO\nEjecutado inmediatamente por EntregaService\n(estado PENDIENTE existe microsegundos)

    PENDIENTE --> RECHAZADO : (no ocurre en flujo normal)

    PAGADO --> [*]
    RECHAZADO --> [*]

    note right of PENDIENTE
        EntregaService.registrarPago() valida
        que monto == valor_total con
        BigDecimal.compareTo() ANTES
        de crear el registro PAGO
    end note

    note right of PAGADO
        Prerequisito para:
        PKG_ENTREGA.asignar_repartidor()
        PKG_ENTREGA.marcar_entregado()
    end note
```

---

## 15. Diagrama de Componentes — Arquitectura en Capas

```mermaid
flowchart TD
    subgraph CLIENT["🌐 Capa de Presentación (Browser)"]
        BR["Navegador Web\nBootstrap 5.3 · Bootstrap Icons · Chart.js"]
    end

    subgraph SPRING["☕ Aplicación Spring Boot 4.0.6 — puerto 8080"]
        direction TB

        subgraph INTERCEPTOR["Interceptor"]
            AI["AuthInterceptor\nVerifica sesión + rol en cada petición"]
        end

        subgraph MVC["Spring MVC — Controllers"]
            CTRL["AuthController · CatalogoController · PedidoController\nAdminController · ProductoController · RepartidorController · EntregaController"]
        end

        subgraph TMPL["Thymeleaf SSR Templates"]
            TH["layout/master.html + 16 plantillas\nth:replace · th:each · th:field"]
        end

        subgraph SVC["Capa de Servicio"]
            S["AuthService · ClienteService · ProductoService\nPedidoService · RepartidorService · EntregaService"]
        end

        subgraph DAO["Capa de Acceso a Datos"]
            D["AuthDao · ClienteDao · ProductoDao · PedidoDao\nRepartidorDao · EntregaDao · DireccionDao · DominioDao"]
        end

        subgraph CONFIG["Configuración"]
            DB["DatabaseConfig\nJdbcTemplate bean"]
            WC["WebConfig\nInterceptor registry"]
        end

        subgraph POOL["HikariCP Connection Pool"]
            HC["Hasta 10 conexiones a Oracle\nconfigurado en application.yaml"]
        end
    end

    subgraph ORACLE["🗄️ Oracle XE 21c — puerto 1521 / XEPDB1"]
        direction TB
        subgraph PKG["6 Paquetes PL/SQL"]
            P["PKG_CUENTA · PKG_CLIENTE · PKG_PRODUCTO\nPKG_PEDIDO · PKG_REPARTIDOR · PKG_ENTREGA"]
        end
        subgraph TRG["5 Triggers"]
            T["TRG_PEDIDO_TOTAL · TRG_STOCK_MINIMO\nTRG_ENTREGA_ESTADO · TRG_AUDITORIA_CLIENTE · TRG_CUENTA_BAJA"]
        end
        subgraph VW["3 Vistas"]
            V["VW_CATALOGO_ACTIVO\nVW_PEDIDOS_COMPLETO\nVW_RESUMEN_REPARTIDORES"]
        end
        subgraph TBL["11 Tablas"]
            TB["CLIENTE · REPARTIDOR · CUENTA · PRODUCTO\nPEDIDO · PEDIDO_PRODUCTO · PAGO · ENTREGA\nDIRECCION_ENTREGA · LOG_STOCK_ALERTA · DOMINIO_TIPO_VEHICULO"]
        end
    end

    BR <-->|"HTTP request / HTML response"| AI
    AI --> MVC
    MVC --> TMPL
    MVC --> SVC
    SVC --> DAO
    DAO --> DB
    DB --> HC
    HC <-->|"JDBC CallableStatement\nSYS_REFCURSOR OUT"| PKG
    PKG --> TBL
    TRG -.->|"dispara automáticamente"| TBL
    PKG -.->|"llama inter-paquete"| PKG
    VW -->|"SELECT directo"| TBL
```

---

## 16. Diagrama de Despliegue

```mermaid
flowchart LR
    subgraph DEV["Equipo de Desarrollo / PC Local"]
        direction TB

        subgraph JVM["JVM — Spring Boot (puerto 8080)"]
            APP["SigedoApplication.java\n@SpringBootApplication"]
        end

        subgraph ORA["Oracle Database XE 21c (puerto 1521)"]
            SVC_ORA["Listener: XEPDB1\nUsuario: PROYECTO_DELIVERY"]
        end

        subgraph IDE["IntelliJ IDEA"]
            SRC["Código fuente\nsrc/main/java"]
            RES["Recursos\nsrc/main/resources"]
        end

        subgraph TOOLS["Herramientas BD"]
            SQD["SQL Developer\nFD_00 → FD_06 scripts"]
        end
    end

    subgraph USER["Usuario Final"]
        BR["Navegador Web\nChrome / Firefox / Edge"]
    end

    BR <-->|"HTTP 8080\nHTML generado por Thymeleaf"| JVM
    JVM <-->|"JDBC Thin Driver\njdbc:oracle:thin:@localhost:1521/XEPDB1\noracle.jdbc.OracleDriver"| ORA
    IDE -->|"Maven build + run"| JVM
    SQD -->|"Scripts DDL/DML/PL-SQL"| ORA

    style DEV fill:#f0f4ff,stroke:#4f46e5
    style USER fill:#f0fdf4,stroke:#059669
```

---

## Resumen de Objetos Oracle

| Tipo | Cantidad | Nombres |
|------|----------|---------|
| Tablas | 11 | CLIENTE, REPARTIDOR, CUENTA, PRODUCTO, DOMINIO_TIPO_VEHICULO, PEDIDO, PEDIDO_PRODUCTO, PAGO, ENTREGA, DIRECCION_ENTREGA, LOG_STOCK_ALERTA |
| Secuencias | 8+ | SEQ_CLIENTE, SEQ_REPARTIDOR, SEQ_CUENTA, SEQ_PRODUCTO, SEQ_PEDIDO, SEQ_PAGO, SEQ_ENTREGA, SEQ_DIRECCION |
| Paquetes PL/SQL | 6 | PKG_CUENTA, PKG_CLIENTE, PKG_PRODUCTO, PKG_PEDIDO, PKG_REPARTIDOR, PKG_ENTREGA |
| Triggers | 5 | TRG_PEDIDO_TOTAL, TRG_STOCK_MINIMO, TRG_ENTREGA_ESTADO, TRG_AUDITORIA_CLIENTE, TRG_CUENTA_BAJA |
| Vistas | 3 | VW_CATALOGO_ACTIVO, VW_PEDIDOS_COMPLETO, VW_RESUMEN_REPARTIDORES |

---

*SIGEDO — Diagramas del Proyecto v1.0 — Mayo 2026*
