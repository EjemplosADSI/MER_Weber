#!/bin/bash
# Prueba Script.sql, varias cajas a la vez y el traslado desde la v2 en un MySQL desechable. Requiere Docker.
# Crea su propio contenedor y lo borra al terminar: no toca ninguna otra base.
set -e
export MSYS_NO_PATHCONV=1; cd "$(dirname "$0")/.."
C=weber-pruebas-$$; B=weber_v3
docker run --rm -d --name $C -e MYSQL_ALLOW_EMPTY_PASSWORD=1 mysql:8.4 --log-bin-trust-function-creators=1 > /dev/null
trap 'docker stop $C > /dev/null' EXIT
m(){ docker exec -i $C mysql -uroot --default-character-set=utf8mb4 -t "$@"; }
q(){ docker exec -i $C mysql -uroot --default-character-set=utf8mb4 -N $B 2>&1; }
until docker exec $C mysql -uroot -h127.0.0.1 -e "SELECT 1" > /dev/null 2>&1; do sleep 1; done

echo "=== Base nueva con datos de ejemplo"
m < Script.sql; m $B < pruebas/datos_ejemplo.sql

echo "=== Datos del DANE, cargados dos veces: deben ser 33 y 1123"
m $B < datos/dane.sql; m $B < datos/dane.sql
echo "SELECT (SELECT COUNT(*) FROM departamentos) AS departamentos, (SELECT COUNT(*) FROM municipios) AS municipios" | m $B

echo "=== Permisos y sesiones: las cuatro deben fallar"
f(){ if r=$(echo "$2" | q); then echo "ACEPTADO, y no debia: $1"; exit 1; else echo "rechazado: $1 (${r%%:*})"; fi; }
f "permiso sin la forma Accion:Objeto" "INSERT INTO permisos (nombre) VALUES ('crear producto')"
f "token guardado sin huella" "INSERT INTO tokens_refresco (usuario_id,token_hash,familia,expira_en) VALUES (1,'token',UUID(),'2036-01-01')"
f "sesion que nace vencida" "INSERT INTO tokens_refresco (usuario_id,token_hash,familia,expira_en) VALUES (1,SHA2('x',256),UUID(),'2020-01-01')"
f "la misma huella dos veces" "INSERT INTO tokens_refresco (usuario_id,token_hash,familia,expira_en) VALUES (1,REPEAT('b',64),UUID(),'2036-01-01')"

echo "SELECT venta_id, estado, total, pagado, saldo FROM v_ventas; SELECT nombre_producto, unidades_vendidas, unidades_devueltas, ingresos_totales, utilidad_bruta FROM v_rentabilidad_productos" | m $B

echo "=== Varias cajas a la vez (v ventas, p pagos, d devoluciones)"
{ for i in $(seq 1 12); do n=$((200+i)); a=1; b=3; [ $((i%2)) = 0 ] && { a=3; b=1; }
echo "INSERT INTO ventas (id,sucursal_id,numero_factura,cliente_id,empleado_id,fecha) VALUES ($n,1,'K$i',2,3,'2026-02-01 15:00');
INSERT INTO detalles_venta (venta_id,linea,producto_id,cantidad,precio_unitario,impuesto_porcentaje) VALUES ($n,1,$a,10,100,0),($n,2,$b,10,100,0);"; done
for i in $(seq 1 6); do echo "INSERT INTO pagos (id,cliente_id,sucursal_id,empleado_id,metodo,valor,fecha) VALUES ($((300+i)),1,1,3,'Efectivo',5000,'2026-02-01');
INSERT INTO devoluciones (id,venta_id,sucursal_id,numero,empleado_id,fecha,observaciones) VALUES ($((400+i)),3,1,'K$i',3,'2026-02-01','x');"; done; } | q
t=$(mktemp -d)
for i in $(seq 1 12); do echo "START TRANSACTION; CALL finalizar_venta($((200+i))); SELECT SLEEP(0.3); COMMIT; SELECT 'OK';" | q > $t/v$i & done; wait
for i in $(seq 1 6); do echo "START TRANSACTION; INSERT INTO pago_ventas VALUES ($((300+i)),4,5000); SELECT SLEEP(0.3); COMMIT; SELECT 'OK';" | q > $t/p$i &
echo "START TRANSACTION; INSERT INTO detalles_devolucion (devolucion_id,venta_id,detalle_venta_id,cantidad_devuelta,monto_reintegrado,motivo,retorna_a_inventario) VALUES ($((400+i)),3,3,20,30000,'Otro',TRUE); SELECT SLEEP(0.3); COMMIT; SELECT 'OK';" | q > $t/d$i & done; wait
set +e
for k in v p d; do echo "== $k: $(grep -lx OK $t/$k* | wc -l) aceptadas"; grep -h ERROR $t/$k* | sort | uniq -c; done
echo "SELECT 'arroz y gaseosa vendibles', GROUP_CONCAT(stock_vendible ORDER BY producto_id) FROM v_inventario_sucursal WHERE sucursal_id=1 AND producto_id IN (1,3); SELECT 'descuadres', COUNT(*) FROM v_conciliacion_inventario; SELECT 'negativos', COUNT(*) FROM lotes_inventario WHERE cantidad_disponible<0; SELECT 'saldo venta 4', saldo FROM v_ventas WHERE venta_id=4; SELECT 'devuelto de 60', SUM(cantidad_devuelta) FROM detalles_devolucion x JOIN devoluciones d ON d.id=x.devolucion_id WHERE detalle_venta_id=3 AND d.estado<>'Rechazada'; SELECT 'ventas finalizadas sin su salida completa', COUNT(*) FROM detalles_venta d JOIN ventas v ON v.id=d.venta_id WHERE v.estado='Finalizada' AND d.cantidad<>(SELECT COALESCE(SUM(m.cantidad),0) FROM movimientos_inventario m WHERE m.detalle_venta_id=d.id AND m.tipo_movimiento='Salida_Venta')" | q
set -e

echo "=== Traslado desde la v2"
echo "DROP DATABASE weber_v3" | m
cat historico/v2/Script.sql pruebas/datos_v2.sql | m
echo "-- diagnostico: sin filas, se puede trasladar"; m weber < traslado/1_diagnostico.sql
echo "CREATE DATABASE weber_v3" | m
cat traslado/0001_tablas.sql traslado/2_trasladar.sql traslado/0002_vistas_y_reglas.sql traslado/0003_permisos_y_sesiones.sql datos/dane.sql | m $B
m $B < traslado/3_verificar.sql
