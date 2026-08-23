# SRS — Especificación de Requisitos de Software
# SIGEDO · Sistema de Gestión de Pedidos y Entregas
## FastDelivery S.A.

| Campo        | Detalle                                                           |
|--------------|-------------------------------------------------------------------|
| **Versión**  | 3.0 (definitiva — fusión Spring Boot + Oracle)                    |
| **Fecha**    | Mayo 2026                                                         |
| **Estado**   | Completado                                                        |
| **Proyecto** | SIGEDO — Sistema de Gestión de Entregas y Distribución Organizada |
| **Empresa**  | FastDelivery S.A.                                                 |
| **Tipo**     | Proyecto académico                                                |
| **Stack**    | Spring Boot 4 · Oracle XE 21c · Thymeleaf 3 · Bootstrap 5.3.3   |

### Integrantes del equipo

| Nombre completo                | Rol en el proyecto               |
|--------------------------------|----------------------------------|
| Edward Esteban Davila Salazar  | Desarrollador principal / Arquitecto |
| Ivan Alexander Lopez Lasso     | Desarrollador backend / BD       |
| Duvan Alexis Hoyos Meneses     | Desarrollador / Analista         |
| Laura Isabel Sánchez Fernández | Desarrolladora / QA              |
| Sindy Paola Caicedo Amú        | Analista / Documentación         |

---

## Tabla de Contenido

1. [Introducción](#1-introducción)
2. [Descripción General del Sistema](#2-descripción-general-del-sistema)
3. [Actores, Roles y Permisos](#3-actores-roles-y-permisos)
4. [Arquitectura del Sistema](#4-arquitectura-del-sistema)
5. [Estructura de Directorios del Proyecto](#5-estructura-de-directorios-del-proyecto)
6. [Configuración Oracle JDBC](#6-configuración-oracle-jdbc)
7. [Layout Maestro y Páginas Thymeleaf](#7-layout-maestro-y-páginas-thymeleaf)
8. [Módulos Funcionales y Pantallas](#8-módulos-funcionales-y-pantallas)
9. [Los 5 CRUDs del Sistema](#9-los-5-cruds-del-sistema)
10. [Los Reportes del Administrador](#10-los-reportes-del-administrador)
11. [Requisitos Funcionales](#11-requisitos-funcionales)
12. [Requisitos No Funcionales](#12-requisitos-no-funcionales)
13. [Reglas de Negocio](#13-reglas-de-negocio)
14. [El Proceso de Negocio — Flujos Principales](#14-el-proceso-de-negocio--flujos-principales)
15. [Autenticación y Control de Acceso](#15-autenticación-y-control-de-acceso)
16. [Mapa de Endpoints MVC](#16-mapa-de-endpoints-mvc)
17. [Llamadas a PL/SQL desde Java](#17-llamadas-a-plsql-desde-java)
18. [Esquema de Base de Datos](#18-esquema-de-base-de-datos)
19. [Objetos de Base de Datos (Paquetes, Triggers, Vistas)](#19-objetos-de-base-de-datos)
20. [Interfaz de Usuario](#20-interfaz-de-usuario)
21. [Casos de Uso](#21-casos-de-uso)
22. [Historias de Usuario con Implementación](#22-historias-de-usuario-con-implementación)
23. [Restricciones y Decisiones de Diseño](#23-restricciones-y-decisiones-de-diseño)
24. [Glosario Técnico](#24-glosario-técnico)

---

## 1. Introducción

### 1.1 Propósito

Este documento especifica los requisitos funcionales y no funcionales del sistema **SIGEDO** (Sistema de Gestión de Entregas y Distribución Organizada) para la empresa **FastDelivery S.A.** Está dirigido al equipo de desarrollo y a los evaluadores académicos del proyecto.

### 1.2 Alcance

SIGEDO es una aplicación web de gestión de pedidos y domicilios que permite:

- A los **clientes**: registrarse, explorar el catálogo de productos, crear pedidos y pagar el monto exacto.
- Al **administrador**: gestionar productos, clientes, repartidores, asignar entregas y consultar reportes.
- A los **repartidores**: visualizar sus entregas asignadas y confirmarlas o registrar fallos.

El sistema **no cubre**: logística de rutas, facturación fiscal, notificaciones push, pagos en línea mediante pasarelas externas, gestión de proveedores ni recuperación automática de contraseñas.

### 1.3 Definiciones y Acrónimos

| Término    | Definición |
|------------|------------|
| SIGEDO     | Sistema de Gestión de Entregas y Distribución Organizada |
| RF         | Requisito Funcional |
| RNF        | Requisito No Funcional |
| BR         | Regla de Negocio (Business Rule) |
| HU         | Historia de Usuario |
| CA         | Criterio de Aceptación |
| PL/SQL     | Procedural Language / Structured Query Language — extensión procedimental de Oracle |
| PKG        | Package (paquete PL/SQL) |
| TRG        | Trigger (disparador de BD) |
| VW         | View (vista de BD) |
| DTO        | Data Transfer Object |
| POJO       | Plain Old Java Object |
| MVC        | Model-View-Controller |
| CDN        | Content Delivery Network |
| ORA-20xxx  | Código de error personalizado de Oracle (RAISE_APPLICATION_ERROR) |
| SSR        | Server-Side Rendering |
| SP         | Stored Procedure (procedimiento almacenado) |
| CRUD       | Create, Read, Update, Delete |
| JDBC       | Java Database Connectivity |

### 1.4 Referencias

- Spring Boot 4.0.6 Documentation
- Oracle Database 21c PL/SQL Reference
- Bootstrap 5.3.3 Documentation
- Chart.js 4.4.3 Documentation
- Thymeleaf 3.x Documentation

---

## 2. Descripción General del Sistema

### 2.1 Perspectiva del Producto

SIGEDO Web es la implementación web completa del sistema de domicilios de FastDelivery S.A. La base de datos Oracle con toda su lógica PL/SQL es el núcleo del sistema; Spring Boot actúa exclusivamente como capa de presentación y orquestación HTTP.

**Principio fundamental:** Toda la lógica de negocio reside en Oracle (paquetes PL/SQL y triggers). Spring Boot NO reimplementa reglas de negocio en Java, con tres excepciones documentadas:

| Excepción | Clase Java | Razón |
|-----------|-----------|-------|
| Validación de monto exacto de pago | `EntregaService.registrarPago()` | Permite mensaje de error preciso antes de llamar Oracle |
| Selección automática de dirección | `EntregaService.asignarRepartidor()` | Consulta directa JDBC (no es SP Oracle) |
| Rango de 7 días para reportes | `AdminController.reporteGraficos()` | Java evita el CONNECT BY de Oracle |

### 2.2 Flujo Principal del Sistema

```
Cliente crea pedido
  → Cliente paga el monto EXACTO → Pago confirmado AUTOMÁTICAMENTE (PAGADO)
  → Admin asigna repartidor (pedido: EN_CAMINO, repartidor: OCUPADO)
  → Repartidor marca ENTREGADO (pedido: ENTREGADO, repartidor: DISPONIBLE)
```

> **IMPORTANTE:** No existe un paso de "Admin confirma pago". El pago se confirma
> automáticamente cuando el cliente ingresa el monto exacto. No hay botón
> "Confirmar pago" en el panel del administrador.

### 2.3 Funciones Principales

| Módulo                 | Descripción |
|------------------------|-------------|
| Autenticación          | Login, logout, registro de clientes con creación automática de dirección |
| Catálogo               | Vista de productos activos con precio y stock (sin botón "Pedir" por tarjeta) |
| Pedidos                | Crear pedido seleccionando productos con checkboxes y cantidades |
| Pagos                  | Registro con validación de monto exacto y confirmación automática |
| Entregas (Admin)       | Asignación de repartidor (solo 2 campos: pedido + repartidor) |
| Entregas (Repartidor)  | Confirmar entrega exitosa o registrar fallo con acordeón Bootstrap |
| Reportes               | Gráficos de 7 días (Chart.js), historial de pedidos, top de productos populares |
| CRUD Clientes          | Alta y edición de clientes |
| CRUD Repartidores      | Alta y edición con credenciales de acceso |
| CRUD Productos         | Alta, edición y ajuste de stock inline |

### 2.4 Entorno de Operación

| Componente      | Versión / Detalle |
|-----------------|-------------------|
| Java JDK        | 21 LTS |
| Spring Boot     | 4.0.6 |
| Oracle XE       | 21c |
| Thymeleaf       | 3.x |
| Bootstrap       | 5.3.3 (vía CDN) |
| Bootstrap Icons | 1.11.3 (vía CDN) |
| Chart.js        | 4.4.3 (vía CDN) |
| Google Fonts    | Inter (vía CDN) |
| Maven           | 3.x |
| Servidor        | Embedded Tomcat (Spring Boot) |
| Puerto          | 8080 |
| URL base        | `http://localhost:8080` |

### 2.5 Restricciones de Diseño

- No se usa Spring Security; la autenticación es manual con `HttpSession`.
- No se usa JPA/Hibernate; todo acceso a BD es con `JdbcTemplate` y `CallableStatement`.
- No hay API REST; todo es SSR (Server-Side Rendering) con Thymeleaf.
- Las librerías de frontend se cargan desde CDN; no se empaquetan en el JAR.
- El sistema no tiene flujo de "confirmar pago" por parte del administrador.
- La dirección de entrega se selecciona automáticamente; el admin no la elige.

---

## 3. Actores, Roles y Permisos

### 3.1 Roles del sistema

| Rol               | Valor en CUENTA.rol | Cómo se crea | URL inicial tras login |
|-------------------|---------------------|--------------|------------------------|
| **CLIENTE**       | `CLIENTE`           | Auto-registro público (`/registro`) | `/catalogo` |
| **ADMINISTRADOR** | `ADMINISTRADOR`     | Dato semilla en FD_02_DML.sql | `/admin` |
| **REPARTIDOR**    | `REPARTIDOR`        | El administrador lo crea | `/repartidor/mis-entregas` |

### 3.2 Permisos por módulo

| Módulo / Acción                     | CLIENTE | ADMINISTRADOR | REPARTIDOR |
|-------------------------------------|:-------:|:-------------:|:----------:|
| Login / registro                    | ✅      | ✅            | ✅         |
| Ver catálogo de productos           | ✅      | —             | —          |
| Crear pedido                        | ✅      | —             | —          |
| Pagar pedido                        | ✅      | —             | —          |
| Ver historial de pedidos propios    | ✅      | —             | —          |
| Dashboard admin + reportes          | —       | ✅            | —          |
| CRUD Clientes                       | —       | ✅            | —          |
| CRUD Repartidores                   | —       | ✅            | —          |
| CRUD Productos                      | —       | ✅            | —          |
| Gestión de entregas / asignación    | —       | ✅            | —          |
| Registrar pago (panel admin)        | —       | ✅            | —          |
| Ver mis entregas asignadas          | —       | —             | ✅         |
| Marcar entregado / registrar fallo  | —       | —             | ✅         |

### 3.3 Panel de inicio por rol

| Rol           | URL de inicio | Contenido principal |
|---------------|---------------|---------------------|
| ADMINISTRADOR | `/admin`      | 3 KPIs (clientes, repartidores, entregas pendientes), tabla de repartidores, acciones rápidas |
| CLIENTE       | `/catalogo`   | Grilla de tarjetas de productos disponibles |
| REPARTIDOR    | `/repartidor/mis-entregas` | Tabla de entregas asignadas con KPIs de actividad |

---

## 4. Arquitectura del Sistema

### 4.1 Diagrama de capas

```
┌──────────────────────────────────────────────────────────────────┐
│                      NAVEGADOR WEB                               │
│     HTML renderizado por Thymeleaf (SSR)                         │
│  Bootstrap 5.3.3 · Bootstrap Icons 1.11.3 · Chart.js 4.4.3      │
│  Google Fonts Inter · (todos desde CDN)                          │
└──────────────────────┬───────────────────────────────────────────┘
                       │ HTTP GET / POST
┌──────────────────────▼───────────────────────────────────────────┐
│          SPRING BOOT 4.0.6 — Tomcat embebido puerto 8080         │
│                                                                  │
│  AuthInterceptor ──► verifica sesión + rol en cada request       │
│                                                                  │
│  CONTROLLERS (@Controller)                                       │
│  AuthController · AdminController · CatalogoController          │
│  PedidoController · ProductoController · EntregaController      │
│  RepartidorController                                            │
│               │                                                  │
│  SERVICES (@Service)                                             │
│  AuthService · ClienteService(@Transactional) · ProductoService  │
│  PedidoService · RepartidorService · EntregaService             │
│               │                                                  │
│  DAOs (@Repository) — JdbcTemplate + CallableStatement          │
│  AuthDao · ClienteDao · ProductoDao · PedidoDao                 │
│  EntregaDao · RepartidorDao · DireccionDao · DominioDao         │
└──────────────────────┬───────────────────────────────────────────┘
                       │ JDBC (ojdbc11) + HikariCP
┌──────────────────────▼───────────────────────────────────────────┐
│       ORACLE XE 21c — esquema PROYECTO_DELIVERY                  │
│  password: delivery2026                                          │
│                                                                  │
│  6 PAQUETES: PKG_CUENTA · PKG_CLIENTE · PKG_PRODUCTO            │
│              PKG_PEDIDO · PKG_REPARTIDOR · PKG_ENTREGA           │
│                                                                  │
│  5 TRIGGERS: TRG_PEDIDO_TOTAL · TRG_STOCK_ALERTA               │
│              TRG_ENTREGA_ESTADO · TRG_STOCK_ACTIVAR             │
│              TRG_CUENTA_ROL                                      │
│                                                                  │
│  3 VISTAS: VW_CATALOGO_ACTIVO · VW_PEDIDOS_COMPLETO            │
│            VW_RESUMEN_REPARTIDORES                               │
│                                                                  │
│  11 TABLAS + 8 SECUENCIAS                                        │
└──────────────────────────────────────────────────────────────────┘
```

### 4.2 Paquetes Java (com.sigedo.sigedo)

```
com.sigedo.sigedo
│
├── SigedoApplication.java           ← clase main (@SpringBootApplication)
│
├── config/
│   ├── DatabaseConfig.java          ← bean JdbcTemplate
│   └── WebConfig.java               ← registro del AuthInterceptor
│
├── interceptor/
│   └── AuthInterceptor.java         ← control de sesión y rol por URL prefix
│
├── model/                           ← entidades Java (espejo de tablas Oracle)
│   ├── Cliente.java
│   ├── Repartidor.java              ← incluye fechaIngreso (LocalDate)
│   ├── Producto.java
│   ├── Pedido.java
│   ├── PedidoProducto.java
│   ├── Entrega.java
│   ├── Pago.java
│   ├── DireccionEntrega.java        ← columna "activa" (no "activo")
│   ├── Cuenta.java                  ← almacenada en HttpSession["usuario"]
│   ├── DominioTipoVehiculo.java
│   └── dto/
│       ├── LoginRequest.java
│       ├── RegistroClienteRequest.java   ← incluye campo ciudad
│       ├── ProductoForm.java
│       ├── PedidoForm.java
│       ├── EntregaAsignacionForm.java    ← solo idPedido + idRepartidor (sin idDireccion)
│       └── PagoForm.java
│
├── dao/                             ← acceso a datos via JdbcTemplate + CallableStatement
│   ├── AuthDao.java
│   ├── ClienteDao.java
│   ├── DireccionDao.java
│   ├── DominioDao.java
│   ├── EntregaDao.java
│   ├── PedidoDao.java
│   ├── ProductoDao.java
│   └── RepartidorDao.java           ← listarTodosConFecha() (query directa con fecha_ingreso)
│
├── service/                         ← lógica de coordinación
│   ├── AuthService.java
│   ├── ClienteService.java          ← registrar() es @Transactional
│   ├── ProductoService.java
│   ├── PedidoService.java
│   ├── RepartidorService.java       ← listarConFecha() expone listarTodosConFecha()
│   └── EntregaService.java          ← registrarPago() valida monto exacto; asignarRepartidor() auto-selecciona dirección
│
└── controller/                      ← controladores MVC (@Controller)
    ├── AuthController.java
    ├── AdminController.java         ← reporteGraficos() genera rango 7 días en Java
    ├── CatalogoController.java
    ├── PedidoController.java
    ├── ProductoController.java
    ├── EntregaController.java
    └── RepartidorController.java    ← usa listarConFecha() para mostrar fecha_ingreso
```

---

## 5. Estructura de Directorios del Proyecto

```
sigedo/
├── pom.xml                                   ← dependencias Maven
├── docs/
│   ├── srs.md                                ← este documento
│   ├── arquitectura.md
│   ├── estructura-proyecto.md
│   ├── manual-usuario.md
│   ├── guia-inicio-rapido.md
│   ├── procedimientos-oracle.md
│   ├── configuracion-bd.md
│   ├── convenciones.md
│   └── db/
│       ├── FD_00_Setup.sql                   ← SYSTEM: crea usuario + permisos
│       ├── FD_01_DDL.sql                     ← tablas, secuencias, vistas
│       ├── FD_02_DML.sql                     ← datos iniciales + parches
│       ├── FD_03_Paquetes.sql                ← 6 paquetes PL/SQL
│       ├── FD_04_Triggers.sql                ← 5 triggers
│       └── FD_06_Permisos.sql                ← SYSTEM: GRANT EXECUTE
└── src/
    └── main/
        ├── java/com/sigedo/sigedo/           ← código Java (ver sección 4.2)
        └── resources/
            ├── application.yaml              ← datasource, server port
            ├── static/
            │   └── css/styles.css            ← variables CSS + clases badge
            └── templates/
                ├── layout/
                │   └── master.html           ← layout base Bootstrap 5 + navbar
                ├── auth/
                │   ├── login.html            ← standalone, fondo degradado
                │   └── registro.html         ← standalone, 6 campos incl. ciudad
                ├── catalogo/
                │   └── index.html            ← grilla de tarjetas, SIN botón "Pedir"
                ├── pedido/
                │   ├── nuevo.html            ← tabla con checkbox+cantidad, scripts en <main>
                │   ├── historial.html        ← tabla con badges de estado
                │   ├── detalle.html          ← 3 tarjetas + ciclo de vida visual
                │   └── pago-form.html        ← formulario monto exacto
                ├── admin/
                │   ├── dashboard.html        ← 3 KPIs + tabla repartidores
                │   ├── productos.html        ← tabla CRUD con ajuste stock inline
                │   ├── producto-form.html
                │   ├── repartidores.html     ← incluye columna fecha_ingreso
                │   ├── repartidor-form.html  ← select tipo vehículo dinámico
                │   ├── entregas.html         ← lista entregas, SIN "Confirmar pago"
                │   ├── entrega-asignar.html  ← 2 campos: pedido + repartidor
                │   ├── pedido-detalle.html
                │   ├── pago-form.html
                │   ├── reporte-graficos.html ← Chart.js, scripts dentro de <main>
                │   ├── reporte-historial.html
                │   └── reporte-populares.html
                ├── repartidor/
                │   └── mis-entregas.html     ← tabla + acordeón Bootstrap para fallos
                └── error/
                    └── error.html            ← standalone, fondo degradado
```

---

## 6. Configuración Oracle JDBC

### 6.1 application.yaml

```yaml
spring:
  datasource:
    url: jdbc:oracle:thin:@localhost:1521/XEPDB1
    username: PROYECTO_DELIVERY
    password: delivery2026
    driver-class-name: oracle.jdbc.OracleDriver
  thymeleaf:
    cache: false
server:
  port: 8080
```

Si Oracle usa SID en lugar de service name: `jdbc:oracle:thin:@localhost:1521:XE`

### 6.2 DatabaseConfig.java

```java
@Configuration
public class DatabaseConfig {
    @Bean
    public JdbcTemplate jdbcTemplate(DataSource dataSource) {
        return new JdbcTemplate(dataSource);
    }
}
```

### 6.3 pom.xml — dependencias clave

```xml
<dependencies>
    <!-- Spring Boot Web (MVC + Tomcat embebido) -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-web</artifactId>
    </dependency>
    <!-- Thymeleaf -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-thymeleaf</artifactId>
    </dependency>
    <!-- Spring JDBC -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-jdbc</artifactId>
    </dependency>
    <!-- Oracle JDBC Driver -->
    <dependency>
        <groupId>com.oracle.database.jdbc</groupId>
        <artifactId>ojdbc11</artifactId>
        <version>23.4.0.24.05</version>
    </dependency>
    <!-- Validation -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-validation</artifactId>
    </dependency>
    <!-- Lombok -->
    <dependency>
        <groupId>org.projectlombok</groupId>
        <artifactId>lombok</artifactId>
        <optional>true</optional>
    </dependency>
</dependencies>
```

---

## 7. Layout Maestro y Páginas Thymeleaf

### 7.1 Directiva de uso del layout

Todas las páginas que usan el layout maestro incluyen al inicio:

```html
<html th:replace="~{layout/master :: layout(~{::title}, ~{::main})}">
```

Esto significa que **solo el contenido dentro del elemento `<main class="main-content">` de la plantilla hija llega al navegador**. Todo lo que esté fuera de `<main>` (incluyendo `<script>`) es **silenciosamente descartado** por Thymeleaf.

### 7.2 ADVERTENCIA CRÍTICA — Scripts dentro de `<main>`

```html
<!-- CORRECTO: el script está dentro de <main>, SÍ llega al navegador -->
<main class="main-content">
    <!-- contenido de la página -->
    <script>
        document.addEventListener('DOMContentLoaded', function() { ... });
    </script>
</main>

<!-- INCORRECTO: el script está fuera de <main>, es DESCARTADO silenciosamente -->
<main class="main-content"> <!-- contenido --> </main>
<script> /* NUNCA LLEGA AL NAVEGADOR */ </script>
```

Esto afecta especialmente a:
- `pedido/nuevo.html` — scripts de checkbox↔cantidad
- `admin/reporte-graficos.html` — inicialización de Chart.js

### 7.3 Páginas standalone (sin layout maestro)

Las siguientes páginas cargan Bootstrap directamente y NO usan `master.html`:

| Página | Ruta | Fondo |
|--------|------|-------|
| Login  | `auth/login.html` | `linear-gradient(135deg, #0f0c29, #302b63, #24243e)` |
| Registro | `auth/registro.html` | Mismo gradiente oscuro |
| Error | `error/error.html` | Mismo gradiente oscuro |

### 7.4 Navbar del layout maestro

- Fondo: `#1e1b4b` (var `--brand-nav`)
- Logo "FastDelivery" con ícono Bootstrap Icons
- Menú dinámico según `session.usuario.rol`
- Nombre del usuario en sesión (`cuenta.nombreActor`)
- Botón "Salir" → GET `/logout`

---

## 8. Módulos Funcionales y Pantallas

### Módulo de Autenticación

| URL | Método | Descripción | Acceso |
|-----|--------|-------------|--------|
| `/login` | GET | Formulario de login | Público |
| `/login` | POST | Procesar login → redirige según rol | Público |
| `/registro` | GET | Formulario de registro de cliente | Público |
| `/registro` | POST | Registrar cliente + crear DIRECCION_ENTREGA | Público |
| `/logout` | GET | Destruir sesión y redirigir a /login | Autenticado |

### Módulo del Cliente

| URL | Método | Descripción |
|-----|--------|-------------|
| `/catalogo` | GET | Grilla de productos activos (VW_CATALOGO_ACTIVO) |
| `/pedidos/nuevo` | GET | Tabla de productos con checkbox+cantidad |
| `/pedidos` | POST | Crear pedido (PKG_PEDIDO.insertar + agregar_producto × N) |
| `/pedidos/historial` | GET | Lista de pedidos del cliente |
| `/pedidos/{id}` | GET | Detalle del pedido (ciclo de vida + productos + pago) |
| `/pedidos/{id}/pago` | GET | Formulario de pago con monto exacto |
| `/pedidos/{id}/pago` | POST | Registrar y confirmar pago automáticamente |

### Módulo del Administrador

| URL | Método | Descripción |
|-----|--------|-------------|
| `/admin` | GET | Dashboard: KPIs + tabla repartidores + acciones |
| `/admin/productos` | GET | Lista todos los productos (activos e inactivos) |
| `/admin/productos/nuevo` | GET | Formulario crear producto |
| `/admin/productos` | POST | Crear producto (PKG_PRODUCTO.insertar) |
| `/admin/productos/{id}/editar` | GET | Formulario editar producto |
| `/admin/productos/{id}` | POST | Actualizar producto |
| `/admin/productos/{id}/stock` | POST | Ajustar stock (delta + o −) |
| `/admin/repartidores` | GET | Lista repartidores con fecha_ingreso |
| `/admin/repartidores/nuevo` | GET | Formulario crear repartidor |
| `/admin/repartidores` | POST | Crear repartidor + cuenta |
| `/admin/repartidores/{id}/editar` | GET | Formulario editar repartidor |
| `/admin/repartidores/{id}` | POST | Actualizar repartidor |
| `/admin/entregas` | GET | Lista todas las entregas |
| `/admin/entregas/asignar` | GET | Formulario asignar repartidor (2 campos) |
| `/admin/entregas/asignar` | POST | Asignar repartidor con auto-selección de dirección |
| `/admin/pedido/{id}` | GET | Detalle de pedido desde perspectiva admin |
| `/admin/pago/{idPedido}` | GET | Formulario de pago desde panel admin |
| `/admin/pago` | POST | Registrar pago desde admin |
| `/admin/reporte/graficos` | GET | Gráficos de 7 días con Chart.js |
| `/admin/reporte/historial` | GET | Historial de todos los pedidos |
| `/admin/reporte/populares` | GET | Top de productos más vendidos |

### Módulo del Repartidor

| URL | Método | Descripción |
|-----|--------|-------------|
| `/repartidor/mis-entregas` | GET | Lista de entregas asignadas con 4 KPIs |
| `/repartidor/entregas/{id}/entregar` | POST | Marcar entrega como entregada |
| `/repartidor/entregas/{id}/fallido` | POST | Registrar intento fallido con observación |

---

## 9. Los 5 CRUDs del Sistema

Cada CRUD implementa las operaciones básicas invocando el paquete Oracle correspondiente.

---

### CRUD 1 — Gestión de Clientes (`/admin` - ClienteDao/ClienteService)
**Paquete Oracle:** `PKG_CLIENTE`  
**Rol:** ADMINISTRADOR

| Operación | Endpoint | Procedimiento Oracle |
|-----------|----------|----------------------|
| Listar | `GET /admin` (sección clientes en dashboard) | `PKG_CLIENTE.consultar_todos` |
| Registrar | via `POST /registro` (auto-registro) | `PKG_CLIENTE.registrar` |
| Actualizar | via panel admin | `PKG_CLIENTE.actualizar` |
| Consultar por ID | via panel admin | `PKG_CLIENTE.consultar_por_id` |

**Campos del formulario de registro:**

| Campo | Tipo | Validación |
|-------|------|------------|
| nombre | texto | @NotBlank |
| telefono | texto | formato numérico (Oracle ORA-20101) |
| ciudad | texto | — |
| direccion | texto | — |
| username | texto | @NotBlank, @Size(min=4), UNIQUE |
| password | texto | @NotBlank, @Size(min=6) |

---

### CRUD 2 — Gestión de Repartidores (`/admin/repartidores`)
**Paquete Oracle:** `PKG_REPARTIDOR`  
**Rol:** ADMINISTRADOR

| Operación | Endpoint | Procedimiento Oracle |
|-----------|----------|----------------------|
| Listar con fecha | `GET /admin/repartidores` | Query directa: `SELECT ... fecha_ingreso FROM REPARTIDOR` |
| Crear | `POST /admin/repartidores` | `PKG_REPARTIDOR.registrar` |
| Editar | `GET/POST /admin/repartidores/{id}/editar` | `PKG_REPARTIDOR.actualizar` |
| Consultar disponibles | (para formulario asignación) | `PKG_REPARTIDOR.consultar_disponibles` |

> **Nota crítica:** `PKG_REPARTIDOR.consultar_todos` NO retorna `fecha_ingreso`.  
> Se usa `RepartidorDao.listarTodosConFecha()` con query directa a la tabla REPARTIDOR.

**El select de tipo_vehiculo** se carga dinámicamente desde `DOMINIO_TIPO_VEHICULO WHERE activo='S'`. Si el administrador agrega un nuevo tipo, aparece automáticamente en el formulario sin recompilar Java.

---

### CRUD 3 — Gestión de Productos (`/admin/productos`)
**Paquete Oracle:** `PKG_PRODUCTO`  
**Rol:** ADMINISTRADOR

| Operación | Endpoint | Procedimiento Oracle |
|-----------|----------|----------------------|
| Listar todos | `GET /admin/productos` | Consulta directa `SELECT * FROM PRODUCTO` |
| Catálogo activos | `GET /catalogo` | `VW_CATALOGO_ACTIVO` |
| Crear | `POST /admin/productos` | `PKG_PRODUCTO.insertar` |
| Editar | `GET/POST /admin/productos/{id}/editar` | `PKG_PRODUCTO.actualizar` |
| Ajustar stock | `POST /admin/productos/{id}/stock` | `PKG_PRODUCTO.ajustar_stock(id, delta)` |

**Indicador visual de stock:**
- Verde: stock > stock_minimo
- Amarillo: 0 < stock ≤ stock_minimo (stock crítico)
- Rojo / "Agotado": stock = 0

---

### CRUD 4 — Gestión de Pedidos (`/pedidos`)
**Paquete Oracle:** `PKG_PEDIDO`  
**Roles:** ADMINISTRADOR (gestión), CLIENTE (crear y ver propios)

| Operación | Endpoint | Procedimiento Oracle | Rol |
|-----------|----------|----------------------|-----|
| Listar todos | `GET /admin` (sección pedidos) | `PKG_PEDIDO.consultar_todos` | ADMIN |
| Detalle | `GET /pedidos/{id}` | `PKG_PEDIDO.consultar_por_id` | ADMIN/CLI |
| Nuevo pedido | `GET /pedidos/nuevo` | `VW_CATALOGO_ACTIVO` | CLIENTE |
| Crear pedido | `POST /pedidos` | `PKG_PEDIDO.insertar` + `agregar_producto` × N | CLIENTE |
| Historial cliente | `GET /pedidos/historial` | `PKG_PEDIDO.consultar_por_cliente` | CLIENTE |

**Flujo creación de pedido (cliente):**
1. GET `/pedidos/nuevo` → tabla con checkbox + campo cantidad
2. POST `/pedidos` → `PedidoService.crearPedido(idCliente, idProductos[], cantidades[])`
3. `PKG_PEDIDO.insertar(idCliente)` → retorna idPedido
4. `PKG_PEDIDO.agregar_producto(idPedido, idProducto, cantidad)` × N
5. `TRG_PEDIDO_TOTAL` recalcula valor_total automáticamente
6. Redirect a `/pedidos/historial`

---

### CRUD 5 — Gestión de Entregas (`/admin/entregas`)
**Paquete Oracle:** `PKG_ENTREGA`  
**Roles:** ADMINISTRADOR (gestión), REPARTIDOR (ver propias y marcar)

| Operación | Endpoint | Procedimiento Oracle | Rol |
|-----------|----------|----------------------|-----|
| Listar todas | `GET /admin/entregas` | `PKG_ENTREGA.consultar_todos` | ADMIN |
| Asignar repartidor | `POST /admin/entregas/asignar` | `PKG_ENTREGA.asignar_repartidor` | ADMIN |
| Registrar pago | `POST /admin/pago` | `PKG_ENTREGA.registrar_pago` | ADMIN |
| Mis entregas | `GET /repartidor/mis-entregas` | `PKG_ENTREGA.consultar_por_repartidor` | REP. |
| Marcar entregado | `POST /repartidor/entregas/{id}/entregar` | `PKG_ENTREGA.marcar_entregado` | REP. |
| Registrar fallo | `POST /repartidor/entregas/{id}/fallido` | `PKG_ENTREGA.marcar_fallido` | REP. |

---

## 10. Los Reportes del Administrador

### Reporte 1 — Gráficos de Actividad (`/admin/reporte/graficos`)

**Acceso:** ADMINISTRADOR  
**Datos:** Últimos 7 días calculados en Java (`LocalDate.now().minusDays(i)`)

| Elemento | Descripción |
|----------|-------------|
| KPI 1 | Total de pedidos en los últimos 7 días |
| KPI 2 | Total de ingresos de la semana (pre-formateado con `NumberFormat`) |
| KPI 3 | Ticket promedio (`BigDecimal.divide(count, 2, RoundingMode.HALF_UP)`) |
| Gráfico 1 | Barras + línea: pedidos (eje izq.) e ingresos (eje der.) por día |
| Gráfico 2 | Doughnut: Top 5 productos más vendidos por unidades |

> Los scripts de Chart.js DEBEN estar dentro de `<main>` (ver sección 7.2).

### Reporte 2 — Historial de Pedidos (`/admin/reporte/historial`)

**Acceso:** ADMINISTRADOR

| Columna | Fuente |
|---------|--------|
| # Pedido | PEDIDO.id_pedido |
| Fecha | PEDIDO.fecha_solicitud |
| Cliente | Nombre del cliente |
| Estado | PEDIDO.ped_estado (badge de color) |
| Total | PEDIDO.valor_total |
| Estado pago | PAGO.estado_pago |
| **Total acumulado** | `<tfoot>` con suma de todos los valores |

### Reporte 3 — Productos Populares (`/admin/reporte/populares`)

**Acceso:** ADMINISTRADOR

| Columna | Fuente |
|---------|--------|
| Posición | 🥇 🥈 🥉 o número |
| Producto | PRODUCTO.nombre |
| Unidades vendidas | SUM(cantidad) — barra de progreso relativa |
| En cuántos pedidos | COUNT(DISTINCT id_pedido) |
| % Popularidad | Relativo al producto con mayor volumen |

---

## 11. Requisitos Funcionales

### RF-01 — Iniciar Sesión

| Campo | Detalle |
|-------|---------|
| **ID** | RF-01 |
| **Actor** | Cliente, Administrador, Repartidor |
| **Prioridad** | Alta |
| **Descripción** | Cualquier usuario con cuenta accede ingresando username y contraseña. |
| **Precondiciones** | El usuario tiene una cuenta en CUENTA. |
| **Flujo** | 1. `/login`. 2. Ingresa username + password. 3. `PKG_CUENTA.login`. 4. Si válido → `HttpSession["usuario"] = Cuenta`. 5. Redirige: ADMIN→`/admin`, REPARTIDOR→`/repartidor/mis-entregas`, CLIENTE→`/catalogo`. |
| **Flujo alternativo** | ORA-20001 → "Usuario o contraseña incorrectos" → vuelve al formulario. |
| **Postcondiciones** | Sesión activa con objeto Cuenta. |

---

### RF-02 — Registrarse como Cliente

| Campo | Detalle |
|-------|---------|
| **ID** | RF-02 |
| **Actor** | Visitante (sin cuenta) |
| **Prioridad** | Alta |
| **Descripción** | Un visitante crea su cuenta de cliente. El sistema crea automáticamente una dirección de entrega. |
| **Campos** | nombre (obligatorio), teléfono (opcional), ciudad (opcional), dirección (opcional), username (mín. 4 chars), contraseña (mín. 6 chars) |
| **Flujo** | 1. `/registro`. 2. Completa formulario. 3. `@Transactional ClienteService.registrar()`. 4. `PKG_CLIENTE.registrar` (crea CLIENTE + CUENTA). 5. `INSERT INTO DIRECCION_ENTREGA(SEQ_DIRECCION.NEXTVAL, idCliente, calle, ciudad, 'S')`. 6. Redirect `/login` con mensaje de éxito. |
| **Errores** | ORA-20003: username ya existe. ORA-20101: teléfono inválido. |
| **Postcondiciones** | CLIENTE + CUENTA + DIRECCION_ENTREGA creados. |
| **Nota crítica** | La columna en DIRECCION_ENTREGA se llama `activa` (femenino), NO `activo`. |

---

### RF-03 — Cerrar Sesión

| Campo | Detalle |
|-------|---------|
| **ID** | RF-03 |
| **Actor** | Cualquier usuario autenticado |
| **Flujo** | Click en "Salir" → GET `/logout` → `session.invalidate()` → Redirect `/login`. |

---

### RF-04 — Ver Catálogo de Productos

| Campo | Detalle |
|-------|---------|
| **ID** | RF-04 |
| **Actor** | Cliente |
| **Prioridad** | Alta |
| **Descripción** | El cliente visualiza la grilla de tarjetas de productos disponibles. |
| **Flujo** | GET `/catalogo` → `VW_CATALOGO_ACTIVO` → grilla Bootstrap col-md-4. |
| **Reglas** | Solo productos con `activo='S'` y `disponibilidad > 0`. Badge amarillo si stock ≤ 5. Badge verde si stock > 5. **No hay botón "Pedir" individual por tarjeta.** El cliente va a Nuevo Pedido desde el menú. |

---

### RF-05 — Crear Nuevo Pedido

| Campo | Detalle |
|-------|---------|
| **ID** | RF-05 |
| **Actor** | Cliente |
| **Prioridad** | Alta |
| **Descripción** | El cliente selecciona productos con cantidades para generar un pedido. |
| **Precondiciones** | Autenticado como CLIENTE. Sin pedido activo (RECIBIDO o EN_CAMINO). |
| **Flujo** | 1. GET `/pedidos/nuevo`. 2. Tabla con checkbox + cantidad. 3. JS sincroniza checkbox↔cantidad (scripts dentro de `<main>`). 4. POST `/pedidos`. 5. `PKG_PEDIDO.insertar` + `agregar_producto` × N. 6. `TRG_PEDIDO_TOTAL` recalcula total. 7. Redirect. |
| **Errores** | ORA-20302: ya tiene pedido activo. ORA-20202: stock insuficiente. Sin ítems: error de validación. |
| **Postcondiciones** | PEDIDO estado=RECIBIDO. Stock reducido. valor_total calculado por trigger. |

---

### RF-06 — Registrar y Confirmar Pago

| Campo | Detalle |
|-------|---------|
| **ID** | RF-06 |
| **Actor** | Cliente |
| **Prioridad** | Alta |
| **Descripción** | El cliente paga ingresando el monto exacto. El sistema lo confirma automáticamente como PAGADO sin intervención del administrador. |
| **Precondiciones** | Pedido en estado RECIBIDO sin pago previo. |
| **Flujo** | 1. GET `/pedidos/{id}/pago`. 2. POST con monto. 3. `EntregaService.registrarPago()`: consulta `valor_total`, compara con `BigDecimal.compareTo()`. 4. Si igual → `entregaDao.registrarPago()` + `UPDATE PAGO SET estado_pago='PAGADO'`. 5. Redirect `/pedidos/historial` con mensaje "✓ Pago registrado y confirmado." |
| **Error monto menor** | `IllegalArgumentException` → "El monto ($X) es menor al total ($Y). Debes pagar el valor exacto." → vuelve al formulario. |
| **Error monto mayor** | `IllegalArgumentException` → "El monto ($X) supera el total ($Y). Ingresa el valor exacto." → vuelve al formulario. |
| **Postcondiciones** | PAGO.estado_pago='PAGADO'. Pedido listo para asignación de repartidor. |
| **Regla de negocio** | BR-01: El monto debe ser exactamente igual al valor_total. Ni más, ni menos. |

---

### RF-07 — Ver Historial de Pedidos

| Campo | Detalle |
|-------|---------|
| **ID** | RF-07 |
| **Actor** | Cliente |
| **Descripción** | Lista todos los pedidos del cliente con estado, pago y acciones disponibles. |
| **Flujo** | GET `/pedidos/historial` → `PKG_PEDIDO.consultar_por_cliente(idCliente)`. |
| **Columnas** | #Pedido, Fecha, Estado (badge), Estado pago (Pagado/Pendiente), Total, botones. |
| **Banner** | Muestra el proceso de 3 pasos: ① Realiza tu pedido → ② Registra tu pago (auto-confirmado) → ③ El repartidor entrega. |

---

### RF-08 — Ver Detalle de Pedido (Cliente)

| Campo | Detalle |
|-------|---------|
| **ID** | RF-08 |
| **Actor** | Cliente |
| **Descripción** | Vista completa de un pedido con ciclo de vida visual, datos de entrega y lista de productos. |
| **Secciones** | (1) Datos del pedido: estado, fecha, total. (2) Ciclo visual de 3 etapas. (3) Entrega y repartidor (si fue asignado). (4) Tabla de productos: nombre, cantidad, precio_captura, subtotal. |

---

### RF-09 — Dashboard del Administrador

| Campo | Detalle |
|-------|---------|
| **ID** | RF-09 |
| **Actor** | Administrador |
| **Prioridad** | Alta |
| **KPIs** | Clientes registrados (stat-indigo), Repartidores activos (stat-green), Entregas pendientes (stat-amber). |
| **Tabla repartidores** | Datos de `VW_RESUMEN_REPARTIDORES`: Nombre, Vehículo, Estado Laboral, Estado Operativo, Total entregas, Entregadas, % Éxito. |
| **Acciones rápidas** | Gestión de entregas, Nuevo producto, Nuevo repartidor. |

---

### RF-10 — Gestión de Productos (CRUD + Stock)

| Campo | Detalle |
|-------|---------|
| **ID** | RF-10 |
| **Actor** | Administrador |
| **Listar** | GET `/admin/productos` — tabla con todos los productos (activos e inactivos). |
| **Crear** | GET/POST `/admin/productos(/nuevo)` — nombre, descripción, precio, stock inicial. |
| **Editar** | GET/POST `/admin/productos/{id}/editar` — todos los campos. |
| **Stock** | POST `/admin/productos/{id}/stock` — delta: positivo=suma, negativo=resta. ORA-20202 si queda negativo. |
| **Automatismos** | Si stock=0 → `TRG_STOCK_ACTIVAR` desactiva producto. Si sube → activa. Si stock ≤ mínimo → `TRG_STOCK_ALERTA` registra en LOG. |

---

### RF-11 — Gestión de Repartidores (CRUD)

| Campo | Detalle |
|-------|---------|
| **ID** | RF-11 |
| **Actor** | Administrador |
| **Listar** | GET `/admin/repartidores` — tabla con ID, nombre, teléfono, vehículo, estado laboral, estado operativo, **fecha ingreso**. |
| **Crear** | GET/POST `/admin/repartidores(/nuevo)` — nombre, teléfono, tipo vehículo (select dinámico), username, contraseña. |
| **Editar** | GET/POST `/admin/repartidores/{id}/editar` — nombre, teléfono, vehículo (sin username). |
| **Nota técnica** | `PKG_REPARTIDOR.consultar_todos` NO retorna `fecha_ingreso`. Se usa `RepartidorDao.listarTodosConFecha()`: `SELECT ... fecha_ingreso FROM REPARTIDOR ORDER BY nombre`. |

---

### RF-12 — Asignar Repartidor a Pedido

| Campo | Detalle |
|-------|---------|
| **ID** | RF-12 |
| **Actor** | Administrador |
| **Prioridad** | Alta |
| **Descripción** | El administrador selecciona pedido y repartidor. La dirección se obtiene automáticamente. |
| **Precondiciones** | Pedido RECIBIDO. Pago PAGADO. Repartidor DISPONIBLE. Cliente con DIRECCION_ENTREGA activa. |
| **Flujo** | 1. GET `/admin/entregas/asignar`. 2. Formulario con 2 campos: Pedido (select) + Repartidor (select). 3. POST. 4. `EntregaService` verifica PAGADO. 5. Auto-selecciona dirección: `SELECT D.id_direccion FROM DIRECCION_ENTREGA D JOIN PEDIDO P ON P.id_cliente=D.id_cliente WHERE P.id_pedido=? AND D.activa='S' FETCH FIRST 1 ROW ONLY`. 6. `entregaDao.asignar(idPedido, idRep, idDirección, obs)`. |
| **Errores** | Pago no PAGADO → error. Sin dirección → error. ORA-20502 (OCUPADO). ORA-20508 (pedido no RECIBIDO). |
| **Postcondiciones** | ENTREGA creada. PEDIDO→EN_CAMINO. REPARTIDOR→OCUPADO. |
| **DTO** | `EntregaAsignacionForm` solo tiene `idPedido` + `idRepartidor`. El `idDireccion` fue eliminado del formulario. |

---

### RF-13 — Ver Detalle de Pedido (Admin)

| Campo | Detalle |
|-------|---------|
| **ID** | RF-13 |
| **Actor** | Administrador |
| **Descripción** | Vista de 3 tarjetas: (1) Pedido, (2) Pago con indicador "Confirmado automáticamente", (3) Entrega y repartidor. |

---

### RF-14 — Ver Mis Entregas (Repartidor)

| Campo | Detalle |
|-------|---------|
| **ID** | RF-14 |
| **Actor** | Repartidor |
| **Prioridad** | Alta |
| **Descripción** | Lista de entregas asignadas con 4 KPIs de resumen. |
| **KPIs** | Total asignadas (indigo), Entregadas (verde), En camino (ámbar), No entregadas (rojo). |
| **Tabla** | #Entrega, Pedido, Dirección, Estado (badge), Intentos, F. Asignación, Acciones. |

---

### RF-15 — Marcar Entrega como Entregada

| Campo | Detalle |
|-------|---------|
| **ID** | RF-15 |
| **Actor** | Repartidor |
| **Prioridad** | Alta |
| **Precondiciones** | Entrega EN_CAMINO. Pago PAGADO (Oracle valida con ORA-20501). |
| **Flujo** | POST `/repartidor/entregas/{id}/entregar` → `PKG_ENTREGA.marcar_entregado` → `TRG_ENTREGA_ESTADO` actualiza PEDIDO→ENTREGADO + REPARTIDOR→DISPONIBLE. |

---

### RF-16 — Registrar Fallo de Entrega

| Campo | Detalle |
|-------|---------|
| **ID** | RF-16 |
| **Actor** | Repartidor |
| **Descripción** | El repartidor registra que no pudo entregar. Usa un acordeón Bootstrap expandible en la tabla. |
| **Flujo** | Expande acordeón → escribe observación (obligatoria) → POST → `PKG_ENTREGA.marcar_fallido`. |
| **Postcondiciones** | ENTREGA→CANCELADO con observación guardada. |

---

### RF-17 — Reporte de Gráficos

| Campo | Detalle |
|-------|---------|
| **ID** | RF-17 |
| **Actor** | Administrador |
| **Descripción** | Dashboard visual con KPIs y gráficos de los últimos 7 días. |
| **Notas** | Rango generado en Java. ticketPromedio usa `BigDecimal.divide(RoundingMode.HALF_UP)`. Scripts de Chart.js dentro de `<main>`. |

---

### RF-18 — Reporte de Historial

| Campo | Detalle |
|-------|---------|
| **ID** | RF-18 |
| **Actor** | Administrador |
| **Descripción** | Tabla con todos los pedidos y total acumulado en `<tfoot>`. |

---

### RF-19 — Reporte de Productos Populares

| Campo | Detalle |
|-------|---------|
| **ID** | RF-19 |
| **Actor** | Administrador |
| **Descripción** | Ranking de productos más vendidos con medallas para los 3 primeros y barras de popularidad relativa. |

---

## 12. Requisitos No Funcionales

### RNF-01 — Rendimiento
- Tiempo de respuesta de cualquier página: ≤ 3 segundos en condiciones normales.
- HikariCP gestiona el pool de conexiones Oracle (máximo 10 conexiones).

### RNF-02 — Seguridad
- No se exponen contraseñas en URLs ni cookies.
- Sesión en memoria del servidor (HttpSession).
- `AuthInterceptor` verifica sesión y rol en **cada petición HTTP** antes de llegar al controlador.
- Si no hay sesión válida → HTTP 302 redirect a `/login`.
- Los errores internos de Oracle (ORA-20xxx) se capturan en Service/Controller y se traducen a mensajes en español. El usuario nunca ve un stack trace.

### RNF-03 — Usabilidad
- Interfaz completamente responsiva (Bootstrap 5 grid system — 12 columnas).
- Menú de navegación personalizado según el rol del usuario.
- Mensajes de error claros y específicos en el mismo formulario.
- Diseño consistente: colores semánticos, iconos Bootstrap Icons 1.11.3, tipografía Inter.
- Páginas de login y error con estilo standalone (gradiente oscuro).

### RNF-04 — Mantenibilidad
- Arquitectura en capas estricta: Controller → Service → DAO. Controladores no acceden directamente a la BD.
- Lógica de negocio en Oracle (PL/SQL); cambios de reglas no requieren recompilar Java.
- Scripts de BD separados por responsabilidad: FD_00 (setup), FD_01 (DDL), FD_02 (DML), FD_03 (paquetes), FD_04 (triggers), FD_06 (permisos).

### RNF-05 — Portabilidad
- Genera un JAR ejecutable (`mvn package -DskipTests`) con Tomcat embebido.
- Solo requiere Java 21 y acceso a Oracle XE 21c.
- Sin Tomcat externo ni servidor de aplicaciones adicional.

---

## 13. Reglas de Negocio

| ID | Regla | Implementación |
|----|-------|----------------|
| **BR-01** | El monto del pago debe ser **exactamente igual** al valor total del pedido. Ni más, ni menos. | `EntregaService.registrarPago()` — `BigDecimal.compareTo() != 0` → `IllegalArgumentException` |
| **BR-02** | Un cliente solo puede tener **un pedido activo** a la vez (RECIBIDO o EN_CAMINO). | `PKG_PEDIDO.insertar` — ORA-20302 |
| **BR-03** | El stock de un producto no puede quedar negativo. | `PKG_PRODUCTO.ajustar_stock` — ORA-20202 |
| **BR-04** | El pago se confirma **automáticamente** al ser registrado. No hay paso de confirmación manual del administrador. | `EntregaService.registrarPago()` — `UPDATE PAGO SET estado_pago='PAGADO'` inmediatamente |
| **BR-05** | Solo se puede asignar un repartidor si el pago está en estado PAGADO. | `EntregaService.asignarRepartidor()` — verificación en Java antes de llamar Oracle |
| **BR-06** | La dirección de entrega se selecciona automáticamente (primera DIRECCION_ENTREGA activa del cliente). El administrador no escoge la dirección. | `EntregaService.asignarRepartidor()` — `FETCH FIRST 1 ROW ONLY` |
| **BR-07** | Solo se asignan repartidores con `estado_operativo='DISPONIBLE'`. | `PKG_ENTREGA.asignar_repartidor` — ORA-20502 |
| **BR-08** | Al registrarse, el sistema crea automáticamente una DIRECCION_ENTREGA con los datos del formulario. | `ClienteService.registrar()` — `@Transactional` |
| **BR-09** | Si el stock de un producto llega a 0, se desactiva automáticamente del catálogo. | `TRG_STOCK_ACTIVAR` — Oracle |
| **BR-10** | Al marcar entrega como ENTREGADO: el PEDIDO pasa a ENTREGADO y el REPARTIDOR vuelve a DISPONIBLE automáticamente. | `TRG_ENTREGA_ESTADO` — Oracle |
| **BR-11** | El username es único en todo el sistema para todos los roles. | `UNIQUE` constraint en `CUENTA.username` |
| **BR-12** | El `precio_captura` en PEDIDO_PRODUCTO es histórico: se fija al crear el pedido y no cambia aunque el precio del producto cambie después. | `PKG_PEDIDO.agregar_producto` — Oracle |

---

## 14. El Proceso de Negocio — Flujos Principales

### 14.1 Flujo completo de un domicilio

```
CLIENTE                   SISTEMA                        ADMIN              REPARTIDOR
   │                          │                              │                    │
   ├─── Registro ────────────►│ PKG_CLIENTE.registrar        │                    │
   │                          │ @Transactional               │                    │
   │                          │ + INSERT DIRECCION_ENTREGA   │                    │
   │                          │                              │                    │
   ├─── Ver catálogo ────────►│ VW_CATALOGO_ACTIVO           │                    │
   │                          │                              │                    │
   ├─── Nuevo pedido ────────►│ PKG_PEDIDO.insertar          │                    │
   │  (checkboxes+cant.)      │ agregar_producto × N         │                    │
   │                          │ TRG_PEDIDO_TOTAL → total     │                    │
   │                          │ PEDIDO estado=RECIBIDO       │                    │
   │                          │                              │                    │
   ├─── Pago exacto ─────────►│ EntregaService.registrarPago │                    │
   │                          │ Valida monto==valor_total    │                    │
   │                          │ registrar_pago (PENDIENTE)   │                    │
   │                          │ UPDATE→PAGADO (automático)   │                    │
   │                          │                              │                    │
   │                          │                 ┌────────────┤                    │
   │                          │                 │Asignar:    │                    │
   │                          │                 │pedido +    │                    │
   │                          │                 │repartidor  │                    │
   │                          │◄────────────────┘            │                    │
   │                          │ Verifica PAGADO              │                    │
   │                          │ Auto-selecciona dirección    │                    │
   │                          │ PKG_ENTREGA.asignar          │                    │
   │                          │ PEDIDO→EN_CAMINO             │                    │
   │                          │ REPARTIDOR→OCUPADO           │                    │
   │                          │                              │                    │
   │                          │                              │ ┌─── Entregado ───►│
   │                          │ TRG_ENTREGA_ESTADO ◄─────────┤─┘                  │
   │                          │ PEDIDO→ENTREGADO             │                    │
   │                          │ REPARTIDOR→DISPONIBLE        │                    │
```

### 14.2 Flujo de pago (con validación Java)

```
Cliente → POST /pedidos/{id}/pago (monto ingresado)
               │
               ▼
   EntregaService.registrarPago()
               │
   ┌───────────▼────────────────────────────────┐
   │ SELECT NVL(valor_total,0) FROM PEDIDO      │
   │ WHERE id_pedido = ?                        │
   └───────────┬────────────────────────────────┘
               │
   ┌───────────▼────────────────────────────────────────────────────┐
   │         monto.compareTo(valorTotal) != 0 ?                    │
   │                                                               │
   │  monto < valorTotal → IllegalArgumentException                │
   │  "El monto ($X) es menor al total ($Y). Paga el valor exacto."│
   │  → Controller: model.addAttribute("error", msg)              │
   │  → return "pedido/pago-form" (vuelve al formulario)          │
   │                                                               │
   │  monto > valorTotal → IllegalArgumentException                │
   │  "El monto ($X) supera el total ($Y). Ingresa el valor exacto"│
   │  → Controller: model.addAttribute("error", msg)              │
   │  → return "pedido/pago-form"                                 │
   │                                                               │
   │  monto == valorTotal → entregaDao.registrarPago()            │
   │    PKG_ENTREGA.registrar_pago (crea PAGO estado PENDIENTE)   │
   │    UPDATE PAGO SET estado_pago='PAGADO' WHERE id_pedido=?     │
   │    → Redirect /pedidos/historial con "✓ Pago confirmado"     │
   └───────────────────────────────────────────────────────────────┘
```

### 14.3 Flujo de asignación de repartidor

```
Admin → POST /admin/entregas/asignar (idPedido + idRepartidor)
               │
               ▼
   EntregaService.asignarRepartidor()
               │
   ┌───────────▼──────────────────────────────┐
   │ SELECT estado_pago FROM PAGO             │
   │ WHERE id_pedido = ?                      │
   │ ¿PAGADO? NO → IllegalArgumentException  │
   └───────────┬──────────────────────────────┘
               │ SÍ
   ┌───────────▼──────────────────────────────┐
   │ SELECT D.id_direccion                    │
   │ FROM DIRECCION_ENTREGA D                 │
   │ JOIN PEDIDO P ON P.id_cliente=D.id_cliente│
   │ WHERE P.id_pedido=? AND D.activa='S'     │
   │ ORDER BY D.id_direccion                  │
   │ FETCH FIRST 1 ROW ONLY                  │
   │ ¿Sin dirección? → IllegalArgumentException│
   └───────────┬──────────────────────────────┘
               │ idDireccion obtenido
               ▼
   entregaDao.asignarRepartidor(idPedido, idRep, idDireccion, obs)
   PKG_ENTREGA.asignar_repartidor
   → PEDIDO estado=EN_CAMINO
   → REPARTIDOR estado_operativo=OCUPADO
   → INSERT INTO ENTREGA
```

---

## 15. Autenticación y Control de Acceso

### 15.1 AuthInterceptor — lógica completa

```java
@Component
public class AuthInterceptor implements HandlerInterceptor {

    @Override
    public boolean preHandle(HttpServletRequest req,
                             HttpServletResponse res,
                             Object handler) throws Exception {
        HttpSession session = req.getSession(false);
        String path = req.getRequestURI();

        // Rutas públicas — no requieren sesión
        if (path.endsWith("/login") || path.endsWith("/registro")
                || path.contains("/css/") || path.contains("/js/")
                || path.contains("/error")) {
            return true;
        }

        // Verificar sesión activa
        if (session == null || session.getAttribute("usuario") == null) {
            res.sendRedirect(req.getContextPath() + "/login");
            return false;
        }

        Cuenta usuario = (Cuenta) session.getAttribute("usuario");
        String rol = usuario.getRol();

        // Verificar rol vs prefijo de URL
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

### 15.2 AuthController — login y logout

```java
// LOGIN
@PostMapping("/login")
public String login(@Valid @ModelAttribute LoginRequest form,
                    BindingResult errors,
                    HttpSession session,
                    Model model) {
    if (errors.hasErrors()) return "auth/login";
    try {
        Cuenta cuenta = authService.login(form.getUsername(), form.getPassword());
        session.setAttribute("usuario", cuenta);
        return switch (cuenta.getRol()) {
            case "ADMINISTRADOR" -> "redirect:/admin";
            case "REPARTIDOR"   -> "redirect:/repartidor/mis-entregas";
            default              -> "redirect:/catalogo";
        };
    } catch (DataAccessException ex) {
        model.addAttribute("error", "Usuario o contraseña incorrectos");
        return "auth/login";
    }
}

// LOGOUT
@GetMapping("/logout")
public String logout(HttpSession session) {
    session.invalidate();
    return "redirect:/login";
}
```

### 15.3 Mapa de acceso por rol

| Prefijo URL      | Rol requerido | Controlador |
|------------------|---------------|-------------|
| `/login`         | Público       | AuthController |
| `/registro`      | Público       | AuthController |
| `/logout`        | Autenticado   | AuthController |
| `/catalogo/**`   | CLIENTE       | CatalogoController |
| `/pedidos/**`    | CLIENTE       | PedidoController |
| `/admin/**`      | ADMINISTRADOR | AdminController, ProductoController, RepartidorController, EntregaController |
| `/repartidor/**` | REPARTIDOR    | EntregaController (modo repartidor) |

---

## 16. Mapa de Endpoints MVC

| Módulo | URL | Método | Descripción | Rol |
|--------|-----|--------|-------------|-----|
| Auth | `/login` | GET/POST | Login | Público |
| Auth | `/registro` | GET/POST | Registro cliente | Público |
| Auth | `/logout` | GET | Cerrar sesión | Auth |
| Catálogo | `/catalogo` | GET | Productos disponibles | CLIENTE |
| Pedidos | `/pedidos/nuevo` | GET | Formulario nuevo pedido | CLIENTE |
| Pedidos | `/pedidos` | POST | Crear pedido | CLIENTE |
| Pedidos | `/pedidos/historial` | GET | Historial del cliente | CLIENTE |
| Pedidos | `/pedidos/{id}` | GET | Detalle del pedido | CLIENTE |
| Pedidos | `/pedidos/{id}/pago` | GET | Formulario pago | CLIENTE |
| Pedidos | `/pedidos/{id}/pago` | POST | Registrar pago exacto | CLIENTE |
| Admin | `/admin` | GET | Dashboard + KPIs | ADMIN |
| Admin | `/admin/pedido/{id}` | GET | Detalle pedido (admin) | ADMIN |
| Admin | `/admin/pago/{idPedido}` | GET | Formulario pago admin | ADMIN |
| Admin | `/admin/pago` | POST | Registrar pago admin | ADMIN |
| Admin | `/admin/reporte/graficos` | GET | Gráficos Chart.js | ADMIN |
| Admin | `/admin/reporte/historial` | GET | Historial pedidos | ADMIN |
| Admin | `/admin/reporte/populares` | GET | Productos populares | ADMIN |
| Productos | `/admin/productos` | GET | Listar | ADMIN |
| Productos | `/admin/productos/nuevo` | GET | Form crear | ADMIN |
| Productos | `/admin/productos` | POST | Crear | ADMIN |
| Productos | `/admin/productos/{id}/editar` | GET | Form editar | ADMIN |
| Productos | `/admin/productos/{id}` | POST | Actualizar | ADMIN |
| Productos | `/admin/productos/{id}/stock` | POST | Ajustar stock | ADMIN |
| Repartidores | `/admin/repartidores` | GET | Listar con fecha_ingreso | ADMIN |
| Repartidores | `/admin/repartidores/nuevo` | GET | Form crear | ADMIN |
| Repartidores | `/admin/repartidores` | POST | Crear | ADMIN |
| Repartidores | `/admin/repartidores/{id}/editar` | GET | Form editar | ADMIN |
| Repartidores | `/admin/repartidores/{id}` | POST | Actualizar | ADMIN |
| Entregas | `/admin/entregas` | GET | Listar todas | ADMIN |
| Entregas | `/admin/entregas/asignar` | GET | Form asignar (2 campos) | ADMIN |
| Entregas | `/admin/entregas/asignar` | POST | Asignar con auto-dirección | ADMIN |
| Repartidor | `/repartidor/mis-entregas` | GET | Entregas propias + KPIs | REPARTIDOR |
| Repartidor | `/repartidor/entregas/{id}/entregar` | POST | Marcar entregado | REPARTIDOR |
| Repartidor | `/repartidor/entregas/{id}/fallido` | POST | Registrar fallo | REPARTIDOR |

---

## 17. Llamadas a PL/SQL desde Java

### 17.1 Patrones estándar con CallableStatement

```java
// PATRÓN 1: Procedimiento sin retorno
jdbcTemplate.execute(
    con -> con.prepareCall("{call PKG_CLIENTE.registrar(?,?,?,?,?)}"),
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

// PATRÓN 2: Procedimiento con SYS_REFCURSOR (lista de resultados)
List<Cliente> clientes = jdbcTemplate.execute(
    con -> con.prepareCall("{call PKG_CLIENTE.consultar_todos(?)}"),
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

// PATRÓN 3: Procedimiento con OUT param numérico (retorna ID)
long idPedido = jdbcTemplate.execute(
    con -> con.prepareCall("{call PKG_PEDIDO.insertar(?,?)}"),
    (CallableStatement cs) -> {
        cs.setLong(1, idCliente);
        cs.registerOutParameter(2, Types.NUMERIC);
        cs.execute();
        return cs.getLong(2);
    }
);
```

### 17.2 Manejo de errores ORA-20xxx

```java
try {
    entregaService.asignarRepartidor(idPedido, idRep);
    ra.addFlashAttribute("ok", "Repartidor asignado correctamente");
} catch (IllegalArgumentException ex) {
    // Validación Java (pago no confirmado, sin dirección)
    model.addAttribute("error", ex.getMessage());
    return "admin/entrega-asignar";
} catch (DataAccessException ex) {
    // Error Oracle (ORA-20502, ORA-20508, etc.)
    String msg = "Error al asignar";
    if (ex.getCause() instanceof SQLException sql) {
        int code = sql.getErrorCode();
        msg = switch (code) {
            case 20502 -> "El repartidor no está disponible";
            case 20508 -> "El pedido no está en estado RECIBIDO";
            case 20501 -> "El pago no está confirmado";
            default    -> "Error Oracle #" + code;
        };
    }
    model.addAttribute("error", msg);
    return "admin/entrega-asignar";
}
```

### 17.3 Tabla de procedimientos con firma JDBC

| Procedimiento | Llamada JDBC | IN | OUT |
|--------------|-------------|-----|-----|
| `PKG_CUENTA.login` | `{call PKG_CUENTA.login(?,?,?)}` | username, password | SYS_REFCURSOR |
| `PKG_CLIENTE.registrar` | `{call PKG_CLIENTE.registrar(?,?,?,?,?)}` | nombre, tel, dir, user, pass | — |
| `PKG_CLIENTE.actualizar` | `{call PKG_CLIENTE.actualizar(?,?,?,?)}` | id, nombre, tel, dir | — |
| `PKG_CLIENTE.consultar_todos` | `{call PKG_CLIENTE.consultar_todos(?)}` | — | SYS_REFCURSOR |
| `PKG_CLIENTE.consultar_por_id` | `{call PKG_CLIENTE.consultar_por_id(?,?)}` | id | SYS_REFCURSOR |
| `PKG_PRODUCTO.insertar` | `{call PKG_PRODUCTO.insertar(?,?,?,?)}` | nombre, desc, precio, disp | — |
| `PKG_PRODUCTO.actualizar` | `{call PKG_PRODUCTO.actualizar(?,?,?,?)}` | id, nombre, desc, precio | — |
| `PKG_PRODUCTO.ajustar_stock` | `{call PKG_PRODUCTO.ajustar_stock(?,?)}` | id, delta | — |
| `PKG_PRODUCTO.consultar_catalogo` | `{call PKG_PRODUCTO.consultar_catalogo(?)}` | — | SYS_REFCURSOR |
| `PKG_PRODUCTO.consultar_por_id` | `{call PKG_PRODUCTO.consultar_por_id(?,?)}` | id | SYS_REFCURSOR |
| `PKG_PEDIDO.insertar` | `{call PKG_PEDIDO.insertar(?,?)}` | id_cliente | id_pedido (NUMERIC) |
| `PKG_PEDIDO.agregar_producto` | `{call PKG_PEDIDO.agregar_producto(?,?,?)}` | id_pedido, id_prod, cant | — |
| `PKG_PEDIDO.consultar_todos` | `{call PKG_PEDIDO.consultar_todos(?)}` | — | SYS_REFCURSOR |
| `PKG_PEDIDO.consultar_por_cliente` | `{call PKG_PEDIDO.consultar_por_cliente(?,?)}` | id_cliente | SYS_REFCURSOR |
| `PKG_PEDIDO.consultar_por_id` | `{call PKG_PEDIDO.consultar_por_id(?,?)}` | id_pedido | SYS_REFCURSOR |
| `PKG_REPARTIDOR.registrar` | `{call PKG_REPARTIDOR.registrar(?,?,?,?,?)}` | nombre, tel, vehic, user, pass | — |
| `PKG_REPARTIDOR.actualizar` | `{call PKG_REPARTIDOR.actualizar(?,?,?,?)}` | id, nombre, tel, vehic | — |
| `PKG_REPARTIDOR.consultar_todos` | `{call PKG_REPARTIDOR.consultar_todos(?)}` | — | SYS_REFCURSOR ⚠️ sin fecha_ingreso |
| `PKG_REPARTIDOR.consultar_disponibles` | `{call PKG_REPARTIDOR.consultar_disponibles(?)}` | — | SYS_REFCURSOR |
| `PKG_REPARTIDOR.consultar_por_id` | `{call PKG_REPARTIDOR.consultar_por_id(?,?)}` | id | SYS_REFCURSOR |
| `PKG_ENTREGA.registrar_pago` | `{call PKG_ENTREGA.registrar_pago(?,?,?)}` | id_pedido, monto, fecha | — |
| `PKG_ENTREGA.marcar_pagado` | `{call PKG_ENTREGA.marcar_pagado(?)}` | id_pago | — |
| `PKG_ENTREGA.asignar_repartidor` | `{call PKG_ENTREGA.asignar_repartidor(?,?,?,?)}` | id_ped, id_rep, id_dir, obs | — |
| `PKG_ENTREGA.marcar_entregado` | `{call PKG_ENTREGA.marcar_entregado(?)}` | id_entrega | — |
| `PKG_ENTREGA.marcar_fallido` | `{call PKG_ENTREGA.marcar_fallido(?,?)}` | id_entrega, obs | — |
| `PKG_ENTREGA.consultar_por_repartidor` | `{call PKG_ENTREGA.consultar_por_repartidor(?,?)}` | id_rep | SYS_REFCURSOR |
| `PKG_ENTREGA.consultar_todos` | `{call PKG_ENTREGA.consultar_todos(?)}` | — | SYS_REFCURSOR |

---

## 18. Esquema de Base de Datos

### 18.1 Orden de creación (dependencias FK)

```
1. DOMINIO_TIPO_VEHICULO  (sin dependencias)
2. CLIENTE                (sin dependencias)
3. REPARTIDOR             (FK → DOMINIO_TIPO_VEHICULO)
4. PRODUCTO               (sin dependencias)
5. CUENTA                 (FK → CLIENTE, FK → REPARTIDOR)
6. DIRECCION_ENTREGA      (FK → CLIENTE)
7. PEDIDO                 (FK → CLIENTE)
8. PEDIDO_PRODUCTO        (FK → PEDIDO, FK → PRODUCTO)
9. PAGO                   (FK → PEDIDO)
10. ENTREGA               (FK → PEDIDO, FK → REPARTIDOR, FK → DIRECCION_ENTREGA)
11. LOG_STOCK_ALERTA      (sin FK — solo escribe el trigger TRG_STOCK_ALERTA)
```

### 18.2 Descripción detallada de tablas

#### DOMINIO_TIPO_VEHICULO

| Columna | Tipo | Constraint | Descripción |
|---------|------|------------|-------------|
| tipo | VARCHAR2(20) | PK | Valores: Motocicleta, Bicicleta, Automóvil, A pie |
| descripcion | VARCHAR2(100) | | Descripción opcional |
| activo | VARCHAR2(1) | CHECK S/N | S=disponible en el select del formulario |

#### CLIENTE

| Columna | Tipo | Constraint | Descripción |
|---------|------|------------|-------------|
| id_cliente | NUMBER(10) | PK — SEQ_CLIENTE | Identificador |
| nombre | VARCHAR2(100) | NOT NULL | Nombre completo |
| telefono | VARCHAR2(20) | | Opcional |
| direccion | VARCHAR2(200) | | Dirección de referencia |
| correo | VARCHAR2(100) | UNIQUE nullable | Correo electrónico |
| cli_estado | VARCHAR2(10) | CHECK activo/inactivo | Estado |
| fecha_registro | DATE | DEFAULT SYSDATE | Fecha de alta |

#### REPARTIDOR

| Columna | Tipo | Constraint | Descripción |
|---------|------|------------|-------------|
| id_repartidor | NUMBER(10) | PK — SEQ_REPARTIDOR | Identificador |
| nombre | VARCHAR2(100) | NOT NULL | Nombre completo |
| telefono | VARCHAR2(20) | | Opcional |
| estado_laboral | VARCHAR2(10) | CHECK activo/inactivo | Estado contractual |
| estado_operativo | VARCHAR2(12) | CHECK DISPONIBLE/OCUPADO | Estado en tiempo real |
| tipo_vehiculo | VARCHAR2(20) | FK→DOMINIO_TIPO_VEHICULO | Tipo de vehículo |
| fecha_ingreso | DATE | DEFAULT SYSDATE | Fecha de alta |

#### PRODUCTO

| Columna | Tipo | Constraint | Descripción |
|---------|------|------------|-------------|
| id_producto | NUMBER(10) | PK — SEQ_PRODUCTO | Identificador |
| nombre | VARCHAR2(100) | NOT NULL UNIQUE | Nombre único |
| descripcion | VARCHAR2(255) | | Descripción |
| precio_unitario | NUMBER(12,2) | NOT NULL CHECK >0 | Precio de venta |
| disponibilidad | NUMBER(5) | DEFAULT 0 CHECK ≥0 | Stock actual |
| stock_minimo | NUMBER(5) | DEFAULT 5 | Umbral de alerta |
| activo | VARCHAR2(1) | CHECK S/N | S=visible en catálogo |

#### CUENTA — Generalización de actores

| Columna | Tipo | Constraint | Descripción |
|---------|------|------------|-------------|
| id_cuenta | NUMBER(10) | PK — SEQ_CUENTA | Identificador |
| username | VARCHAR2(50) | NOT NULL UNIQUE | Login único en todo el sistema |
| contrasena | VARCHAR2(100) | NOT NULL | Contraseña |
| rol | VARCHAR2(15) | CHECK CLIENTE/ADMINISTRADOR/REPARTIDOR | Rol del actor |
| id_cliente | NUMBER(10) | FK→CLIENTE nullable | Null si no es cliente |
| id_repartidor | NUMBER(10) | FK→REPARTIDOR nullable | Null si no es repartidor |
| activa | VARCHAR2(1) | CHECK S/N | S=activa |

**Constraints de especialización:**
- `ck_cuenta_actor` (EXCLUSIVIDAD): `id_cliente IS NULL OR id_repartidor IS NULL`
- `ck_cuenta_inclusividad` (INCLUSIVIDAD): Si rol='CLIENTE' → id_cliente NOT NULL

#### DIRECCION_ENTREGA

| Columna | Tipo | Constraint | Descripción |
|---------|------|------------|-------------|
| id_direccion | NUMBER(10) | PK — SEQ_DIRECCION | Identificador |
| id_cliente | NUMBER(10) | FK→CLIENTE NOT NULL | Propietario |
| calle | VARCHAR2(100) | NOT NULL | Dirección principal |
| barrio | VARCHAR2(50) | | Barrio/sector |
| ciudad | VARCHAR2(50) | NOT NULL | Ciudad |
| departamento | VARCHAR2(50) | | Departamento |
| referencia | VARCHAR2(255) | | Referencias adicionales |
| **activa** | VARCHAR2(1) | CHECK S/N | ⚠️ se llama `activa` (femenino), NO `activo` |

> **ERROR FRECUENTE:** Si en Java se usa `rs.getString("activo")` en lugar de `rs.getString("activa")`, Oracle lanza ORA-00904: "ACTIVO": invalid identifier.

#### PEDIDO

| Columna | Tipo | Constraint | Descripción |
|---------|------|------------|-------------|
| id_pedido | NUMBER(10) | PK — SEQ_PEDIDO | Identificador |
| id_cliente | NUMBER(10) | FK→CLIENTE NOT NULL | Quién realizó el pedido |
| ped_estado | VARCHAR2(15) | CHECK RECIBIDO/EN_CAMINO/ENTREGADO/CANCELADO | Estado |
| valor_total | NUMBER(12,2) | DEFAULT 0 | Calculado automáticamente por TRG_PEDIDO_TOTAL |
| valor_subtotal | NUMBER(12,2) | DEFAULT 0 | Subtotal |
| fecha_solicitud | DATE | DEFAULT SYSDATE | Fecha de creación |

#### PEDIDO_PRODUCTO — Relación N:M

| Columna | Tipo | Constraint | Descripción |
|---------|------|------------|-------------|
| id_pedido | NUMBER(10) | PK + FK→PEDIDO | Clave compuesta |
| id_producto | NUMBER(10) | PK + FK→PRODUCTO | Clave compuesta |
| cantidad | NUMBER(5) | NOT NULL CHECK ≥1 | Unidades pedidas |
| precio_captura | NUMBER(12,2) | | Precio histórico al momento del pedido |

#### PAGO — Relación 1:1 con PEDIDO

| Columna | Tipo | Constraint | Descripción |
|---------|------|------------|-------------|
| id_pago | NUMBER(10) | PK — SEQ_PAGO | Identificador |
| id_pedido | NUMBER(10) | FK→PEDIDO UNIQUE NOT NULL | 1:1 con PEDIDO |
| monto | NUMBER(12,2) | NOT NULL CHECK >0 | Monto pagado |
| fecha_pago | DATE | DEFAULT SYSDATE | Fecha |
| estado_pago | VARCHAR2(10) | CHECK PENDIENTE/PAGADO/RECHAZADO | Estado |

#### ENTREGA

| Columna | Tipo | Constraint | Descripción |
|---------|------|------------|-------------|
| id_entrega | NUMBER(10) | PK — SEQ_ENTREGA | Identificador |
| id_pedido | NUMBER(10) | FK→PEDIDO UNIQUE NOT NULL | 1:1 con PEDIDO |
| id_repartidor | NUMBER(10) | FK→REPARTIDOR | Repartidor asignado |
| id_direccion | NUMBER(10) | FK→DIRECCION_ENTREGA | Dirección auto-seleccionada |
| ent_estado | VARCHAR2(12) | CHECK PENDIENTE/EN_CAMINO/ENTREGADO/CANCELADO | Estado |
| observaciones | VARCHAR2(255) | | Nota del repartidor |
| intentos | NUMBER(2) | DEFAULT 0 ≥0 | Intentos de entrega |
| fecha_asignacion | DATE | DEFAULT SYSDATE | Cuando se asignó |
| fecha_entrega | DATE | | Cuando se entregó (null hasta entonces) |

#### LOG_STOCK_ALERTA — Solo escribe el trigger

| Columna | Tipo | Descripción |
|---------|------|-------------|
| id_alerta | NUMBER(10) | PK — secuencia |
| id_producto | NUMBER(10) | Producto que disparó la alerta |
| nombre_producto | VARCHAR2(100) | Nombre al momento de la alerta |
| disponibilidad | NUMBER(5) | Stock al momento de la alerta |
| stock_minimo | NUMBER(5) | Stock mínimo configurado |
| nivel | VARCHAR2(20) | CHECK CRITICO/SIN_STOCK |
| fecha_alerta | DATE | DEFAULT SYSDATE |

---

## 19. Objetos de Base de Datos

### 19.1 Paquetes PL/SQL

#### PKG_CUENTA
| Procedimiento | IN | OUT | Descripción |
|--------------|-----|-----|-------------|
| `login` | p_username, p_password | SYS_REFCURSOR (id_cuenta, username, rol, id_cliente, id_repartidor, nombre_actor) | Valida credenciales. ORA-20001 si inválidas |
| `registrar` | p_username, p_password, p_rol, p_id_cliente, p_id_repartidor | — | Crea cuenta. ORA-20003 si username existe |

#### PKG_CLIENTE
| Procedimiento | IN | OUT | Descripción |
|--------------|-----|-----|-------------|
| `registrar` | p_nombre, p_telefono, p_direccion, p_username, p_password | p_id_nuevo | Crea CLIENTE + CUENTA. Retorna id_cliente |
| `actualizar` | p_id_cliente, p_nombre, p_telefono, p_direccion | — | Actualiza datos del cliente |
| `consultar_todos` | — | SYS_REFCURSOR | Lista todos los clientes |
| `consultar_por_id` | p_id_cliente | SYS_REFCURSOR | Un cliente |

#### PKG_PRODUCTO
| Procedimiento | IN | OUT | Descripción |
|--------------|-----|-----|-------------|
| `insertar` | p_nombre, p_descripcion, p_precio, p_disponibilidad | — | Crea producto |
| `actualizar` | p_id_producto, p_nombre, p_descripcion, p_precio | — | Actualiza nombre, desc, precio |
| `ajustar_stock` | p_id_producto, p_delta | — | Delta +/−. ORA-20202 si queda negativo |
| `consultar_catalogo` | — | SYS_REFCURSOR | Equivalente a VW_CATALOGO_ACTIVO |
| `consultar_por_id` | p_id_producto | SYS_REFCURSOR | Un producto |
| `consultar_todos` | — | SYS_REFCURSOR | Todos (activos e inactivos) |

#### PKG_PEDIDO
| Procedimiento | IN | OUT | Descripción |
|--------------|-----|-----|-------------|
| `insertar` | p_id_cliente | p_id_pedido | Crea pedido. ORA-20302 si ya tiene pedido activo |
| `agregar_producto` | p_id_pedido, p_id_producto, p_cantidad | — | Agrega ítem. ORA-20202 si sin stock |
| `consultar_todos` | — | SYS_REFCURSOR | Todos los pedidos |
| `consultar_por_cliente` | p_id_cliente | SYS_REFCURSOR | Pedidos de un cliente |
| `consultar_por_id` | p_id_pedido | SYS_REFCURSOR | Un pedido |

#### PKG_REPARTIDOR
| Procedimiento | IN | OUT | Descripción |
|--------------|-----|-----|-------------|
| `registrar` | p_nombre, p_telefono, p_tipo_vehiculo, p_username, p_password | p_id_nuevo | Crea REPARTIDOR + CUENTA |
| `actualizar` | p_id_repartidor, p_nombre, p_telefono, p_tipo_vehiculo | — | Actualiza datos |
| `consultar_todos` | — | SYS_REFCURSOR | Lista. **⚠️ NO incluye fecha_ingreso** |
| `consultar_por_id` | p_id_repartidor | SYS_REFCURSOR | Un repartidor |
| `consultar_disponibles` | — | SYS_REFCURSOR | Solo DISPONIBLE y estado_laboral='activo' |

> ⚠️ **NOTA CRÍTICA:** `PKG_REPARTIDOR.consultar_todos` NO retorna `fecha_ingreso`.
> Para mostrar esa columna se usa `RepartidorDao.listarTodosConFecha()` con query directa:
> `SELECT id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo, fecha_ingreso FROM REPARTIDOR ORDER BY nombre`

#### PKG_ENTREGA
| Procedimiento | IN | OUT | Descripción |
|--------------|-----|-----|-------------|
| `asignar_repartidor` | p_id_pedido, p_id_repartidor, p_id_direccion, p_observaciones | — | Crea ENTREGA. ORA-20502 si OCUPADO. ORA-20508 si pedido no RECIBIDO |
| `registrar_pago` | p_id_pedido, p_monto, p_fecha_pago | — | Crea PAGO estado PENDIENTE |
| `marcar_pagado` | p_id_pago | — | Cambia PAGO→PAGADO |
| `marcar_entregado` | p_id_entrega | — | ORA-20501 si pago no PAGADO |
| `marcar_fallido` | p_id_entrega, p_observacion | — | ENTREGA→CANCELADO |
| `consultar_por_repartidor` | p_id_repartidor | SYS_REFCURSOR | Entregas de un repartidor |
| `consultar_todos` | — | SYS_REFCURSOR | Todas las entregas |
| `consultar_pendientes_admin` | — | SYS_REFCURSOR | Sin repartidor asignado |

> **Flujo de pago en Java:** `EntregaService.registrarPago()` llama a `registrar_pago`
> (crea PAGO en estado PENDIENTE) e inmediatamente ejecuta:
> `UPDATE PAGO SET estado_pago='PAGADO' WHERE id_pedido=? AND estado_pago='PENDIENTE'`
> El resultado es que el pago queda PAGADO automáticamente.

### 19.2 Triggers

| Trigger | Evento | Efecto automático |
|---------|--------|-------------------|
| `TRG_PEDIDO_TOTAL` | AFTER INSERT on PEDIDO_PRODUCTO | Recalcula `valor_total` del pedido (Σ cantidad × precio_captura) |
| `TRG_STOCK_ALERTA` | AFTER UPDATE on PRODUCTO (disponibilidad) | Si stock ≤ stock_minimo → INSERT en LOG_STOCK_ALERTA (nivel CRITICO o SIN_STOCK) |
| `TRG_ENTREGA_ESTADO` | AFTER UPDATE on ENTREGA (ent_estado='ENTREGADO') | PEDIDO→ENTREGADO y REPARTIDOR→DISPONIBLE |
| `TRG_STOCK_ACTIVAR` | AFTER UPDATE on PRODUCTO (disponibilidad) | Si disponibilidad=0 → activo='N'; si >0 → activo='S' |
| `TRG_CUENTA_ROL` | BEFORE INSERT on CUENTA | Valida coherencia entre rol e id_cliente/id_repartidor |

### 19.3 Vistas

| Vista | Propósito | Columnas principales |
|-------|-----------|----------------------|
| `VW_CATALOGO_ACTIVO` | Catálogo del cliente | id_producto, nombre, descripcion, precio_unitario, disponibilidad |
| `VW_PEDIDOS_COMPLETO` | Historial y detalle de pedidos | id_pedido, nombre_cliente, ped_estado, valor_total, nombre_repartidor, ent_estado, fecha_solicitud, estado_pago |
| `VW_RESUMEN_REPARTIDORES` | Dashboard admin | NOMBRE_REPARTIDOR, TIPO_VEHICULO, ESTADO_LABORAL, ESTADO_OPERATIVO, TOTAL_ENTREGAS, ENTREGADAS, PCT_EXITO |

> `VW_RESUMEN_REPARTIDORES` retorna columnas en MAYÚSCULAS cuando se consulta con `jdbcTemplate.queryForList()`. Usar los nombres en mayúsculas al hacer `row.get("NOMBRE_REPARTIDOR")`.

### 19.4 Secuencias

| Secuencia | Tabla destino |
|-----------|---------------|
| SEQ_CLIENTE | CLIENTE.id_cliente |
| SEQ_REPARTIDOR | REPARTIDOR.id_repartidor |
| SEQ_PRODUCTO | PRODUCTO.id_producto |
| SEQ_CUENTA | CUENTA.id_cuenta |
| SEQ_PEDIDO | PEDIDO.id_pedido |
| SEQ_PAGO | PAGO.id_pago |
| SEQ_ENTREGA | ENTREGA.id_entrega |
| SEQ_DIRECCION | DIRECCION_ENTREGA.id_direccion |

---

## 20. Interfaz de Usuario

### 20.1 Variables CSS (styles.css)

```css
:root {
  --brand:      #4f46e5;  /* índigo — color primario de la marca */
  --brand-dark: #312e81;  /* índigo oscuro — hover de botones */
  --brand-nav:  #1e1b4b;  /* fondo de la barra de navegación */
  --success:    #059669;  /* verde — estados exitosos */
  --warning:    #d97706;  /* ámbar — estados intermedios */
  --danger:     #dc2626;  /* rojo — errores y cancelaciones */
}
```

### 20.2 Badges de estado

| Clase CSS | Color | Uso |
|-----------|-------|-----|
| `.badge-recibido` | Ámbar claro | Pedido RECIBIDO |
| `.badge-en_camino` | Azul claro | Pedido/Entrega EN_CAMINO |
| `.badge-entregado` | Verde claro | Pedido/Entrega ENTREGADO |
| `.badge-cancelado` | Rojo claro | CANCELADO |
| `.badge-pagado` | Verde claro | Pago PAGADO |
| `.badge-pendiente` | Ámbar claro | Pago PENDIENTE |
| `.badge-disponible` | Verde claro | Repartidor DISPONIBLE |
| `.badge-ocupado` | Ámbar claro | Repartidor OCUPADO |

Uso en Thymeleaf:
```html
<span th:class="'badge ' + 'badge-' + ${pedido.pedEstado.toLowerCase()}"
      th:text="${pedido.pedEstado}">RECIBIDO</span>
```

### 20.3 Stat Cards (KPIs)

```css
.stat-indigo { background: linear-gradient(135deg, #4f46e5 0%, #7c3aed 100%); }
.stat-green  { background: linear-gradient(135deg, #059669 0%, #0d9488 100%); }
.stat-amber  { background: linear-gradient(135deg, #d97706 0%, #ea580c 100%); }
.stat-sky    { background: linear-gradient(135deg, #0284c7 0%, #0891b2 100%); }
```

### 20.4 Tabla de errores Oracle (mostrados al usuario)

| Código ORA | Mensaje al usuario |
|-----------|-------------------|
| ORA-20001 | "Usuario o contraseña incorrectos" |
| ORA-20003 | "El nombre de usuario ya está en uso" |
| ORA-20101 | "El teléfono tiene un formato inválido" |
| ORA-20202 | "No hay stock suficiente para ese producto" |
| ORA-20302 | "Ya tienes un pedido en curso. Complétalo antes de crear uno nuevo." |
| ORA-20501 | "El pago no está confirmado" |
| ORA-20502 | "El repartidor no está disponible (estado OCUPADO)" |
| ORA-20503 | "El pedido no existe" |
| ORA-20504 | "Este pedido ya tiene un pago registrado" |
| ORA-20505 | "El monto debe ser mayor que cero" |
| ORA-20508 | "El pedido no está en estado RECIBIDO" |

---

## 21. Casos de Uso

### CU-01: Iniciar sesión
**Actor:** Cualquier usuario. Proporciona username y password. El sistema valida contra Oracle (`PKG_CUENTA.login`). Si correcto, crea sesión y redirige según rol. Si incorrecto (ORA-20001), muestra error en el formulario.

### CU-02: Registrarse como cliente
**Actor:** Visitante sin cuenta. Completa nombre, ciudad, dirección, username y contraseña. El sistema crea CLIENTE + CUENTA + DIRECCION_ENTREGA de forma atómica (`@Transactional`).

### CU-03: Ver catálogo
**Actor:** Cliente. Ve la grilla de tarjetas de productos con precio y stock. Solo aparecen los activos con stock > 0. Para pedir, va a "Nuevo Pedido" desde el menú (no hay botón por tarjeta).

### CU-04: Hacer un pedido
**Actor:** Cliente. En la tabla de "Nuevo Pedido" marca checkboxes y/o escribe cantidades. Al confirmar, el sistema crea el pedido y descuenta el stock. Si ya tiene un pedido activo (ORA-20302), el sistema lo informa.

### CU-05: Pagar pedido
**Actor:** Cliente con pedido RECIBIDO. Ingresa el monto exacto (= valor_total). El sistema valida con `BigDecimal.compareTo()`. Si coincide, confirma automáticamente. Si difiere (más o menos), vuelve al formulario con el error y el monto correcto.

### CU-06: Ver historial y detalle
**Actor:** Cliente. Ve lista de sus pedidos con estados y puede ver el detalle con productos, pago y repartidor asignado.

### CU-07: Asignar repartidor
**Actor:** Administrador. Selecciona pedido (RECIBIDO + pago PAGADO) y repartidor (DISPONIBLE). El sistema obtiene automáticamente la dirección activa del cliente y crea la entrega.

### CU-08: Gestionar productos
**Actor:** Administrador. Crea, edita y ajusta stock. El sistema desactiva automáticamente los que llegan a stock=0 y los reactiva si el stock sube.

### CU-09: Gestionar repartidores
**Actor:** Administrador. Da de alta repartidores con credenciales de acceso. La fecha de ingreso se muestra via query directa a REPARTIDOR (no el SP).

### CU-10: Confirmar entrega
**Actor:** Repartidor. Marca la entrega como entregada. El trigger (`TRG_ENTREGA_ESTADO`) actualiza el pedido a ENTREGADO y libera al repartidor (DISPONIBLE).

### CU-11: Registrar fallo de entrega
**Actor:** Repartidor. Abre el acordeón Bootstrap "No entregado" en la tabla, escribe el motivo y confirma. La entrega queda en CANCELADO con la observación.

### CU-12: Ver reportes
**Actor:** Administrador. Tres reportes: gráficos de 7 días (Chart.js), historial completo con total acumulado, y top de productos más vendidos con medallas y barras de progreso.

---

## 22. Historias de Usuario con Implementación

### HU01 — Inicio de sesión

| CA | Implementación en Spring Boot |
|----|-------------------------------|
| CA01 — acceso correcto | `AuthService.login()` llama `PKG_CUENTA.login`; si el cursor retorna fila, crea sesión con objeto Cuenta |
| CA02 — menú por rol | `AuthController` redirige según `cuenta.getRol()` |
| CA03 — bienvenida | `master.html` muestra `session.usuario.nombreActor` en el navbar |
| CA04 — contraseña incorrecta | ORA-20001 → DataAccessException → "Usuario o contraseña incorrectos" en el modelo |
| CA05 — usuario no existe | Mismo manejo que CA04 |
| CA06 — campos vacíos | `@NotBlank` en LoginRequest + `th:errors` en la vista |

### HU02 — Registro de cliente

| CA | Implementación en Spring Boot |
|----|-------------------------------|
| CA01/CA02 — registro completo | `PKG_CLIENTE.registrar` + INSERT DIRECCION_ENTREGA en @Transactional |
| CA03 — redirige al login | Tras registro exitoso, redirect `/login` con mensaje de confirmación |
| CA04 — campo vacío | `@NotBlank` en RegistroClienteRequest; error mostrado en el formulario |
| CA05 — username duplicado | ORA-20003 capturado → "El nombre de usuario ya está en uso" |
| CA06 — teléfono inválido | ORA-20101 → mostrado en UI |

### HU04 — Creación de pedido

| CA | Implementación en Spring Boot |
|----|-------------------------------|
| CA01-CA04 — pedido con productos | `PedidoService.crearPedido()` + `agregarProducto()` en secuencia |
| CA05 — pedido activo existente | ORA-20302 → "Ya tienes un pedido activo" |
| CA06 — sin productos | Validación en Controller antes de llamar Oracle |
| CA07 — stock insuficiente | ORA-20202 de `PKG_PEDIDO.agregar_producto` |

### HU06 — Registro y confirmación de pago

| CA | Implementación en Spring Boot |
|----|-------------------------------|
| CA01 — monto exacto | `EntregaService.registrarPago()` valida con BigDecimal.compareTo() |
| CA02 — confirmación automática | UPDATE PAGO estado='PAGADO' inmediatamente después del SP |
| CA03 — monto menor | IllegalArgumentException con mensaje específico; vuelve al formulario |
| CA04 — monto mayor | IllegalArgumentException con mensaje específico; vuelve al formulario |
| CA05 — pedido ya pagado | ORA-20504 → "Este pedido ya tiene un pago registrado" |

### HU10 — Asignación de repartidor

| CA | Implementación en Spring Boot |
|----|-------------------------------|
| CA01 — formulario 2 campos | `entrega-asignar.html` solo tiene select de pedido y select de repartidor |
| CA02 — dirección auto | `EntregaService` hace FETCH FIRST 1 ROW ONLY sobre DIRECCION_ENTREGA activa |
| CA03 — repartidor OCUPADO | ORA-20502 → "El repartidor no está disponible" |
| CA04 — pedido no RECIBIDO | ORA-20508 → "El pedido no está en el estado correcto" |
| CA05 — pago no PAGADO | IllegalArgumentException → "El pago no está confirmado" |

---

## 23. Restricciones y Decisiones de Diseño

| ID | Decisión | Justificación |
|----|----------|---------------|
| D01 | **Sin Spring Security** — autenticación manual con HttpSession | Simplifica el proyecto académico; el AuthInterceptor cubre el control de acceso |
| D02 | **Sin JPA/Hibernate** — todo acceso con JdbcTemplate y CallableStatement | Obligación del proyecto: invocar procedimientos Oracle directamente |
| D03 | **Sin API REST** — todo SSR con Thymeleaf | Reduce complejidad del frontend; no requiere JSON |
| D04 | **Contraseñas en texto plano** | Alcance académico; Oracle almacena el texto del DML |
| D05 | **Administrador único como dato semilla** | admin/admin123 insertado en FD_02_DML.sql; no hay interfaz para crear más admins |
| D06 | **Un pedido activo por cliente** | Validado en PKG_PEDIDO.insertar (ORA-20302) |
| D07 | **El ciclo de pedido es lineal** | RECIBIDO → EN_CAMINO → ENTREGADO. El estado CANCELADO existe en el modelo pero no hay flujo de cancelación desde la UI |
| D08 | **Pago auto-confirmado** | El pago no necesita revisión del admin. Simplifica el flujo y reduce pasos |
| D09 | **Dirección auto-seleccionada** | El admin solo elige pedido y repartidor. La dirección se toma de la primera activa del cliente |
| D10 | **Scripts JS dentro de `<main>`** | Requerido por la directiva de fragmento de Thymeleaf (`th:replace`). Scripts fuera de `<main>` son descartados silenciosamente |
| D11 | **Un DataSource único** | Todas las operaciones se ejecutan como usuario `PROYECTO_DELIVERY`. No se usan los usuarios Oracle por rol |
| D12 | **Errores ORA capturados en Java** | El usuario nunca ve mensajes de Oracle en bruto. Se traducen a mensajes en español en Service/Controller |
| D13 | **`fecha_ingreso` vía query directa** | PKG_REPARTIDOR.consultar_todos no la incluye. Se usa RepartidorDao.listarTodosConFecha() como excepción al patrón SP |
| D14 | **Librerías de frontend desde CDN** | Bootstrap, Bootstrap Icons, Chart.js y Google Fonts se cargan desde CDN. No se empaquetan en el JAR. Requiere internet |
| D15 | **Tipo de vehículo dinámico** | Se carga desde DOMINIO_TIPO_VEHICULO. El admin puede agregar tipos sin recompilar Java |

---

## 24. Glosario Técnico

| Término | Definición |
|---------|-----------|
| **Spring Boot** | Framework Java para construir aplicaciones web con mínima configuración. Incluye Tomcat embebido, HikariCP y autoconfiguración. |
| **Thymeleaf** | Motor de plantillas HTML del lado del servidor integrado con Spring MVC. Variables con `${...}`, directivas con prefijo `th:`. |
| **JdbcTemplate** | Abstracción de Spring sobre JDBC. Simplifica las llamadas a BD eliminando el boilerplate de conexiones y manejo de excepciones. |
| **CallableStatement** | Objeto JDBC para llamar procedimientos almacenados Oracle. Permite parámetros IN (setXxx) y OUT (registerOutParameter). |
| **SYS_REFCURSOR** | Tipo de dato Oracle para retornar un cursor (conjunto de filas) desde un procedimiento almacenado. En Java se recibe como `ResultSet` tras hacer `(ResultSet) cs.getObject(pos)`. |
| **HikariCP** | Pool de conexiones de alto rendimiento. Incluido en Spring Boot por defecto. Gestiona un conjunto de conexiones Oracle reutilizables. |
| **AuthInterceptor** | Clase que implementa `HandlerInterceptor`. Se ejecuta en `preHandle()` antes de cada controlador para verificar sesión y rol. |
| **HttpSession** | Objeto de Jakarta Servlet que almacena datos del usuario entre peticiones HTTP. SIGEDO guarda el objeto `Cuenta` con la clave `"usuario"`. |
| **@Transactional** | Anotación Spring que envuelve el método en una transacción JDBC. Si cualquier operación falla, se hace rollback de todas. Usado en `ClienteService.registrar()`. |
| **DTO** | Data Transfer Object. Clase Java que recibe datos del formulario HTML. Lleva anotaciones `@Valid`, `@NotNull`, `@NotBlank`. |
| **POJO** | Plain Old Java Object. Clase Java sin herencia especial. Modelos del sistema (Cliente, Pedido, etc.) anotados con Lombok `@Data`. |
| **Lombok @Data** | Genera automáticamente getters, setters, equals, hashCode y toString en tiempo de compilación vía procesador de anotaciones. |
| **ORA-20xxx** | Rango de códigos de error personalizados de Oracle generados con `RAISE_APPLICATION_ERROR(-20xxx, 'mensaje')` en PL/SQL. |
| **RAISE_APPLICATION_ERROR** | Procedimiento Oracle para generar errores con código y mensaje personalizados, detectables desde Java como `DataAccessException`. |
| **DataAccessException** | Excepción de Spring que envuelve todos los errores JDBC/Oracle. Tiene `.getCause()` de tipo `SQLException` con el código ORA-20xxx. |
| **IllegalArgumentException** | Excepción de Java estándar. En SIGEDO la usa `EntregaService.registrarPago()` para validar el monto exacto antes de llamar a Oracle. |
| **Bootstrap 5** | Framework CSS responsivo basado en sistema de grillas de 12 columnas. SIGEDO lo carga desde jsDelivr CDN en cada página. |
| **Bootstrap Icons** | Librería de más de 1900 iconos SVG. Clases como `bi bi-truck`, `bi bi-person-circle`, `bi bi-box-seam`. |
| **Chart.js** | Librería JavaScript para gráficos interactivos (barras, líneas, doughnut). Usada en el reporte de gráficos del administrador. Los scripts deben estar dentro de `<main>`. |
| **CDN** | Content Delivery Network. Las librerías de frontend se cargan desde jsDelivr y Google Fonts. No se empaquetan en el JAR — requiere internet. |
| **Package PL/SQL** | Unidad de encapsulamiento en Oracle que agrupa procedimientos y funciones relacionados. SIGEDO tiene 6 paquetes (PKG_CUENTA, PKG_CLIENTE, PKG_PRODUCTO, PKG_PEDIDO, PKG_REPARTIDOR, PKG_ENTREGA). |
| **Trigger Oracle** | Objeto PL/SQL que se ejecuta automáticamente ante un evento DML. SIGEDO tiene 5 triggers. |
| **Vista Oracle** | Consulta SQL almacenada como objeto reutilizable. SIGEDO tiene 3 vistas. |
| **Secuencia Oracle** | Objeto que genera valores numéricos únicos auto-incrementales. Usado como PK en todas las tablas. |
| **LISTAGG** | Función analítica Oracle que concatena valores de múltiples filas en una sola cadena con separador. Usada en el reporte de historial. |
| **SSR** | Server-Side Rendering. El HTML se genera completamente en el servidor. SIGEDO no usa JavaScript para llamar APIs; todo se renderiza con Thymeleaf. |
| **BigDecimal** | Clase Java para aritmética decimal de precisión arbitraria. Usada para precios y comparación de montos de pago. |
| **BigDecimal.compareTo()** | Método de comparación que ignora la escala decimal (comparar 5.00 con 5.0 retorna 0=igual). **NO usar `.equals()`** para BigDecimal monetarios. |
| **RoundingMode.HALF_UP** | Modo de redondeo Java. Requerido al dividir BigDecimal para evitar `ArithmeticException` en divisiones no terminantes (ej: 10÷3). |
| **FETCH FIRST 1 ROW ONLY** | Cláusula Oracle equivalente a `LIMIT 1` de SQL estándar. Usada para obtener la primera dirección activa del cliente al asignar una entrega. |
| **activa (columna)** | Columna en DIRECCION_ENTREGA que indica si la dirección está activa. **Se llama `activa` (femenino), NO `activo`.** Error frecuente → ORA-00904 si se usa el nombre incorrecto. |
| **valor_total** | Columna en PEDIDO calculada automáticamente por `TRG_PEDIDO_TOTAL` al insertar ítems en PEDIDO_PRODUCTO. |
| **precio_captura** | Precio del producto al momento de crear el pedido. Se almacena históricamente en PEDIDO_PRODUCTO y no cambia aunque el precio cambie después. |
| **estado_operativo** | Columna en REPARTIDOR: DISPONIBLE=puede recibir entregas, OCUPADO=tiene entrega activa. Cambia automáticamente por triggers. |
| **th:replace** | Directiva Thymeleaf que reemplaza el elemento actual con el fragmento especificado. En SIGEDO: `th:replace="~{layout/master :: layout(~{::title}, ~{::main})}"`. Solo el contenido de `<main>` se transfiere. |
| **Fragment (Thymeleaf)** | Porción reutilizable de HTML declarada con `th:fragment="nombre(params)"`. El layout maestro de SIGEDO se declara como `th:fragment="layout(title, content)"`. |
| **HandlerInterceptor** | Interfaz de Spring MVC con métodos `preHandle()`, `postHandle()` y `afterCompletion()`. `AuthInterceptor` implementa solo `preHandle()`. |
| **RedirectAttributes** | Mecanismo Spring para pasar mensajes flash entre redirects (POST → redirect → GET). Los atributos flash se destruyen tras la primera consulta GET. |
| **PROYECTO_DELIVERY** | Nombre del usuario/esquema Oracle propietario de todas las tablas, paquetes, triggers y vistas de SIGEDO. Contraseña: delivery2026. |

---

*SIGEDO — SRS v3.0 (definitiva) — FastDelivery S.A. — Mayo 2026*

*Equipo: Edward Esteban Davila Salazar · Ivan Alexander Lopez Lasso · Duvan Alexis Hoyos Meneses · Laura Isabel Sánchez Fernández · Sindy Paola Caicedo Amú*
