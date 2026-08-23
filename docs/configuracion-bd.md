# Configuracion de la Base de Datos — SIGEDO

**Requisito:** Oracle XE 21c instalado y corriendo en localhost:1521/XEPDB1

---

## 1. Ejecutar los scripts en SQL Developer (o SQLcl)

Conectarse como SYSTEM (o SYS AS SYSDBA) y ejecutar los archivos en este orden:

| Orden | Archivo             | Conexion          | Contenido                                                        |
|-------|---------------------|-------------------|------------------------------------------------------------------|
| 1     | FD_00_Setup.sql     | SYSTEM / SYSDBA   | Crea usuario PROYECTO_DELIVERY y otorga permisos de BD           |
| 2     | FD_01_DDL.sql       | PROYECTO_DELIVERY | 11 tablas, 10+ secuencias, 3 vistas                              |
| 3     | FD_02_DML.sql       | PROYECTO_DELIVERY | Datos iniciales: admin, tipos de vehiculo, clientes y repartidores seed |
| 4     | FD_03_Paquetes.sql  | PROYECTO_DELIVERY | Los 6 paquetes PL/SQL                                            |
| 5     | FD_04_Triggers.sql  | PROYECTO_DELIVERY | Los 5 triggers                                                   |
| 6     | FD_06_Permisos.sql  | SYSTEM / SYSDBA   | GRANT EXECUTE sobre paquetes a los usuarios                      |

> FD_05_Consultas_Pruebas.sql es solo para pruebas en SQL Developer.
>
> FD_06_Permisos.sql DEBE ejecutarse al final porque los paquetes deben existir
> antes de poder otorgar permisos sobre ellos (ORA-04042 si se hace antes).
>
> FD_02_DML.sql puede contener un **PARCHE A** (deduplicacion de direcciones) y
> un **PARCHE B** (datos de prueba adicionales). Esos bloques son seguros de ejecutar
> incluso si las tablas ya tienen datos — usan condiciones NOT EXISTS para evitar duplicados.

---

## 2. Como ejecutar en SQL Developer

1. Abrir SQL Developer y conectarse como **SYSTEM**.
2. Menu Archivo → Abrir → seleccionar FD_00_Setup.sql.
3. Presionar **F5** (no F9) para ejecutar **todo el archivo** como script.
4. Verificar que no hay errores en la pestana "Script Output".
5. Conectarse como **PROYECTO_DELIVERY / delivery2026** (la conexion existira despues del paso anterior).
6. Repetir con F5 los archivos FD_01, FD_02, FD_03, FD_04 en ese orden.
7. Volver a la conexion SYSTEM y ejecutar FD_06.

### Alternativa con SQLcl (linea de comandos)
```
sql system/SysPassword123@localhost:1521/XEPDB1
SQL> @"C:\Users\edwar\IdeaProjects\sigedo\docs\db\FD_00_Setup.sql"
SQL> connect PROYECTO_DELIVERY/delivery2026@localhost:1521/XEPDB1
SQL> @"C:\Users\edwar\IdeaProjects\sigedo\docs\db\FD_01_DDL.sql"
SQL> @"C:\Users\edwar\IdeaProjects\sigedo\docs\db\FD_02_DML.sql"
SQL> @"C:\Users\edwar\IdeaProjects\sigedo\docs\db\FD_03_Paquetes.sql"
SQL> @"C:\Users\edwar\IdeaProjects\sigedo\docs\db\FD_04_Triggers.sql"
SQL> connect system/SysPassword123@localhost:1521/XEPDB1
SQL> @"C:\Users\edwar\IdeaProjects\sigedo\docs\db\FD_06_Permisos.sql"
```

---

## 3. Verificar la base de datos

Conectado como PROYECTO_DELIVERY, ejecutar:

```sql
-- Verificar tablas (deben ser 11)
SELECT table_name FROM user_tables ORDER BY 1;

-- Verificar objetos compilados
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

Si algun objeto tiene STATUS = INVALID, recompilar:
```sql
-- Recompilar todos los objetos invalidos
BEGIN
  DBMS_UTILITY.compile_schema(schema => 'PROYECTO_DELIVERY', compile_all => FALSE);
END;
/
```

---

## 4. Configuracion en application.yaml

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

Si Oracle usa SID en lugar de service name, cambiar la URL:
```
jdbc:oracle:thin:@localhost:1521:XE
```

Si Oracle corre en un host diferente:
```
jdbc:oracle:thin:@192.168.1.xxx:1521/XEPDB1
```

---

## 5. Verificar la conexion desde Spring Boot

Al arrancar la aplicacion, en la consola debe aparecer:
```
HikariPool-1 - Starting...
HikariPool-1 - Added connection oracle.jdbc.driver.T4CConnection@...
HikariPool-1 - Start completed.
Started SigedoApplication in X.XXX seconds
```

Si hay error de conexion, revisar:
- Oracle Listener corriendo: `lsnrctl status`
- Puerto 1521 disponible
- Nombre de servicio correcto (XEPDB1 o XE)
- Usuario PROYECTO_DELIVERY existe y tiene la contrasena correcta

---

## 6. Tablas del esquema

| Tabla                  | Descripcion                                                  |
|------------------------|--------------------------------------------------------------|
| DOMINIO_TIPO_VEHICULO  | Dominio dinamico de tipos de vehiculo (Motocicleta, etc.)    |
| CLIENTE                | Clientes registrados en el sistema                           |
| REPARTIDOR             | Repartidores de la empresa (con fecha_ingreso)               |
| CUENTA                 | Cuentas de acceso — generalizacion de CLIENTE y REPARTIDOR   |
| PRODUCTO               | Catalogo de productos con precio y stock                     |
| PEDIDO                 | Pedidos realizados por clientes                              |
| PEDIDO_PRODUCTO        | Relacion N:M pedido-producto (cantidad + precio unitario)    |
| PAGO                   | Registros de pago, 1:1 con PEDIDO                            |
| ENTREGA                | Entregas asignadas a repartidores                            |
| DIRECCION_ENTREGA      | Direcciones de entrega de clientes (columna: activa, no activo) |
| LOG_STOCK_ALERTA       | Log automatico de stock bajo (trigger TRG_STOCK_ALERTA)      |

---

## 7. Cuenta de administrador por defecto

Creada por FD_02_DML.sql:

| Campo    | Valor          |
|----------|----------------|
| Username | admin          |
| Password | admin123       |
| Rol      | ADMINISTRADOR  |

> Cambiar esta contrasena en produccion ejecutando PKG_CUENTA directamente.

---

## 8. Cuentas seed de prueba

Creadas por FD_02_DML.sql para testing:

### Repartidores
| Usuario    | Password | Nombre         | Vehiculo    |
|------------|----------|----------------|-------------|
| rep_carlos | rep123   | Carlos Mendez  | Motocicleta |
| rep_lucia  | rep123   | Lucia Ramirez  | Bicicleta   |
| rep_pedro  | rep123   | Pedro Suarez   | Automovil   |

### Clientes
| Usuario      | Password | Nombre      |
|--------------|----------|-------------|
| cliente_ana  | cli123   | Ana Torres  |
| cliente_juan | cli123   | Juan Perez  |
| cliente_maria| cli123   | Maria Gomez |

> Si el seed data difiere o las cuentas no existen, usar admin/admin123 para
> crear cuentas de prueba desde el panel de administracion.

---

## 9. Notas especiales sobre FD_02_DML.sql

El archivo FD_02_DML.sql puede contener bloques anonimos adicionales:

- **PARCHE A**: Deduplicacion de direcciones de entrega. Elimina duplicados en
  DIRECCION_ENTREGA manteniendo solo la primera por cliente. Es seguro ejecutarlo
  incluso si no hay duplicados.

- **PARCHE B**: Datos de prueba adicionales (clientes extra, repartidores, direcciones).
  Usa condiciones `WHERE NOT EXISTS` para no duplicar datos si ya se ejecuto antes.

Estos bloques estan delimitados con comentarios `-- PARCHE A INICIO / FIN` y
`-- PARCHE B INICIO / FIN` en el archivo SQL.

---

*SIGEDO - Configuracion BD v2.0 - Mayo 2026*
