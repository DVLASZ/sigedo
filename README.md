# SIGEDO — Sistema de Gestión de Entregas y Distribución Organizada

Aplicación web de gestión de pedidos y entregas a domicilio, desarrollada para la empresa ficticia **FastDelivery S.A.** como proyecto académico de Ingeniería de Software / Bases de Datos.

> Proyecto completo y funcional: backend en Spring Boot, vistas en Thymeleaf, y toda la lógica de negocio crítica (autenticación, pedidos, pagos, asignación de entregas) implementada como paquetes PL/SQL en Oracle.

---

## Tabla de contenido

- [Stack tecnológico](#stack-tecnológico)
- [Roles y funcionalidades](#roles-y-funcionalidades)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Puesta en marcha](#puesta-en-marcha)
- [Cuentas de prueba](#cuentas-de-prueba)
- [Documentación](#documentación)
- [Equipo](#equipo)

---

## Stack tecnológico

| Capa           | Tecnología                                      |
|----------------|--------------------------------------------------|
| Backend        | Java 21 · Spring Boot 4 (Spring MVC + Spring Data JDBC) |
| Vistas         | Thymeleaf 3 · Bootstrap 5.3.3 · Bootstrap Icons · Chart.js 4.4.3 |
| Base de datos  | Oracle XE 21c (JDBC `ojdbc11`), lógica de negocio en **PL/SQL** (6 paquetes, 5 triggers, 3 vistas) |
| Build          | Maven (wrapper incluido: `mvnw` / `mvnw.cmd`)     |
| Otros          | Lombok, Bean Validation (`spring-boot-starter-validation`) |

La aplicación sigue una arquitectura en capas clásica: **Controller → Service → DAO → paquete PL/SQL en Oracle**, con `HttpSession` para autenticación y control de acceso por rol vía un `HandlerInterceptor`.

## Roles y funcionalidades

El sistema maneja tres roles con vistas y permisos independientes:

- **Cliente**: se registra, navega el catálogo, arma pedidos, paga y consulta su historial de pedidos.
- **Administrador**: gestiona productos (CRUD + ajuste de stock), repartidores (CRUD), asigna repartidores a pedidos pagados, y consulta reportes (gráficos, historial completo, productos más vendidos).
- **Repartidor**: consulta sus entregas asignadas y las marca como entregadas.

El flujo de negocio principal es: **Pedido → Pago exacto → Asignación de repartidor → Entrega**, con reglas como validación de stock, un solo pedido activo por cliente, y monto de pago que debe coincidir exactamente con el total del pedido — todo reforzado tanto en Java como en los paquetes PL/SQL.

## Estructura del proyecto

```
sigedo/
├── pom.xml
├── docs/                      # documentación completa del proyecto (ver abajo)
│   └── db/                    # scripts SQL/PL-SQL, en orden de ejecución
└── src/
    ├── main/
    │   ├── java/com/sigedo/sigedo/
    │   │   ├── config/        # JdbcTemplate, registro del interceptor
    │   │   ├── interceptor/   # control de sesión y acceso por rol
    │   │   ├── model/         # entidades + model/dto/ (formularios)
    │   │   ├── dao/           # acceso a datos, mapea a paquetes PL/SQL
    │   │   ├── service/       # lógica de aplicación / transacciones
    │   │   └── controller/    # rutas MVC
    │   └── resources/
    │       ├── application.yaml
    │       ├── static/css/
    │       └── templates/     # vistas Thymeleaf (layout, auth, catalogo, pedido, admin, repartidor, error)
    └── test/
```

Ver [`docs/estructura-proyecto.md`](docs/estructura-proyecto.md) para el árbol completo con la firma de cada clase, DTO, DAO y ruta del controlador.

## Puesta en marcha

Requisitos: JDK 21, Oracle XE 21c corriendo localmente, Maven (o usar el wrapper `./mvnw`).

1. **Base de datos**: ejecutar en orden los scripts de `docs/db/` — `FD_00_Setup.sql` (como `SYSTEM`), luego `FD_01_DDL.sql` → `FD_04_Triggers.sql` (como el usuario de la app), y `FD_06_Permisos.sql` al final (como `SYSTEM`).
2. **Configuración**: revisar `src/main/resources/application.yaml` (URL JDBC, usuario/password de Oracle).
3. **Ejecutar**:
   ```bash
   ./mvnw spring-boot:run
   ```
4. Abrir **http://localhost:8080**.

La guía paso a paso completa, con troubleshooting incluido, está en [`docs/guia-inicio-rapido.md`](docs/guia-inicio-rapido.md).

## Cuentas de prueba

| Rol            | Usuario       | Password   |
|----------------|---------------|------------|
| Administrador  | `admin`       | `admin123` |
| Repartidor     | `rep_carlos`  | `rep123`   |
| Cliente        | `cliente_ana` | `cli123`   |

(seed data insertado por `FD_02_DML.sql`; ver `docs/guia-inicio-rapido.md` para el listado completo)

## Documentación

El proyecto incluye documentación extensa en [`docs/`](docs/), producida durante el desarrollo:

| Documento | Contenido |
|---|---|
| [`srs.md`](docs/srs.md) | Especificación de Requisitos de Software completa (IEEE 830): actores, requisitos funcionales/no funcionales, reglas de negocio, casos de uso, historias de usuario |
| [`arquitectura.md`](docs/arquitectura.md) | Arquitectura del sistema |
| [`estructura-proyecto.md`](docs/estructura-proyecto.md) | Árbol de archivos, clases, DTOs, firmas de DAOs/Services y mapa de rutas |
| [`manual-usuario.md`](docs/manual-usuario.md) | Manual de usuario para los 3 roles |
| [`guia-inicio-rapido.md`](docs/guia-inicio-rapido.md) | Guía de instalación, configuración y troubleshooting |
| [`procedimientos-oracle.md`](docs/procedimientos-oracle.md) | Referencia de los paquetes PL/SQL |
| [`configuracion-bd.md`](docs/configuracion-bd.md) | Configuración de Oracle XE |
| [`convenciones.md`](docs/convenciones.md) | Convenciones de código |
| [`diagrama-relacional.dbml`](docs/diagrama-relacional.dbml) / [`diagramas.md`](docs/diagramas.md) | Modelo relacional y otros diagramas |
| [`db-oracle-explicado.md`](docs/db-oracle-explicado.md) | Explicación del esquema Oracle |
| [`requisitos-bd.md`](docs/requisitos-bd.md) | Requisitos de base de datos |
| [`guia-sustentacion.md`](docs/guia-sustentacion.md) | Guía de sustentación del proyecto |

## Equipo

Proyecto desarrollado para la asignatura de Ingeniería de Software — Universidad del Cauca:

- Edward Esteban Davila Salazar — Desarrollador principal / Arquitecto
- Ivan Alexander Lopez Lasso — Desarrollador backend / BD
- Duvan Alexis Hoyos Meneses — Desarrollador / Analista
- Laura Isabel Sánchez Fernández — Desarrolladora / QA
- Sindy Paola Caicedo Amú — Analista / Documentación
