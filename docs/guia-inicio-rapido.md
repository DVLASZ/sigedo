# Guia de Inicio Rapido — SIGEDO

Guia completa para configurar el entorno y ejecutar SIGEDO.
El proyecto esta **completo y funcional**; esta guia es para configurar el entorno y ejecutarlo.

---

## Requisitos previos

Asegurate de tener instalado y funcionando lo siguiente antes de continuar:

| Herramienta       | Version minima | Verificacion                        |
|-------------------|----------------|-------------------------------------|
| Java JDK          | 21 LTS         | `java -version`                     |
| Oracle XE         | 21c            | `lsnrctl status` (debe estar running)|
| SQL Developer     | 23+ (o SQLcl)  | Abrir y conectar a Oracle           |
| IntelliJ IDEA     | 2024+          | — (para desarrollo)                 |
| Maven             | 3.x            | `mvn -version` (IntelliJ lo incluye)|

> Oracle XE 21c debe estar corriendo en `localhost:1521` con el servicio `XEPDB1`.
> Si usas SID en lugar de service name, ver la seccion de Troubleshooting.

---

## PASO 1 — Configurar la base de datos Oracle

### 1.1 Abrir dos conexiones en SQL Developer

Necesitas dos conexiones simultaneas:

- **Conexion SYSTEM**: usuario `SYSTEM` (o `SYS AS SYSDBA`)
- **Conexion PROYECTO_DELIVERY**: usuario `PROYECTO_DELIVERY` / password `delivery2026`

La conexion PROYECTO_DELIVERY no existira hasta que ejecutes FD_00_Setup.sql, asi que abrela despues.

### 1.2 Ejecutar los scripts en orden estricto

| Paso | Archivo               | Conexion          | Que hace                                                        |
|------|-----------------------|-------------------|-----------------------------------------------------------------|
| 1    | FD_00_Setup.sql       | SYSTEM            | Crea el usuario PROYECTO_DELIVERY, le otorga permisos basicos de BD |
| 2    | FD_01_DDL.sql         | PROYECTO_DELIVERY | Crea las 11 tablas, 10+ secuencias y las 3 vistas              |
| 3    | FD_02_DML.sql         | PROYECTO_DELIVERY | Inserta datos iniciales: admin, tipos de vehiculo, clientes y repartidores de prueba |
| 4    | FD_03_Paquetes.sql    | PROYECTO_DELIVERY | Compila los 6 paquetes PL/SQL (PKG_CUENTA, PKG_CLIENTE, etc.)  |
| 5    | FD_04_Triggers.sql    | PROYECTO_DELIVERY | Compila los 5 triggers (TRG_PEDIDO_TOTAL, etc.)                |
| 6    | FD_06_Permisos.sql    | SYSTEM            | GRANT EXECUTE sobre los paquetes a los usuarios de la app      |

> **CRITICO**: FD_06_Permisos.sql DEBE ejecutarse al final (despues de FD_03) porque los paquetes deben existir antes de poder otorgar permisos sobre ellos. Si se ejecuta antes, Oracle lanza ORA-04042.

> FD_02_DML.sql puede contener un "PARCHE A" y un "PARCHE B" para deduplicacion de direcciones y datos de prueba adicionales. Esos bloques son seguros de ejecutar incluso si la tabla ya tiene datos.

### 1.3 Como ejecutar en SQL Developer

1. Abrir SQL Developer y conectarse como **SYSTEM**.
2. Menu `Archivo` → `Abrir` → seleccionar `FD_00_Setup.sql`.
3. Presionar **F5** (no F9) para ejecutar **todo el archivo** como script.
4. Verificar que no hay errores en la pestana "Script Output".
5. Conectarse como **PROYECTO_DELIVERY / delivery2026**.
6. Repetir: abrir y ejecutar con F5 los archivos FD_01, FD_02, FD_03, FD_04.
7. Volver a la conexion SYSTEM y ejecutar FD_06.

### 1.4 Verificar la base de datos

Conectado como PROYECTO_DELIVERY, ejecutar:

```sql
-- Verificar tablas (deben ser 11)
SELECT table_name FROM user_tables ORDER BY 1;

-- Verificar objetos de base de datos
SELECT object_name, object_type, status
FROM user_objects
WHERE object_type IN ('PACKAGE', 'PACKAGE BODY', 'VIEW', 'TRIGGER')
ORDER BY object_type, object_name;
```

Resultado esperado:
- **11 tablas**: CLIENTE, CUENTA, DIRECCION_ENTREGA, DOMINIO_TIPO_VEHICULO, ENTREGA, LOG_STOCK_ALERTA, PAGO, PEDIDO, PEDIDO_PRODUCTO, PRODUCTO, REPARTIDOR
- **6 packages** (SPEC) + **6 PACKAGE BODY**: PKG_CUENTA, PKG_CLIENTE, PKG_PRODUCTO, PKG_PEDIDO, PKG_REPARTIDOR, PKG_ENTREGA
- **3 views**: VW_CATALOGO_ACTIVO, VW_PEDIDOS_COMPLETO, VW_RESUMEN_REPARTIDORES
- **5 triggers**: TRG_CUENTA_ROL, TRG_ENTREGA_ESTADO, TRG_PEDIDO_TOTAL, TRG_STOCK_ACTIVAR, TRG_STOCK_ALERTA
- Todos los STATUS deben ser **VALID** (no INVALID)

---

## PASO 2 — Configurar el proyecto Spring Boot

### 2.1 Abrir el proyecto en IntelliJ IDEA

1. Abrir IntelliJ IDEA.
2. `File` → `Open` → navegar a `C:\Users\edwar\IdeaProjects\sigedo`.
3. Seleccionar la carpeta raiz del proyecto (donde esta `pom.xml`).
4. IntelliJ detectara el pom.xml y descargara las dependencias Maven automaticamente.
5. Esperar a que aparezca "BUILD SUCCESS" en la pestana de Maven (puede tardar 2-5 minutos la primera vez).

### 2.2 Verificar application.yaml

El archivo `src/main/resources/application.yaml` ya tiene la configuracion correcta:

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

Si tu Oracle usa una configuracion diferente, ajustar la URL JDBC. Ver Troubleshooting para opciones de URL.

---

## PASO 3 — Ejecutar la aplicacion

### 3.1 Desde IntelliJ IDEA

1. En el panel de proyectos, navegar a `src/main/java/com/sigedo/sigedo/SigedoApplication.java`.
2. Hacer clic derecho → `Run 'SigedoApplication'`, o presionar `Shift+F10`.
3. Esperar a que la consola muestre:
   ```
   HikariPool-1 - Starting...
   HikariPool-1 - Start completed.
   Started SigedoApplication in X.XXX seconds
   ```

### 3.2 Desde linea de comandos (Maven)

```bash
# Desde la carpeta raiz del proyecto
mvn spring-boot:run

# O compilar y ejecutar el JAR
mvn package -DskipTests
java -jar target/sigedo-0.0.1-SNAPSHOT.jar
```

### 3.3 Acceder a la aplicacion

Abrir el navegador y acceder a: **http://localhost:8080**

La pagina de login debe aparecer con el fondo degradado oscuro caracteristico de SIGEDO.

---

## PASO 4 — Cuentas de acceso disponibles

### Cuenta de administrador

| Campo     | Valor      |
|-----------|------------|
| Usuario   | admin      |
| Password  | admin123   |
| Rol       | ADMINISTRADOR |

### Cuentas de repartidores (seed data)

Estos repartidores son insertados por FD_02_DML.sql:

| Usuario        | Password      | Nombre              | Vehiculo       | Estado      |
|----------------|---------------|---------------------|----------------|-------------|
| rep_carlos     | rep123        | Carlos Mendez       | Motocicleta    | DISPONIBLE  |
| rep_lucia      | rep123        | Lucia Ramirez       | Bicicleta      | DISPONIBLE  |
| rep_pedro      | rep123        | Pedro Suarez        | Automovil      | DISPONIBLE  |

### Cuentas de clientes (seed data)

Estos clientes son insertados por FD_02_DML.sql:

| Usuario        | Password      | Nombre                  |
|----------------|---------------|-------------------------|
| cliente_ana    | cli123        | Ana Torres              |
| cliente_juan   | cli123        | Juan Perez              |
| cliente_maria  | cli123        | Maria Gomez             |

> Las cuentas exactas dependen del contenido de FD_02_DML.sql. Si el seed data difiere, usar admin/admin123 para crear cuentas de prueba desde el panel de administracion.

### Crear cuenta de cliente nueva

Ir a http://localhost:8080/registro y completar el formulario con:
- Nombre, telefono, ciudad, direccion, usuario, contrasena.

---

## PASO 5 — Flujo de prueba rapido

Para verificar que todo funciona correctamente, seguir este flujo de prueba:

### Como cliente:
1. Iniciar sesion con `cliente_ana / cli123`.
2. Ir a **"Nuevo Pedido"** → seleccionar 2 productos → confirmar pedido.
3. Ir al detalle del pedido → clic **"Pagar"**.
4. Ingresar el **monto exacto** mostrado → confirmar pago.
5. Verificar que el pago aparece como **PAGADO** inmediatamente.

### Como administrador:
1. Iniciar sesion con `admin / admin123`.
2. Ir a **"Entregas"** → clic **"+ Asignar repartidor"**.
3. Seleccionar el pedido pagado de Ana Torres + seleccionar cualquier repartidor DISPONIBLE.
4. Clic **"Asignar"** → verificar que el pedido pasa a EN_CAMINO.

### Como repartidor:
1. Iniciar sesion con el repartidor que fue asignado (ej: `rep_carlos / rep123`).
2. Verificar que aparece la entrega en la lista.
3. Clic **"Marcar entregado"** → verificar que la entrega pasa a ENTREGADO.
4. Verificar que el repartidor vuelve a estado DISPONIBLE.

---

## Troubleshooting

### Error: "Cannot connect to database"

Verificar que Oracle XE esta corriendo:
```
lsnrctl status
```
Debe mostrar el listener activo en el puerto 1521.

Probar la conexion desde SQL Developer con las mismas credenciales que estan en application.yaml.

### Error: URL JDBC incorrecta

Si Oracle usa SID en lugar de service name:
```yaml
url: jdbc:oracle:thin:@localhost:1521:XE
```

Si Oracle corre en un host diferente:
```yaml
url: jdbc:oracle:thin:@192.168.1.xxx:1521/XEPDB1
```

### Error: "HikariPool - Connection is not available, request timed out"

Oracle esta corriendo pero PROYECTO_DELIVERY no tiene permisos. Verificar:
1. Que FD_00_Setup.sql se ejecuto correctamente como SYSTEM.
2. Que el usuario PROYECTO_DELIVERY existe: `SELECT username FROM dba_users WHERE username='PROYECTO_DELIVERY';`
3. Que el password es correcto: intentar conectar desde SQL Developer manualmente.

### Error: "ORA-04061: existing state of package ... has been invalidated"

Los paquetes PL/SQL tienen un estado invalido. Solucion:
1. Conectarse como PROYECTO_DELIVERY en SQL Developer.
2. Ejecutar nuevamente FD_03_Paquetes.sql.
3. Verificar con: `SELECT object_name, status FROM user_objects WHERE object_type='PACKAGE BODY';`
4. Todos deben tener STATUS = VALID.

### Error al registrar cliente: "ORA-20003: username already exists"

El username ya esta en uso. Elegir un nombre de usuario diferente.

### La pagina carga pero sin estilos (Bootstrap no carga)

Los recursos CSS/JS de Bootstrap se cargan desde CDN (jsdelivr.net, cdn.jsdelivr.net). Verificar conexion a internet. En entorno sin internet, descargar Bootstrap localmente y cambiar las referencias en layout/master.html y en las paginas standalone.

### Los graficos de reportes no aparecen

Los graficos usan Chart.js cargado desde CDN. Verificar:
1. Conexion a internet para cargar Chart.js.
2. Que los scripts estan correctamente dentro del elemento `<main>` en admin/reporte-graficos.html.
3. Abrir las herramientas de desarrollo del navegador (F12) → Console para ver errores JavaScript.

### Error: "Whitelabel Error Page" al acceder a cualquier ruta

Verificar que la aplicacion inicio correctamente (sin errores en la consola de IntelliJ). Si hay un error de conexion a Oracle, la app puede iniciar pero fallar en la primera consulta.

---

## Comandos Maven utiles

```bash
# Compilar el proyecto
mvn compile

# Ejecutar la aplicacion en modo desarrollo
mvn spring-boot:run

# Ejecutar tests
mvn test

# Empaquetar (genera target/sigedo-*.jar)
mvn package -DskipTests

# Limpiar y recompilar desde cero
mvn clean install -DskipTests
```

---

*SIGEDO - Guia de Inicio Rapido v2.0 - Mayo 2026*
