# Auditoría de MER_Weber (v2.0, commit f4b4f2b)

> Describe la v2, que está en [`historico/v2`](../historico/v2). Cómo quedó cada punto en la v3: [decisiones](decisiones.md).

**NO CERTIFICADO.** Es una revisión de lo que existe. El script se cargó y se probó con datos inventados en un MySQL 8.4 desechable.
Fuentes: `Script.sql`, `README.md`, `Taller Proyecto Weber.docx`, `Ejemplo Modulos Requerimientos.xlsx`, `MER.png`, historial de git. No se revisó el contenido de `UML Weber.simp`.

## Hallazgos

Estado C = Confirmado, H = Hipótesis. Confianza entre paréntesis.

### Ahora
| N.º | Prioridad | Estado | Evidencia | Qué pasa | Corrección | Prueba |
|---|---|---|---|---|---|---|
| 1 | Crítica | C (alta) | `v_rentabilidad_productos` une cada línea de venta con todos sus movimientos | Una venta de 8 unidades por $1.600 que sale de dos lotes se informa como 16 unidades y $3.200; utilidad $2.340 en vez de $740 | Sumar el costo por línea antes de unir | Venta de dos lotes: 8, 1.600, 860, 740 |
| 2 | Crítica | C (alta) | `v_disponibilidad_fifo` ordena por vencimiento; no filtra vencidos; NULL va primero en MySQL | Propone primero el lote sin fecha y luego el **vencido**, antes del que está por vencer. Además es FEFO (primero lo que vence), no FIFO | Excluir vencidos, NULL al final y llamarlo FEFO | El vencido no aparece; el de 5 días sale primero |
| 3 | Crítica | C (alta) | `v_inventario_sucursal` suma lotes sin mirar `estado` ni vencimiento | 40 unidades "Normal", con 10 vencidas y 10 en cuarentena | Separar vendible, vencido y cuarentena | 20 vendibles |
| 4 | Crítica | C (alta) | `detalles_devolucion` | Se devolvieron 80 de 8 vendidas por $1.000.000; también una línea de otra factura con otro producto | Devolución atada a la línea y a su factura; tope por lo vendido menos lo devuelto | Ambos casos fallan |
| 5 | Crítica | C (alta) | `detalles_transaccion` CASCADE y kardex SET NULL | Al borrar una venta desaparecen sus líneas y el kardex queda sin origen; el inventario no vuelve | RESTRICT; se anula con motivo y movimiento inverso | Borrar una venta finalizada falla |
| 6 | Crítica | C (alta) | `movimientos_inventario` repite `sucursal_id` y `producto_id` | Se aceptó un movimiento de jabón en Sur sobre un lote de arroz de Norte | FK compuesta (lote, sucursal, producto) | El cruce falla |
| 7 | Alta | C (alta) | `Ajuste_Inventario` con cantidad UNSIGNED | No se sabe si el ajuste suma o resta. No hay tipo para merma, anulación ni traslado | Tipos de entrada y de salida separados | Kardex reconstruye el saldo |
| 8 | Alta | C (alta) | `transacciones` | Venta sin cliente y con proveedor; venta en Sur de un empleado de Norte; total negativo | CHECK por tipo o tablas separadas; relación empleado y sucursal | Los tres fallan |
| 9 | Alta | C (alta) | `clientes`, `proveedores` | Cliente sin persona ni empresa, con las dos, o repetido | CHECK de exactamente uno, coherente con el tipo, y UNIQUE | Los tres fallan |
| 10 | Alta | C (alta) | `lotes_inventario`: `cantidad_disponible`, `esta_agotado`, `estado` | Lote "Agotado" con 5 unidades; disponible 500 de 5 iniciales | Quitar `esta_agotado` y 'Agotado'/'Vencido'; CHECK disponible <= inicial | Ambos fallan |

### Pronto
| N.º | Prioridad | Estado | Evidencia | Qué pasa | Corrección |
|---|---|---|---|---|---|
| 11 | Alta | C (alta) | Requisito 1 del README; `stock_minimo`, `stock_maximo` y precio sugerido en `productos` | Dice "catálogo de precios por sucursal", pero mínimo, máximo y precio son globales | Tabla producto_sucursal |
| 12 | Alta | C (alta) | `valor_base`, `total`, `subtotal`, `monto_total` | Total 7 en una factura de 1.600; subtotal 1 en una línea de 8 x 200; cantidad 0 | Subtotal generado, total por vista o conciliado, cantidad > 0 |
| 13 | Alta | C (alta) | `impuestos` solo en la cabecera | Con productos de distinta tarifa de IVA no se puede sustentar el valor | Tarifa e impuesto copiados en la línea |
| 14 | Alta | C (alta) | `limite_credito`, `saldo_pendiente`, pago 'Credito' y 'Mixto' | No hay abonos ni desglose de pagos: el saldo es un número sin respaldo | Tabla de pagos y aplicación |
| 15 | Alta | C (alta) | `eliminado_en` en 14 tablas; en 12 choca con un UNIQUE | Una persona "borrada" no se puede volver a registrar; las vistas muestran productos borrados | Dejarlo solo donde se recupera; en facturas, anular |
| 16 | Alta | C (alta) | `categorias`, `producto_categoria`, `personas.usuario_id`, `sucursales.tipo` | Dos "Aseo" raíz; categoría padre de sí misma; dos principales; dos personas con una cuenta; dos sedes principales | UNIQUE con columna generada y disparador para la jerarquía |
| 17 | Media | C (alta) | `codigo_dane INT` | Antioquia queda 5 y Medellín 5001; su comentario dice 2 y 5 dígitos | CHAR(2) y CHAR(5) con CHECK |
| 18 | Media | C (alta) | `CREATE TABLE IF NOT EXISTS` | Sobre una base v1 no actualiza: deja tablas viejas, crea nuevas y se detiene con el error 1054 | Migraciones versionadas |
| 19 | Media | C (alta) | `MER.png` y `MER.mwb` son de 2025-07-24 | Muestra (la imagen) las 12 tablas de la v1; el script tiene 20 | Regenerarlos |
| 20 | Media | C (alta) | README | `DETALLES_DEVOLUCION ||--|| DETALLES_TRANSACCION` es 1:N; `ARCHIVOS ||--o{ PRODUCTOS` no existe como FK; la fecha de borrado no está "en todas"; el despacho automático no está en la base | Corregir el texto |
| 21 | Media | C (alta) | `archivos.model` y `model_id` | Aceptó la foto 999 de "productoz"; además `foto_url` en personas y categorías guarda lo mismo de otra forma | Tabla de fotos por producto con FK |
| 22 | Media | C (media) | `empleados` UNIQUE por persona | Si vuelve o cambia de sede se pierde la historia | Vinculaciones con fechas |

### Opcional o por confirmar
| N.º | Prioridad | Estado | Tema |
|---|---|---|---|
| 23 | Alta | H (media) | Pedido, recepción y factura son un solo registro: si llegan 80 de 100, no hay dónde decirlo. El taller habla de "pedido" entregado en bodega |
| 24 | Alta | H (media) | Varias empresas: `empresas` mezcla la dueña con clientes y proveedores (una sucursal pudo colgar del proveedor), y productos y clientes no dicen de qué empresa son |
| 25 | Media | H (media) | El taller pide gerente y sede principal de la empresa; no hay gerente ni un único administrador por sede |
| 26 | Media | H (baja) | RF16 a RF19 piden asistencia y horarios; no hay tablas. El archivo se llama "Ejemplo", puede no ser de Weber |
| 27 | Baja | C (alta) | `lotes_sucursal_producto_idx` ya está cubierto por `lotes_fifo_idx`; TIMESTAMP termina en 2038; faltan comentarios de columnas |

## Qué está bien
- Carga completa y sin errores en MySQL 8.4. Las 37 relaciones son FK reales y con índice.
- La v2 corrige de verdad el error que permitía una sola sucursal por empresa, separa lote, factura y kardex, y separa personas de sus papeles.
- El inventario no puede quedar negativo: UNSIGNED lo rechazó.
- Precio y costo quedan copiados en la venta y en el movimiento. Contraseñas con hash. Documento único por tipo.

## Puntuación
| Dimensión | Nota | Razón |
|---|---|---|
| Eficiencia de consultas | No evaluable | Faltan consultas de la aplicación y volumen. Las cuatro vistas se evaluaron por resultado, no por tiempo |
| Escalabilidad | No evaluable | Faltan volumen, crecimiento y concurrencia |
| Mantenibilidad y claridad | 6 | Nombres y separación buenos; diagrama viejo, README con errores, sin migraciones |
| Seguridad e integridad (solo integridad) | 3 | FK completas, pero hallazgos 1 a 6 con daño comprobado. Roles, permisos y respaldo: No evaluable |

## Resultados aún no medidos
Tiempos con volumen real, dos ventas simultáneas del mismo lote y restauración de respaldo.
