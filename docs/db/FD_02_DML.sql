/*
================================================================================
  SIGEDO — FastDelivery S.A.
  Archivo : FD_02_DML.sql
  Ejecutar: PROYECTO_DELIVERY — DESPUÉS de FD_01_DDL.sql
  Propósito: Datos iniciales, semilla del administrador y datos de prueba
================================================================================
  DATOS SEMILLA (obligatorios para que la aplicación funcione):
    · 1 CUENTA administrador  (username: admin / contrasena: admin123)
  DATOS DE PRUEBA (para demostración):
    · 8 PRODUCTO
    · 8 CLIENTE + 8 CUENTA (rol CLIENTE)
    · 5 REPARTIDOR + 5 CUENTA (rol REPARTIDOR)
    · 5 DIRECCION_ENTREGA
    · 6 PEDIDO (varios estados)
    · 10 PEDIDO_PRODUCTO
    · 4 PAGO
    · 4 ENTREGA
================================================================================
*/

-- ============================================================================
-- DOMINIO DINÁMICO — Tipos de vehículo (gestionados por el administrador)
-- ============================================================================
INSERT INTO DOMINIO_TIPO_VEHICULO VALUES ('Motocicleta', 'Moto de reparto rápida',      'S');
INSERT INTO DOMINIO_TIPO_VEHICULO VALUES ('Bicicleta',   'Bicicleta para corta distancia','S');
INSERT INTO DOMINIO_TIPO_VEHICULO VALUES ('Automóvil',   'Carro para cargas mayores',    'S');
INSERT INTO DOMINIO_TIPO_VEHICULO VALUES ('A pie',       'Reparto a pie en zona cercana', 'S');


-- ============================================================================
-- SEMILLA OBLIGATORIA: Administrador  (D03 del SRS)
-- ============================================================================
INSERT INTO CUENTA (id_cuenta, username, contrasena, rol)
VALUES (1, 'admin', 'admin123', 'ADMINISTRADOR');


-- ============================================================================
-- PRODUCTOS (15 — rango IDs 101–115)
-- ============================================================================
INSERT INTO PRODUCTO VALUES (101, 'Hamburguesa Clásica',    'Pan, carne 200g, tomate, lechuga',    12500, 30, 5, 'S');
INSERT INTO PRODUCTO VALUES (102, 'Pizza Margarita',        'Tomate, mozzarella, albahaca',         25000, 20, 5, 'S');
INSERT INTO PRODUCTO VALUES (103, 'Pollo Broaster x3',      'Presas de pollo crujiente con papas',  18000, 25, 5, 'S');
INSERT INTO PRODUCTO VALUES (104, 'Bandeja Paisa',          'Frijoles, arroz, chicharrón, chorizo', 22000, 15, 5, 'S');
INSERT INTO PRODUCTO VALUES (105, 'Sushi Roll x8',          'Arroz, alga, salmón, aguacate',        32000, 12, 3, 'S');
INSERT INTO PRODUCTO VALUES (106, 'Ensalada César',         'Lechuga, crutones, aderezo César',      9000, 18, 5, 'S');
INSERT INTO PRODUCTO VALUES (107, 'Limonada Natural',       'Limón, agua, azúcar, 500ml',            4500, 40, 10,'S');
INSERT INTO PRODUCTO VALUES (108, 'Sanduche de Pollo',      'Pan artesanal, pollo, mayonesa',        8500, 22, 5, 'S');
INSERT INTO PRODUCTO VALUES (109, 'Caldo de Costilla',      'Costilla de res, papa, cebolla',       11000, 10, 3, 'S');
INSERT INTO PRODUCTO VALUES (110, 'Arroz con Leche',        'Arroz, leche, canela, 250g',            5500, 35, 8, 'S');
INSERT INTO PRODUCTO VALUES (111, 'Ajiaco Bogotano',        'Papa, pollo, guasca, crema',           19500,  8, 3, 'S');
INSERT INTO PRODUCTO VALUES (112, 'Empanadas x4',           'Masa, carne, papa, merquen',            7000, 50, 10,'S');
INSERT INTO PRODUCTO VALUES (113, 'Mojarra Frita',          'Mojarra entera, arroz, patacones',     24000,  6, 2, 'S');
INSERT INTO PRODUCTO VALUES (114, 'Cheeseburger Doble',     'Doble carne, queso cheddar, pepinillos',15500, 28, 5, 'S');
INSERT INTO PRODUCTO VALUES (115, 'Agua Cristal 600ml',     'Agua purificada en botella',            2500,100, 20,'S');


-- ============================================================================
-- CLIENTES (IDs 1–15)
-- ============================================================================
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (1, 'Camila Torres',     '3101234001', 'Cra 7 #45-12, Bogotá',       'camila.torres@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (2, 'Miguel Vargas',     '3112345002', 'Cll 50 #20-35, Medellín',    'miguel.vargas@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (3, 'Valentina Ríos',    '3123456003', 'Av 6N #23-50, Cali',         'vale.rios@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (4, 'Andrés Moreno',     '3134567004', 'Cra 12 #56-78, Barranquilla','andres.m@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (5, 'Sara Gómez',        '3145678005', 'Cll 15 #8-20, Bucaramanga',  'sara.gomez@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (6, 'Daniel Castro',     '3156789006', 'Cra 9 #30-40, Pereira',      'daniel.c@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (7, 'Laura Mejía',       '3167890007', 'Cll 72 #15-25, Bogotá',      'laura.mejia@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (8, 'Carlos Roa',        '3178901008', 'Cra 20 #60-10, Medellín',    'carlos.roa@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (9, 'Natalia Peña',      '3189012009', 'Av 3N #45-67, Cali',         'natalia.p@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (10,'Sebastián Díaz',    '3190123010', 'Cll 42 #35-55, Bogotá',      'seba.diaz@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (11,'María Jiménez',     '3101234011', 'Cra 4 #18-22, Manizales',    'maria.jim@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (12,'Felipe Suárez',     '3112345012', 'Cll 30 #50-60, Pasto',       'felipe.s@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (13,'Juliana López',     '3123456013', 'Cra 11 #25-30, Villavicencio','juli.lopez@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (14,'Ricardo Salcedo',   '3134567014', 'Cll 85 #12-20, Bogotá',      'ricardo.s@mail.com');
INSERT INTO CLIENTE (id_cliente, nombre, telefono, direccion, correo) VALUES
    (15,'Paola Bermúdez',    '3145678015', 'Av 80 #45-15, Medellín',     'paola.b@mail.com');


-- ============================================================================
-- CUENTAS DE CLIENTES (IDs 10–24, rol CLIENTE)
-- ============================================================================
INSERT INTO CUENTA VALUES (10, 'camila_t',   'pass001', 'CLIENTE', 1,  NULL, 'S');
INSERT INTO CUENTA VALUES (11, 'miguel_v',   'pass002', 'CLIENTE', 2,  NULL, 'S');
INSERT INTO CUENTA VALUES (12, 'vale_rios',  'pass003', 'CLIENTE', 3,  NULL, 'S');
INSERT INTO CUENTA VALUES (13, 'andres_m',   'pass004', 'CLIENTE', 4,  NULL, 'S');
INSERT INTO CUENTA VALUES (14, 'sara_g',     'pass005', 'CLIENTE', 5,  NULL, 'S');
INSERT INTO CUENTA VALUES (15, 'daniel_c',   'pass006', 'CLIENTE', 6,  NULL, 'S');
INSERT INTO CUENTA VALUES (16, 'laura_mej',  'pass007', 'CLIENTE', 7,  NULL, 'S');
INSERT INTO CUENTA VALUES (17, 'carlos_r',   'pass008', 'CLIENTE', 8,  NULL, 'S');
INSERT INTO CUENTA VALUES (18, 'natalia_p',  'pass009', 'CLIENTE', 9,  NULL, 'S');
INSERT INTO CUENTA VALUES (19, 'seba_diaz',  'pass010', 'CLIENTE', 10, NULL, 'S');
INSERT INTO CUENTA VALUES (20, 'maria_jim',  'pass011', 'CLIENTE', 11, NULL, 'S');
INSERT INTO CUENTA VALUES (21, 'felipe_s',   'pass012', 'CLIENTE', 12, NULL, 'S');
INSERT INTO CUENTA VALUES (22, 'juli_lop',   'pass013', 'CLIENTE', 13, NULL, 'S');
INSERT INTO CUENTA VALUES (23, 'ricardo_s',  'pass014', 'CLIENTE', 14, NULL, 'S');
INSERT INTO CUENTA VALUES (24, 'paola_b',    'pass015', 'CLIENTE', 15, NULL, 'S');


-- ============================================================================
-- REPARTIDORES (IDs 901–908)
-- ============================================================================
INSERT INTO REPARTIDOR (id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo) VALUES
    (901, 'Juan Pablo Herrera', '3201001001', 'activo', 'DISPONIBLE', 'Motocicleta');
INSERT INTO REPARTIDOR (id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo) VALUES
    (902, 'Diego Ramírez',      '3212002002', 'activo', 'DISPONIBLE', 'Motocicleta');
INSERT INTO REPARTIDOR (id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo) VALUES
    (903, 'Andrés Ospina',      '3223003003', 'activo', 'DISPONIBLE', 'Bicicleta');
INSERT INTO REPARTIDOR (id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo) VALUES
    (904, 'Luis Cardona',       '3234004004', 'activo', 'DISPONIBLE', 'Automóvil');
INSERT INTO REPARTIDOR (id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo) VALUES
    (905, 'Sofía Mendoza',      '3245005005', 'activo', 'DISPONIBLE', 'A pie');
INSERT INTO REPARTIDOR (id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo) VALUES
    (906, 'Mario Garzón',       '3256006006', 'activo', 'DISPONIBLE', 'Motocicleta');
INSERT INTO REPARTIDOR (id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo) VALUES
    (907, 'Karen Ávila',        '3267007007', 'activo', 'DISPONIBLE', 'Bicicleta');
INSERT INTO REPARTIDOR (id_repartidor, nombre, telefono, estado_laboral, estado_operativo, tipo_vehiculo) VALUES
    (908, 'Pedro Guzmán',       '3278008008', 'inactivo','DISPONIBLE','Motocicleta');


-- ============================================================================
-- CUENTAS DE REPARTIDORES (IDs 30–36, rol REPARTIDOR)
-- ============================================================================
INSERT INTO CUENTA VALUES (30, 'jp_herrera', 'rep001', 'REPARTIDOR', NULL, 901, 'S');
INSERT INTO CUENTA VALUES (31, 'diego_ram',  'rep002', 'REPARTIDOR', NULL, 902, 'S');
INSERT INTO CUENTA VALUES (32, 'andres_osp', 'rep003', 'REPARTIDOR', NULL, 903, 'S');
INSERT INTO CUENTA VALUES (33, 'luis_card',  'rep004', 'REPARTIDOR', NULL, 904, 'S');
INSERT INTO CUENTA VALUES (34, 'sofia_mend', 'rep005', 'REPARTIDOR', NULL, 905, 'S');
INSERT INTO CUENTA VALUES (35, 'mario_garz', 'rep006', 'REPARTIDOR', NULL, 906, 'S');
INSERT INTO CUENTA VALUES (36, 'karen_avil', 'rep007', 'REPARTIDOR', NULL, 907, 'S');


-- ============================================================================
-- DIRECCIONES DE ENTREGA (IDs 501–510)
-- ============================================================================
INSERT INTO DIRECCION_ENTREGA VALUES (501, 1,  'Cra 7 #45-12',   'Chapinero',   'Bogotá',       'Cundinamarca', 'Casa roja',    'S');
INSERT INTO DIRECCION_ENTREGA VALUES (502, 2,  'Cll 50 #20-35',  'El Poblado',  'Medellín',     'Antioquia',    'Apto 301',     'S');
INSERT INTO DIRECCION_ENTREGA VALUES (503, 3,  'Av 6N #23-50',   'San Fernando','Cali',          'Valle',        'Casa blanca',  'S');
INSERT INTO DIRECCION_ENTREGA VALUES (504, 4,  'Cra 12 #56-78',  'El Prado',    'Barranquilla',  'Atlántico',    NULL,           'S');
INSERT INTO DIRECCION_ENTREGA VALUES (505, 5,  'Cll 15 #8-20',   'Cabecera',    'Bucaramanga',   'Santander',    'Portería 2',   'S');
INSERT INTO DIRECCION_ENTREGA VALUES (506, 6,  'Cra 9 #30-40',   'Cuba',        'Pereira',       'Risaralda',    NULL,           'S');
INSERT INTO DIRECCION_ENTREGA VALUES (507, 7,  'Cll 72 #15-25',  'Normandía',   'Bogotá',        'Cundinamarca', 'Torre B 501',  'S');
INSERT INTO DIRECCION_ENTREGA VALUES (508, 8,  'Cra 20 #60-10',  'Laureles',    'Medellín',      'Antioquia',    NULL,           'S');
INSERT INTO DIRECCION_ENTREGA VALUES (509, 9,  'Av 3N #45-67',   'Granada',     'Cali',          'Valle',        'Local 4',      'S');
INSERT INTO DIRECCION_ENTREGA VALUES (510, 10, 'Cll 42 #35-55',  'Teusaquillo', 'Bogotá',        'Cundinamarca', NULL,           'S');

-- Clientes 11-15: direcciones tomadas de CLIENTE.direccion (idempotente — no duplica si se re-ejecuta)
INSERT INTO DIRECCION_ENTREGA (id_direccion, id_cliente, calle, ciudad, activa)
SELECT SEQ_DIRECCION.NEXTVAL, 11, 'Cra 4 #18-22',  'Manizales'    FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM DIRECCION_ENTREGA WHERE id_cliente = 11);
INSERT INTO DIRECCION_ENTREGA (id_direccion, id_cliente, calle, ciudad, activa)
SELECT SEQ_DIRECCION.NEXTVAL, 12, 'Cll 30 #50-60', 'Pasto'        FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM DIRECCION_ENTREGA WHERE id_cliente = 12);
INSERT INTO DIRECCION_ENTREGA (id_direccion, id_cliente, calle, ciudad, activa)
SELECT SEQ_DIRECCION.NEXTVAL, 13, 'Cra 11 #25-30', 'Villavicencio' FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM DIRECCION_ENTREGA WHERE id_cliente = 13);
INSERT INTO DIRECCION_ENTREGA (id_direccion, id_cliente, calle, ciudad, activa)
SELECT SEQ_DIRECCION.NEXTVAL, 14, 'Cll 85 #12-20', 'Bogota'       FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM DIRECCION_ENTREGA WHERE id_cliente = 14);
INSERT INTO DIRECCION_ENTREGA (id_direccion, id_cliente, calle, ciudad, activa)
SELECT SEQ_DIRECCION.NEXTVAL, 15, 'Av 80 #45-15',  'Medellin'     FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM DIRECCION_ENTREGA WHERE id_cliente = 15);
COMMIT;


-- ============================================================================
-- PEDIDOS (IDs 1001–1015) — variedad de estados
-- ============================================================================
-- ENTREGADOS (ciclo completo)
INSERT INTO PEDIDO VALUES (1001, 1,  'ENTREGADO', 0, 0, SYSDATE - 10);
INSERT INTO PEDIDO VALUES (1002, 2,  'ENTREGADO', 0, 0, SYSDATE - 8);
INSERT INTO PEDIDO VALUES (1003, 3,  'ENTREGADO', 0, 0, SYSDATE - 7);
INSERT INTO PEDIDO VALUES (1004, 4,  'ENTREGADO', 0, 0, SYSDATE - 6);
INSERT INTO PEDIDO VALUES (1005, 5,  'ENTREGADO', 0, 0, SYSDATE - 5);
-- EN_CAMINO (con repartidor asignado)
INSERT INTO PEDIDO VALUES (1006, 6,  'EN_CAMINO', 0, 0, SYSDATE - 2);
INSERT INTO PEDIDO VALUES (1007, 7,  'EN_CAMINO', 0, 0, SYSDATE - 1);
-- RECIBIDO (esperando pago/asignación)
INSERT INTO PEDIDO VALUES (1008, 8,  'RECIBIDO',  0, 0, SYSDATE);
INSERT INTO PEDIDO VALUES (1009, 9,  'RECIBIDO',  0, 0, SYSDATE);
INSERT INTO PEDIDO VALUES (1010, 10, 'RECIBIDO',  0, 0, SYSDATE);
-- Historial adicional
INSERT INTO PEDIDO VALUES (1011, 1,  'ENTREGADO', 0, 0, SYSDATE - 20);
INSERT INTO PEDIDO VALUES (1012, 2,  'ENTREGADO', 0, 0, SYSDATE - 15);
INSERT INTO PEDIDO VALUES (1013, 3,  'RECIBIDO',  0, 0, SYSDATE);
INSERT INTO PEDIDO VALUES (1014, 11, 'RECIBIDO',  0, 0, SYSDATE);
INSERT INTO PEDIDO VALUES (1015, 12, 'EN_CAMINO', 0, 0, SYSDATE - 1);


-- ============================================================================
-- PEDIDO_PRODUCTO (líneas de pedido)
-- ============================================================================
INSERT INTO PEDIDO_PRODUCTO VALUES (1001, 101, 2, 12500);
INSERT INTO PEDIDO_PRODUCTO VALUES (1001, 107, 2,  4500);
INSERT INTO PEDIDO_PRODUCTO VALUES (1002, 102, 1, 25000);
INSERT INTO PEDIDO_PRODUCTO VALUES (1002, 115, 2,  2500);
INSERT INTO PEDIDO_PRODUCTO VALUES (1003, 103, 2, 18000);
INSERT INTO PEDIDO_PRODUCTO VALUES (1003, 106, 1,  9000);
INSERT INTO PEDIDO_PRODUCTO VALUES (1004, 104, 1, 22000);
INSERT INTO PEDIDO_PRODUCTO VALUES (1005, 105, 1, 32000);
INSERT INTO PEDIDO_PRODUCTO VALUES (1005, 115, 1,  2500);
INSERT INTO PEDIDO_PRODUCTO VALUES (1006, 108, 2,  8500);
INSERT INTO PEDIDO_PRODUCTO VALUES (1006, 107, 1,  4500);
INSERT INTO PEDIDO_PRODUCTO VALUES (1007, 101, 1, 12500);
INSERT INTO PEDIDO_PRODUCTO VALUES (1008, 114, 1, 15500);
INSERT INTO PEDIDO_PRODUCTO VALUES (1009, 102, 1, 25000);
INSERT INTO PEDIDO_PRODUCTO VALUES (1010, 112, 2,  7000);
INSERT INTO PEDIDO_PRODUCTO VALUES (1011, 109, 1, 11000);
INSERT INTO PEDIDO_PRODUCTO VALUES (1011, 110, 2,  5500);
INSERT INTO PEDIDO_PRODUCTO VALUES (1012, 113, 1, 24000);
INSERT INTO PEDIDO_PRODUCTO VALUES (1013, 111, 1, 19500);
INSERT INTO PEDIDO_PRODUCTO VALUES (1014, 103, 1, 18000);
INSERT INTO PEDIDO_PRODUCTO VALUES (1015, 105, 2, 32000);


-- Actualizar totales de los pedidos
UPDATE PEDIDO P
SET   (valor_subtotal, valor_total) = (
    SELECT NVL(SUM(cantidad * precio_captura),0),
           NVL(SUM(cantidad * precio_captura),0)
    FROM   PEDIDO_PRODUCTO PP WHERE PP.id_pedido = P.id_pedido
);


-- ============================================================================
-- PAGOS (IDs 801–815)
-- ============================================================================
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (801, 1001, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1001), 'PAGADO',   SYSDATE - 9);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (802, 1002, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1002), 'PAGADO',   SYSDATE - 7);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (803, 1003, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1003), 'PAGADO',   SYSDATE - 6);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (804, 1004, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1004), 'PAGADO',   SYSDATE - 5);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (805, 1005, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1005), 'PAGADO',   SYSDATE - 4);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (806, 1006, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1006), 'PAGADO',   SYSDATE - 1);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (807, 1007, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1007), 'PAGADO',   SYSDATE - 1);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (808, 1008, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1008), 'PENDIENTE', SYSDATE);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (809, 1009, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1009), 'PENDIENTE', SYSDATE);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (810, 1011, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1011), 'PAGADO',   SYSDATE - 19);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (811, 1012, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1012), 'PAGADO',   SYSDATE - 14);
INSERT INTO PAGO (id_pago, id_pedido, monto, estado_pago, fecha_pago) VALUES
    (812, 1015, (SELECT valor_total FROM PEDIDO WHERE id_pedido=1015), 'PAGADO',   SYSDATE);


-- ============================================================================
-- ENTREGAS (IDs 7001–7015)
-- ============================================================================
INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion, ent_estado, fecha_asignacion, fecha_entrega) VALUES
    (7001, 1001, 901, 501, 'ENTREGADO', SYSDATE-10, SYSDATE-9);
INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion, ent_estado, fecha_asignacion, fecha_entrega) VALUES
    (7002, 1002, 902, 502, 'ENTREGADO', SYSDATE-8,  SYSDATE-7);
INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion, ent_estado, fecha_asignacion, fecha_entrega) VALUES
    (7003, 1003, 903, 503, 'ENTREGADO', SYSDATE-7,  SYSDATE-6);
INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion, ent_estado, fecha_asignacion, fecha_entrega) VALUES
    (7004, 1004, 904, 504, 'ENTREGADO', SYSDATE-6,  SYSDATE-5);
INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion, ent_estado, fecha_asignacion, fecha_entrega) VALUES
    (7005, 1005, 901, 505, 'ENTREGADO', SYSDATE-5,  SYSDATE-4);
INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion, ent_estado, fecha_asignacion, fecha_entrega) VALUES
    (7006, 1006, 902, 506, 'EN_CAMINO', SYSDATE-2,  NULL);
INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion, ent_estado, fecha_asignacion, fecha_entrega) VALUES
    (7007, 1007, 903, 507, 'EN_CAMINO', SYSDATE-1,  NULL);
INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion, ent_estado, fecha_asignacion, fecha_entrega) VALUES
    (7008, 1011, 905, 501, 'ENTREGADO', SYSDATE-20, SYSDATE-19);
INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion, ent_estado, fecha_asignacion, fecha_entrega) VALUES
    (7009, 1012, 906, 502, 'ENTREGADO', SYSDATE-15, SYSDATE-14);
INSERT INTO ENTREGA (id_entrega, id_pedido, id_repartidor, id_direccion, ent_estado, fecha_asignacion, fecha_entrega) VALUES
    (7010, 1015, 901, 508, 'EN_CAMINO', SYSDATE,    NULL);

-- Marcar repartidores ocupados (coherente con entregas EN_CAMINO)
UPDATE REPARTIDOR SET estado_operativo = 'OCUPADO' WHERE id_repartidor IN (902, 903, 901);
-- (Nota: 901 aparece en 7010 EN_CAMINO, 902 en 7006, 903 en 7007)

COMMIT;


-- ============================================================================
-- PARCHE A: eliminar direcciones DUPLICADAS (producto de ejecutar el DML >1 vez).
--           Conserva la fila con menor id_direccion por cliente.
--           Ejecutar en SQL Developer si se ven direcciones repetidas en la app.
-- ============================================================================
DELETE FROM DIRECCION_ENTREGA
WHERE  id_direccion NOT IN (
    SELECT MIN(id_direccion)
    FROM   DIRECCION_ENTREGA
    GROUP  BY id_cliente
);
COMMIT;

-- ============================================================================
-- PARCHE B: crear DIRECCION_ENTREGA para clientes registrados via app
--           que no tienen ninguna dirección (bug activo→activa ya corregido).
--           Ejecutar en SQL Developer si hay clientes sin dirección (ej: Faber Navia).
-- ============================================================================
INSERT INTO DIRECCION_ENTREGA (id_direccion, id_cliente, calle, ciudad, activa)
SELECT SEQ_DIRECCION.NEXTVAL,
       c.id_cliente,
       NVL(c.direccion, 'Sin especificar'),
       'Sin especificar',
       'S'
FROM   CLIENTE c
WHERE  NOT EXISTS (
    SELECT 1 FROM DIRECCION_ENTREGA d WHERE d.id_cliente = c.id_cliente
);
COMMIT;
