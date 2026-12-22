# Weber v3: qué se corrigió y qué se decidió

Probado en MySQL 8.4 con datos inventados. Los números son los de la [auditoría](auditoria-v2.md).

## Los 27 hallazgos

| N.º | Cómo quedó |
|---|---|
| 1 | `v_rentabilidad_lineas` suma el costo de cada línea por separado. La línea vendida de dos lotes ya no se duplica |
| 2 | `v_despacho_lotes`: sin vencidos ni cuarentena, sin fecha al final, llamado FEFO |
| 3 | Existencia vendible, vencida y en cuarentena por separado |
| 4 | Devolución atada a su línea y factura, con tope en unidades y dinero |
| 5 | Sin CASCADE en documentos; se anula con motivo y movimiento contrario |
| 6 | El movimiento guarda solo el lote |
| 7 | Diez tipos de movimiento, ajustes con causa y `efecto` con signo |
| 8 | `ventas` y `compras` separadas; el empleado debe ser de la sede |
| 9 | Cliente y proveedor: exactamente una persona o una empresa, sin repetir |
| 10 | Se quitan `esta_agotado`, "Agotado" y "Vencido"; el saldo no pasa de lo recibido |
| 11 | `producto_sucursal`: precio y topes por sede |
| 12, 13 | Subtotal e IVA por línea, calculados por la base; los totales salen de vistas |
| 14 | `pagos` y `pago_ventas`; el saldo se calcula y el cupo se respeta |
| 15 | Se quita `eliminado_en`; queda `estado` |
| 16 | Categorías sin repetidos ni ciclos; una principal; una cuenta por persona; una sede principal |
| 17 | DANE como texto de 2 y 5 dígitos |
| 18 | Migraciones numeradas y traslado desde la v2 |
| 19 | `MER.mwb`, `MER.png`, diccionario y modelo interactivo nuevos, generados desde el script |
| 20 | README reescrito |
| 21 | Fotos con clave foránea |
| 22 | Una fila por vinculación; solo una abierta |
| 23 | Pedido, factura y recepción separados; llega en uno o varios lotes |
| 24 | Una base por empresa; `empresas` queda solo para terceros |
| 25 | El administrador de la sede principal es el gerente |
| 26 | Franjas horarias y asistencia |
| 27 | Índice sobrante retirado, fechas DATETIME en UTC y todo comentado |

## Confirmado por el instructor (2026-12-22)

- El pedido y la factura se registran por separado (23).
- Cada empresa usa su propia base; no comparten nada (24).
- El gerente es quien administra la sede principal (25).

## Por confirmar con el negocio

- **Asistencia y horarios (26):** salen de `Ejemplo Modulos Requerimientos.xlsx`; falta saber si Weber los necesita.

Además se supuso que:
- un lote se vende hasta el día de su vencimiento, inclusive;
- lo que no se paga exige cupo de crédito;
- una devolución se atiende en la sede de la venta y resta en la fecha de esa venta;
- los precios se guardan sin IVA;
- `Moroso` pasa a `Bloqueado`.

Falta confirmar con el contador cuánto tiempo se guardan facturas y kardex.

## Avisos que se quedan

- **Saldo del lote guardado:** solo lo cambia el kardex y `v_conciliacion_inventario` lo comprueba.
- **Datos parecidos en personas, empresas y sucursales:** son entidades distintas.
- **Correos y referencias vacíos:** no todos los tienen.
- **Índices del kardex:** cada uno sostiene una clave foránea o una consulta.
- **Nombres `producto_categoria` y `producto_sucursal`, `valor`, largo de observaciones y tablas sin fecha de creación:** de forma; no afectan los datos.

## Probado aparte

- **Doce ventas a la vez** de los mismos lotes, con los productos en orden inverso: entraron las 3 que cabían, sin saldos negativos ni interbloqueos. Antes de ordenar los bloqueos hubo 3.
- **Seis abonos y seis devoluciones a la vez:** no pasaron de la deuda ni de lo vendido.
- **Traslado desde la v2** con datos inventados: coinciden conteos, totales, saldos y unidades. **Falta ensayarlo con una copia de los datos reales.**

## Al trasladar

- La aplicación actual no funciona sin cambios sobre la v3: cambian tablas, columnas y la forma de vender.
- El IVA por producto no existía en la v2: queda en 0 y hay que completarlo.
- Lo que el kardex viejo no explica queda como un ajuste por lote.
- Las ventas sin salida de inventario en la v2 quedan con costo 0; `3_verificar.sql` las lista.
