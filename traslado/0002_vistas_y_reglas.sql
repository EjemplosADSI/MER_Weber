-- ===== Vistas =====
CREATE SQL SECURITY INVOKER VIEW v_empresa AS
SELECT e.razon_social, e.nit, e.telefono, e.email, s.id AS sede_principal_id, s.nombre AS sede_principal, s.direccion, m.nombre AS municipio, d.nombre AS departamento,
       g.id AS gerente_id, CONCAT(p.nombres, ' ', p.apellidos) AS gerente
FROM datos_empresa e
LEFT JOIN sucursales s ON s.marca_principal = 1
LEFT JOIN municipios m ON m.id = s.municipio_id
LEFT JOIN departamentos d ON d.id = m.departamento_id
LEFT JOIN empleados g ON g.id = s.administrador_id
LEFT JOIN personas p ON p.id = g.persona_id;

CREATE SQL SECURITY INVOKER VIEW v_sucursales AS
SELECT s.id AS sucursal_id, s.codigo, s.nombre, s.tipo, s.estado, s.direccion, s.telefono, m.nombre AS municipio, d.nombre AS departamento,
       CONCAT(p.nombres, ' ', p.apellidos) AS administrador
FROM sucursales s
JOIN municipios m ON m.id = s.municipio_id
JOIN departamentos d ON d.id = m.departamento_id
LEFT JOIN empleados a ON a.id = s.administrador_id
LEFT JOIN personas p ON p.id = a.persona_id;

-- Total, pagado y saldo de cada venta: nada de esto se guarda, asi no se puede contradecir
CREATE SQL SECURITY INVOKER VIEW v_ventas AS
SELECT v.id AS venta_id, v.sucursal_id, v.numero_factura, v.fecha, v.estado, v.cliente_id, v.empleado_id,
       COALESCE(t.descuento, 0) AS descuento, COALESCE(t.base, 0) AS base, COALESCE(t.impuesto, 0) AS impuesto, COALESCE(t.base + t.impuesto, 0) AS total,
       COALESCE(a.pagado, 0) AS pagado,
       IF(v.estado = 'Finalizada', COALESCE(t.base + t.impuesto, 0) - COALESCE(a.pagado, 0) - COALESCE(r.abonado, 0), 0) AS saldo
FROM ventas v
LEFT JOIN LATERAL (SELECT SUM(l.descuento) AS descuento, SUM(l.subtotal) AS base, SUM(l.impuesto) AS impuesto FROM detalles_venta l WHERE l.venta_id = v.id) t ON TRUE
LEFT JOIN LATERAL (SELECT SUM(pv.valor) AS pagado FROM pago_ventas pv JOIN pagos g ON g.id = pv.pago_id WHERE pv.venta_id = v.id AND g.anulado_en IS NULL) a ON TRUE
LEFT JOIN LATERAL (SELECT SUM(dd.monto_reintegrado) AS abonado FROM devoluciones dv JOIN detalles_devolucion dd ON dd.devolucion_id = dv.id
                   WHERE dv.venta_id = v.id AND dv.estado = 'Aprobada' AND dv.forma_reintegro = 'Abono_Deuda') r ON TRUE;

-- Facturado contra recibido: lo pendiente es lo que el proveedor cobro y no llego
CREATE SQL SECURITY INVOKER VIEW v_compras AS
SELECT c.id AS compra_id, c.sucursal_id, c.numero_factura, c.fecha, c.estado, c.proveedor_id, c.pedido_id, COALESCE(t.base + t.impuesto, 0) AS total,
       COALESCE(t.facturado, 0) AS unidades_facturadas, COALESCE(x.recibido, 0) AS unidades_recibidas, COALESCE(t.facturado, 0) - COALESCE(x.recibido, 0) AS unidades_pendientes
FROM compras c
LEFT JOIN LATERAL (SELECT SUM(l.subtotal) AS base, SUM(l.impuesto) AS impuesto, SUM(l.cantidad) AS facturado FROM detalles_compra l WHERE l.compra_id = c.id) t ON TRUE
LEFT JOIN LATERAL (SELECT SUM(i.cantidad_inicial) AS recibido FROM detalles_compra l JOIN lotes_inventario i ON i.detalle_compra_id = l.id WHERE l.compra_id = c.id) x ON TRUE;

-- Orden de despacho: primero lo que vence primero (FEFO). Lo que no vence va al final y lo vencido no aparece
CREATE SQL SECURITY INVOKER VIEW v_despacho_lotes AS
SELECT l.sucursal_id, l.producto_id, ROW_NUMBER() OVER (PARTITION BY l.sucursal_id, l.producto_id ORDER BY l.fecha_vencimiento IS NULL, l.fecha_vencimiento, l.creado_en, l.id) AS turno,
       l.id AS lote_id, l.numero_lote, l.cantidad_disponible, l.costo_unitario, l.fecha_vencimiento,
       DATEDIFF(l.fecha_vencimiento, DATE(UTC_TIMESTAMP() - INTERVAL 5 HOUR)) AS dias_para_vencer,
       IF(l.fecha_vencimiento <= DATE(UTC_TIMESTAMP() - INTERVAL 5 HOUR) + INTERVAL 30 DAY, 'Próximo a Vencer', 'Normal') AS estado_vencimiento
FROM lotes_inventario l
WHERE l.estado = 'Disponible' AND l.cantidad_disponible > 0
  AND (l.fecha_vencimiento IS NULL OR l.fecha_vencimiento >= DATE(UTC_TIMESTAMP() - INTERVAL 5 HOUR));

CREATE SQL SECURITY INVOKER VIEW v_inventario_sucursal AS
SELECT ps.sucursal_id, s.nombre AS nombre_sucursal, ps.producto_id, p.codigo, p.nombre AS nombre_producto, ps.precio_venta, ps.stock_minimo, ps.stock_maximo,
       COALESCE(x.vendible, 0) AS stock_vendible, COALESCE(x.vencido, 0) AS stock_vencido, COALESCE(x.cuarentena, 0) AS stock_cuarentena,
       CASE WHEN COALESCE(x.vendible, 0) = 0 THEN 'Agotado' WHEN x.vendible <= ps.stock_minimo THEN 'Stock Bajo'
            WHEN x.vendible > ps.stock_maximo THEN 'Sobre Máximo' ELSE 'Normal' END AS estado_stock
FROM producto_sucursal ps
JOIN sucursales s ON s.id = ps.sucursal_id
JOIN productos p ON p.id = ps.producto_id
LEFT JOIN LATERAL (
    SELECT SUM(IF(l.estado = 'Disponible' AND (l.fecha_vencimiento IS NULL OR l.fecha_vencimiento >= DATE(UTC_TIMESTAMP() - INTERVAL 5 HOUR)), l.cantidad_disponible, 0)) AS vendible,
           SUM(IF(l.estado = 'Disponible' AND l.fecha_vencimiento < DATE(UTC_TIMESTAMP() - INTERVAL 5 HOUR), l.cantidad_disponible, 0)) AS vencido,
           SUM(IF(l.estado = 'Cuarentena', l.cantidad_disponible, 0)) AS cuarentena
    FROM lotes_inventario l WHERE l.sucursal_id = ps.sucursal_id AND l.producto_id = ps.producto_id) x ON TRUE
WHERE ps.estado = 'Activo' AND p.estado = 'Activo' AND s.estado = 'Activo';

-- Una fila por linea vendida, sin IVA y descontando devoluciones. El costo se suma antes de unir: asi varios lotes no repiten el ingreso
CREATE SQL SECURITY INVOKER VIEW v_rentabilidad_lineas AS
SELECT v.id AS venta_id, v.sucursal_id, v.fecha, d.producto_id, d.cantidad AS unidades_vendidas, COALESCE(r.unidades, 0) AS unidades_devueltas,
       d.subtotal - COALESCE(ROUND(r.monto * d.subtotal / NULLIF(d.subtotal + d.impuesto, 0), 2), 0) AS ingreso,
       COALESCE(k.costo, 0) - COALESCE(q.costo, 0) AS costo
FROM ventas v
JOIN detalles_venta d ON d.venta_id = v.id
LEFT JOIN LATERAL (SELECT SUM(m.cantidad * l.costo_unitario) AS costo FROM movimientos_inventario m JOIN lotes_inventario l ON l.id = m.lote_id
                   WHERE m.detalle_venta_id = d.id AND m.tipo_movimiento = 'Salida_Venta') k ON TRUE
LEFT JOIN LATERAL (SELECT SUM(dd.cantidad_devuelta) AS unidades, SUM(dd.monto_reintegrado) AS monto FROM detalles_devolucion dd JOIN devoluciones dv ON dv.id = dd.devolucion_id
                   WHERE dd.detalle_venta_id = d.id AND dv.estado = 'Aprobada') r ON TRUE
LEFT JOIN LATERAL (SELECT SUM(m.cantidad * l.costo_unitario) AS costo FROM detalles_devolucion dd JOIN movimientos_inventario m ON m.detalle_devolucion_id = dd.id
                   JOIN lotes_inventario l ON l.id = m.lote_id WHERE dd.detalle_venta_id = d.id) q ON TRUE
WHERE v.estado = 'Finalizada';

CREATE SQL SECURITY INVOKER VIEW v_rentabilidad_productos AS
SELECT r.sucursal_id, s.nombre AS nombre_sucursal, r.producto_id, p.codigo, p.nombre AS nombre_producto, COUNT(DISTINCT r.venta_id) AS total_ventas,
       SUM(r.unidades_vendidas) AS unidades_vendidas, SUM(r.unidades_devueltas) AS unidades_devueltas, SUM(r.ingreso) AS ingresos_totales, SUM(r.costo) AS costos_totales,
       SUM(r.ingreso - r.costo) AS utilidad_bruta
FROM v_rentabilidad_lineas r
JOIN sucursales s ON s.id = r.sucursal_id
JOIN productos p ON p.id = r.producto_id
GROUP BY r.sucursal_id, s.nombre, r.producto_id, p.codigo, p.nombre;

CREATE SQL SECURITY INVOKER VIEW v_todas_transacciones AS
SELECT 'Venta' AS tipo_transaccion, v.venta_id AS id, v.numero_factura, v.sucursal_id, s.nombre AS nombre_sucursal, v.fecha, v.total, v.estado,
       CONCAT(ep.nombres, ' ', ep.apellidos) AS empleado_nombre, COALESCE(CONCAT(cp.nombres, ' ', cp.apellidos), ce.nombre) AS tercero_nombre
FROM v_ventas v
JOIN sucursales s ON s.id = v.sucursal_id
JOIN empleados e ON e.id = v.empleado_id
JOIN personas ep ON ep.id = e.persona_id
JOIN clientes c ON c.id = v.cliente_id
LEFT JOIN personas cp ON cp.id = c.persona_id
LEFT JOIN empresas ce ON ce.id = c.empresa_id
UNION ALL
SELECT 'Compra', c.compra_id, c.numero_factura, c.sucursal_id, s.nombre, c.fecha, c.total, c.estado,
       CONCAT(ep.nombres, ' ', ep.apellidos), COALESCE(CONCAT(pp.nombres, ' ', pp.apellidos), pe.nombre)
FROM v_compras c
JOIN compras o ON o.id = c.compra_id
JOIN sucursales s ON s.id = c.sucursal_id
JOIN empleados e ON e.id = o.empleado_id
JOIN personas ep ON ep.id = e.persona_id
JOIN proveedores p ON p.id = c.proveedor_id
LEFT JOIN personas pp ON pp.id = p.persona_id
LEFT JOIN empresas pe ON pe.id = p.empresa_id;

-- Debe estar siempre vacia
CREATE SQL SECURITY INVOKER VIEW v_conciliacion_inventario AS
SELECT l.id AS lote_id, l.cantidad_disponible, COALESCE(SUM(m.efecto), 0) AS saldo_kardex
FROM lotes_inventario l LEFT JOIN movimientos_inventario m ON m.lote_id = l.id
GROUP BY l.id, l.cantidad_disponible HAVING l.cantidad_disponible <> COALESCE(SUM(m.efecto), 0);

-- ===== Reglas que cruzan filas =====
-- Las sumas usan FOR SHARE: leen lo ultimo confirmado aunque la transaccion haya empezado antes.
DELIMITER //
CREATE TRIGGER tg_categorias_insertar BEFORE INSERT ON categorias FOR EACH ROW
BEGIN
    IF NEW.categoria_padre_id = NEW.id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una categoria no puede contenerse a si misma';
    END IF;
END//
CREATE TRIGGER tg_categorias_mover BEFORE UPDATE ON categorias FOR EACH ROW
BEGIN
    IF NEW.categoria_padre_id IS NOT NULL AND NOT (NEW.categoria_padre_id <=> OLD.categoria_padre_id) THEN
        IF EXISTS (WITH RECURSIVE sube (id, padre) AS (
                       SELECT c.id, c.categoria_padre_id FROM categorias c WHERE c.id = NEW.categoria_padre_id
                       UNION DISTINCT SELECT c.id, c.categoria_padre_id FROM categorias c JOIN sube s ON c.id = s.padre)
                   SELECT 1 FROM sube WHERE id = OLD.id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una categoria no puede quedar dentro de si misma ni de sus subcategorias';
        END IF;
    END IF;
END//

CREATE TRIGGER tg_pedidos_autorizar BEFORE INSERT ON pedidos FOR EACH ROW
BEGIN
    IF NEW.administrador_id IS NOT NULL AND NEW.sucursal_id IS NOT NULL
       AND EXISTS (SELECT 1 FROM empleados e WHERE e.id = NEW.administrador_id)
       AND NOT EXISTS (SELECT 1 FROM sucursales s WHERE s.administrador_id = NEW.administrador_id AND (s.id = NEW.sucursal_id OR s.marca_principal = 1)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo el administrador de la sede o el gerente hace pedidos';
    END IF;
END//

-- Documentos: las lineas solo cambian mientras el documento esta en Borrador
CREATE TRIGGER tg_detalles_compra_insertar BEFORE INSERT ON detalles_compra FOR EACH ROW
BEGIN
    IF (SELECT c.estado FROM compras c WHERE c.id = NEW.compra_id FOR SHARE) <> 'Borrador' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La compra ya se finalizo: sus lineas no cambian';
    END IF;
END//
CREATE TRIGGER tg_detalles_compra_cambiar BEFORE UPDATE ON detalles_compra FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM compras c WHERE c.id IN (OLD.compra_id, NEW.compra_id) AND c.estado <> 'Borrador' FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La compra ya se finalizo: sus lineas no cambian';
    END IF;
END//
CREATE TRIGGER tg_detalles_compra_borrar BEFORE DELETE ON detalles_compra FOR EACH ROW
BEGIN
    IF (SELECT c.estado FROM compras c WHERE c.id = OLD.compra_id FOR SHARE) <> 'Borrador' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La compra ya se finalizo: se anula, no se borra';
    END IF;
END//
CREATE TRIGGER tg_compras_nacer BEFORE INSERT ON compras FOR EACH ROW
BEGIN
    IF NEW.estado <> 'Borrador' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una compra empieza en Borrador';
    END IF;
END//
CREATE TRIGGER tg_compras_cambiar BEFORE UPDATE ON compras FOR EACH ROW
BEGIN
    IF OLD.estado = 'Borrador' AND NEW.estado = 'Finalizada' THEN
        IF NOT EXISTS (SELECT 1 FROM detalles_compra d WHERE d.compra_id = NEW.id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La compra no tiene lineas';
        END IF;
    ELSEIF OLD.estado = 'Finalizada' AND NEW.estado = 'Anulada' THEN
        IF NOT (NEW.sucursal_id = OLD.sucursal_id AND NEW.proveedor_id = OLD.proveedor_id AND NEW.numero_factura = OLD.numero_factura AND NEW.fecha = OLD.fecha
                AND NEW.empleado_id = OLD.empleado_id AND NEW.pedido_id <=> OLD.pedido_id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Al anular no se cambian los datos de la compra';
        END IF;
        IF EXISTS (SELECT 1 FROM detalles_compra d JOIN lotes_inventario l ON l.detalle_compra_id = d.id WHERE d.compra_id = NEW.id
                   AND NOT EXISTS (SELECT 1 FROM movimientos_inventario m WHERE m.lote_id = l.id AND m.tipo_movimiento = 'Anulacion_Compra')) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Use anular_compra: primero debe salir del inventario lo que entro';
        END IF;
    ELSEIF OLD.estado <> 'Borrador' OR NEW.estado <> OLD.estado THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una compra finalizada o anulada no se modifica';
    END IF;
END//

CREATE TRIGGER tg_detalles_venta_insertar BEFORE INSERT ON detalles_venta FOR EACH ROW
BEGIN
    IF (SELECT v.estado FROM ventas v WHERE v.id = NEW.venta_id FOR SHARE) <> 'Borrador' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La venta ya se finalizo: sus lineas no cambian';
    END IF;
END//
CREATE TRIGGER tg_detalles_venta_cambiar BEFORE UPDATE ON detalles_venta FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM ventas v WHERE v.id IN (OLD.venta_id, NEW.venta_id) AND v.estado <> 'Borrador' FOR SHARE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La venta ya se finalizo: sus lineas no cambian';
    END IF;
END//
CREATE TRIGGER tg_detalles_venta_borrar BEFORE DELETE ON detalles_venta FOR EACH ROW
BEGIN
    IF (SELECT v.estado FROM ventas v WHERE v.id = OLD.venta_id FOR SHARE) <> 'Borrador' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La venta ya se finalizo: se anula, no se borra';
    END IF;
END//
CREATE TRIGGER tg_ventas_nacer BEFORE INSERT ON ventas FOR EACH ROW
BEGIN
    IF NEW.estado <> 'Borrador' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una venta empieza en Borrador';
    END IF;
END//
CREATE TRIGGER tg_ventas_cambiar BEFORE UPDATE ON ventas FOR EACH ROW
BEGIN
    DECLARE v_total, v_pagado, v_deuda, v_abonos, v_devuelto, v_cupo DECIMAL(17,2);
    DECLARE v_lineas INT;
    DECLARE v_cliente VARCHAR(20);
    IF OLD.estado = 'Borrador' AND NEW.estado = 'Finalizada' THEN
        SELECT COUNT(*), COALESCE(SUM(d.subtotal + d.impuesto), 0) INTO v_lineas, v_total FROM detalles_venta d WHERE d.venta_id = NEW.id FOR SHARE;
        IF v_lineas = 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La venta no tiene lineas';
        END IF;
        IF EXISTS (SELECT 1 FROM detalles_venta d WHERE d.venta_id = NEW.id AND d.cantidad <>
                   (SELECT COALESCE(SUM(m.cantidad), 0) FROM movimientos_inventario m WHERE m.detalle_venta_id = d.id AND m.tipo_movimiento = 'Salida_Venta') FOR SHARE) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Use finalizar_venta: lo vendido debe salir completo del inventario';
        END IF;
        SELECT COALESCE(SUM(a.valor), 0) INTO v_pagado FROM pago_ventas a JOIN pagos p ON p.id = a.pago_id WHERE a.venta_id = NEW.id AND p.anulado_en IS NULL FOR SHARE;
        IF v_pagado > v_total THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La venta tiene pagos por mas de su total';
        END IF;
        IF v_pagado < v_total THEN          -- lo que no se paga va a credito
            SELECT c.limite_credito, c.estado INTO v_cupo, v_cliente FROM clientes c WHERE c.id = NEW.cliente_id FOR UPDATE;
            SELECT COALESCE(SUM(d.subtotal + d.impuesto), 0) INTO v_deuda FROM ventas v JOIN detalles_venta d ON d.venta_id = v.id
                WHERE v.cliente_id = NEW.cliente_id AND v.estado = 'Finalizada' FOR SHARE;
            SELECT COALESCE(SUM(a.valor), 0) INTO v_abonos FROM ventas v JOIN pago_ventas a ON a.venta_id = v.id JOIN pagos p ON p.id = a.pago_id
                WHERE v.cliente_id = NEW.cliente_id AND v.estado = 'Finalizada' AND p.anulado_en IS NULL FOR SHARE;
            SELECT COALESCE(SUM(dd.monto_reintegrado), 0) INTO v_devuelto FROM ventas v JOIN devoluciones dv ON dv.venta_id = v.id JOIN detalles_devolucion dd ON dd.devolucion_id = dv.id
                WHERE v.cliente_id = NEW.cliente_id AND v.estado = 'Finalizada' AND dv.estado = 'Aprobada' AND dv.forma_reintegro = 'Abono_Deuda' FOR SHARE;
            IF v_cliente <> 'Activo' OR v_deuda - v_abonos - v_devuelto + v_total - v_pagado > v_cupo THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Falta pagar y el cliente no tiene cupo de credito suficiente';
            END IF;
        END IF;
    ELSEIF OLD.estado = 'Finalizada' AND NEW.estado = 'Anulada' THEN
        IF NOT (NEW.sucursal_id = OLD.sucursal_id AND NEW.cliente_id = OLD.cliente_id AND NEW.numero_factura = OLD.numero_factura AND NEW.fecha = OLD.fecha AND NEW.empleado_id = OLD.empleado_id) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Al anular no se cambian los datos de la venta';
        END IF;
        IF EXISTS (SELECT 1 FROM devoluciones d WHERE d.venta_id = NEW.id AND d.estado <> 'Rechazada' FOR SHARE) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La venta tiene devoluciones: devuelva el resto en vez de anular';
        END IF;
        IF EXISTS (SELECT 1 FROM detalles_venta d JOIN movimientos_inventario m ON m.detalle_venta_id = d.id WHERE d.venta_id = NEW.id GROUP BY m.lote_id, d.id HAVING SUM(m.efecto) <> 0) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Use anular_venta: primero debe volver al inventario lo que salio';
        END IF;
    ELSEIF OLD.estado <> 'Borrador' OR NEW.estado <> OLD.estado THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una venta finalizada o anulada no se modifica';
    END IF;
END//

-- Pagos
CREATE TRIGGER tg_pagos_cambiar BEFORE UPDATE ON pagos FOR EACH ROW
BEGIN
    IF OLD.anulado_en IS NOT NULL OR NOT (NEW.cliente_id = OLD.cliente_id AND NEW.sucursal_id = OLD.sucursal_id AND NEW.empleado_id = OLD.empleado_id
            AND NEW.metodo = OLD.metodo AND NEW.valor = OLD.valor AND NEW.referencia <=> OLD.referencia AND NEW.fecha = OLD.fecha) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un pago no se edita: se anula y se registra otro';
    END IF;
END//
CREATE TRIGGER tg_pago_ventas_aplicar BEFORE INSERT ON pago_ventas FOR EACH ROW
BEGIN
    DECLARE v_pago, v_total, v_usado, v_cubierto, v_devuelto DECIMAL(17,2);
    DECLARE v_paga, v_compra BIGINT UNSIGNED;
    DECLARE v_estado VARCHAR(20);
    DECLARE v_anulado DATETIME;
    SELECT p.valor, p.cliente_id, p.anulado_en INTO v_pago, v_paga, v_anulado FROM pagos p WHERE p.id = NEW.pago_id FOR UPDATE;
    SELECT v.cliente_id, v.estado INTO v_compra, v_estado FROM ventas v WHERE v.id = NEW.venta_id FOR UPDATE;
    IF v_paga <> v_compra OR v_estado = 'Anulada' OR v_anulado IS NOT NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pago y la venta deben ser del mismo cliente y estar vigentes';
    END IF;
    SELECT COALESCE(SUM(a.valor), 0) INTO v_usado FROM pago_ventas a JOIN ventas v ON v.id = a.venta_id WHERE a.pago_id = NEW.pago_id AND v.estado <> 'Anulada' FOR SHARE;
    SELECT COALESCE(SUM(a.valor), 0) INTO v_cubierto FROM pago_ventas a JOIN pagos p ON p.id = a.pago_id WHERE a.venta_id = NEW.venta_id AND p.anulado_en IS NULL FOR SHARE;
    SELECT COALESCE(SUM(d.subtotal + d.impuesto), 0) INTO v_total FROM detalles_venta d WHERE d.venta_id = NEW.venta_id FOR SHARE;
    SELECT COALESCE(SUM(dd.monto_reintegrado), 0) INTO v_devuelto FROM devoluciones dv JOIN detalles_devolucion dd ON dd.devolucion_id = dv.id
        WHERE dv.venta_id = NEW.venta_id AND dv.estado = 'Aprobada' AND dv.forma_reintegro = 'Abono_Deuda' FOR SHARE;
    -- Si falta el pago o la venta, responde la clave foranea con un mensaje mas claro
    IF v_paga IS NOT NULL AND v_compra IS NOT NULL AND (v_usado + NEW.valor > v_pago OR v_cubierto + v_devuelto + NEW.valor > v_total) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Se aplica mas de lo recibido o mas de lo que se debe';
    END IF;
END//
CREATE TRIGGER tg_pago_ventas_cambiar BEFORE UPDATE ON pago_ventas FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La aplicacion de un pago no se edita: se anula el pago';
END//

-- Devoluciones de clientes
CREATE TRIGGER tg_devoluciones_nacer BEFORE INSERT ON devoluciones FOR EACH ROW
BEGIN
    IF NEW.estado <> 'Pendiente' OR (SELECT v.estado FROM ventas v WHERE v.id = NEW.venta_id FOR SHARE) <> 'Finalizada' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una devolucion empieza Pendiente y sobre una venta finalizada';
    END IF;
END//
CREATE TRIGGER tg_devoluciones_cambiar BEFORE UPDATE ON devoluciones FOR EACH ROW
BEGIN
    DECLARE v_monto, v_saldo DECIMAL(17,2);
    DECLARE v_lineas INT;
    IF OLD.estado <> 'Pendiente' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una devolucion aprobada o rechazada no se modifica';
    END IF;
    IF NEW.estado = 'Aprobada' THEN
        SELECT COUNT(*), SUM(d.monto_reintegrado) INTO v_lineas, v_monto FROM detalles_devolucion d WHERE d.devolucion_id = NEW.id;
        IF v_lineas = 0 OR EXISTS (SELECT 1 FROM detalles_devolucion d WHERE d.devolucion_id = NEW.id AND IF(d.retorna_a_inventario, d.cantidad_devuelta, 0) <>
                (SELECT COALESCE(SUM(m.cantidad), 0) FROM movimientos_inventario m WHERE m.detalle_devolucion_id = d.id)) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Use aprobar_devolucion: lo que retorna debe entrar al inventario';
        END IF;
        IF NEW.forma_reintegro = 'Abono_Deuda' THEN
            SELECT x.saldo INTO v_saldo FROM v_ventas x WHERE x.venta_id = NEW.venta_id;
            IF v_monto > v_saldo THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El abono supera lo que se debe por esa venta';
            END IF;
        END IF;
    END IF;
END//
CREATE TRIGGER tg_detalles_devolucion_insertar BEFORE INSERT ON detalles_devolucion FOR EACH ROW
BEGIN
    DECLARE v_vendida, v_devuelta DECIMAL(12,3);
    DECLARE v_cobrado, v_reintegrado DECIMAL(17,2);
    SELECT d.cantidad, d.subtotal + d.impuesto INTO v_vendida, v_cobrado FROM detalles_venta d WHERE d.id = NEW.detalle_venta_id FOR UPDATE;
    SELECT COALESCE(SUM(x.cantidad_devuelta), 0), COALESCE(SUM(x.monto_reintegrado), 0) INTO v_devuelta, v_reintegrado
        FROM detalles_devolucion x JOIN devoluciones dv ON dv.id = x.devolucion_id WHERE x.detalle_venta_id = NEW.detalle_venta_id AND dv.estado <> 'Rechazada' FOR SHARE;
    IF v_devuelta + NEW.cantidad_devuelta > v_vendida OR v_reintegrado + NEW.monto_reintegrado > ROUND(v_cobrado * (v_devuelta + NEW.cantidad_devuelta) / v_vendida, 2) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede devolver mas unidades ni mas dinero de lo vendido';
    END IF;
    IF (SELECT dv.estado FROM devoluciones dv WHERE dv.id = NEW.devolucion_id FOR SHARE) <> 'Pendiente' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La devolucion ya se resolvio';
    END IF;
END//
CREATE TRIGGER tg_detalles_devolucion_cambiar BEFORE UPDATE ON detalles_devolucion FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La linea devuelta no se edita: se borra mientras esta pendiente y se crea otra';
END//
CREATE TRIGGER tg_detalles_devolucion_borrar BEFORE DELETE ON detalles_devolucion FOR EACH ROW
BEGIN
    IF (SELECT dv.estado FROM devoluciones dv WHERE dv.id = OLD.devolucion_id FOR SHARE) <> 'Pendiente' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La devolucion ya se resolvio';
    END IF;
END//

-- Devoluciones al proveedor
CREATE TRIGGER tg_devoluciones_compra_nacer BEFORE INSERT ON devoluciones_compra FOR EACH ROW
BEGIN
    IF NEW.estado <> 'Pendiente' OR (SELECT c.estado FROM compras c WHERE c.id = NEW.compra_id FOR SHARE) <> 'Finalizada' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una devolucion empieza Pendiente y sobre una compra finalizada';
    END IF;
END//
CREATE TRIGGER tg_devoluciones_compra_cambiar BEFORE UPDATE ON devoluciones_compra FOR EACH ROW
BEGIN
    IF OLD.estado <> 'Pendiente' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una devolucion aprobada o rechazada no se modifica';
    END IF;
    IF NEW.estado = 'Aprobada' AND (NOT EXISTS (SELECT 1 FROM detalles_devolucion_compra d WHERE d.devolucion_compra_id = NEW.id)
            OR EXISTS (SELECT 1 FROM detalles_devolucion_compra d WHERE d.devolucion_compra_id = NEW.id AND d.cantidad_devuelta <>
                (SELECT COALESCE(SUM(m.cantidad), 0) FROM movimientos_inventario m WHERE m.detalle_devolucion_compra_id = d.id))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Use aprobar_devolucion_compra: lo devuelto debe salir del inventario';
    END IF;
END//
CREATE TRIGGER tg_detalles_devolucion_compra_insertar BEFORE INSERT ON detalles_devolucion_compra FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM devoluciones_compra dc WHERE dc.id = NEW.devolucion_compra_id) AND EXISTS (SELECT 1 FROM lotes_inventario l WHERE l.id = NEW.lote_id)
       AND NOT EXISTS (SELECT 1 FROM devoluciones_compra dc JOIN detalles_compra d ON d.compra_id = dc.compra_id JOIN lotes_inventario l ON l.detalle_compra_id = d.id
                       WHERE dc.id = NEW.devolucion_compra_id AND dc.estado = 'Pendiente' AND l.id = NEW.lote_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El lote no viene de esa compra o la devolucion ya se resolvio';
    END IF;
END//
CREATE TRIGGER tg_detalles_devolucion_compra_cambiar BEFORE UPDATE ON detalles_devolucion_compra FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La linea devuelta no se edita: se borra mientras esta pendiente y se crea otra';
END//
CREATE TRIGGER tg_detalles_devolucion_compra_borrar BEFORE DELETE ON detalles_devolucion_compra FOR EACH ROW
BEGIN
    IF (SELECT dc.estado FROM devoluciones_compra dc WHERE dc.id = OLD.devolucion_compra_id FOR SHARE) <> 'Pendiente' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La devolucion ya se resolvio';
    END IF;
END//

-- Inventario
CREATE TRIGGER tg_lotes_recibir BEFORE INSERT ON lotes_inventario FOR EACH ROW
BEGIN
    DECLARE v_producto, v_sucursal BIGINT UNSIGNED;
    DECLARE v_estado VARCHAR(20);
    DECLARE v_facturada, v_recibida DECIMAL(12,3);
    SET NEW.cantidad_disponible = 0;            -- el saldo lo ponen los movimientos
    IF NEW.detalle_compra_id IS NOT NULL THEN
        SELECT d.producto_id, c.sucursal_id, c.estado, d.cantidad INTO v_producto, v_sucursal, v_estado, v_facturada
            FROM detalles_compra d JOIN compras c ON c.id = d.compra_id WHERE d.id = NEW.detalle_compra_id FOR UPDATE;
        SELECT COALESCE(SUM(l.cantidad_inicial), 0) INTO v_recibida FROM lotes_inventario l WHERE l.detalle_compra_id = NEW.detalle_compra_id FOR SHARE;
        IF v_producto <> NEW.producto_id OR v_sucursal <> NEW.sucursal_id OR v_estado <> 'Finalizada' OR v_recibida + NEW.cantidad_inicial > v_facturada THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El lote no corresponde a la compra: otra sede, otro producto, sin finalizar o mas de lo facturado';
        END IF;
    END IF;
END//
CREATE TRIGGER tg_lotes_cambiar BEFORE UPDATE ON lotes_inventario FOR EACH ROW
BEGIN
    DECLARE v_kardex DECIMAL(14,3);
    DECLARE v_hay INT;
    SELECT COALESCE(SUM(m.efecto), 0), COUNT(*) INTO v_kardex, v_hay FROM movimientos_inventario m WHERE m.lote_id = OLD.id FOR SHARE;
    IF NEW.cantidad_disponible <> v_kardex THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El saldo del lote solo cambia registrando un movimiento';
    END IF;
    IF v_hay > 0 AND (NEW.producto_id <> OLD.producto_id OR NEW.sucursal_id <> OLD.sucursal_id OR NEW.costo_unitario <> OLD.costo_unitario
                      OR NOT (NEW.detalle_compra_id <=> OLD.detalle_compra_id)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un lote con movimientos no cambia de producto, sede, costo ni compra';
    END IF;
END//
CREATE TRIGGER tg_traslados_validar BEFORE INSERT ON traslados FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM lotes_inventario o JOIN lotes_inventario d ON d.id = NEW.lote_destino_id WHERE o.id = NEW.lote_origen_id
               AND (o.sucursal_id = d.sucursal_id OR o.producto_id <> d.producto_id OR o.costo_unitario <> d.costo_unitario OR NOT (o.fecha_vencimiento <=> d.fecha_vencimiento))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El traslado va a otra sede y conserva producto, costo y vencimiento';
    END IF;
END//
CREATE TRIGGER tg_traslados_cambiar BEFORE UPDATE ON traslados FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un traslado no se edita: se hace otro en sentido contrario';
END//
CREATE TRIGGER tg_movimientos_validar BEFORE INSERT ON movimientos_inventario FOR EACH ROW
BEGIN
    DECLARE v_sucursal, v_producto, v_compra BIGINT UNSIGNED;
    DECLARE v_estado VARCHAR(20);
    DECLARE v_vence DATE;
    DECLARE v_inicial, v_disponible, v_previo DECIMAL(14,3);
    DECLARE v_mal BOOLEAN DEFAULT FALSE;
    SELECT l.sucursal_id, l.producto_id, l.detalle_compra_id, l.estado, l.fecha_vencimiento, l.cantidad_inicial, l.cantidad_disponible
        INTO v_sucursal, v_producto, v_compra, v_estado, v_vence, v_inicial, v_disponible FROM lotes_inventario l WHERE l.id = NEW.lote_id FOR UPDATE;
    IF NEW.tipo_movimiento = 'Salida_Venta' THEN
        IF v_estado <> 'Disponible' OR v_vence < DATE(NEW.fecha - INTERVAL 5 HOUR) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se vende un lote vencido o en cuarentena';
        END IF;
        SELECT COALESCE(SUM(m.cantidad), 0) INTO v_previo FROM movimientos_inventario m WHERE m.detalle_venta_id = NEW.detalle_venta_id AND m.tipo_movimiento = 'Salida_Venta' FOR SHARE;
        SELECT COALESCE(MAX(v.estado <> 'Borrador' OR v.sucursal_id <> v_sucursal OR d.producto_id <> v_producto OR v_previo + NEW.cantidad > d.cantidad), FALSE)
            INTO v_mal FROM detalles_venta d JOIN ventas v ON v.id = d.venta_id WHERE d.id = NEW.detalle_venta_id;
    ELSEIF NEW.tipo_movimiento = 'Anulacion_Venta' THEN
        SELECT COALESCE(-SUM(m.efecto), 0) INTO v_previo FROM movimientos_inventario m WHERE m.detalle_venta_id = NEW.detalle_venta_id AND m.lote_id = NEW.lote_id FOR SHARE;
        SELECT COALESCE(MAX(v.estado <> 'Finalizada' OR NEW.cantidad > v_previo), FALSE) INTO v_mal FROM detalles_venta d JOIN ventas v ON v.id = d.venta_id WHERE d.id = NEW.detalle_venta_id;
    ELSEIF NEW.tipo_movimiento = 'Devolucion_Cliente' THEN
        SELECT COALESCE(SUM(m.cantidad), 0) INTO v_previo FROM movimientos_inventario m WHERE m.detalle_devolucion_id = NEW.detalle_devolucion_id FOR SHARE;
        SELECT COALESCE(MAX(dv.estado <> 'Pendiente' OR NOT dd.retorna_a_inventario OR v_previo + NEW.cantidad > dd.cantidad_devuelta
                OR NOT EXISTS (SELECT 1 FROM movimientos_inventario s WHERE s.detalle_venta_id = dd.detalle_venta_id AND s.lote_id = NEW.lote_id)), FALSE)
            INTO v_mal FROM detalles_devolucion dd JOIN devoluciones dv ON dv.id = dd.devolucion_id WHERE dd.id = NEW.detalle_devolucion_id;
    ELSEIF NEW.tipo_movimiento = 'Devolucion_Proveedor' THEN
        SELECT COALESCE(MAX(dc.estado <> 'Pendiente' OR d.lote_id <> NEW.lote_id OR d.cantidad_devuelta <> NEW.cantidad), FALSE)
            INTO v_mal FROM detalles_devolucion_compra d JOIN devoluciones_compra dc ON dc.id = d.devolucion_compra_id WHERE d.id = NEW.detalle_devolucion_compra_id;
    ELSEIF NEW.tipo_movimiento = 'Entrada_Compra' THEN
        SET v_mal = COALESCE(v_compra IS NULL OR NEW.cantidad <> v_inicial OR EXISTS (SELECT 1 FROM movimientos_inventario m WHERE m.lote_id = NEW.lote_id), FALSE);
    ELSEIF NEW.tipo_movimiento = 'Anulacion_Compra' THEN
        SET v_mal = COALESCE(v_compra IS NULL OR NEW.cantidad <> v_inicial OR v_disponible <> v_inicial, FALSE);
    ELSEIF NEW.tipo_movimiento IN ('Traslado_Entrada', 'Traslado_Salida') THEN
        SELECT COALESCE(MAX(t.cantidad <> NEW.cantidad OR NEW.lote_id <> IF(NEW.tipo_movimiento = 'Traslado_Salida', t.lote_origen_id, t.lote_destino_id)
                OR EXISTS (SELECT 1 FROM movimientos_inventario m WHERE m.traslado_id = t.id AND m.tipo_movimiento = NEW.tipo_movimiento)), FALSE)
            INTO v_mal FROM traslados t WHERE t.id = NEW.traslado_id;
    END IF;
    IF v_mal THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El movimiento no coincide con su documento: otra sede, otro producto, otro lote, otro estado u otra cantidad';
    END IF;
END//
CREATE TRIGGER tg_movimientos_aplicar AFTER INSERT ON movimientos_inventario FOR EACH ROW
BEGIN
    UPDATE lotes_inventario SET cantidad_disponible = cantidad_disponible + NEW.efecto WHERE id = NEW.lote_id;
END//
CREATE TRIGGER tg_movimientos_cambiar BEFORE UPDATE ON movimientos_inventario FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El kardex no se edita: se registra el movimiento contrario';
END//
CREATE TRIGGER tg_movimientos_borrar BEFORE DELETE ON movimientos_inventario FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El kardex no se borra: se registra el movimiento contrario';
END//

-- ===== Operaciones =====
-- Llamarlas siempre dentro de una transaccion: START TRANSACTION; CALL ...; COMMIT;
CREATE PROCEDURE recibir_lote(IN p_detalle_compra BIGINT UNSIGNED, IN p_numero_lote VARCHAR(50), IN p_fabricacion DATE, IN p_vencimiento DATE,
                              IN p_cantidad DECIMAL(12,3), IN p_empleado BIGINT UNSIGNED, OUT p_lote BIGINT UNSIGNED)
    SQL SECURITY INVOKER COMMENT 'Entra al inventario lo que llego de una compra; el costo descuenta el descuento de la linea'
BEGIN
    DECLARE v_sucursal, v_producto BIGINT UNSIGNED;
    DECLARE v_costo DECIMAL(15,4);
    SELECT c.sucursal_id, d.producto_id, ROUND(d.subtotal / d.cantidad, 4) INTO v_sucursal, v_producto, v_costo
        FROM detalles_compra d JOIN compras c ON c.id = d.compra_id WHERE d.id = p_detalle_compra;
    IF v_producto IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No existe esa linea de compra';
    END IF;
    INSERT INTO lotes_inventario (sucursal_id, producto_id, detalle_compra_id, numero_lote, fecha_fabricacion, fecha_vencimiento, costo_unitario, cantidad_inicial)
        VALUES (v_sucursal, v_producto, p_detalle_compra, p_numero_lote, p_fabricacion, p_vencimiento, v_costo, p_cantidad);
    SET p_lote = LAST_INSERT_ID();
    INSERT INTO movimientos_inventario (lote_id, tipo_movimiento, cantidad, empleado_id, fecha) VALUES (p_lote, 'Entrada_Compra', p_cantidad, p_empleado, UTC_TIMESTAMP());
END//

CREATE PROCEDURE finalizar_venta(IN p_venta BIGINT UNSIGNED)
    SQL SECURITY INVOKER COMMENT 'Despacha cada linea desde el lote que vence primero y finaliza la venta'
BEGIN
    DECLARE v_sucursal, v_empleado, v_detalle, v_producto, v_lote, v_cliente BIGINT UNSIGNED;
    DECLARE v_falta, v_toma DECIMAL(12,3);
    -- A credito se bloquea primero al cliente: dos ventas suyas a la vez esperan turno en lugar de chocar. De contado no se bloquea
    SELECT v.cliente_id INTO v_cliente FROM ventas v WHERE v.id = p_venta
        AND (SELECT COALESCE(SUM(d.subtotal + d.impuesto), 0) FROM detalles_venta d WHERE d.venta_id = v.id)
          > (SELECT COALESCE(SUM(a.valor), 0) FROM pago_ventas a JOIN pagos p ON p.id = a.pago_id WHERE a.venta_id = v.id AND p.anulado_en IS NULL);
    IF v_cliente IS NOT NULL THEN
        SELECT c.id INTO v_cliente FROM clientes c WHERE c.id = v_cliente FOR UPDATE;
    END IF;
    SELECT v.sucursal_id, v.empleado_id INTO v_sucursal, v_empleado FROM ventas v WHERE v.id = p_venta AND v.estado = 'Borrador' FOR UPDATE;
    IF v_sucursal IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La venta no existe o ya no esta en Borrador';
    END IF;
    despacho: LOOP
        SET v_detalle = NULL, v_lote = NULL;
        SELECT x.id, x.producto_id, x.falta INTO v_detalle, v_producto, v_falta FROM (
            SELECT d.id, d.producto_id, d.cantidad - COALESCE((SELECT SUM(m.cantidad) FROM movimientos_inventario m WHERE m.detalle_venta_id = d.id AND m.tipo_movimiento = 'Salida_Venta'), 0) AS falta
            FROM detalles_venta d WHERE d.venta_id = p_venta) x WHERE x.falta > 0 ORDER BY x.producto_id, x.id LIMIT 1;
        IF v_detalle IS NULL THEN
            LEAVE despacho;
        END IF;
        SELECT l.id, LEAST(l.cantidad_disponible, v_falta) INTO v_lote, v_toma FROM lotes_inventario l
            WHERE l.sucursal_id = v_sucursal AND l.producto_id = v_producto AND l.estado = 'Disponible' AND l.cantidad_disponible > 0
              AND (l.fecha_vencimiento IS NULL OR l.fecha_vencimiento >= DATE(UTC_TIMESTAMP() - INTERVAL 5 HOUR))
            ORDER BY l.fecha_vencimiento IS NULL, l.fecha_vencimiento, l.creado_en, l.id LIMIT 1 FOR UPDATE;
        IF v_lote IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No hay existencias suficientes en esta sede';
        END IF;
        INSERT INTO movimientos_inventario (lote_id, tipo_movimiento, cantidad, detalle_venta_id, empleado_id, fecha) VALUES (v_lote, 'Salida_Venta', v_toma, v_detalle, v_empleado, UTC_TIMESTAMP());
    END LOOP;
    UPDATE ventas SET estado = 'Finalizada' WHERE id = p_venta;
END//

CREATE PROCEDURE anular_venta(IN p_venta BIGINT UNSIGNED, IN p_empleado BIGINT UNSIGNED, IN p_motivo VARCHAR(300))
    SQL SECURITY INVOKER COMMENT 'Devuelve cada unidad a su lote y anula. Lo pagado queda como saldo a favor del cliente'
BEGIN
    DECLARE v_id, v_lote, v_detalle BIGINT UNSIGNED;
    DECLARE v_cantidad DECIMAL(12,3);
    SELECT v.id INTO v_id FROM ventas v WHERE v.id = p_venta AND v.estado = 'Finalizada' FOR UPDATE;
    IF v_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se anula una venta finalizada';
    END IF;
    retorno: LOOP
        SET v_lote = NULL;
        SELECT m.lote_id, d.id, -SUM(m.efecto) INTO v_lote, v_detalle, v_cantidad FROM detalles_venta d JOIN movimientos_inventario m ON m.detalle_venta_id = d.id
            WHERE d.venta_id = p_venta GROUP BY m.lote_id, d.id HAVING SUM(m.efecto) < 0 ORDER BY m.lote_id, d.id LIMIT 1;
        IF v_lote IS NULL THEN
            LEAVE retorno;
        END IF;
        INSERT INTO movimientos_inventario (lote_id, tipo_movimiento, cantidad, detalle_venta_id, empleado_id, fecha, observaciones)
            VALUES (v_lote, 'Anulacion_Venta', v_cantidad, v_detalle, p_empleado, UTC_TIMESTAMP(), LEFT(p_motivo, 255));
    END LOOP;
    UPDATE ventas SET estado = 'Anulada', anulada_en = UTC_TIMESTAMP(), anulada_por_id = p_empleado, motivo_anulacion = p_motivo WHERE id = p_venta;
END//

CREATE PROCEDURE anular_compra(IN p_compra BIGINT UNSIGNED, IN p_empleado BIGINT UNSIGNED, IN p_motivo VARCHAR(300))
    SQL SECURITY INVOKER COMMENT 'Solo si no se ha usado nada de lo recibido'
BEGIN
    DECLARE v_id, v_lote BIGINT UNSIGNED;
    DECLARE v_cantidad DECIMAL(12,3);
    SELECT c.id INTO v_id FROM compras c WHERE c.id = p_compra AND c.estado = 'Finalizada' FOR UPDATE;
    IF v_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se anula una compra finalizada';
    END IF;
    retiro: LOOP
        SET v_lote = NULL;
        SELECT l.id, l.cantidad_inicial INTO v_lote, v_cantidad FROM detalles_compra d JOIN lotes_inventario l ON l.detalle_compra_id = d.id
            WHERE d.compra_id = p_compra AND NOT EXISTS (SELECT 1 FROM movimientos_inventario m WHERE m.lote_id = l.id AND m.tipo_movimiento = 'Anulacion_Compra') ORDER BY l.id LIMIT 1;
        IF v_lote IS NULL THEN
            LEAVE retiro;
        END IF;
        INSERT INTO movimientos_inventario (lote_id, tipo_movimiento, cantidad, empleado_id, fecha, observaciones)
            VALUES (v_lote, 'Anulacion_Compra', v_cantidad, p_empleado, UTC_TIMESTAMP(), LEFT(p_motivo, 255));
    END LOOP;
    UPDATE compras SET estado = 'Anulada', anulada_en = UTC_TIMESTAMP(), anulada_por_id = p_empleado, motivo_anulacion = p_motivo WHERE id = p_compra;
END//

CREATE PROCEDURE aprobar_devolucion(IN p_devolucion BIGINT UNSIGNED)
    SQL SECURITY INVOKER COMMENT 'Regresa a los lotes de donde salio lo que se puede vender y aprueba'
BEGIN
    DECLARE v_id, v_empleado, v_detalle, v_lote BIGINT UNSIGNED;
    DECLARE v_falta, v_cabe DECIMAL(12,3);
    SELECT d.id, d.empleado_id INTO v_id, v_empleado FROM devoluciones d WHERE d.id = p_devolucion AND d.estado = 'Pendiente' FOR UPDATE;
    IF v_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La devolucion no existe o ya se resolvio';
    END IF;
    retorno: LOOP
        SET v_detalle = NULL, v_lote = NULL;
        SELECT x.id, x.falta INTO v_detalle, v_falta FROM (
            SELECT d.id, d.cantidad_devuelta - COALESCE((SELECT SUM(m.cantidad) FROM movimientos_inventario m WHERE m.detalle_devolucion_id = d.id), 0) AS falta
            FROM detalles_devolucion d WHERE d.devolucion_id = p_devolucion AND d.retorna_a_inventario) x WHERE x.falta > 0 ORDER BY x.id LIMIT 1;
        IF v_detalle IS NULL THEN
            LEAVE retorno;
        END IF;
        -- Por lote: lo que salio en esa linea menos lo que ya regreso
        SELECT x.lote_id, LEAST(x.cabe, v_falta) INTO v_lote, v_cabe FROM (
            SELECT s.lote_id, SUM(s.cantidad) - COALESCE((SELECT SUM(r.cantidad) FROM detalles_devolucion o JOIN movimientos_inventario r ON r.detalle_devolucion_id = o.id
                                                           WHERE o.detalle_venta_id = dd.detalle_venta_id AND r.lote_id = s.lote_id), 0) AS cabe
            FROM detalles_devolucion dd JOIN movimientos_inventario s ON s.detalle_venta_id = dd.detalle_venta_id AND s.tipo_movimiento = 'Salida_Venta'
            WHERE dd.id = v_detalle GROUP BY s.lote_id, dd.detalle_venta_id) x WHERE x.cabe > 0 ORDER BY x.lote_id DESC LIMIT 1;
        IF v_lote IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se encontro el lote de donde salio el producto';
        END IF;
        INSERT INTO movimientos_inventario (lote_id, tipo_movimiento, cantidad, detalle_devolucion_id, empleado_id, fecha) VALUES (v_lote, 'Devolucion_Cliente', v_cabe, v_detalle, v_empleado, UTC_TIMESTAMP());
    END LOOP;
    UPDATE devoluciones SET estado = 'Aprobada' WHERE id = p_devolucion;
END//

CREATE PROCEDURE aprobar_devolucion_compra(IN p_devolucion BIGINT UNSIGNED)
    SQL SECURITY INVOKER COMMENT 'Saca del inventario lo que vuelve al proveedor y aprueba'
BEGIN
    DECLARE v_id, v_empleado BIGINT UNSIGNED;
    SELECT d.id, d.empleado_id INTO v_id, v_empleado FROM devoluciones_compra d WHERE d.id = p_devolucion AND d.estado = 'Pendiente' FOR UPDATE;
    IF v_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La devolucion no existe o ya se resolvio';
    END IF;
    INSERT INTO movimientos_inventario (lote_id, tipo_movimiento, cantidad, detalle_devolucion_compra_id, empleado_id, fecha)
        SELECT d.lote_id, 'Devolucion_Proveedor', d.cantidad_devuelta, d.id, v_empleado, UTC_TIMESTAMP() FROM detalles_devolucion_compra d WHERE d.devolucion_compra_id = p_devolucion;
    UPDATE devoluciones_compra SET estado = 'Aprobada' WHERE id = p_devolucion;
END//

CREATE PROCEDURE trasladar_lote(IN p_lote BIGINT UNSIGNED, IN p_sucursal BIGINT UNSIGNED, IN p_cantidad DECIMAL(12,3), IN p_empleado BIGINT UNSIGNED, IN p_motivo VARCHAR(300), OUT p_lote_destino BIGINT UNSIGNED)
    SQL SECURITY INVOKER COMMENT 'Pasa unidades de un lote a otra sede con el mismo costo y vencimiento'
BEGIN
    DECLARE v_traslado BIGINT UNSIGNED;
    INSERT INTO lotes_inventario (sucursal_id, producto_id, numero_lote, fecha_fabricacion, fecha_vencimiento, costo_unitario, cantidad_inicial, estado)
        SELECT p_sucursal, l.producto_id, l.numero_lote, l.fecha_fabricacion, l.fecha_vencimiento, l.costo_unitario, p_cantidad, l.estado FROM lotes_inventario l WHERE l.id = p_lote;
    SET p_lote_destino = LAST_INSERT_ID();
    INSERT INTO traslados (lote_origen_id, lote_destino_id, cantidad, empleado_id, fecha, motivo) VALUES (p_lote, p_lote_destino, p_cantidad, p_empleado, UTC_TIMESTAMP(), p_motivo);
    SET v_traslado = LAST_INSERT_ID();
    INSERT INTO movimientos_inventario (lote_id, tipo_movimiento, cantidad, traslado_id, empleado_id, fecha) VALUES (p_lote, 'Traslado_Salida', p_cantidad, v_traslado, p_empleado, UTC_TIMESTAMP());
    INSERT INTO movimientos_inventario (lote_id, tipo_movimiento, cantidad, traslado_id, empleado_id, fecha) VALUES (p_lote_destino, 'Traslado_Entrada', p_cantidad, v_traslado, p_empleado, UTC_TIMESTAMP());
END//
DELIMITER ;
