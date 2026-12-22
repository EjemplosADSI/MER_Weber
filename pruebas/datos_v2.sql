USE weber; SET NAMES utf8mb4;
INSERT INTO departamentos(id,nombre,codigo_dane,region) VALUES (1,'Antioquia','05','Eje Cafetero - Antioquia');
INSERT INTO municipios(id,nombre,departamento_id,codigo_dane) VALUES (1,'Medellín',1,'05001');
INSERT INTO empresas(id,nombre,nit) VALUES (1,'Weber prueba','900000001-1'),(2,'Proveedor prueba','900000002-2');
INSERT INTO sucursales(id,empresa_id,codigo,nombre,direccion,municipio_id,telefono,tipo) VALUES (1,1,'S1','Norte','x',1,'3001234567','Principal'),(2,1,'S2','Sur','x',1,'(604) 123 4567','Subsede');
INSERT INTO personas(id,tipo_documento,documento,nombres,apellidos) VALUES (1,'CC','1.050.001','Ana','Uno'),(2,'CC','1050002','Luis','Dos');
INSERT INTO empleados(id,persona_id,sucursal_id,codigo_empleado,fecha_contratacion) VALUES (1,1,1,'E1','2026-01-01');
INSERT INTO clientes(id,persona_id) VALUES (1,2);
INSERT INTO proveedores(id,empresa_proveedor_id) VALUES (1,2);
INSERT INTO productos(id,codigo,nombre) VALUES (1,'P1','Arroz'),(2,'P2','Jabon');
-- compra de 5 a $100 y 5 a $120; venta de 8 a $200: ingreso real 1600, costo real 5*100+3*120=860, utilidad 740
INSERT INTO transacciones(id,sucursal_id,numero_factura,tipo_transaccion,proveedor_id,empleado_id,fecha,total) VALUES (1,1,'C1','Compra',1,1,'2026-12-01',1100);
INSERT INTO detalles_transaccion(id,transaccion_id,producto_id,cantidad,precio_unitario,subtotal) VALUES (1,1,1,5,100,500),(2,1,1,5,120,600);
INSERT INTO lotes_inventario(id,sucursal_id,producto_id,detalle_transaccion_compra_id,numero_lote,fecha_vencimiento,costo_unitario,precio_venta_calculado,cantidad_inicial,cantidad_disponible,esta_agotado,estado) VALUES
 (1,1,1,1,'L1',CURDATE()+INTERVAL 20 DAY,100,200,5,0,1,'Agotado'),(2,1,1,2,'L2',CURDATE()+INTERVAL 60 DAY,120,200,5,2,0,'Disponible');
INSERT INTO transacciones(id,sucursal_id,numero_factura,tipo_transaccion,cliente_id,empleado_id,fecha,total) VALUES (2,1,'V1','Venta',1,1,'2026-12-10',1600);
INSERT INTO detalles_transaccion(id,transaccion_id,producto_id,cantidad,precio_unitario,subtotal) VALUES (3,2,1,8,200,1600);
INSERT INTO movimientos_inventario(sucursal_id,producto_id,lote_id,detalle_transaccion_id,tipo_movimiento,cantidad,costo_unitario,precio_unitario,fecha) VALUES
 (1,1,1,3,'Salida_Venta',5,100,200,'2026-12-10'),(1,1,2,3,'Salida_Venta',3,120,200,'2026-12-10');
-- jabon: lote sin vencimiento (nuevo), vencido, por vencer, en cuarentena
INSERT INTO lotes_inventario(id,sucursal_id,producto_id,numero_lote,fecha_vencimiento,costo_unitario,precio_venta_calculado,cantidad_inicial,cantidad_disponible,estado,creado_en) VALUES
 (3,1,2,'NUEVO-SIN-FECHA',NULL,10,20,10,10,'Disponible',NOW()),(4,1,2,'VENCIDO',CURDATE()-INTERVAL 5 DAY,10,20,10,10,'Disponible',NOW()-INTERVAL 90 DAY),
 (5,1,2,'POR-VENCER',CURDATE()+INTERVAL 5 DAY,10,20,10,10,'Disponible',NOW()-INTERVAL 60 DAY),(6,1,2,'CUARENTENA',CURDATE()+INTERVAL 90 DAY,10,20,10,10,'Cuarentena',NOW()-INTERVAL 30 DAY);

-- Casos dificiles: cuenta, sede con administrador, venta a credito con IVA y descuento general, devolucion, ajuste sin signo, foto, subcategoria, venta borrada
INSERT INTO usuarios(id,email,password_hash,nombre,rol) VALUES (1,'ana@w.test','h','Ana','Administrador'),(2,'aud@w.test','h','Luis','Auditor');
UPDATE personas SET usuario_id=id; UPDATE personas SET foto_url='fotos/ana.JPG' WHERE id=1; INSERT INTO usuario_sucursal VALUES (1,1,1,NOW());
INSERT INTO categorias(id,nombre,categoria_padre_id) VALUES (1,'Granos',NULL),(2,'Alimentos',NULL); UPDATE categorias SET categoria_padre_id=2 WHERE id=1; INSERT INTO producto_categoria VALUES (1,1,1,0),(1,2,0,0);
INSERT INTO archivos(uuid,model,model_id,nombre_original,nombre_archivo,ruta_archivo,extension) VALUES (UUID(),'productos',1,'a.png','a','p/a.png','.PNG');
INSERT INTO transacciones(id,sucursal_id,numero_factura,tipo_transaccion,cliente_id,empleado_id,fecha,valor_base,descuento,impuestos,total,metodo_pago) VALUES (3,1,'V2','Venta',1,1,'2026-12-11 20:00',400,40,68.40,428.40,'Credito'),(4,1,'V3','Venta',1,1,'2026-12-11',200,0,0,200,'Mixto');
UPDATE transacciones SET eliminado_en=NOW() WHERE id=4;
INSERT INTO detalles_transaccion(id,transaccion_id,producto_id,cantidad,precio_unitario,descuento,subtotal) VALUES (4,3,1,1,133.33,0,133.33),(5,3,1,2,133.34,0,266.67),(6,4,1,1,200,0,200);
UPDATE detalles_transaccion SET subtotal=266.67, precio_unitario=133.34 WHERE id=5; UPDATE clientes SET saldo_pendiente=428.40, estado='Moroso';
INSERT INTO devoluciones(id,sucursal_id,transaccion_id,numero,fecha,tipo_devolucion,observaciones,empleado_id) VALUES (1,1,2,'D1','2026-12-12','Venta','x',1);
INSERT INTO detalles_devolucion(devolucion_id,detalle_transaccion_id,producto_id,lote_id,cantidad_devuelta,monto_reintegrado,motivo) VALUES (1,3,1,2,1,200,'Otro');
INSERT INTO movimientos_inventario(sucursal_id,producto_id,lote_id,tipo_movimiento,cantidad,costo_unitario,fecha) VALUES (1,1,2,'Ajuste_Inventario',1,120,NOW());
