# Modelo Entidad-Relación - Sistema Weber (v3.1)

Modelo relacional para la compra, venta e inventario por lotes de **Weber**, una comercializadora de víveres con varias sedes. Despacha primero lo que vence primero (**FEFO**, *First Expired, First Out*).

**[Abrir el modelo interactivo](https://ejemplosadsi.github.io/MER_Weber/)**: mapa, diccionario y recorrido por tablas, sin descargar nada.

[![Diagrama de Weber v3](docs/modelo.svg)](https://ejemplosadsi.github.io/MER_Weber/)

Probado en MySQL 8.4 con datos inventados.

| Archivo | Para qué |
|---|---|
| [`Script.sql`](Script.sql) | Crea la base v3 completa |
| [`MER.mwb`](MER.mwb) y [`MER.png`](MER.png) | Modelo para MySQL Workbench e imagen |
| [`docs/diccionario.md`](docs/diccionario.md) | Cada tabla y columna explicada |
| [`docs/decisiones.md`](docs/decisiones.md) | Qué se corrigió de la v2, por qué y qué falta confirmar |
| [`docs/auditoria-v2.md`](docs/auditoria-v2.md) | Los 27 hallazgos con su evidencia |
| [`datos/dane.sql`](datos/dane.sql) | Los 33 departamentos y 1.123 municipios del DANE |
| [`traslado/`](traslado) | Paso de la v2 a la v3 y de la 3.0 a la 3.1 |
| [`pruebas/`](pruebas) | Datos de ejemplo y pruebas automáticas |
| [`historico/`](historico) | Modelos v1 y v2 |
| [`CHANGELOG.md`](CHANGELOG.md) | Cambios por versión |

## 1. Reglas que cumple la base

- Cada sede tiene su inventario, sus precios y sus topes (`producto_sucursal`).
- El saldo de un lote es la suma de su kardex. Los movimientos no se editan ni se borran: se registra el contrario.
- No sale mercancía vendida de un lote vencido, en cuarentena o sin saldo.
- No se devuelve más de lo vendido, ni de otra factura.
- Lo que no se paga al finalizar la venta va a crédito y no pasa del cupo del cliente.
- Una venta o compra finalizada no se modifica ni se borra: se anula con motivo.
- Cada empresa usa su propia base y no comparte datos con otras.
- El pedido, la factura del proveedor y lo que llega se registran por separado.
- Una sola sede principal; su administrador es el gerente. Solo los administradores hacen pedidos.
- Cada rol tiene sus permisos y se asigna para una sede o para todas.
- De cada sesión se guarda la huella del token, nunca el token.

El orden FEFO y el despacho los hace `finalizar_venta`. La base no asigna el número de factura: lo hace la aplicación.

## 2. Tablas

| Módulo | Tablas |
|---|---|
| Lugares y archivos | `departamentos`, `municipios`, `archivos` |
| Empresa y personal | `datos_empresa`, `sucursales`, `empleados`, `franjas_horarias`, `empleado_franjas`, `asistencias` |
| Personas y acceso | `personas`, `empresas`, `clientes`, `proveedores`, `usuarios`, `roles`, `usuario_roles`, `permisos`, `rol_permisos`, `tokens_refresco` |
| Catalogo | `categorias`, `productos`, `producto_categoria`, `producto_fotos`, `producto_sucursal` |
| Compras | `pedidos`, `detalles_pedido`, `compras`, `detalles_compra`, `devoluciones_compra`, `detalles_devolucion_compra` |
| Ventas | `ventas`, `detalles_venta`, `pagos`, `pago_ventas`, `devoluciones`, `detalles_devolucion` |
| Inventario | `lotes_inventario`, `movimientos_inventario`, `traslados` |

## 3. Diagrama

```mermaid
erDiagram
    DEPARTAMENTOS ||--o{ MUNICIPIOS : "departamento"
    MUNICIPIOS |o--o{ PERSONAS : "municipio"
    ARCHIVOS |o--o{ PERSONAS : "foto"
    MUNICIPIOS |o--o{ EMPRESAS : "municipio"
    MUNICIPIOS ||--o{ SUCURSALES : "municipio"
    PERSONAS ||--o{ EMPLEADOS : "persona"
    SUCURSALES ||--o{ EMPLEADOS : "sucursal"
    PERSONAS ||--o| USUARIOS : "persona"
    USUARIOS ||--o{ USUARIO_ROLES : "usuario"
    ROLES ||--o{ USUARIO_ROLES : "rol"
    SUCURSALES |o--o{ USUARIO_ROLES : "sucursal"
    EMPLEADOS ||--o{ EMPLEADO_FRANJAS : "empleado"
    FRANJAS_HORARIAS ||--o{ EMPLEADO_FRANJAS : "franja"
    EMPLEADOS ||--o{ ASISTENCIAS : "empleado"
    EMPLEADOS |o--o{ ASISTENCIAS : "corregida_por"
    PERSONAS |o--o| CLIENTES : "persona"
    EMPRESAS |o--o| CLIENTES : "empresa"
    PERSONAS |o--o| PROVEEDORES : "persona"
    EMPRESAS |o--o| PROVEEDORES : "empresa"
    CATEGORIAS |o--o{ CATEGORIAS : "categoria_padre"
    ARCHIVOS |o--o{ CATEGORIAS : "foto"
    PRODUCTOS ||--o{ PRODUCTO_CATEGORIA : "producto"
    CATEGORIAS ||--o{ PRODUCTO_CATEGORIA : "categoria"
    PRODUCTOS ||--o{ PRODUCTO_FOTOS : "producto"
    ARCHIVOS ||--o{ PRODUCTO_FOTOS : "archivo"
    SUCURSALES ||--o{ PRODUCTO_SUCURSAL : "sucursal"
    PRODUCTOS ||--o{ PRODUCTO_SUCURSAL : "producto"
    SUCURSALES ||--o{ PEDIDOS : "sucursal"
    PROVEEDORES ||--o{ PEDIDOS : "proveedor"
    EMPLEADOS ||--o{ PEDIDOS : "administrador"
    PEDIDOS ||--o{ DETALLES_PEDIDO : "pedido"
    PRODUCTOS ||--o{ DETALLES_PEDIDO : "producto"
    SUCURSALES ||--o{ COMPRAS : "sucursal"
    PROVEEDORES ||--o{ COMPRAS : "proveedor"
    PEDIDOS |o--o{ COMPRAS : "pedido"
    EMPLEADOS ||--o{ COMPRAS : "empleado"
    EMPLEADOS |o--o{ COMPRAS : "anulada_por"
    COMPRAS ||--o{ DETALLES_COMPRA : "compra"
    PRODUCTOS ||--o{ DETALLES_COMPRA : "producto"
    SUCURSALES ||--o{ VENTAS : "sucursal"
    CLIENTES ||--o{ VENTAS : "cliente"
    EMPLEADOS ||--o{ VENTAS : "empleado"
    EMPLEADOS |o--o{ VENTAS : "anulada_por"
    VENTAS ||--o{ DETALLES_VENTA : "venta"
    PRODUCTOS ||--o{ DETALLES_VENTA : "producto"
    CLIENTES ||--o{ PAGOS : "cliente"
    SUCURSALES ||--o{ PAGOS : "sucursal"
    EMPLEADOS ||--o{ PAGOS : "empleado"
    PAGOS ||--o{ PAGO_VENTAS : "pago"
    VENTAS ||--o{ PAGO_VENTAS : "venta"
    VENTAS ||--o{ DEVOLUCIONES : "venta"
    EMPLEADOS ||--o{ DEVOLUCIONES : "empleado"
    DEVOLUCIONES ||--o{ DETALLES_DEVOLUCION : "devolucion"
    DETALLES_VENTA ||--o{ DETALLES_DEVOLUCION : "detalle_venta"
    PRODUCTO_SUCURSAL ||--o{ LOTES_INVENTARIO : "sucursal"
    DETALLES_COMPRA |o--o{ LOTES_INVENTARIO : "detalle_compra"
    COMPRAS ||--o{ DEVOLUCIONES_COMPRA : "compra"
    EMPLEADOS ||--o{ DEVOLUCIONES_COMPRA : "empleado"
    DEVOLUCIONES_COMPRA ||--o{ DETALLES_DEVOLUCION_COMPRA : "devolucion_compra"
    LOTES_INVENTARIO ||--o{ DETALLES_DEVOLUCION_COMPRA : "lote"
    LOTES_INVENTARIO ||--o{ TRASLADOS : "lote_origen"
    LOTES_INVENTARIO ||--o| TRASLADOS : "lote_destino"
    EMPLEADOS ||--o{ TRASLADOS : "empleado"
    LOTES_INVENTARIO ||--o{ MOVIMIENTOS_INVENTARIO : "lote"
    DETALLES_VENTA |o--o{ MOVIMIENTOS_INVENTARIO : "detalle_venta"
    DETALLES_DEVOLUCION |o--o{ MOVIMIENTOS_INVENTARIO : "detalle_devolucion"
    DETALLES_DEVOLUCION_COMPRA |o--o{ MOVIMIENTOS_INVENTARIO : "detalle_devolucion_compra"
    TRASLADOS |o--o{ MOVIMIENTOS_INVENTARIO : "traslado"
    EMPLEADOS ||--o{ MOVIMIENTOS_INVENTARIO : "empleado"
    ROLES ||--o{ ROL_PERMISOS : "rol"
    PERMISOS ||--o{ ROL_PERMISOS : "permiso"
    USUARIOS ||--o{ TOKENS_REFRESCO : "usuario"
    EMPLEADOS |o--o{ SUCURSALES : "administrador"
```

## 4. Operaciones

Se llaman dentro de una transacción (`START TRANSACTION` … `COMMIT`). Si MySQL responde 1213 o 1205, la aplicación repite la operación.

| Operación | Qué hace |
|---|---|
| `recibir_lote` | Registra lo que llegó de una línea de compra; puede ser menos de lo facturado |
| `finalizar_venta` | Despacha cada línea desde el lote que vence primero y cierra la venta |
| `anular_venta`, `anular_compra` | Devuelven o retiran la mercancía y anulan con motivo |
| `aprobar_devolucion`, `aprobar_devolucion_compra` | Mueven el inventario y aprueban |
| `trasladar_lote` | Mueve parte de un lote a otra sede |

## 5. Vistas

| Vista | Muestra |
|---|---|
| `v_despacho_lotes` | De qué lote sacar; ordenar por `turno` |
| `v_inventario_sucursal` | Existencia vendible, vencida y en cuarentena |
| `v_ventas`, `v_compras` | Totales, pagos y saldo; unidades pendientes por llegar |
| `v_rentabilidad_lineas`, `v_rentabilidad_productos` | Ingreso, costo real de cada lote y utilidad |
| `v_conciliacion_inventario` | Lotes que no cuadran con el kardex; debe salir vacía |
| `v_empresa`, `v_sucursales`, `v_todas_transacciones` | Datos de la empresa y sedes; compras y ventas juntas |

## 6. Uso

**Base nueva:**

```bash
mysql -u root -p --default-character-set=utf8mb4 < Script.sql
```

**Departamentos y municipios** (se puede repetir; no cambia los que ya existan):

```bash
mysql -u root -p --default-character-set=utf8mb4 weber_v3 < datos/dane.sql
```

**Ver ejemplos:** en una base de pruebas, cargue después `pruebas/datos_ejemplo.sql`:

```bash
mysql -u root -p --default-character-set=utf8mb4 weber_v3 < pruebas/datos_ejemplo.sql
```

**Repetir las pruebas** (requiere Docker; usa su propio contenedor y lo borra al terminar):

```bash
bash pruebas/probar.sh
```

**Si ya instaló la 3.0:** haga un respaldo y ejecute `traslado/0003_permisos_y_sesiones.sql` en `weber_v3`. Agrega tres tablas y no cambia las demás.

**Si ya usa la v2:** `Script.sql` no la actualiza. Con la aplicación detenida y un respaldo probado:

1. En `weber`, ejecute `traslado/1_diagnostico.sql` y corrija cada fila que salga.
2. Cree `weber_v3` vacía y ejecute en ella, en este orden: `traslado/0001_tablas.sql`, `traslado/2_trasladar.sql`, `traslado/0002_vistas_y_reglas.sql` y `traslado/0003_permisos_y_sesiones.sql`.
3. Ejecute `traslado/3_verificar.sql` y revise las diferencias. `weber` queda intacta y sirve para volver atrás.

Los permisos de cada rol los carga la aplicación: `permisos` y `rol_permisos` quedan vacías.

La v2 no guardaba el IVA de cada producto: queda en 0 y hay que completarlo antes de vender.

Con el registro binario activo, crear los disparadores exige un usuario con privilegios suficientes o `log_bin_trust_function_creators=1`.

La conexión de la aplicación usa `time_zone = '+00:00'`: las fechas se guardan en UTC y se muestran en hora de Colombia.

La aplicación hecha para la v2 no funciona sin cambios sobre la v3: cambian tablas, columnas y la forma de vender.
