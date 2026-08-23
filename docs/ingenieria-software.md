# SIGEDO — Ingeniería de Software: Análisis del Proyecto

**Archivo:** `docs/ingenieria-software.md`  
**Proyecto:** FastDelivery S.A. — Sistema de Gestión de Domicilios (SIGEDO)  
**Versión:** 1.0  
**Propósito:** Analizar el proyecto desde la perspectiva de Ingeniería de Software 1, identificando qué conceptos se implementaron, cómo se implementaron, cuáles no están y por qué.

---

## Tabla de contenido

1. [Resumen ejecutivo](#1-resumen-ejecutivo)
2. [Arquitectura del Sistema](#2-arquitectura-del-sistema)
3. [Persistencia de Objetos a Base de Datos](#3-persistencia-de-objetos-a-base-de-datos)
4. [Patrones de Diseño Implementados](#4-patrones-de-diseño-implementados)
5. [Presentación](#5-presentación)
6. [Documentación](#6-documentación)
7. [Conceptos de IS1 Implementados](#7-conceptos-de-is1-implementados)
8. [Conceptos Ausentes o Incompletos](#8-conceptos-ausentes-o-incompletos)
9. [Tecnologías y Stack](#9-tecnologías-y-stack)

---

## 1. Resumen Ejecutivo

| Categoría | Estado | Resumen |
|-----------|--------|---------|
| **Arquitectura** | ✅ Implementada | Arquitectura en 3 capas + MVC, clara separación de responsabilidades |
| **Persistencia** | ✅ Implementada | Spring JDBC + Oracle PL/SQL, sin ORM (decisión de diseño deliberada) |
| **Patrones** | ✅ Varios | MVC, DAO, Service Layer, DTO, Interceptor, DI, Template, Front Controller |
| **Presentación** | ✅ Implementada | Thymeleaf + Bootstrap 5, diseño responsive, 3 vistas de rol |
| **Documentación** | ✅ Amplia | SRS, manual de usuario, guías, diagramas, convenciones |
| **Requisitos (SRS)** | ✅ Completo | Funcionales y no funcionales documentados con trazabilidad |
| **Principios SOLID** | ⚠️ Parcial | S, O y D aplicados; I y L no aplican en este contexto |
| **Tests** | ⚠️ Básico | Solo test de arranque de Spring; no hay tests unitarios reales |
| **Seguridad** | ⚠️ Manual | Sesión HTTP + Interceptor propio, no Spring Security |
| **Manejo de errores** | ⚠️ Parcial | Por controlador, no hay ExceptionHandler global |

---

## 2. Arquitectura del Sistema

### 2.1 Arquitectura en Capas (Layered Architecture)

El proyecto implementa una **arquitectura en 3 capas** que es el patrón fundamental de Ingeniería de Software para separar responsabilidades:

```
┌─────────────────────────────────────────────────────┐
│  CAPA DE PRESENTACIÓN                               │
│  Controllers + Thymeleaf Templates                  │
│  AuthController, AdminController, PedidoController… │
│  templates/auth/, templates/admin/, templates/…     │
├─────────────────────────────────────────────────────┤
│  CAPA DE NEGOCIO (Lógica de Aplicación)             │
│  Services                                           │
│  AuthService, ClienteService, PedidoService…        │
├─────────────────────────────────────────────────────┤
│  CAPA DE DATOS (Acceso a Datos)                     │
│  DAOs + Paquetes PL/SQL en Oracle                   │
│  ClienteDao, PedidoDao, EntregaDao…                 │
│  PKG_CLIENTE, PKG_PEDIDO, PKG_ENTREGA…              │
└─────────────────────────────────────────────────────┘
         ↓ JDBC (CallableStatement / JdbcTemplate)
┌─────────────────────────────────────────────────────┐
│  BASE DE DATOS ORACLE XE                            │
│  Tablas + Paquetes PL/SQL + Triggers                │
└─────────────────────────────────────────────────────┘
```

**¿Por qué se usa esta arquitectura?**  
Cumple el principio de **separación de responsabilidades (Separation of Concerns)**:
- Los Controllers solo saben cómo recibir peticiones HTTP y qué vista devolver.
- Los Services solo saben la lógica de negocio (reglas, validaciones, coordinación).
- Los DAOs solo saben hablar con la base de datos.
- Ninguna capa salta a otra (el Controller no llama al DAO directamente).

### 2.2 Patrón MVC (Model-View-Controller)

El proyecto implementa **MVC con Spring MVC**:

```
Usuario (navegador)
    │  HTTP Request
    ▼
DispatcherServlet (Front Controller de Spring)
    │  delega
    ▼
Controller (@Controller)         ← C de MVC
    │  llama a
    ▼
Service (@Service)               ← lógica de negocio
    │  llama a
    ▼
DAO (@Repository)                ← acceso a datos
    │  retorna objetos Java
    ▼
Controller recibe objetos
    │  pone en Model
    ▼
Thymeleaf Template (.html)       ← V de MVC
    │  renderiza HTML
    ▼
HTTP Response → Usuario
```

**Ejemplo concreto:** `AuthController.java`

```java
@Controller          // ← Marca como Controller de Spring MVC
public class AuthController {

    @Autowired
    private AuthService authService;   // ← Service inyectado

    @PostMapping("/login")
    public String login(@Valid @ModelAttribute LoginRequest form,  // ← Model (DTO de entrada)
                        BindingResult errors,
                        HttpSession session,
                        Model model) {                              // ← Model para la vista
        if (errors.hasErrors()) return "auth/login";               // ← retorna nombre de vista
        Cuenta usuario = authService.login(form.getUsername(), form.getPassword());
        session.setAttribute("usuario", usuario);
        return switch (usuario.getRol()) {
            case "ADMINISTRADOR" -> "redirect:/admin";             // ← redirige según rol
            default              -> "redirect:/catalogo";
        };
    }
}
```

### 2.3 Estructura de paquetes Java

```
com.sigedo.sigedo/
├── config/       — configuración de Spring (@Configuration)
├── interceptor/  — seguridad transversal (Cross-cutting concern)
├── model/        — entidades del dominio (POJO / JavaBeans)
│   └── dto/      — objetos de transferencia de datos (formularios)
├── dao/          — acceso a datos (@Repository)
├── service/      — lógica de negocio (@Service)
└── controller/   — rutas HTTP y vistas (@Controller)
```

Esta organización por **capas funcionales** (no por módulos de negocio) es la convención estándar en proyectos Spring Boot académicos y de empresa pequeña.

---

## 3. Persistencia de Objetos a Base de Datos

### 3.1 Estrategia elegida: Spring JDBC (sin ORM)

El proyecto **no usa JPA/Hibernate**. Usa **Spring JDBC (`JdbcTemplate` + `CallableStatement`)** para llamar directamente a los paquetes PL/SQL de Oracle.

**¿Por qué no ORM?** Decisión de diseño documentada:
- Los paquetes PL/SQL contienen la lógica de negocio de la BD (transacciones, cursores, triggers).
- Un ORM generaría SQL automático que saltaría esos paquetes.
- El control explícito sobre las llamadas a la BD es un requisito académico del curso de bases de datos.

**Configuración del pool de conexiones (`application.yaml`):**

```yaml
spring:
  datasource:
    url: jdbc:oracle:thin:@localhost:1521/XEPDB1
    username: PROYECTO_DELIVERY
    password: delivery2026
    driver-class-name: oracle.jdbc.OracleDriver
    hikari:
      pool-name: SigedoPool
      maximum-pool-size: 10     # máximo 10 conexiones simultáneas
      minimum-idle: 2           # siempre 2 conexiones listas
      connection-timeout: 30000
```

**HikariCP** (el pool de conexiones por defecto de Spring Boot) gestiona el ciclo de vida de las conexiones automáticamente.

### 3.2 Mapeo objeto-relacional manual (Object-Relational Mapping)

Sin ORM, el mapeo entre filas SQL y objetos Java es **manual en cada DAO** mediante un método `mapear(ResultSet rs)`:

```java
// ClienteDao.java — método privado de mapeo
private Cliente mapear(ResultSet rs) throws java.sql.SQLException {
    Cliente c = new Cliente();                          // ← crea el objeto Java
    c.setIdCliente(rs.getLong("id_cliente"));           // ← columna SQL → campo Java
    c.setNombre(rs.getString("nombre"));
    c.setTelefono(rs.getString("telefono"));
    c.setDireccion(rs.getString("direccion"));
    c.setCorreo(rs.getString("correo"));
    c.setCliEstado(rs.getString("cli_estado"));
    Date fecha = rs.getDate("fecha_registro");
    c.setFechaRegistro(fecha != null ? fecha.toLocalDate() : null);  // ← conversión de tipo
    return c;
}
```

Este es exactamente el **patrón de mapeo de datos (Data Mapper)** descrito en patrones de arquitectura empresarial.

### 3.3 Llamadas a procedimientos almacenados

Cada DAO llama al paquete PL/SQL correspondiente con `CallableStatement`:

```java
// ClienteDao.java — llamada a PKG_CLIENTE.registrar
public Long registrar(String nombre, String telefono, String direccion,
                      String username, String password) {
    return jdbc.execute(
        "{call PKG_CLIENTE.registrar(?,?,?,?,?,?)}",   // nombre del procedimiento PL/SQL
        (CallableStatement cs) -> {
            cs.setString(1, nombre);         // parámetros IN
            cs.setString(2, telefono);
            cs.setString(3, direccion);
            cs.setString(4, username);
            cs.setString(5, password);
            cs.registerOutParameter(6, Types.NUMERIC);  // parámetro OUT (id generado)
            cs.execute();
            return cs.getLong(6);           // leer el OUT
        }
    );
}
```

Para consultas que retornan múltiples filas (`SYS_REFCURSOR`):

```java
// ClienteDao.java — llamada que retorna lista
public List<Cliente> listarTodos() {
    return jdbc.execute(
        "{call PKG_CLIENTE.consultar_todos(?)}",
        (CallableStatement cs) -> {
            cs.registerOutParameter(1, OracleTypes.CURSOR);  // SYS_REFCURSOR
            cs.execute();
            List<Cliente> lista = new ArrayList<>();
            try (ResultSet rs = (ResultSet) cs.getObject(1)) {
                while (rs != null && rs.next()) lista.add(mapear(rs));
            }
            return lista;
        }
    );
}
```

### 3.4 Transaccionalidad en la capa de servicio

Las transacciones se delimitan en los Services con `@Transactional`:

```java
// ClienteService.java
@Transactional          // ← Spring abre una transacción antes de entrar al método
public void registrar(RegistroClienteRequest form) {
    Long idCliente = clienteDao.registrar(...);   // INSERT CLIENTE + CUENTA (vía PL/SQL)
    jdbc.update(
        "INSERT INTO DIRECCION_ENTREGA ...", ...   // INSERT dirección de entrega
    );
    // Si cualquier operación falla, Spring hace ROLLBACK de toda la transacción
}
```

**Dos niveles de transacciones:**
- `@Transactional` en Spring → protege todas las operaciones del método Service
- `SAVEPOINT` en PL/SQL → protege operaciones parciales dentro del procedimiento Oracle

### 3.5 Modelos Java (POJOs con Lombok)

Las clases de modelo son **POJOs (Plain Old Java Objects)** enriquecidos con **Lombok** para eliminar código repetitivo:

```java
// model/Cliente.java
@Data            // ← Lombok genera: getters, setters, toString, equals, hashCode
@NoArgsConstructor  // ← Lombok genera: constructor vacío
public class Cliente {
    private Long      idCliente;
    private String    nombre;
    private String    telefono;
    private String    direccion;
    private String    correo;
    private String    cliEstado;
    private LocalDate fechaRegistro;
}
```

`@Data` de Lombok reemplaza ~50 líneas de código boilerplate por 2 anotaciones.

---

## 4. Patrones de Diseño Implementados

### 4.1 Patrones presentes — tabla resumen

| Patrón | Categoría | Dónde se usa | Clase/Archivo |
|--------|-----------|--------------|---------------|
| **MVC** | Arquitectural | Toda la capa web | Controllers + Templates + Models |
| **DAO** (Data Access Object) | Arquitectural | Acceso a BD | `dao/*.java` |
| **Service Layer** | Arquitectural | Lógica de negocio | `service/*.java` |
| **DTO** (Data Transfer Object) | Arquitectural | Formularios web | `model/dto/*.java` |
| **Front Controller** | Arquitectural | Punto de entrada HTTP | `DispatcherServlet` (Spring) |
| **Interceptor** | Comportamiento | Seguridad transversal | `AuthInterceptor.java` |
| **Template Method** | Comportamiento | Ejecución JDBC | `JdbcTemplate.execute()` |
| **Dependency Injection** | Creacional | Toda la app | `@Autowired` en todos los beans |
| **Singleton** | Creacional | Beans de Spring | Todos los `@Service`, `@Repository` |
| **Template View** | Presentación | Layout HTML | `layout/master.html` + Thymeleaf |

---

### 4.2 DAO — Data Access Object

**¿Qué es?** Patrón que encapsula toda la lógica de acceso a datos detrás de una interfaz simple. El resto de la aplicación no sabe si los datos vienen de Oracle, de un archivo, de un servicio web, etc.

**En el proyecto:**

```
ClienteService → ClienteDao → Oracle (PKG_CLIENTE)
PedidoService  → PedidoDao  → Oracle (PKG_PEDIDO)
EntregaService → EntregaDao → Oracle (PKG_ENTREGA)
```

`ClienteService` no sabe nada de `CallableStatement`, `OracleTypes.CURSOR` ni `ResultSet`. Solo llama a `clienteDao.registrar(...)` y recibe un `Long`. Todo el detalle técnico de Oracle está encapsulado en el DAO.

```java
// El Service solo conoce esta firma:
public Long registrar(String nombre, String telefono, String direccion,
                      String username, String password)

// No sabe que internamente hace esto:
jdbc.execute("{call PKG_CLIENTE.registrar(?,?,?,?,?,?)}", ...)
```

### 4.3 Service Layer

**¿Qué es?** Capa intermedia que coordina la lógica de negocio, orquesta múltiples llamadas a DAOs y aplica reglas que no pertenecen a la BD ni a la UI.

**Ejemplo — `EntregaService.asignarRepartidor()`:**

```java
public void asignarRepartidor(EntregaAsignacionForm form) {
    // Regla 1: verificar que el pago esté confirmado (lógica de negocio)
    String estadoPago = ...queryForList("SELECT PA.estado_pago FROM PAGO WHERE id_pedido=?");
    if (!"PAGADO".equals(estadoPago)) throw new IllegalArgumentException("Pago no confirmado");

    // Regla 2: auto-seleccionar dirección del cliente (coordinación entre entidades)
    Long idDireccion = ...queryForList("SELECT D.id_direccion FROM DIRECCION_ENTREGA...");

    // Regla 3: recién aquí llama al DAO
    entregaDao.asignar(idPedido, form.getIdRepartidor(), idDireccion);
}
```

El Service aplica reglas de negocio **antes** de llamar al DAO, usando múltiples fuentes de datos para tomar una decisión. El Controller no sabe nada de esta lógica — solo llama a `entregaService.asignarRepartidor(form)`.

### 4.4 DTO — Data Transfer Object

**¿Qué es?** Objeto liviano que transporta datos entre capas, especialmente desde el formulario HTML hasta el Service. Separa los datos de entrada (validados) de los modelos de dominio.

**En el proyecto hay 6 DTOs** en `model/dto/`:

```java
// RegistroClienteRequest.java — DTO de entrada para formulario de registro
@Data
public class RegistroClienteRequest {
    @NotBlank(message = "El nombre es obligatorio")    // ← validación de Bean Validation
    @Size(max = 100)
    private String nombre;

    @Size(max = 20)
    private String telefono;    // opcional — no tiene @NotBlank

    @NotBlank(message = "El usuario es obligatorio")
    @Size(min = 4, max = 50)
    private String username;

    @NotBlank
    @Size(min = 6)
    private String password;
    // ...
}
```

**¿Por qué no usar `Cliente.java` directamente como formulario?**  
Porque `Cliente` tiene `idCliente`, `cliEstado`, `fechaRegistro` que el usuario nunca envía — son datos generados por la BD. El DTO solo tiene los campos que el usuario llena.

### 4.5 Interceptor (Chain of Responsibility + Interceptor Pattern)

**¿Qué es?** Componente que se ejecuta **antes** de que la petición llegue al Controller. Permite aplicar lógica transversal (autenticación, logging, caché) sin modificar cada Controller.

**`AuthInterceptor.java`** implementa `HandlerInterceptor` de Spring:

```java
@Component
public class AuthInterceptor implements HandlerInterceptor {

    // Mapa de prefijos → rol requerido (abierto a extensión, cerrado a modificación)
    private static final Map<String, String> ROLE_MAP = Map.of(
        "/admin",      "ADMINISTRADOR",
        "/repartidor", "REPARTIDOR",
        "/catalogo",   "CLIENTE",
        "/pedidos",    "CLIENTE"
    );

    @Override
    public boolean preHandle(HttpServletRequest request, ...) throws Exception {
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("usuario") == null) {
            response.sendRedirect("/login");
            return false;   // ← detiene la cadena, el Controller nunca se ejecuta
        }
        // verificar rol...
        return true;        // ← permite continuar al Controller
    }
}
```

Se registra en `WebConfig.java`:

```java
@Configuration
public class WebConfig implements WebMvcConfigurer {
    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(authInterceptor)
                .addPathPatterns("/**")
                .excludePathPatterns("/login", "/registro", "/css/**", "/error");
    }
}
```

Esto es el principio **"Don't Repeat Yourself" (DRY)**: la verificación de autenticación está en un solo lugar, no en cada Controller.

### 4.6 Dependency Injection (Inversión de Control)

**¿Qué es?** En lugar de que cada clase cree sus propias dependencias con `new`, Spring las inyecta automáticamente. Esto reduce el acoplamiento.

**Sin DI (acoplamiento alto):**
```java
public class ClienteService {
    private ClienteDao dao = new ClienteDao();  // ← dependencia hardcodeada
    private JdbcTemplate jdbc = new JdbcTemplate(new DataSource()); // ← imposible de testear
}
```

**Con DI (Spring — bajo acoplamiento):**
```java
@Service
public class ClienteService {
    @Autowired
    private ClienteDao clienteDao;  // ← Spring inyecta la instancia correcta

    @Autowired
    private JdbcTemplate jdbc;      // ← Spring inyecta el JdbcTemplate configurado
}
```

Spring actúa como un **contenedor IoC (Inversion of Control)**: él decide qué instancias crear y cuándo inyectarlas. El código de la aplicación nunca llama a `new` para crear Services, DAOs ni configuraciones.

### 4.7 Singleton (gestionado por Spring)

Todos los beans de Spring (`@Service`, `@Repository`, `@Controller`, `@Component`) son **Singleton por defecto**: Spring crea una sola instancia de cada uno y la reutiliza en toda la aplicación.

```
@Service ClienteService   → una sola instancia en todo el ciclo de vida de la app
@Repository ClienteDao    → una sola instancia
@Component AuthInterceptor → una sola instancia
```

Esto es eficiente en memoria y seguro en aplicaciones stateless (sin estado en los beans).

### 4.8 Template View con Layout (Composite View)

`layout/master.html` es el **template base** que todas las páginas autenticadas reutilizan. Es el patrón **Composite View** o **Template Layout**:

```html
<!-- Cómo cualquier vista hija extiende el master -->
<html th:replace="~{layout/master :: layout(~{::title}, ~{::main})}">
    <head>
        <title>Mi Página</title>
    </head>
    <body>
        <main>
            <!-- Solo este contenido va al layout -->
        </main>
    </body>
</html>
```

El `master.html` provee: navbar con nombre y rol del usuario, Bootstrap 5, Google Fonts, footer. Las páginas hijas solo ponen su contenido específico. Cambiar el navbar una sola vez afecta a todas las páginas.

---

## 5. Presentación

### 5.1 Motor de plantillas: Thymeleaf

**Thymeleaf** es el motor de plantillas elegido para renderizar HTML del lado del servidor. Integra directamente con Spring MVC.

**Características usadas:**
- `th:each` — iterar listas de objetos Java en HTML
- `th:if` / `th:unless` — condicionales
- `th:text` / `th:value` — mostrar valores de objetos Java
- `th:action` / `th:object` — vincular formularios con DTOs
- `th:errors` — mostrar errores de validación
- `th:replace` — sistema de layout (reutilización de templates)
- `th:switch` / `th:case` — múltiples condiciones

**Ejemplo — mostrar lista de productos con condicional de stock:**

```html
<!-- templates/admin/productos.html -->
<tr th:each="p : ${productos}">
    <td th:text="${p.nombre}">Nombre</td>
    <td>
        <span th:if="${p.disponibilidad == 0}"    class="badge bg-danger">Sin stock</span>
        <span th:if="${p.disponibilidad > 0 and p.disponibilidad <= p.stockMinimo}"
              class="badge bg-warning">Crítico</span>
        <span th:if="${p.disponibilidad > p.stockMinimo}" class="badge bg-success">
            <span th:text="${p.disponibilidad}">0</span> uds
        </span>
    </td>
</tr>
```

### 5.2 Tres vistas de rol (Separation of Concerns en la UI)

La interfaz está completamente separada por rol de usuario:

| Rol | URL base | Vistas disponibles |
|-----|----------|--------------------|
| `CLIENTE` | `/catalogo`, `/pedidos/**` | Catálogo de productos, nuevo pedido, historial, detalle, pago |
| `ADMINISTRADOR` | `/admin/**` | Dashboard, productos, repartidores, entregas, asignación, reportes |
| `REPARTIDOR` | `/repartidor/**` | Mis entregas, marcar entregado |

Cada rol tiene su propia sección de `templates/` y el `AuthInterceptor` garantiza que nadie acceda a rutas que no le corresponden.

### 5.3 Validación en dos capas

La validación de formularios ocurre en dos lugares:

**Capa 1 — Frontend (Bootstrap + HTML5):**
```html
<!-- Formulario con validación visual de Bootstrap -->
<form th:action="@{/registro}" method="post" class="needs-validation" novalidate>
    <input type="text" name="username" required minlength="4"
           class="form-control" th:classappend="${#fields.hasErrors('username')} ? 'is-invalid'">
    <div class="invalid-feedback" th:errors="*{username}">Error de username</div>
</form>
```

**Capa 2 — Backend (Bean Validation con Jakarta):**
```java
// Controller: @Valid activa la validación del DTO
@PostMapping("/registro")
public String registrar(@Valid @ModelAttribute("registroForm") RegistroClienteRequest form,
                        BindingResult errors, Model model) {
    if (errors.hasErrors()) return "auth/registro";  // ← devuelve el formulario con errores
    // ...
}

// DTO: restricciones declarativas
@NotBlank(message = "El nombre es obligatorio")
@Size(max = 100)
private String nombre;
```

**Capa 3 — Base de datos (Oracle):**  
CHECK constraints, NOT NULL, UNIQUE garantizan integridad aunque alguien evite las capas anteriores.

### 5.4 Reportes con Chart.js

La vista `admin/reporte-graficos.html` usa **Chart.js 4.4.3** para visualización de datos:
- **Gráfica de barras + línea**: actividad semanal (pedidos + ingresos por día de la semana)
- **Gráfica de dona**: distribución de estados de pedidos

Los datos los provee `AdminController.reporteGraficos()` con cálculos pre-procesados en Java:
```java
// AdminController.java — pre-procesamiento de datos para Chart.js
BigDecimal ticketPromedio = totalSemana.divide(
    BigDecimal.valueOf(pedidosSemana), 2, RoundingMode.HALF_UP  // ← manejo preciso de decimales
);
String totalSemanaFmt = NumberFormat.getCurrencyInstance(
    new Locale("es", "CO")  // ← formato colombiano: $1.234.567
).format(totalSemana);
```

### 5.5 Diseño responsive con Bootstrap 5

Toda la UI usa el sistema de grilla de **Bootstrap 5.3.3**:
- `col-md-4 col-lg-3` para las tarjetas del catálogo
- `table-responsive` para tablas en mobile
- Navbar con `data-bs-toggle="collapse"` para menú hamburguesa en pantallas pequeñas
- Badges `bg-success`, `bg-warning`, `bg-danger` para estados visuales

---

## 6. Documentación

El proyecto tiene **12 archivos de documentación** en `docs/`:

| Archivo | Tipo | Contenido |
|---------|------|-----------|
| `srs.md` | Especificación | Requisitos funcionales, no funcionales, casos de uso, actores, restricciones |
| `estructura-proyecto.md` | Referencia técnica | Árbol de archivos, firmas de métodos, descripción de cada clase |
| `arquitectura.md` | Arquitectura | Decisiones de diseño, justificación del stack tecnológico |
| `manual-usuario.md` | Usuario final | Guía de uso para los 3 roles |
| `guia-inicio-rapido.md` | Desarrollador | Configuración del entorno, instalación, ejecución |
| `configuracion-bd.md` | DBA | Configuración de Oracle XE, usuario, permisos |
| `procedimientos-oracle.md` | DBA/Developer | Referencia de todos los paquetes PL/SQL |
| `convenciones.md` | Equipo | Convenciones de código, nomenclatura, buenas prácticas |
| `db-oracle-explicado.md` | Académica | Explicación detallada de objetos Oracle para sustentación |
| `requisitos-bd.md` | Académica | Mapa de requisitos académicos de BD al proyecto |
| `diagramas.md` | Diagramas | 16 diagramas Mermaid (ER, relacional, UML, secuencia, estados, actividad) |
| `guia-sustentacion.md` | Académica | Guía de estudio para sustentación, preguntas del docente |

### 6.1 SRS (Software Requirements Specification)

`docs/srs.md` contiene la especificación de requisitos completa siguiendo el estándar **IEEE 830**:

- **Propósito y alcance** del sistema
- **Actores** (Cliente, Administrador, Repartidor) con descripción
- **Requisitos Funcionales** (RF01–RF12) con criterios de aceptación
- **Requisitos No Funcionales** (RNF01–RNF06) — seguridad, rendimiento, usabilidad
- **Restricciones del sistema** (D01–D05) — decisiones de alcance
- **Casos de uso** de alto nivel

**Ejemplo de requisito funcional con criterios de aceptación:**
```
RF02 — Registrar Cliente
  HU: "Como visitante, quiero crear una cuenta para hacer pedidos"
  CA01: El sistema registra nombre, teléfono, dirección, username y contraseña
  CA02: El username debe ser único en el sistema
  CA03: Si el username ya existe → error "El username ya está en uso"
  CA04: La contraseña debe tener mínimo 6 caracteres
```

**Trazabilidad:** Cada requisito tiene un código (RF01, RNF01) que se referencia en los comentarios del código Java y PL/SQL, permitiendo rastrear desde el requisito hasta la implementación.

---

## 7. Conceptos de IS1 Implementados

### 7.1 Principios SOLID

**S — Single Responsibility Principle (Responsabilidad Única)**  
✅ Implementado. Cada clase tiene una única razón para cambiar:

| Clase | Única responsabilidad |
|-------|----------------------|
| `ClienteDao` | Solo accede a datos de clientes en Oracle |
| `ClienteService` | Solo coordina lógica de negocio de clientes |
| `AuthController` | Solo maneja rutas de login y registro |
| `AuthInterceptor` | Solo verifica sesión y roles |
| `DatabaseConfig` | Solo configura el bean `JdbcTemplate` |

**O — Open/Closed Principle (Abierto/Cerrado)**  
✅ Parcialmente implementado. El `AuthInterceptor` usa un `Map.of()` para configurar los roles:
```java
private static final Map<String, String> ROLE_MAP = Map.of(
    "/admin",      "ADMINISTRADOR",
    "/repartidor", "REPARTIDOR",
    "/catalogo",   "CLIENTE",
    "/pedidos",    "CLIENTE"
);
```
Para agregar una nueva ruta con rol, se modifica el Map, no la lógica del `preHandle`.

`WebConfig` implementa `WebMvcConfigurer` (interfaz de Spring) sin modificar el framework.

**D — Dependency Inversion Principle (Inversión de Dependencias)**  
✅ Implementado. Los Services dependen de abstracciones inyectadas (`@Autowired`), no de implementaciones concretas creadas con `new`.

**I — Interface Segregation Principle**  
⚠️ No aplica directamente. Los DAOs son clases concretas sin interfaces segregadas porque hay una relación 1:1 entre DAO e implementación.

**L — Liskov Substitution Principle**  
⚠️ No aplica directamente. No hay jerarquías de herencia entre modelos de negocio.

### 7.2 Separación de Responsabilidades (SoC)

El proyecto divide las responsabilidades en capas claras:

| Dónde | Qué sabe hacer | Qué NO hace |
|-------|---------------|-------------|
| Controller | Recibir HTTP, llamar al Service, retornar vista | No accede a la BD, no tiene lógica de negocio |
| Service | Aplicar reglas de negocio, coordinar DAOs | No sabe nada de HTTP ni de SQL |
| DAO | Llamar a Oracle, mapear ResultSet | No tiene reglas de negocio, no sabe de HTTP |
| DTO | Transferir datos del formulario | No tiene lógica, solo datos |
| Model | Representar entidades del dominio | No tiene lógica de acceso a datos |

### 7.3 Principio DRY (Don't Repeat Yourself)

- `layout/master.html` → el navbar no se repite en cada página
- `AuthInterceptor` → la verificación de sesión no se repite en cada Controller
- `ClienteDao.mapear(ResultSet)` → el mapeo de Cliente no se repite en cada consulta
- `@Valid` + anotaciones en DTOs → las reglas de validación se declaran una vez y se reutilizan

### 7.4 Validación en capas (Defense in Depth)

```
Formulario HTML → Bean Validation (@NotBlank, @Size) → Service → PL/SQL → Oracle CHECK
```
Cada capa valida de forma independiente. Aunque un usuario malicioso bypasee el HTML, el Backend valida; aunque bypasee el Backend, Oracle valida con constraints.

### 7.5 Manejo de excepciones con códigos Oracle

El proyecto traduce errores `ORA-2xxxx` de Oracle en mensajes comprensibles para el usuario:

```java
// AuthController.java — traducción de ORA-codes a mensajes de usuario
} catch (DataAccessException ex) {
    String mensaje = "Error al registrarse. Intenta de nuevo.";
    if (ex.getCause() instanceof SQLException sql) {
        mensaje = switch (sql.getErrorCode()) {
            case 20003 -> "El nombre de usuario '" + form.getUsername() + "' ya está en uso.";
            case 20101 -> "El formato del teléfono no es válido.";
            default    -> "Error Oracle " + sql.getErrorCode() + ": " + sql.getMessage();
        };
    }
    model.addAttribute("error", mensaje);
    return "auth/registro";
}
```

Esto implementa el principio de **fail gracefully**: los errores se capturan, se transforman en mensajes útiles y se muestran al usuario sin exponer detalles técnicos (stack traces, nombres de procedimientos).

### 7.6 Gestión de dependencias con Maven

`pom.xml` define todas las dependencias del proyecto con versiones gestionadas por el BOM de Spring Boot:

```xml
<parent>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-parent</artifactId>
    <version>4.0.6</version>   <!-- BOM: gestiona versiones de todas las deps -->
</parent>

<dependencies>
    <dependency>spring-boot-starter-data-jdbc</dependency>   <!-- Spring JDBC + HikariCP -->
    <dependency>spring-boot-starter-webmvc</dependency>      <!-- Spring MVC -->
    <dependency>ojdbc11</dependency>                          <!-- Driver Oracle -->
    <dependency>spring-boot-starter-thymeleaf</dependency>   <!-- Motor de plantillas -->
    <dependency>spring-boot-starter-validation</dependency>  <!-- Bean Validation -->
    <dependency>lombok</dependency>                          <!-- Reducción de boilerplate -->
</dependencies>
```

Ventajas del enfoque con Maven BOM: no se especifican versiones individuales, Spring Boot garantiza que todas las librerías son compatibles entre sí.

### 7.7 Control de acceso basado en roles (RBAC)

El sistema implementa **Role-Based Access Control** con tres roles:

```
ADMINISTRADOR → /admin/**  (dashboard, productos, repartidores, entregas, reportes)
CLIENTE       → /catalogo, /pedidos/**  (ver productos, crear pedidos, pagar)
REPARTIDOR    → /repartidor/**  (ver y completar sus entregas)
```

El rol se almacena en la tabla `CUENTA.rol` y se verifica en cada petición HTTP mediante `AuthInterceptor`. Esto evita que un CLIENTE intente acceder a rutas de administración aunque conozca la URL.

### 7.8 Convención sobre configuración (Convention over Configuration)

Spring Boot aplica el principio de **"Convention over Configuration"** extensamente en el proyecto:

- `application.yaml` en `src/main/resources/` → Spring lo encuentra automáticamente
- Clases en `com.sigedo.sigedo` → Spring escanea el paquete base automáticamente
- Templates en `classpath:/templates/` → Thymeleaf los encuentra automáticamente
- `@Service`, `@Repository`, `@Controller` → Spring los registra sin XML adicional
- HikariCP como pool → Spring Boot lo configura automáticamente al detectar la dependencia

---

## 8. Conceptos Ausentes o Incompletos

### 8.1 Tests Unitarios — ⚠️ Básico

**Qué hay:**
```java
// SigedoApplicationTests.java — lo mínimo que genera Spring Initializr
@SpringBootTest
class SigedoApplicationTests {
    @Test
    void contextLoads() {}  // solo verifica que Spring arranque sin errores
}
```

**Qué falta:**
- Tests unitarios para cada Service (`ClienteServiceTest`, `PedidoServiceTest`, etc.)
- Tests de integración para los DAOs
- Tests de Controllers con `MockMvc`
- Cobertura de casos de error (¿qué pasa cuando Oracle lanza ORA-20003?)

**Por qué no se implementó:**  
Requiere mocking de la BD Oracle con frameworks como Mockito, que añade complejidad considerable para el alcance del proyecto académico.

**Cómo se haría:**
```java
// Ejemplo de test unitario con Mockito
@ExtendWith(MockitoExtension.class)
class ClienteServiceTest {
    @Mock
    private ClienteDao clienteDao;     // ← mock: simula el DAO sin BD real

    @InjectMocks
    private ClienteService clienteService;

    @Test
    void registrar_deberiaCrearCliente() {
        when(clienteDao.registrar(any(), any(), any(), any(), any())).thenReturn(1L);
        // ...
    }
}
```

### 8.2 Interfaces en DAOs — ⚠️ No implementado

**Qué hay:**
```java
// Solo la clase concreta
@Repository
public class ClienteDao { ... }
```

**Qué faltaría para seguir SOLID al 100%:**
```java
// Interfaz
public interface IClienteDao {
    Long registrar(String nombre, ...);
    List<Cliente> listarTodos();
    Cliente buscarPorId(Long id);
}

// Implementación Oracle
@Repository
public class ClienteDaoOracle implements IClienteDao { ... }
```

**Por qué no se implementó:**  
Con una sola implementación (Oracle), la interfaz sería código sin valor práctico. Se justifica cuando existen múltiples implementaciones (p.ej., `ClienteDaoOracle` y `ClienteDaoCsv`).

### 8.3 Manejo Centralizado de Errores — ⚠️ Parcial

**Qué hay:** Manejo de errores en cada Controller individualmente (try/catch repetido).

**Qué faltaría:**
```java
// Un único manejador global en lugar de try/catch en cada Controller
@ControllerAdvice
public class GlobalExceptionHandler {
    @ExceptionHandler(DataAccessException.class)
    public String handleOracleError(DataAccessException ex, Model model) {
        // lógica centralizada de traducción de ORA-codes
        model.addAttribute("error", traducirError(ex));
        return "error/error";
    }
}
```

**Por qué no se implementó:**  
Los errores de Oracle tienen contexto diferente según el Controller (registrar cliente vs. registrar repartidor). El manejo individual permite mensajes más específicos por pantalla.

### 8.4 Spring Security — ⚠️ Reemplazado por solución manual

**Qué hay:**  
`AuthInterceptor` + `HttpSession` — implementación manual de autenticación.

**Qué sería con Spring Security:**
```java
// Con Spring Security (no implementado)
@Configuration
public class SecurityConfig {
    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) {
        return http
            .authorizeHttpRequests(auth -> auth
                .requestMatchers("/admin/**").hasRole("ADMINISTRADOR")
                .requestMatchers("/pedidos/**").hasRole("CLIENTE")
                .anyRequest().authenticated()
            )
            .formLogin(...)
            .build();
    }
}
```

**Por qué no se implementó:**  
La autenticación usa Oracle (PKG_CUENTA.login) en lugar de una tabla de usuarios estándar de Spring Security. Integrar Spring Security con autenticación PL/SQL requiere implementar un `UserDetailsService` personalizado, lo que añade complejidad que excede el alcance del proyecto.

### 8.5 Variables de entorno para credenciales — ⚠️ No implementado

**Qué hay:**
```yaml
# application.yaml — credenciales en texto plano
datasource:
  username: PROYECTO_DELIVERY
  password: delivery2026
```

**Qué debería ser en producción:**
```yaml
datasource:
  username: ${DB_USERNAME}   # ← variable de entorno
  password: ${DB_PASSWORD}
```

**Por qué no se implementó:**  
El proyecto es de desarrollo local académico. En un contexto de producción real, esto sería una vulnerabilidad de seguridad.

### 8.6 Field Injection vs Constructor Injection — ⚠️ Convención no óptima

**Qué hay:**
```java
@Service
public class ClienteService {
    @Autowired
    private ClienteDao clienteDao;   // ← field injection
}
```

**La convención recomendada por la comunidad:**
```java
@Service
public class ClienteService {
    private final ClienteDao clienteDao;  // ← final: inmutable

    // Constructor injection: mejor para tests y para detectar dependencias circulares
    public ClienteService(ClienteDao clienteDao) {
        this.clienteDao = clienteDao;
    }
}
```

Constructor injection es preferida porque las dependencias son inmutables (`final`), el compilador detecta si falta una dependencia, y facilita los tests unitarios sin Spring.

---

## 9. Tecnologías y Stack

### 9.1 Stack completo

| Capa | Tecnología | Versión | Rol |
|------|-----------|---------|-----|
| Lenguaje | Java | 21 (LTS) | Lenguaje de programación principal |
| Framework backend | Spring Boot | 4.0.6 | Configuración automática, contenedor IoC |
| Web MVC | Spring Web MVC | (incluido en Boot) | Manejo de peticiones HTTP, Controllers |
| Acceso a datos | Spring JDBC | (incluido en Boot) | JdbcTemplate, manejo de CallableStatement |
| Pool de conexiones | HikariCP | (incluido en Boot) | Pool de conexiones JDBC de alta performance |
| Motor de plantillas | Thymeleaf | (incluido en Boot) | Generación de HTML del lado servidor |
| Validación | Jakarta Bean Validation | (incluido en Boot) | @NotBlank, @Size, @Valid |
| Reducción boilerplate | Lombok | (incluido en Boot) | @Data, @NoArgsConstructor |
| Base de datos | Oracle XE | 21c | BD relacional con PL/SQL |
| Driver JDBC | ojdbc11 | (managed by Boot) | Conexión Java ↔ Oracle |
| Build | Maven | 3.x | Gestión de dependencias y build |
| CSS framework | Bootstrap | 5.3.3 (CDN) | Diseño responsive |
| Iconos | Bootstrap Icons | 1.11.3 (CDN) | Iconografía |
| Gráficas | Chart.js | 4.4.3 (CDN) | Reportes visuales en el panel admin |
| Fuentes | Google Fonts Inter | CDN | Tipografía |
| IDE | IntelliJ IDEA | — | Entorno de desarrollo |

### 9.2 Justificación de decisiones clave

| Decisión | Alternativa no elegida | Razón |
|----------|----------------------|-------|
| Spring JDBC | JPA/Hibernate | Los paquetes PL/SQL son el foco del curso de BD |
| Thymeleaf | React/Vue/Angular | Integración nativa con Spring MVC, no requiere API REST |
| Sesión HTTP manual | Spring Security | Autenticación vía PKG_CUENTA.login (Oracle) |
| Oracle XE | PostgreSQL/MySQL | Requisito del curso de bases de datos |
| Java 21 | Java 17/11 | Versión LTS más reciente, soporte hasta 2031 |
| Maven | Gradle | Convención más estándar en entornos académicos y empresariales colombianos |

---

## Resumen Final: ¿Qué puede mostrar el proyecto?

| Criterio docente | Implementado | Dónde mostrarlo |
|-----------------|-------------|-----------------|
| **Persistencia de objetos a BD** | ✅ Completo | `dao/*.java` — CallableStatement + ResultSet → POJO. `application.yaml` — HikariCP pool |
| **Arquitectura** | ✅ Completo | Estructura de paquetes (controller/service/dao), diagrama de capas, separación clara |
| **Documentación** | ✅ Completo | `docs/srs.md` (SRS completo), `docs/estructura-proyecto.md`, `docs/diagramas.md` (16 diagramas), `docs/arquitectura.md` |
| **Patrones** | ✅ Varios | MVC (Spring), DAO, Service Layer, DTO, Interceptor, DI (Spring IoC), Singleton, Template View |
| **Presentación** | ✅ Completo | 3 roles de UI diferenciados, validación en 2 capas, responsive Bootstrap 5, reportes con Chart.js |
| **Principios SOLID** | ✅ S, O, D | SRP en todas las capas, OCP en Interceptor con ROLE_MAP, DIP con @Autowired |
| **SRS / Requisitos** | ✅ Completo | `docs/srs.md` con RF, RNF, criterios de aceptación, trazabilidad |
| **Tests** | ⚠️ Básico | Solo `contextLoads()` — oportunidad de mejora |
| **Seguridad** | ✅ Funcional | RBAC con Interceptor, validación en 3 capas (Frontend + Backend + BD) |
