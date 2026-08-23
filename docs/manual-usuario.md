# Manual de Usuario — SIGEDO
## Sistema de Gestion de Pedidos · FastDelivery S.A.

**Version:** 2.0
**Fecha:** Mayo 2026
**URL de la aplicacion:** http://localhost:8080

---

## Tabla de contenido

1. [Introduccion](#1-introduccion)
2. [Acceso al sistema](#2-acceso-al-sistema)
3. [Manual del Cliente](#3-manual-del-cliente)
4. [Manual del Administrador](#4-manual-del-administrador)
5. [Manual del Repartidor](#5-manual-del-repartidor)
6. [Glosario de estados](#6-glosario-de-estados)
7. [Preguntas frecuentes](#7-preguntas-frecuentes)

---

## 1. Introduccion

SIGEDO es el sistema web de gestion de pedidos y entregas de FastDelivery S.A.
Permite a los clientes hacer pedidos en linea y pagarlos directamente, a los administradores gestionar el negocio completo, y a los repartidores ver y confirmar sus entregas.

### Roles del sistema

| Rol           | Descripcion                                    | Pantalla inicial tras login    |
|---------------|------------------------------------------------|-------------------------------|
| Cliente       | Realiza pedidos y consulta su historial        | Catalogo de productos         |
| Administrador | Gestiona toda la operacion                     | Panel de administracion       |
| Repartidor    | Ve y confirma sus entregas asignadas           | Lista de mis entregas         |

---

## 2. Acceso al sistema

### 2.1 Iniciar sesion

1. Abrir el navegador y acceder a: `http://localhost:8080`
2. Ingresar el **nombre de usuario** y la **contrasena**.
3. Hacer clic en **"Ingresar"**.
4. El sistema redirigira automaticamente segun el rol:
   - **Administrador** → Panel de administracion (Dashboard)
   - **Cliente** → Catalogo de productos
   - **Repartidor** → Lista de entregas asignadas

> Cuenta de administrador por defecto: **admin / admin123**

### 2.2 Registrarse (solo clientes)

1. En la pagina de login, hacer clic en **"Registrarse como cliente"**.
2. Completar el formulario con los siguientes campos:
   - **Nombre completo** (obligatorio)
   - **Telefono** (opcional)
   - **Ciudad** (obligatorio) — ciudad de residencia para la entrega
   - **Direccion** (obligatorio) — direccion de entrega detallada
   - **Usuario** — minimo 4 caracteres, debe ser unico en el sistema
   - **Contrasena** — minimo 6 caracteres
3. Hacer clic en **"Crear cuenta"**.
4. Si el nombre de usuario ya existe, el sistema lo informara y pedira elegir otro.
5. Al registrarse exitosamente, el sistema redirige al login con un mensaje de confirmacion.

> Al registrarse, el sistema guarda automaticamente tu ciudad y direccion como tu direccion de entrega predeterminada. Esto permite que el administrador asigne tus pedidos a un repartidor sin necesidad de preguntarte la direccion cada vez.

### 2.3 Cerrar sesion

Hacer clic en el boton **"Salir"** en la parte superior derecha de la barra de navegacion.

---

## 3. Manual del Cliente

### 3.1 Ver el catalogo de productos

Despues de iniciar sesion, el sistema muestra automaticamente el catalogo de productos disponibles. Tambien se puede acceder desde la barra de navegacion → **"Catalogo"**.

El catalogo muestra una cuadricula de tarjetas, cada una con:
- **Nombre** del producto
- **Descripcion**
- **Precio unitario**
- **Stock disponible** con indicador visual (verde = suficiente, amarillo = stock bajo)

> Solo aparecen productos **activos** con **stock mayor a 0**.
> El catalogo no tiene boton "Pedir" por producto individual. Para hacer un pedido, usar el menu **"Nuevo Pedido"**.

### 3.2 El proceso completo del cliente: 3 pasos

El flujo de un pedido en SIGEDO tiene 3 pasos:

```
PASO 1: Crear el pedido  →  PASO 2: Pagar el monto exacto  →  PASO 3: Esperar asignacion del repartidor
```

El pago se realiza en el mismo momento en que se conoce el total; no hay espera de aprobacion del administrador.

### 3.3 Crear un nuevo pedido (Paso 1)

1. Ir a **"Nuevo Pedido"** desde el menu de navegacion.
2. Aparece la tabla de productos disponibles.
3. Para agregar un producto al pedido:
   - Marcar el **checkbox** de la fila del producto, O bien
   - Escribir directamente la **cantidad** en el campo numerico (el checkbox se activa automaticamente).
4. El sistema calcula el **subtotal por producto** y el **total del pedido** en tiempo real mientras seleccionas productos.
5. Revisar la lista de productos seleccionados y el total al pie de la tabla.
6. Hacer clic en **"Confirmar Pedido"**.

**Reglas importantes:**
- Debes seleccionar al menos un producto con cantidad mayor a 0.
- La cantidad no puede superar el stock disponible de ese producto.
- Solo puedes tener **un pedido activo** a la vez. Si intentas crear uno nuevo mientras tienes uno en estado RECIBIDO o EN_CAMINO, el sistema lo rechazara.

### 3.4 Pagar el pedido (Paso 2)

Tras confirmar el pedido, el sistema lo muestra con estado **RECIBIDO**. Para que el administrador pueda asignar un repartidor, primero debes pagar.

1. En el detalle del pedido (o desde el historial), hacer clic en **"Pagar"**.
2. El sistema muestra el **monto total exacto** que debes ingresar.
3. Escribir el monto en el campo — debe ser **exactamente igual** al total del pedido. No se acepta un monto mayor ni uno menor.
4. Hacer clic en **"Registrar pago"**.
5. Si el monto es correcto, el pago queda confirmado inmediatamente (estado **PAGADO**).

> **Importante:** El monto debe ser exacto. Si ingresas un centavo de mas o de menos, el sistema rechaza el pago y te muestra el monto correcto.

> Tras el pago exitoso, el pedido queda listo para que el administrador asigne un repartidor. No hay ningun paso de "esperar que el administrador apruebe el pago".

### 3.5 Esperar la asignacion del repartidor (Paso 3)

Una vez pagado, el administrador asignara un repartidor disponible a tu pedido. Cuando eso ocurra, el estado de tu pedido cambiara de **RECIBIDO** a **EN_CAMINO**.

Puedes consultar el estado desde **"Mis Pedidos"** en el menu de navegacion.

### 3.6 Ver el historial de pedidos

1. Ir al menu → **"Mis Pedidos"**.
2. Aparece la lista de todos tus pedidos con fecha, estado y total.
3. Hacer clic en **"Ver detalle"** para ver los productos incluidos, el pago y la informacion de la entrega.

### 3.7 Estados posibles del pedido (para el cliente)

| Estado    | Significado                                                     |
|-----------|-----------------------------------------------------------------|
| RECIBIDO  | Pedido creado. Puede estar pendiente de pago o ya pagado.       |
| EN_CAMINO | Repartidor asignado, en camino a tu direccion.                  |
| ENTREGADO | El repartidor confirmo la entrega. Proceso completado.          |
| CANCELADO | El pedido fue cancelado.                                        |

---

## 4. Manual del Administrador

### 4.1 Dashboard (Panel principal)

Al iniciar sesion como administrador, el sistema muestra el panel principal con:
- **Tarjeta: Total de clientes** registrados en el sistema.
- **Tarjeta: Total de repartidores** activos.
- **Tarjeta: Entregas pendientes** (pedidos pagados esperando asignacion de repartidor).
- **Tabla de repartidores** con nombre, tipo de vehiculo, estado operativo (DISPONIBLE / OCUPADO) y estadisticas de entregas.
- **Acciones rapidas**: botones para asignar repartidor, registrar pago, nuevo producto, nuevo repartidor.

### 4.2 Gestion de Productos

**Ruta de navegacion:** Menu → **Productos**

#### 4.2.1 Ver la lista de productos

La tabla muestra todos los productos (activos e inactivos) con:
- ID, nombre, descripcion, precio unitario
- Stock actual con indicador visual de color (verde = OK, amarillo = bajo, rojo = sin stock)
- Stock minimo configurado (nivel de alerta)
- Estado activo/inactivo (controlado automaticamente por el sistema segun el stock)

#### 4.2.2 Crear un producto nuevo

1. Clic en **"+ Nuevo producto"**.
2. Completar el formulario:
   - **Nombre** (obligatorio, debe ser unico)
   - **Descripcion** (opcional)
   - **Precio unitario** (obligatorio, mayor a 0)
   - **Disponibilidad inicial** (stock con el que arranca)
3. Clic en **"Crear producto"**.

> Si la disponibilidad inicial es 0, el producto se crea pero no aparecera en el catalogo de clientes hasta que se ajuste el stock.

#### 4.2.3 Editar un producto

1. En la lista, clic en **"Editar"** en la fila del producto.
2. Modificar nombre, descripcion o precio.
3. Clic en **"Guardar cambios"**.

> El stock no se edita desde el formulario de edicion; se ajusta con el control de stock inline en la lista.

#### 4.2.4 Ajustar stock de un producto

En la lista de productos, cada fila tiene un campo de delta y un boton **"Stock"**:
- Ingresar un numero **positivo** para sumar stock (ej: `20` suma 20 unidades)
- Ingresar un numero **negativo** para restar stock (ej: `-5` resta 5 unidades)
- Clic en **"Stock"** para aplicar el cambio.

> Si el ajuste dejaria el stock en negativo, el sistema lo rechaza con error.
> Si el stock llega exactamente a 0, el producto se desactiva automaticamente (no aparece en el catalogo de clientes).
> Si se agrega stock a un producto con stock 0, se reactiva automaticamente.
> Si el stock cae por debajo del minimo configurado, el sistema registra una alerta interna.

### 4.3 Gestion de Repartidores

**Ruta de navegacion:** Menu → **Repartidores**

#### 4.3.1 Registrar un nuevo repartidor

1. Clic en **"+ Nuevo repartidor"**.
2. Completar el formulario:
   - **Nombre completo** (obligatorio)
   - **Telefono** (opcional)
   - **Tipo de vehiculo** — seleccionar de la lista desplegable (Motocicleta, Bicicleta, Automovil, A pie)
   - **Usuario** — nombre de usuario para que el repartidor inicie sesion
   - **Contrasena** — contrasena de acceso
3. Clic en **"Registrar repartidor"**.

El repartidor puede iniciar sesion inmediatamente con las credenciales registradas.

#### 4.3.2 Editar un repartidor

1. En la lista, clic en **"Editar"** en la fila del repartidor.
2. Modificar nombre, telefono o tipo de vehiculo.
3. Clic en **"Guardar cambios"**.

> El nombre de usuario de un repartidor no se puede cambiar desde la interfaz.

#### 4.3.3 Estados del repartidor

| Estado laboral | Estado operativo | Significado                                    |
|----------------|-----------------|------------------------------------------------|
| activo         | DISPONIBLE      | Puede recibir nuevas entregas                  |
| activo         | OCUPADO         | Tiene una entrega en curso, no puede recibir mas |
| inactivo       | (cualquiera)    | Dado de baja, no aparece en la lista de asignacion |

> El estado operativo cambia automaticamente cuando se asigna una entrega (→ OCUPADO) o cuando el repartidor confirma una entrega (→ DISPONIBLE). El administrador no necesita cambiarlo manualmente.

### 4.4 Gestion de Entregas

**Ruta de navegacion:** Menu → **Entregas**

La pantalla muestra todas las entregas con su estado, repartidor asignado, pedido asociado y fechas.

#### 4.4.1 Proceso de pago y asignacion (flujo actual)

El flujo correcto en SIGEDO es:

```
1. El cliente crea el pedido.
2. El cliente paga el monto exacto → pago confirmado automaticamente (PAGADO).
3. El administrador asigna un repartidor al pedido ya pagado.
```

No hay un paso de "confirmar el pago" por parte del administrador. El pago se confirma solo cuando el cliente ingresa el monto exacto.

#### 4.4.2 Registrar el pago de un pedido (flujo admin)

Si por alguna razon el pago debe registrarse desde el panel de administrador:

1. Ir a la lista de entregas o al dashboard, clic en **"Registrar Pago"**.
2. Ingresar el **ID del pedido** y el **monto exacto** del pedido.
3. Clic en **"Registrar pago"**.
4. El pago queda confirmado inmediatamente (estado **PAGADO**).

> El monto debe ser exactamente igual al total del pedido. No se acepta ningun monto diferente.

#### 4.4.3 Asignar un repartidor a un pedido

Solo se puede asignar repartidor a pedidos que ya tienen el pago en estado **PAGADO**.

1. Clic en **"+ Asignar repartidor"** (desde el dashboard o desde la lista de entregas).
2. Completar el formulario con **solo 2 campos**:
   - **Pedido**: seleccionar de la lista (solo aparecen pedidos en estado RECIBIDO con pago PAGADO)
   - **Repartidor disponible**: seleccionar de la lista (solo aparecen los que tienen estado DISPONIBLE)
3. Clic en **"Asignar repartidor"**.

> La direccion de entrega se asigna automaticamente: el sistema usa la primera direccion activa que el cliente registro al crear su cuenta. No hay que ingresarla manualmente.

Al asignar exitosamente:
- El pedido cambia a estado **EN_CAMINO**.
- El repartidor cambia a estado **OCUPADO**.
- Se crea el registro de entrega en el sistema.

**Posibles errores:**
- "El repartidor no esta disponible" → Seleccionar otro repartidor con estado DISPONIBLE.
- "El pedido no esta en el estado correcto" → El pedido ya fue asignado anteriormente.
- "El pago no esta confirmado" → El cliente no ha pagado aun; esperar a que pague.

### 4.5 Ver detalle de un pedido (admin)

Desde la lista de entregas o de pedidos, hacer clic en el pedido para ver el detalle completo:
- Datos del pedido (cliente, fecha, estado, total)
- Lista de productos con cantidades y precios
- Informacion del pago (si existe)
- Informacion de la entrega (si fue asignada)

### 4.6 Reportes

**Ruta de navegacion:** Menu → **Reportes** (submenu con tres opciones)

#### 4.6.1 Reporte de Graficos

Muestra graficos de actividad de los ultimos 7 dias:
- **Grafico de barras**: total de pedidos por dia.
- **Grafico de linea**: ingresos diarios (suma de pagos).
- **Grafico de dona**: distribucion de pedidos por estado.
- **Estadisticas resumidas**: total de la semana, ticket promedio.

#### 4.6.2 Reporte de Historial

Muestra todos los pedidos del sistema con:
- Nombre del cliente
- Numero y fecha del pedido
- Estado actual
- Total del pedido
- Total acumulado de todos los pedidos en el pie de la tabla

#### 4.6.3 Reporte de Productos Populares

Muestra los 10 productos mas vendidos con:
- Ranking (medalla de oro, plata y bronce para los 3 primeros)
- Total de unidades vendidas
- En cuantos pedidos distintos aparecio el producto
- Barra de popularidad relativa respecto al producto mas vendido

---

## 5. Manual del Repartidor

### 5.1 Ver mis entregas asignadas

Al iniciar sesion como repartidor, el sistema muestra directamente la lista de entregas asignadas.

La tabla muestra:
- Numero de entrega y numero de pedido asociado
- Nombre del cliente
- Direccion de entrega
- Estado actual (EN_CAMINO, ENTREGADO)
- Numero de intentos realizados
- Fecha de asignacion y fecha de entrega (si ya fue completada)

### 5.2 Confirmar una entrega exitosa

1. Identificar en la tabla la entrega con estado **EN_CAMINO**.
2. Hacer clic en **"Marcar entregado"** en la fila correspondiente.
3. Confirmar la accion.

**Condicion previa:** El pago del pedido debe estar en estado **PAGADO**. En el flujo actual, esto siempre se cumple porque el pago se confirma automaticamente cuando el cliente paga el monto exacto, antes de que se asigne el repartidor. Si por alguna razon el pago no esta confirmado, el sistema mostrara un mensaje de error.

Al marcar como entregado exitosamente:
- La entrega cambia a estado **ENTREGADO**.
- El pedido asociado cambia a estado **ENTREGADO** automaticamente.
- Tu estado operativo vuelve a **DISPONIBLE** automaticamente, permitiendo recibir nuevas entregas.

### 5.3 Registrar un intento fallido

Si intentaste realizar la entrega pero no fue posible completarla (cliente ausente, direccion incorrecta, acceso bloqueado, etc.):

1. Expandir el acordeon de la entrega correspondiente en la lista.
2. Agregar una nota sobre el motivo del intento fallido.
3. Confirmar el registro del intento.

El sistema incrementa el contador de intentos de la entrega. Contacta al administrador si necesitas instrucciones adicionales para esa entrega.

### 5.4 Resumen de actividad

Al final de la pagina de mis entregas, aparece un resumen con:
- Total de entregas asignadas (historico)
- Cuantas han sido completadas (ENTREGADO)
- Cuantas estan actualmente en proceso (EN_CAMINO)

---

## 6. Glosario de estados

### Estados del Pedido

| Estado    | Badge         | Descripcion                                                   |
|-----------|---------------|---------------------------------------------------------------|
| RECIBIDO  | Amarillo      | Pedido creado. Puede estar pendiente de pago o ya pagado.     |
| EN_CAMINO | Azul          | Repartidor asignado, en camino a la direccion del cliente.    |
| ENTREGADO | Verde         | Entrega confirmada exitosamente por el repartidor.            |
| CANCELADO | Rojo          | Pedido cancelado por cualquier motivo.                        |

### Estados del Pago

| Estado    | Badge         | Descripcion                                                   |
|-----------|---------------|---------------------------------------------------------------|
| PENDIENTE | Amarillo      | Registrado pero pendiente de confirmacion (estado transitorio muy breve o inexistente en flujo normal). |
| PAGADO    | Verde         | Pago confirmado. Ocurre inmediatamente cuando el cliente ingresa el monto exacto. |
| RECHAZADO | Rojo          | Pago rechazado.                                               |

> En el flujo normal actual, un pago pasa directamente de "no existe" a "PAGADO" cuando el cliente ingresa el monto exacto. El estado PENDIENTE es un estado interno muy breve del proceso y generalmente no es visible para el usuario.

### Estados de la Entrega

| Estado    | Badge         | Descripcion                                                   |
|-----------|---------------|---------------------------------------------------------------|
| EN_CAMINO | Azul          | Repartidor asignado y en proceso de entrega.                  |
| ENTREGADO | Verde         | Confirmada exitosamente por el repartidor.                    |
| CANCELADO | Rojo          | Entrega cancelada.                                            |

### Estados del Repartidor

| Estado operativo | Badge    | Descripcion                                            |
|-----------------|----------|--------------------------------------------------------|
| DISPONIBLE      | Verde    | Puede recibir una nueva entrega.                       |
| OCUPADO         | Amarillo | Tiene una entrega activa en este momento.              |

| Estado laboral | Descripcion                                                 |
|----------------|-------------------------------------------------------------|
| activo         | El repartidor esta activo en la empresa y puede trabajar.   |
| inactivo       | El repartidor esta dado de baja y no recibe entregas.       |

---

## 7. Preguntas frecuentes

**P: No puedo crear un nuevo pedido. El sistema dice que ya tengo uno activo.**
R: Solo puedes tener un pedido en estado RECIBIDO o EN_CAMINO a la vez. Espera a que tu pedido actual sea entregado (estado ENTREGADO) o cancelado antes de hacer uno nuevo.

**P: El producto que quiero no aparece en el catalogo.**
R: Los productos solo aparecen si estan activos y tienen stock mayor a 0. Si el stock se agoto, el producto se oculta automaticamente hasta que el administrador lo reabastezca.

**P: El sistema rechaza mi pago y dice que el monto no es correcto.**
R: El monto debe ser exactamente igual al total del pedido — ni un peso mas, ni un peso menos. Revisa el total mostrado en el formulario e ingresa ese valor exacto.

**P: Pague el pedido. ¿Debo esperar que el administrador apruebe el pago?**
R: No. En SIGEDO, el pago se aprueba automaticamente cuando ingresas el monto exacto. No hay un paso de aprobacion manual por parte del administrador. Tu pedido queda listo para asignacion de repartidor inmediatamente despues del pago.

**P: El repartidor no puede marcar la entrega como entregada. ¿Que hago?**
R: El pago del pedido debe estar en estado PAGADO para poder completar la entrega. En el flujo normal, esto siempre se cumple. Si ves este error, contacta al administrador para que verifique el estado del pago en el sistema.

**P: Intente asignar un repartidor pero dice que no esta disponible.**
R: El repartidor ya tiene una entrega activa (estado OCUPADO). En el formulario de asignacion solo aparecen los repartidores con estado DISPONIBLE. Si todos estan OCUPADOS, debes esperar a que uno complete su entrega actual.

**P: ¿Puedo cambiar la direccion de entrega de mi pedido?**
R: Actualmente, la direccion de entrega es la que registraste al crear tu cuenta. Si necesitas cambiarla, contacta al administrador del sistema.

**P: Olvide mi contrasena.**
R: Contacta al administrador del sistema para que restablezca tu contrasena. No hay funcionalidad de recuperacion automatica de contrasena en esta version.

**P: El sistema muestra un error con un codigo ORA-20001.**
R: Este codigo significa que el usuario o la contrasena son incorrectos al iniciar sesion. Verifica que estes escribiendo correctamente tus credenciales (son sensibles a mayusculas/minusculas).

**P: ¿Por que el formulario de asignacion de repartidor no tiene campo de direccion?**
R: La direccion de entrega se asigna automaticamente. El sistema usa la primera direccion activa del cliente, que es la que registro al crear su cuenta. Esto simplifica el proceso de asignacion para el administrador.

---

*SIGEDO — Manual de Usuario v2.0 — FastDelivery S.A. — Mayo 2026*
