# Convenciones de Codigo — SIGEDO

---

## 1. Nombres de clases Java

| Tipo           | Convencion          | Ejemplo                   |
|----------------|---------------------|---------------------------|
| Modelos        | PascalCase          | Cliente, Pedido, Entrega  |
| DTOs           | PascalCase + sufijo | LoginRequest, PedidoForm  |
| DAOs           | PascalCase + Dao    | ClienteDao, PedidoDao     |
| Services       | PascalCase + Service| ClienteService            |
| Controllers    | PascalCase + Controller | PedidoController      |
| Config/Config  | PascalCase + Config | DatabaseConfig, WebConfig |

## 2. Nombres de metodos Java

| Operacion          | Nombre del metodo       |
|--------------------|-------------------------|
| Listar todos       | listarTodos()           |
| Listar con datos extra | listarConFecha()    |
| Buscar por ID      | buscarPorId(id)         |
| Crear/Registrar    | registrar(form) / crear()|
| Actualizar         | actualizar(id, form)    |
| Eliminar logico    | desactivar(id)          |
| Llamar proc Oracle | nombre del proc en camelCase  |

## 3. Nombres de variables

- camelCase para todo: `idCliente`, `fechaRegistro`, `nombreActor`
- No usar prefijos como `str`, `int`, `v_`
- Los nombres deben describir el contenido, no el tipo

## 4. Campos de modelo vs columnas Oracle

Al mapear ResultSet -> POJO, convertir snake_case a camelCase:

| Columna Oracle   | Campo Java       |
|------------------|------------------|
| id_cliente       | idCliente        |
| fecha_registro   | fechaRegistro    |
| ped_estado       | pedEstado        |
| precio_unitario  | precioUnitario   |
| estado_laboral   | estadoLaboral    |
| estado_operativo | estadoOperativo  |
| tipo_vehiculo    | tipoVehiculo     |
| fecha_ingreso    | fechaIngreso     |

> Excepcion critica: la columna `activa` en DIRECCION_ENTREGA es femenina.
> El campo Java debe llamarse `activa` (no `activo`). Ignorar esto genera ORA-00904.

## 5. Estructura de un Controller

```java
@Controller
@RequestMapping("/ruta-base")      // siempre en plural y kebab-case
public class XxxController {

    @Autowired
    private XxxService xxxService;

    // GET para mostrar formularios / listas
    @GetMapping
    public String listar(Model model) { ... }

    @GetMapping("/{id}")
    public String detalle(@PathVariable Long id, Model model) { ... }

    @GetMapping("/nuevo")
    public String formNuevo(Model model) { ... }

    // POST para recibir datos del formulario
    @PostMapping
    public String crear(@Valid @ModelAttribute XxxForm form,
                        BindingResult errors, Model model) { ... }

    @PostMapping("/{id}")
    public String actualizar(@PathVariable Long id,
                             @Valid @ModelAttribute XxxForm form,
                             BindingResult errors, Model model) { ... }
}
```

## 6. Estructura de un DAO

```java
@Repository
public class XxxDao {

    @Autowired
    private JdbcTemplate jdbc;

    // Un metodo por procedimiento Oracle
    public List<Xxx> listarTodos() { ... }
    public Xxx buscarPorId(Long id) { ... }
    public void registrar(String param1, String param2) { ... }
    public void actualizar(Long id, String param1) { ... }
}
```

## 7. Manejo de errores Oracle en Controller

```java
try {
    xxxService.operacion(...);
} catch (IllegalArgumentException ex) {
    // Validacion de negocio en Java (ej: monto incorrecto de pago)
    model.addAttribute("error", ex.getMessage());
    return "nombre/vista";
} catch (DataAccessException ex) {
    int code = obtenerCodigoOracle(ex);
    model.addAttribute("error", mensajeParaCodigo(code));
    return "nombre/vista";
}

// Metodo auxiliar (en una clase Util o en el mismo Controller)
private int obtenerCodigoOracle(DataAccessException ex) {
    if (ex.getCause() instanceof SQLException sql) {
        return sql.getErrorCode();
    }
    return -1;
}
```

> Nota: siempre capturar `IllegalArgumentException` ANTES que `DataAccessException`,
> porque los servicios lanzan IllegalArgumentException para validaciones de negocio Java
> (como validacion de monto exacto de pago) y DataAccessException para errores Oracle.

## 8. Uso de BigDecimal para valores monetarios

Siempre usar `BigDecimal` para precios, montos y totales. Nunca usar `double` o `float`.

```java
// Comparacion de montos (NUNCA usar == ni .equals() para BigDecimal con escala diferente)
if (monto.compareTo(valorTotal) != 0) {
    throw new IllegalArgumentException("El monto debe ser exactamente " + valorTotal.toPlainString());
}

// Division con escala controlada
BigDecimal promedio = total.divide(count, 2, RoundingMode.HALF_UP);

// Formato de moneda para mostrar en la vista
String montoFmt = NumberFormat.getCurrencyInstance(new Locale("es", "CO")).format(monto);

// Mapeo desde ResultSet
BigDecimal precio = rs.getBigDecimal("precio_unitario");
```

## 9. Vistas Thymeleaf

- Nombres de archivo en kebab-case: `mis-entregas.html`, `nuevo-pedido.html`
- Carpetas por modulo: `templates/admin/`, `templates/pedido/`, etc.
- Siempre incluir el namespace: `xmlns:th="http://www.thymeleaf.org"`
- Usar `th:action="@{/ruta}"` para formularios (no hardcodear paths)
- Usar `th:href="@{/ruta}"` para enlaces

## 10. ADVERTENCIA CRITICA: Scripts de Thymeleaf dentro de `<main>`

El layout maestro usa la siguiente directiva de fragmento:

```html
th:replace="~{layout/master :: layout(~{::title}, ~{::main})}"
```

Esto significa que **solo el contenido dentro del elemento `<main>` de la plantilla hija
llega al navegador**. Cualquier etiqueta `<script>` fuera de `<main>` es silenciosamente
descartada por el motor de Thymeleaf — sin ningun mensaje de error.

```html
<!-- CORRECTO: script dentro de <main> -->
<main class="main-content">
    <!-- contenido de la pagina -->

    <script>
        document.addEventListener('DOMContentLoaded', function() {
            // Este script SI llega al navegador
        });
    </script>
</main>

<!-- INCORRECTO: script fuera de <main>, nunca se ejecuta -->
<main class="main-content">
    <!-- contenido -->
</main>
<script>
    // ESTE SCRIPT NUNCA LLEGA AL NAVEGADOR — Thymeleaf lo descarta
</script>
```

Este patron afecta especialmente a:
- `pedido/nuevo.html`: calculo dinamico de subtotales al marcar productos
- `admin/reporte-graficos.html`: inicializacion de graficos Chart.js

## 11. Convenciones de Bootstrap 5

### Sistema de grillas

Usar el sistema de 12 columnas de Bootstrap con breakpoints responsive:

```html
<div class="row g-3">
    <div class="col-12 col-md-6 col-lg-4">
        <!-- tarjeta o contenido -->
    </div>
</div>
```

### Badges de estado dinamicos

Usar Thymeleaf para generar la clase de badge segun el valor del estado:

```html
<!-- Estado del pedido -->
<span th:class="'badge ' + 'badge-' + ${pedido.pedEstado.toLowerCase()}"
      th:text="${pedido.pedEstado}">RECIBIDO</span>

<!-- Estado del repartidor -->
<span th:class="'badge ' + 'badge-' + ${r.estadoOperativo.toLowerCase()}"
      th:text="${r.estadoOperativo}">DISPONIBLE</span>
```

Las clases `.badge-recibido`, `.badge-en_camino`, `.badge-entregado`, `.badge-cancelado`,
`.badge-pagado`, `.badge-pendiente`, `.badge-disponible`, `.badge-ocupado`
estan definidas en `static/css/styles.css`.

### Variables CSS personalizadas

```css
:root {
    --brand:      #4f46e5;   /* indigo — color principal */
    --brand-dark: #312e81;   /* indigo oscuro — hover */
    --brand-nav:  #1e1b4b;   /* indigo muy oscuro — navbar */
    --success:    #059669;   /* verde */
    --warning:    #d97706;   /* ambar */
    --danger:     #dc2626;   /* rojo */
}
```

Usar siempre `var(--brand)` en lugar de `#4f46e5` cuando se necesite el color de marca
en CSS inline o en styles.css.

### Formularios con validacion visual

```html
<form th:action="@{/ruta}" method="post" class="needs-validation" novalidate>
    <div class="mb-3">
        <label class="form-label">Campo</label>
        <input type="text" class="form-control" th:field="*{campo}"
               th:classappend="${#fields.hasErrors('campo')} ? ' is-invalid' : ''">
        <div class="invalid-feedback" th:if="${#fields.hasErrors('campo')}"
             th:errors="*{campo}"></div>
    </div>
</form>
```

### Paginas standalone (sin layout maestro)

Las paginas de login, registro y error NO usan el layout maestro. Deben incluir
su propio `<head>` con Bootstrap 5 via CDN y el mismo fondo degradado:

```css
background: linear-gradient(135deg, #0f0c29, #302b63, #24243e);
min-height: 100vh;
```

## 12. Comentarios

- Clases: JavaDoc en la declaracion de la clase
- Metodos complejos: comentario de una linea explicando el proposito
- No comentar codigo obvio
- Los DAOs pueden tener un comentario con el nombre del procedimiento Oracle:

```java
/** Llama PKG_PEDIDO.insertar. Retorna el id del nuevo pedido. */
public long insertar(Long idCliente) { ... }

/** Consulta directa sobre tabla REPARTIDOR — PKG_REPARTIDOR.consultar_todos no incluye fecha_ingreso. */
public List<Repartidor> listarTodosConFecha() { ... }
```

## 13. Imports

- No usar `import xxx.*` (wildcard)
- Ordenar: java.* primero, luego javax.*/jakarta.*, luego org.springframework.*, luego com.sigedo.*
- IntelliJ optimiza imports automaticamente con Ctrl+Alt+O

---

*SIGEDO - Convenciones v2.0 - Mayo 2026*
