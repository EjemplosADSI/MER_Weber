# Cambios

## 3.1 - 2026-12-22

Compatible con la 3.0: agrega tres tablas y no cambia las demás. Si ya la instaló, ejecute `traslado/0003_permisos_y_sesiones.sql`.

### Añadido
- `permisos` y `rol_permisos`: qué puede hacer cada rol.
- `tokens_refresco`: sesiones abiertas, para poder cerrarlas. Guarda la huella SHA-256, no el token.
- Rol `SuperAdmin` en `Script.sql`; antes solo lo creaba el traslado desde la v2. Si instaló la 3.0 con `Script.sql`, créelo así: `INSERT INTO roles (nombre, descripcion) VALUES ('SuperAdmin', 'Configura el sistema');`
- `datos/dane.sql`: 33 departamentos y 1.123 municipios.

### Corregido
- Se quitó del README un enlace a un repositorio que no abre.

## 3.0 - 2026-12-22

Rediseño a partir de una [auditoría de la v2](docs/auditoria-v2.md) con 27 hallazgos. No es compatible con la v2: use [`traslado/`](traslado) para pasar los datos.

### Corregido
- La rentabilidad contaba dos veces una venta despachada de dos lotes.
- El despacho proponía primero mercancía vencida, y las existencias la contaban como disponible.
- Se podía devolver más de lo vendido o una línea de otra factura.
- Borrar una venta borraba sus líneas y dejaba el kardex sin origen.
- Un movimiento podía cruzar la sede y el producto de otro lote.
- Totales, saldos y códigos DANE podían guardar valores imposibles.

### Añadido
- Pedidos separados de la factura y de lo recibido; pagos y abonos; precios y topes por sede; traslados; roles por sede; vinculaciones laborales; asistencia y horarios.
- Operaciones para vender, recibir, anular, devolver y trasladar.
- Modelo interactivo, diccionario completo, pruebas automáticas y traslado desde la v2.

### Cambiado
- `transacciones` se divide en `ventas` y `compras`.
- FIFO pasa a FEFO: sale primero lo que vence primero.
- `eliminado_en` desaparece; se usa `estado`, y los documentos se anulan con motivo.
- `MER.mwb` y `MER.png` corresponden ahora al script. Los anteriores eran de la v1 y están en `historico/v1`.

## 2.0

Varias sucursales por empresa, lotes, kardex y devoluciones con varias líneas. Está en `historico/v2`.

## 1.0

Primer modelo. Está en `historico/v1`.
