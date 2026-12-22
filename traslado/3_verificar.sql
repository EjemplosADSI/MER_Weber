-- Se ejecuta en la base v3 con la v2 en weber, despues de 0002. Los conteos deben coincidir; las demas consultas, salir vacias o explicarse.
SELECT 'personas' AS tabla, (SELECT COUNT(*) FROM weber.personas) AS v2, (SELECT COUNT(*) FROM personas) AS v3
UNION ALL SELECT 'productos', (SELECT COUNT(*) FROM weber.productos), (SELECT COUNT(*) FROM productos)
UNION ALL SELECT 'compras y ventas', (SELECT COUNT(*) FROM weber.transacciones), (SELECT COUNT(*) FROM ventas) + (SELECT COUNT(*) FROM compras)
UNION ALL SELECT 'lineas', (SELECT COUNT(*) FROM weber.detalles_transaccion), (SELECT COUNT(*) FROM detalles_venta) + (SELECT COUNT(*) FROM detalles_compra)
UNION ALL SELECT 'devoluciones', (SELECT COUNT(*) FROM weber.devoluciones), (SELECT COUNT(*) FROM devoluciones) + (SELECT COUNT(*) FROM devoluciones_compra)
UNION ALL SELECT 'lotes', (SELECT COUNT(*) FROM weber.lotes_inventario), (SELECT COUNT(*) FROM lotes_inventario)
UNION ALL SELECT 'unidades en inventario', (SELECT SUM(cantidad_disponible) FROM weber.lotes_inventario), (SELECT SUM(cantidad_disponible) FROM lotes_inventario);
SELECT 'Total distinto por mas de 1 peso' AS revisar, t.id, t.total AS v2, COALESCE(v.total, c.total) AS v3 FROM weber.transacciones t LEFT JOIN v_ventas v ON v.venta_id = t.id AND t.tipo_transaccion = 'Venta' LEFT JOIN v_compras c ON c.compra_id = t.id AND t.tipo_transaccion = 'Compra' WHERE ABS(t.total - COALESCE(v.total, c.total)) > 1;
SELECT 'Saldo de cliente distinto' AS revisar, c.id, c.saldo_pendiente AS v2, COALESCE(SUM(v.saldo), 0) AS v3 FROM weber.clientes c LEFT JOIN v_ventas v ON v.cliente_id = c.id GROUP BY c.id, c.saldo_pendiente HAVING c.saldo_pendiente <> COALESCE(SUM(v.saldo), 0);
SELECT 'Kardex descuadrado' AS revisar, lote_id, cantidad_disponible, saldo_kardex FROM v_conciliacion_inventario;
SELECT 'Diferencia que traia la v2' AS revisar, lote_id, efecto, causa_ajuste FROM movimientos_inventario WHERE observaciones = 'Diferencia entre el saldo y el kardex de la version 2';
SELECT 'Sede sin administrador' AS revisar, id, nombre FROM sucursales WHERE administrador_id IS NULL;
SELECT 'Producto con IVA por completar' AS revisar, COUNT(*) AS cuantos FROM productos WHERE impuesto_porcentaje = 0;
SELECT 'Venta cuya salida de inventario no existia en la v2: su costo sale en 0' AS revisar, d.venta_id, d.id AS linea FROM detalles_venta d JOIN ventas v ON v.id = d.venta_id AND v.estado = 'Finalizada' WHERE NOT EXISTS (SELECT 1 FROM movimientos_inventario m WHERE m.detalle_venta_id = d.id);
