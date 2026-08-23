# Referencia de Procedimientos Oracle — SIGEDO

Firma completa de cada procedimiento PL/SQL y como llamarlo desde Java.
Incluye notas sobre validaciones que ocurren en Java antes de llegar a Oracle.

---

## Patron general

```java
// Procedimiento sin retorno
jdbcTemplate.execute(
    con -> con.prepareCall("{call PAQUETE.procedimiento(?, ?, ?)}"),
    (CallableStatement cs) -> {
        cs.setString(1, valor1);
        cs.setLong(2, valor2);
        cs.execute();
        return null;
    }
);

// Procedimiento con SYS_REFCURSOR (lista de resultados)
List<T> result = jdbcTemplate.execute(
    con -> con.prepareCall("{call PAQUETE.procedimiento(?)}"),
    (CallableStatement cs) -> {
        cs.registerOutParameter(1, OracleTypes.CURSOR);
        cs.execute();
        ResultSet rs = (ResultSet) cs.getObject(1);
        List<T> lista = new ArrayList<>();
        while (rs.next()) { /* mapear */ }
        return lista;
    }
);

// Procedimiento con un OUT param numerico
long id = jdbcTemplate.execute(
    con -> con.prepareCall("{call PAQUETE.procedimiento(?, ?, ?)}"),
    (CallableStatement cs) -> {
        cs.setString(1, valor);
        cs.registerOutParameter(2, Types.NUMERIC);
        cs.execute();
        return cs.getLong(2);
    }
);
```

---

## PKG_CUENTA

### login
```
IN:  p_username VARCHAR2, p_password VARCHAR2
OUT: p_cursor SYS_REFCURSOR
     Columnas: id_cuenta, username, rol, id_cliente, id_repartidor, nombre_actor
```
```java
jdbcTemplate.execute(
    con -> con.prepareCall("{call PKG_CUENTA.login(?, ?, ?)}"),
    (CallableStatement cs) -> {
        cs.setString(1, username);
        cs.setString(2, password);
        cs.registerOutParameter(3, OracleTypes.CURSOR);
        cs.execute();
        ResultSet rs = (ResultSet) cs.getObject(3);
        if (rs.next()) {
            Cuenta c = new Cuenta();
            c.setIdCuenta(rs.getLong("id_cuenta"));
            c.setUsername(rs.getString("username"));
            c.setRol(rs.getString("rol"));
            c.setIdCliente(rs.getLong("id_cliente"));
            c.setIdRepartidor(rs.getLong("id_repartidor"));
            c.setNombreActor(rs.getString("nombre_actor"));
            return c;
        }
        return null;
    }
);
// Lanza ORA-20001 si credenciales invalidas
```

---

## PKG_CLIENTE

### registrar
```
IN:  p_nombre, p_telefono, p_direccion, p_username, p_password (todos VARCHAR2)
OUT: (ninguno)
```
```java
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
// Lanza ORA-20003 si username ya existe
// Lanza ORA-20101 si telefono invalido
```

> Nota: ClienteService.registrar() es @Transactional. Despues de llamar a este procedimiento,
> ejecuta un INSERT INTO DIRECCION_ENTREGA para crear la direccion de entrega del cliente.
> La columna en DIRECCION_ENTREGA es `activa` (no `activo`).

### actualizar
```
IN:  p_id_cliente NUMBER, p_nombre, p_telefono, p_direccion VARCHAR2
OUT: (ninguno)
```
```java
jdbcTemplate.execute(
    con -> con.prepareCall("{call PKG_CLIENTE.actualizar(?,?,?,?)}"),
    (CallableStatement cs) -> {
        cs.setLong(1, idCliente);
        cs.setString(2, nombre);
        cs.setString(3, telefono);
        cs.setString(4, direccion);
        cs.execute();
        return null;
    }
);
```

### consultar_todos
```
OUT: p_cursor SYS_REFCURSOR
     Columnas: id_cliente, nombre, telefono, direccion, correo, cli_estado, fecha_registro
```
```java
jdbcTemplate.execute(
    con -> con.prepareCall("{call PKG_CLIENTE.consultar_todos(?)}"),
    (CallableStatement cs) -> {
        cs.registerOutParameter(1, OracleTypes.CURSOR);
        cs.execute();
        ResultSet rs = (ResultSet) cs.getObject(1);
        // mapear a List<Cliente>
    }
);
```

### consultar_por_id
```
IN:  p_id_cliente NUMBER
OUT: p_cursor SYS_REFCURSOR  (1 fila)
```
```java
jdbcTemplate.execute(
    con -> con.prepareCall("{call PKG_CLIENTE.consultar_por_id(?,?)}"),
    (CallableStatement cs) -> {
        cs.setLong(1, idCliente);
        cs.registerOutParameter(2, OracleTypes.CURSOR);
        cs.execute();
        ResultSet rs = (ResultSet) cs.getObject(2);
        if (rs.next()) { /* mapear */ }
    }
);
```

---

## PKG_PRODUCTO

### insertar
```
IN:  p_nombre, p_descripcion VARCHAR2, p_precio NUMBER, p_disponibilidad NUMBER
OUT: (ninguno)
```

### actualizar
```
IN:  p_id_producto NUMBER, p_nombre, p_descripcion VARCHAR2, p_precio NUMBER
OUT: (ninguno)
```

### ajustar_stock
```
IN:  p_id_producto NUMBER, p_delta NUMBER (positivo=suma, negativo=resta)
OUT: (ninguno)
// Lanza ORA-20202 si stock quedaria negativo
// TRG_STOCK_ACTIVAR: si stock baja a 0 → producto se desactiva automaticamente
// TRG_STOCK_ACTIVAR: si stock sube de 0 → producto se activa automaticamente
// TRG_STOCK_ALERTA:  si stock cae por debajo del minimo → INSERT en LOG_STOCK_ALERTA
```

### consultar_catalogo (= VW_CATALOGO_ACTIVO)
```
OUT: p_cursor SYS_REFCURSOR
     Columnas: id_producto, nombre, descripcion, precio_unitario, disponibilidad
```

### consultar_por_id
```
IN:  p_id_producto NUMBER
OUT: p_cursor SYS_REFCURSOR  (1 fila)
```

---

## PKG_PEDIDO

### insertar
```
IN:  p_id_cliente NUMBER
OUT: p_id_pedido NUMBER  (id del pedido creado)
// Lanza ORA-20302 si cliente ya tiene pedido RECIBIDO o EN_CAMINO
```
```java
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

### agregar_producto
```
IN:  p_id_pedido NUMBER, p_id_producto NUMBER, p_cantidad NUMBER
OUT: (ninguno)
// Lanza ORA-20202 si no hay stock suficiente
// TRG_PEDIDO_TOTAL recalcula el total automaticamente
```

### consultar_todos
```
OUT: p_cursor SYS_REFCURSOR
     Columnas: id_pedido, id_cliente, nombre_cliente, ped_estado, valor_total, fecha_solicitud
```

### consultar_por_cliente
```
IN:  p_id_cliente NUMBER
OUT: p_cursor SYS_REFCURSOR
```

### consultar_por_id
```
IN:  p_id_pedido NUMBER
OUT: p_cursor SYS_REFCURSOR  (1 fila con JOIN a PEDIDO_PRODUCTO)
```

---

## PKG_REPARTIDOR

> **IMPORTANTE:** PKG_REPARTIDOR.consultar_todos **NO retorna la columna `fecha_ingreso`**.
> Si necesitas mostrar la fecha de ingreso en la interfaz, usa una consulta directa
> sobre la tabla REPARTIDOR (ver RepartidorDao.listarTodosConFecha()).

### registrar
```
IN:  p_nombre, p_telefono, p_tipo_vehiculo, p_username, p_password VARCHAR2
OUT: (ninguno)
```

### actualizar
```
IN:  p_id_repartidor NUMBER, p_nombre, p_telefono, p_tipo_vehiculo VARCHAR2
OUT: (ninguno)
```

### consultar_todos
```
OUT: p_cursor SYS_REFCURSOR
     Columnas: id_repartidor, nombre, telefono, estado_laboral, estado_operativo,
               tipo_vehiculo
// NOTA: fecha_ingreso NO esta incluida en este cursor.
// Usar RepartidorDao.listarTodosConFecha() para obtener fecha_ingreso.
```

### consultar_por_id
```
IN:  p_id_repartidor NUMBER
OUT: p_cursor SYS_REFCURSOR
```

### consultar_disponibles
```
OUT: p_cursor SYS_REFCURSOR
     Solo repartidores con estado_laboral='activo' AND estado_operativo='DISPONIBLE'
```

---

## PKG_ENTREGA

### registrar_pago
```
IN:  p_id_pedido NUMBER, p_monto NUMBER, p_fecha_pago DATE
OUT: (ninguno)
// Crea registro en PAGO con estado PENDIENTE
```

> **Validacion previa en Java:** EntregaService.registrarPago() valida que el monto
> sea exactamente igual al valor_total del pedido ANTES de llamar a este procedimiento.
> Si el monto no coincide (mayor o menor), lanza IllegalArgumentException y nunca llega a Oracle.
> Inmediatamente despues de llamar a este procedimiento, el servicio ejecuta:
> `UPDATE PAGO SET estado_pago = 'PAGADO' WHERE id_pedido = ? AND estado_pago = 'PENDIENTE'`
> para que el pago quede confirmado automaticamente.

```java
// En EntregaService.registrarPago():
// 1. Consulta valor_total del pedido
BigDecimal valorTotal = new BigDecimal(
    jdbc.queryForList("SELECT NVL(valor_total,0) AS valor_total FROM PEDIDO WHERE id_pedido=?", idPedido)
        .get(0).get("VALOR_TOTAL").toString()
);
// 2. Valida monto exacto
if (monto == null || monto.compareTo(valorTotal) != 0) {
    throw new IllegalArgumentException("Mensaje con monto correcto...");
}
// 3. Registra el pago (estado PENDIENTE)
entregaDao.registrarPago(idPedido, monto);
// 4. Confirma inmediatamente (estado PAGADO)
jdbc.update("UPDATE PAGO SET estado_pago='PAGADO' WHERE id_pedido=? AND estado_pago='PENDIENTE'", idPedido);
```

### marcar_pagado
```
IN:  p_id_pago NUMBER
OUT: (ninguno)
// Cambia estado PAGO -> PAGADO
```

### asignar_repartidor
```
IN:  p_id_pedido NUMBER, p_id_repartidor NUMBER, p_id_direccion NUMBER
     p_observaciones VARCHAR2
OUT: (ninguno)
// Lanza ORA-20502 si repartidor no esta DISPONIBLE
// Lanza ORA-20508 si pedido no esta en estado RECIBIDO
// Cambia estado PEDIDO -> EN_CAMINO
// Cambia estado_operativo REPARTIDOR -> OCUPADO
```

> **Auto-seleccion de direccion en Java:** EntregaService.asignarRepartidor()
> obtiene automaticamente la primera direccion activa del cliente:
> ```sql
> SELECT D.id_direccion FROM DIRECCION_ENTREGA D
> JOIN PEDIDO P ON P.id_cliente = D.id_cliente
> WHERE P.id_pedido = ? AND D.activa = 'S'
> FETCH FIRST 1 ROW ONLY
> ```
> El formulario de asignacion solo tiene 2 campos (idPedido, idRepartidor).
> El id_direccion lo aporta Java automaticamente antes de llamar a Oracle.

### marcar_entregado
```
IN:  p_id_entrega NUMBER
OUT: (ninguno)
// Cambia ent_estado -> ENTREGADO
// TRG_ENTREGA_ESTADO actualiza PEDIDO -> ENTREGADO y REPARTIDOR -> DISPONIBLE
// Lanza ORA-20501 si el pago no esta PAGADO
```

### consultar_por_repartidor
```
IN:  p_id_repartidor NUMBER
OUT: p_cursor SYS_REFCURSOR
     Columnas: id_entrega, id_pedido, nombre_cliente, direccion_completa,
               ent_estado, intentos, fecha_asignacion, fecha_entrega
```

### consultar_todos
```
OUT: p_cursor SYS_REFCURSOR
```

### consultar_pendientes_admin
```
OUT: p_cursor SYS_REFCURSOR   (entregas en estado PENDIENTE sin repartidor)
```

---

## Vistas (consulta directa con JdbcTemplate.query)

### VW_CATALOGO_ACTIVO
```sql
SELECT * FROM VW_CATALOGO_ACTIVO
-- Columnas: id_producto, nombre, descripcion, precio_unitario, disponibilidad
-- Solo productos activos (activo='S') con disponibilidad > 0
```

### VW_PEDIDOS_COMPLETO
```sql
SELECT * FROM VW_PEDIDOS_COMPLETO WHERE id_cliente = ?
-- Columnas: id_pedido, nombre_cliente, ped_estado, valor_total,
--           nombre_repartidor, ent_estado, fecha_solicitud
```

### VW_RESUMEN_REPARTIDORES
```sql
SELECT * FROM VW_RESUMEN_REPARTIDORES
-- Columnas: id_repartidor, nombre, tipo_vehiculo, estado_operativo,
--           total_entregas, entregas_hoy
```

---

## DOMINIO_TIPO_VEHICULO (consulta directa)

```java
// Para llenar el <select> en el formulario de repartidor
List<String> tipos = jdbcTemplate.queryForList(
    "SELECT tipo FROM DOMINIO_TIPO_VEHICULO WHERE activo = 'S' ORDER BY tipo",
    String.class
);
```

---

## Tabla de errores ORA-20xxx

| Codigo    | Paquete / Procedimiento              | Significado Java                                            |
|-----------|--------------------------------------|-------------------------------------------------------------|
| ORA-20001 | PKG_CUENTA.login                     | Credenciales invalidas al iniciar sesion                    |
| ORA-20003 | PKG_CLIENTE.registrar                | El username ya existe en el sistema                         |
| ORA-20101 | PKG_CLIENTE / PKG_REPARTIDOR         | Numero de telefono con formato invalido                     |
| ORA-20202 | PKG_PEDIDO.agregar_producto          | Stock insuficiente para la cantidad solicitada              |
| ORA-20302 | PKG_PEDIDO.insertar                  | El cliente ya tiene un pedido activo (RECIBIDO/EN_CAMINO)   |
| ORA-20501 | PKG_ENTREGA.marcar_entregado         | El pago del pedido no esta en estado PAGADO                 |
| ORA-20502 | PKG_ENTREGA.asignar_repartidor       | El repartidor no tiene estado DISPONIBLE                    |
| ORA-20503 | PKG_ENTREGA                          | El pedido especificado no existe                            |
| ORA-20504 | PKG_ENTREGA.registrar_pago           | El pedido ya tiene un pago registrado                       |
| ORA-20505 | PKG_ENTREGA.registrar_pago           | El monto del pago debe ser mayor a 0                        |
| ORA-20508 | PKG_ENTREGA.asignar_repartidor       | El pedido no esta en estado RECIBIDO para asignacion        |

> Nota: ORA-20505 nunca deberia ocurrir en el flujo normal porque EntregaService
> valida monto exacto antes de llamar a Oracle (IllegalArgumentException si monto <= 0).

---

## Consulta directa: fecha_ingreso de REPARTIDOR

Dado que PKG_REPARTIDOR.consultar_todos no retorna fecha_ingreso, se usa
una consulta directa sobre la tabla para obtenerla:

```java
// RepartidorDao.listarTodosConFecha()
List<Repartidor> lista = jdbc.query(
    "SELECT id_repartidor, nombre, telefono, estado_laboral, estado_operativo, " +
    "       tipo_vehiculo, fecha_ingreso " +
    "FROM   REPARTIDOR ORDER BY nombre",
    (rs, rowNum) -> {
        Repartidor r = new Repartidor();
        r.setIdRepartidor(rs.getLong("id_repartidor"));
        r.setNombre(rs.getString("nombre"));
        r.setTelefono(rs.getString("telefono"));
        r.setEstadoLaboral(rs.getString("estado_laboral"));
        r.setEstadoOperativo(rs.getString("estado_operativo"));
        r.setTipoVehiculo(rs.getString("tipo_vehiculo"));
        java.sql.Date d = rs.getDate("fecha_ingreso");
        if (d != null) r.setFechaIngreso(d.toLocalDate());
        return r;
    }
);
```

Esta es la unica consulta directa sobre una tabla que no pasa por un paquete PL/SQL.
Esta documentada porque es una excepcion al patron general del sistema.

---

*SIGEDO - Referencia Procedimientos Oracle v2.0 - Mayo 2026*
