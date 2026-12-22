-- Datos inventados. Se cargan despues de Script.sql, solo en una base de pruebas.
-- Datos inventados para las pruebas. Los registros 1 y 2 de cada documento quedan en Borrador o Pendiente.
INSERT INTO departamentos (id, nombre, codigo_dane, region) VALUES (1, 'Antioquia', '05', 'Eje Cafetero - Antioquia'), (2, 'Boyacá', '15', 'Centro Oriente');
INSERT INTO municipios (id, departamento_id, nombre, codigo_dane) VALUES (1, 1, 'Medellín', '05001'), (2, 2, 'Sogamoso', '15759');
INSERT INTO archivos (id, uuid, nombre_original, ruta_archivo, extension, metadatos) VALUES
 (1, '018f0000-0000-7000-8000-000000000001', 'ana.jpg', 'personas/1.jpg', 'jpg', '{"ancho": 800}'), (2, '018f0000-0000-7000-8000-000000000002', 'arroz1.jpg', 'productos/1a.jpg', 'jpg', '{"ancho": 900}'),
 (3, '018f0000-0000-7000-8000-000000000003', 'arroz2.jpg', 'productos/1b.jpg', 'jpg', NULL);
INSERT INTO personas (id, tipo_documento, documento, nombres, apellidos, telefono, email, municipio_id, foto_id) VALUES
 (1, 'CC', '1050000001', 'Ana', 'Gerente', '+573000000001', 'ana@ejemplo.test', 1, 1), (2, 'CC', '1050000002', 'Luis', 'Administra', '+573000000002', 'luis@ejemplo.test', 2, NULL),
 (3, 'CC', '1050000003', 'Marta', 'Vende', '+573000000003', NULL, 1, NULL), (4, 'CC', '1050000004', 'Pedro', 'Vende', NULL, NULL, 2, NULL),
 (5, 'CC', '1050000005', 'Rosa', 'Compra', '+573000000005', NULL, 1, NULL), (6, 'CC', '222222222222', 'Consumidor', 'Final', NULL, NULL, NULL, NULL), (7, 'PAS', 'AB12345', 'Joao', 'Campo', NULL, NULL, NULL, NULL);
INSERT INTO empresas (id, nombre, nit, telefono, email, metadatos) VALUES (1, 'Distribuidora Prueba SAS', '900000001-1', '+576010000001', 'a@prov.test', '{"zona": "norte"}'), (2, 'Restaurante Prueba SAS', '900000002-2', '+576010000002', 'b@cli.test', NULL);
INSERT INTO datos_empresa (razon_social, nit, telefono, email) VALUES ('Weber de Prueba SAS', '900000009-9', '+576010000009', 'info@weber.test');
INSERT INTO sucursales (id, codigo, nombre, direccion, municipio_id, telefono, email, tipo, configuracion) VALUES
 (1, 'S1', 'Principal', 'Calle 1', 1, '+576040000001', 's1@weber.test', 'Principal', '{"impresora": "pos"}'), (2, 'S2', 'Sogamoso', 'Carrera 2', 2, '+576080000002', 's2@weber.test', 'Punto de Venta', NULL);
INSERT INTO empleados (id, persona_id, sucursal_id, codigo_empleado, cargo, fecha_contratacion, fecha_terminacion, salario, estado) VALUES
 (1, 1, 1, 'E1', 'Gerente', '2024-01-01', NULL, 5000000, 'Activo'), (2, 2, 2, 'E2', 'Administrador', '2024-01-01', NULL, 3000000, 'Activo'), (3, 3, 1, 'E3', 'Vendedor', '2025-02-01', NULL, 1800000, 'Activo'),
 (4, 4, 2, 'E4', 'Vendedor', '2025-02-01', NULL, 1800000, 'Activo'), (5, 3, 2, 'E3-A', 'Vendedor', '2024-01-01', '2025-01-31', 1700000, 'Retirado');
UPDATE sucursales SET administrador_id = id WHERE id IN (1, 2);
INSERT INTO usuarios (id, persona_id, email, password_hash) VALUES (1, 1, 'ana@weber.test', '$argon2id$inventado1'), (2, 2, 'luis@weber.test', '$argon2id$inventado2');
INSERT INTO usuario_roles (usuario_id, rol_id, sucursal_id) VALUES (1, 1, NULL), (2, 2, 2);
INSERT INTO permisos (id, nombre, descripcion) VALUES (1, 'ViewAny:Producto', 'Ver el catalogo'), (2, 'Create:Venta', 'Registrar ventas'), (3, 'Create:Pedido', NULL);
INSERT INTO rol_permisos (rol_id, permiso_id) VALUES (1, 1), (1, 2), (1, 3), (2, 1), (2, 2), (2, 3), (3, 1), (3, 2), (4, 1);
INSERT INTO tokens_refresco (usuario_id, token_hash, familia, creado_en, expira_en, revocado_en) VALUES
 (1, REPEAT('a', 64), '018f0000-0000-7000-8000-00000000000a', '2026-02-01 13:00', '2026-02-08 13:00', '2026-02-01 13:15'), (1, REPEAT('b', 64), '018f0000-0000-7000-8000-00000000000a', '2026-02-01 13:15', '2026-02-08 13:15', NULL),
 (2, REPEAT('c', 64), '018f0000-0000-7000-8000-00000000000b', '2026-02-01 14:00', '2026-02-08 14:00', NULL);
INSERT INTO franjas_horarias (id, nombre, inicio, fin) VALUES (1, 'Mañana', '06:00', '14:00'), (2, 'Noche', '22:00', '06:00');
INSERT INTO empleado_franjas VALUES (3, 'Lunes', 1), (4, 'Lunes', 2);
INSERT INTO asistencias (empleado_id, entrada_en, salida_en, corregida_por_id, motivo_correccion) VALUES (3, '2026-01-05 11:00', '2026-01-05 19:00', NULL, NULL), (4, '2026-01-05 11:10', NULL, NULL, NULL), (3, '2026-01-06 11:00', '2026-01-06 19:00', 1, 'Olvidó marcar la salida');
INSERT INTO clientes (id, persona_id, empresa_id, limite_credito) VALUES (1, 5, NULL, 100000), (2, NULL, 2, 500000), (3, 6, NULL, 0);
INSERT INTO proveedores (id, persona_id, empresa_id, contacto_nombre, contacto_telefono) VALUES (1, NULL, 1, 'Carlos', '+573100000001'), (2, 7, NULL, NULL, NULL);
INSERT INTO categorias (id, nombre, categoria_padre_id) VALUES (1, 'Alimentos', NULL), (2, 'Granos', 1), (3, 'Aseo', NULL);
INSERT INTO productos (id, codigo, nombre, descripcion, precio_base, ganancia_sugerida, impuesto_porcentaje, atributos) VALUES (1, 'P1', 'Arroz 500 g', 'Arroz blanco', 1000, 50, 0, '{"presentacion": "bolsa"}'), (2, 'P2', 'Jabón en barra', 'Jabón azul', 2000, 40, 19, NULL), (3, 'P3', 'Gaseosa 1.5 L', NULL, 3000, 30, 19, NULL);
INSERT INTO producto_categoria (producto_id, categoria_id, es_principal, orden) VALUES (1, 2, TRUE, 1), (1, 1, FALSE, 2), (2, 3, TRUE, 1);
INSERT INTO producto_fotos VALUES (1, 2, 1), (1, 3, 2);
INSERT INTO producto_sucursal (sucursal_id, producto_id, precio_venta, stock_minimo, stock_maximo) VALUES (1, 1, 1500, 5, 500), (1, 2, 2800, 5, NULL), (1, 3, 3900, 5, NULL), (2, 1, 1600, 5, NULL), (2, 2, 2900, 5, NULL);
INSERT INTO pedidos (id, sucursal_id, proveedor_id, administrador_id, fecha) VALUES (1, 1, 1, 1, '2026-01-02 15:00'), (2, 2, 1, 2, '2026-01-02 15:00');
INSERT INTO detalles_pedido VALUES (1, 1, 100, 1000), (2, 2, 50, 2000);
-- Compras: 1 y 2 en borrador, 3 recibida incompleta, 4 anulada
INSERT INTO compras (id, sucursal_id, proveedor_id, pedido_id, numero_factura, empleado_id, fecha) VALUES (1, 1, 1, NULL, 'F-1', 3, '2026-01-03 15:00'), (2, 2, 1, 2, 'F-2', 4, '2026-01-03 15:00'), (3, 1, 1, 1, 'F-3', 3, '2026-01-04 15:00'), (4, 1, 2, NULL, 'F-3', 3, '2026-01-04 15:00');
INSERT INTO detalles_compra (id, compra_id, linea, producto_id, cantidad, precio_unitario, descuento, impuesto_porcentaje) VALUES (1, 1, 1, 1, 10, 1000, 100, 0), (2, 2, 1, 2, 10, 2000, 0, 19), (3, 3, 1, 1, 100, 1000, 0, 0), (4, 3, 2, 2, 20, 2000, 0, 19), (5, 4, 1, 2, 5, 2000, 0, 19);
UPDATE compras SET estado = 'Finalizada' WHERE id IN (3, 4);
-- Lotes 1 y 2: saldo inicial. 3 a 6: comprados
INSERT INTO lotes_inventario (id, sucursal_id, producto_id, numero_lote, fecha_fabricacion, fecha_vencimiento, costo_unitario, cantidad_inicial) VALUES (1, 1, 3, 'G-1', '2026-01-01', '2036-01-01', 3000, 50), (2, 2, 1, 'A-0', '2026-01-01', '2036-06-01', 900, 40);
INSERT INTO movimientos_inventario (lote_id, tipo_movimiento, cantidad, causa_ajuste, observaciones, empleado_id, fecha) VALUES (1, 'Ajuste_Entrada', 50, 'Saldo_Inicial', 'Conteo de apertura', 1, '2026-01-01 15:00'), (2, 'Ajuste_Entrada', 40, 'Saldo_Inicial', 'Conteo de apertura', 2, '2026-01-01 15:00');
CALL recibir_lote(3, 'A-1', NULL, '2036-02-01', 50, 3, @l);
CALL recibir_lote(3, 'A-2', NULL, '2036-03-01', 30, 3, @l);
CALL recibir_lote(4, 'J-1', NULL, NULL, 20, 3, @l);
CALL recibir_lote(5, 'J-9', NULL, NULL, 5, 3, @l);
CALL anular_compra(4, 1, 'Factura equivocada');
-- Ventas: 1 y 2 en borrador, 3 de contado con dos lotes, 4 a credito, 5 anulada
INSERT INTO ventas (id, sucursal_id, numero_factura, cliente_id, empleado_id, fecha) VALUES (1, 1, 'V-1', 1, 3, '2026-01-10 15:00'), (2, 2, 'V-1', 3, 4, '2026-01-10 15:00'), (3, 1, 'V-3', 3, 3, '2026-01-10 16:00'), (4, 1, 'V-4', 1, 3, '2026-01-10 17:00'), (5, 1, 'V-5', 2, 3, '2026-01-10 18:00');
INSERT INTO detalles_venta (id, venta_id, linea, producto_id, cantidad, precio_unitario, descuento, impuesto_porcentaje) VALUES (1, 1, 1, 1, 2, 1500, 100, 0), (2, 2, 1, 1, 1, 1600, 0, 0), (3, 3, 1, 1, 60, 1500, 0, 0), (4, 4, 1, 2, 4, 2800, 0, 19), (5, 5, 1, 2, 1, 2800, 0, 19);
INSERT INTO pagos (id, cliente_id, sucursal_id, empleado_id, metodo, valor, referencia, fecha) VALUES (1, 3, 1, 3, 'Efectivo', 90000, NULL, '2026-01-10 16:00'), (2, 1, 1, 3, 'Transferencia', 5000, 'TR-1', '2026-01-12 16:00');
INSERT INTO pago_ventas VALUES (1, 3, 90000);
CALL finalizar_venta(3);
CALL finalizar_venta(4);
INSERT INTO pago_ventas VALUES (2, 4, 5000);
CALL finalizar_venta(5);
CALL anular_venta(5, 1, 'Error de digitación');
-- Devoluciones: 1 y 2 pendientes, 3 aprobada
INSERT INTO devoluciones (id, venta_id, sucursal_id, numero, empleado_id, fecha, observaciones) VALUES (1, 3, 1, 'D-1', 3, '2026-01-11 15:00', 'Bolsa rota'), (2, 4, 1, 'D-2', 3, '2026-01-11 15:00', 'No le gustó'), (3, 3, 1, 'D-3', 3, '2026-01-11 16:00', 'Compró de más');
INSERT INTO detalles_devolucion (id, devolucion_id, venta_id, detalle_venta_id, cantidad_devuelta, monto_reintegrado, motivo, retorna_a_inventario) VALUES (1, 1, 3, 3, 1, 1500, 'Producto_Defectuoso', FALSE), (2, 2, 4, 4, 1, 3332, 'Cliente_No_Satisfecho', TRUE), (3, 3, 3, 3, 15, 22500, 'Error_Cantidad', TRUE);
CALL aprobar_devolucion(3);
INSERT INTO devoluciones_compra (id, compra_id, sucursal_id, numero, empleado_id, fecha, observaciones) VALUES (1, 3, 1, 'DP-1', 3, '2026-01-12 15:00', 'Empaque malo'), (2, 3, 1, 'DP-2', 3, '2026-01-12 15:00', 'Sobrante'), (3, 3, 1, 'DP-3', 3, '2026-01-12 16:00', 'Defectuoso');
INSERT INTO detalles_devolucion_compra (id, devolucion_compra_id, lote_id, cantidad_devuelta, monto_reintegrado, motivo) VALUES (1, 1, 5, 1, 2380, 'Producto_Defectuoso'), (2, 2, 4, 1, 1000, 'Otro'), (3, 3, 5, 2, 4760, 'Producto_Defectuoso');
CALL aprobar_devolucion_compra(3);
CALL trasladar_lote(4, 2, 5, 1, 'Faltaba en Sogamoso', @l);
CALL trasladar_lote(5, 2, 3, 1, 'Faltaba en Sogamoso', @l);
INSERT INTO movimientos_inventario (lote_id, tipo_movimiento, cantidad, causa_ajuste, observaciones, empleado_id, fecha) VALUES (1, 'Ajuste_Salida', 2, 'Daño', 'Botellas rotas', 1, '2026-01-15 15:00');
