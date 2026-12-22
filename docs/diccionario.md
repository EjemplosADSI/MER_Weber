# Diccionario de datos: Weber v3

Una comercializadora de viveres con varias sedes compra, vende y recibe devoluciones; necesita saber que hay en cada bodega, que vence, quien debe y cuanto gana, sin que las cifras se contradigan.

Motor: mysql. 39 tablas, 316 columnas, 316 con descripción.

## Índice

| Tabla | Para qué sirve | Columnas | Filas iniciales | Por año |
|---|---|---|---|---|
| [archivos](#archivos) | Fotos y documentos; quien los usa los apunta con una clave foranea | 10 | 1500 | 300 |
| [asistencias](#asistencias) | Ingreso y salida del personal | 8 | 0 | 330 |
| [categorias](#categorias) | Categorias de productos, con subcategorias | 8 | 2 | 0 |
| [clientes](#clientes) | Quien compra: una persona o una empresa, nunca ambas. Lo que debe se lee en v_ventas | 6 | 900 | 2900 |
| [compras](#compras) | Factura del proveedor. Lo facturado va en sus lineas; lo que llego, en lotes_inventario | 14 | 0 | 660 |
| [datos_empresa](#datos_empresa) | Datos modificables de la empresa duena del sistema. Sede principal y gerente se leen en v_empresa | 6 | 1 | 0 |
| [departamentos](#departamentos) | Departamentos de Colombia segun el DANE | 6 | 33 | 0 |
| [detalles_compra](#detalles_compra) | Renglones de la factura del proveedor | 11 | 0 | 2000 |
| [detalles_devolucion](#detalles_devolucion) | Lineas devueltas por el cliente | 9 | 0 | 500 |
| [detalles_devolucion_compra](#detalles_devolucion_compra) | Lotes devueltos al proveedor | 6 | 2 | 0 |
| [detalles_pedido](#detalles_pedido) | Productos de cada pedido | 4 | 0 | 6600 |
| [detalles_venta](#detalles_venta) | Renglones de la factura de venta | 11 | 0 | 100000 |
| [devoluciones](#devoluciones) | Devoluciones de clientes | 10 | 0 | 400 |
| [devoluciones_compra](#devoluciones_compra) | Devoluciones al proveedor | 9 | 2 | 0 |
| [empleado_franjas](#empleado_franjas) | Horario semanal de cada empleado | 3 | 2 | 0 |
| [empleados](#empleados) | Vinculaciones laborales: una fila por periodo y sede, asi no se pierde la historia | 11 | 2 | 0 |
| [empresas](#empresas) | Empresas que compran o venden a Weber; la propia esta en datos_empresa | 12 | 2 | 0 |
| [franjas_horarias](#franjas_horarias) | Turnos de trabajo | 4 | 2 | 0 |
| [lotes_inventario](#lotes_inventario) | Mercancia recibida, con su costo y vencimiento | 12 | 1000 | 5000 |
| [movimientos_inventario](#movimientos_inventario) | Kardex: solo se agrega, nunca se cambia ni se borra | 14 | 1000 | 120000 |
| [municipios](#municipios) | Municipios de Colombia segun el DANE | 7 | 1123 | 0 |
| [pago_ventas](#pago_ventas) | A que ventas se aplica cada pago; un abono puede cubrir varias | 3 | 0 | 38000 |
| [pagos](#pagos) | Dinero recibido de clientes: pagos de contado y abonos | 11 | 0 | 38000 |
| [pedidos](#pedidos) | Lo que se le pide a un proveedor; todavia no es inventario | 8 | 0 | 660 |
| [permisos](#permisos) | Acciones que el sistema puede permitir | 3 | 90 | 5 |
| [personas](#personas) | Cada persona natural una sola vez, sea empleado, cliente, proveedor o varias cosas | 15 | 1000 | 3000 |
| [producto_categoria](#producto_categoria) | Categorias de cada producto | 5 | 1800 | 150 |
| [producto_fotos](#producto_fotos) | Fotos de cada producto | 3 | 1500 | 300 |
| [producto_sucursal](#producto_sucursal) | Catalogo, precio y topes propios de cada sede | 7 | 2400 | 200 |
| [productos](#productos) | Catalogo comun a todas las sedes | 12 | 1200 | 100 |
| [proveedores](#proveedores) | A quien se compra: una persona o una empresa | 8 | 2 | 0 |
| [rol_permisos](#rol_permisos) | Que puede hacer cada rol | 2 | 250 | 10 |
| [roles](#roles) | Roles del sistema | 3 | 2 | 0 |
| [sucursales](#sucursales) | Sedes de Weber; cada una vende y tiene su propia bodega | 14 | 2 | 0 |
| [tokens_refresco](#tokens_refresco) | Sesiones abiertas de cada cuenta | 7 | 0 | 9000 |
| [traslados](#traslados) | Mercancia que pasa de una sede a otra; se hace con trasladar_lote | 8 | 0 | 200 |
| [usuario_roles](#usuario_roles) | Que rol tiene cada cuenta y en que sede | 6 | 2 | 0 |
| [usuarios](#usuarios) | Cuentas de ingreso; clientes y proveedores no tienen | 8 | 2 | 0 |
| [ventas](#ventas) | Factura de venta. El total se calcula en v_ventas; no se borra, se anula | 12 | 0 | 40000 |

# Tablas

## archivos

Fotos y documentos; quien los usa los apunta con una clave foranea

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | uuid | char(36) | Sí | única |  |  |  | Identificador publico para las direcciones web |  |
| 3 | nombre_original | varchar(200) | Sí |  |  |  |  | Nombre con el que se subio |  |
| 4 | descripcion | varchar(300) | No |  |  |  |  | Que muestra; NULL si no se escribio |  |
| 5 | ruta_archivo | varchar(500) | Sí | única |  |  |  | Ruta en el almacenamiento; el archivo no se guarda en la base |  |
| 6 | extension | varchar(10) | Sí |  |  | regexp_like(extension,_utf8mb4'^[a-z0-9]{1,10}$',_utf8mb4'c') |  | Extension sin punto, en minusculas |  |
| 7 | tipo_archivo | enum | Sí |  | imagen | imagen, documento, video, otro |  | Clase de archivo |  |
| 8 | metadatos | json | No |  |  | (json_type(metadatos) = _utf8mb4'OBJECT') |  | Datos tecnicos: ancho, alto, camara |  |
| 9 | estado | enum('activo','archivado') | Sí |  | activo | activo, archivado |  | Archivado no se muestra |  |
| 10 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_archivos_extension`: regexp_like(extension,_utf8mb4'^[a-z0-9]{1,10}$',_utf8mb4'c')
- `ck_archivos_metadatos`: (json_type(metadatos) = _utf8mb4'OBJECT')

**La usan**

- categorias por (foto_id), al borrar SET NULL
- personas por (foto_id), al borrar SET NULL
- producto_fotos por (archivo_id), al borrar CASCADE

**Índices**

- `PRIMARY` único: id
- `uq_archivos_ruta` único: ruta_archivo
- `uq_archivos_uuid` único: uuid

## asistencias

Ingreso y salida del personal

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | empleado_id | bigint unsigned | Sí | FK, única (con otras) → empleados.id |  |  |  | Vinculacion que marca |  |
| 3 | entrada_en | datetime | Sí | única (con otras) |  | ((salida_en > entrada_en) and (timestampdiff(HOUR,entrada_en,salida_en) < 24)) |  | Entrada en UTC |  |
| 4 | salida_en | datetime | No |  |  | ((salida_en > entrada_en) and (timestampdiff(HOUR,entrada_en,salida_en) < 24)) |  | Salida en UTC; NULL si sigue adentro |  |
| 5 | corregida_por_id | bigint unsigned | No | FK → empleados.id |  | ((corregida_por_id is null) = (motivo_correccion is null)) |  | Quien modifico la marca; NULL si nadie |  |
| 6 | motivo_correccion | varchar(300) | No |  |  | ((corregida_por_id is null) = (motivo_correccion is null)) |  | Por que se modifico |  |
| 7 | empleado_adentro | bigint unsigned | No | única | calculada |  |  | Impide dos entradas abiertas |  |
| 8 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_asistencias_horas`: ((salida_en > entrada_en) and (timestampdiff(HOUR,entrada_en,salida_en) < 24))
- `ck_asistencias_correccion`: ((corregida_por_id is null) = (motivo_correccion is null))

**Depende de**

- `fk_asistencias_corrector`: (corregida_por_id) → empleados (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_asistencias_empleado`: (empleado_id) → empleados (id), al borrar RESTRICT, al cambiar NO ACTION

**Índices**

- `fk_asistencias_corrector`: corregida_por_id
- `PRIMARY` único: id
- `uq_asistencias_abierta` único: empleado_adentro
- `uq_asistencias_entrada` único: empleado_id, entrada_en

## categorias

Categorias de productos, con subcategorias

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | nombre | varchar(100) | Sí | única (con otras) |  | (char_length(trim(nombre)) > 0) |  | Nombre visible |  |
| 3 | descripcion | varchar(1000) | No |  |  |  |  | Que agrupa |  |
| 4 | categoria_padre_id | bigint unsigned | No | FK → categorias.id |  |  |  | Categoria que la contiene; NULL si es de primer nivel |  |
| 5 | foto_id | bigint unsigned | No | FK → archivos.id |  |  |  | Foto de la categoria |  |
| 6 | estado | enum('Activo','Inactivo') | Sí |  | Activo | Activo, Inactivo |  | Inactivo no se muestra |  |
| 7 | nivel | bigint unsigned | Sí | única (con otras) | calculada |  |  | Hace que dos de primer nivel tambien choquen |  |
| 8 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_categorias_nombre`: (char_length(trim(nombre)) > 0)

**Depende de**

- `fk_categorias_foto`: (foto_id) → archivos (id), al borrar SET NULL, al cambiar NO ACTION
- `fk_categorias_padre`: (categoria_padre_id) → categorias (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- categorias por (categoria_padre_id), al borrar RESTRICT
- producto_categoria por (categoria_id), al borrar RESTRICT

**Índices**

- `fk_categorias_foto`: foto_id
- `fk_categorias_padre`: categoria_padre_id
- `PRIMARY` único: id
- `uq_categorias_nombre` único: nivel, nombre

**Disparadores**

- `tg_categorias_insertar`
- `tg_categorias_mover`

## clientes

Quien compra: una persona o una empresa, nunca ambas. Lo que debe se lee en v_ventas

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | persona_id | bigint unsigned | No | FK, única → personas.id |  | ((persona_id is null) <> (empresa_id is null)) |  | Si es persona natural |  |
| 3 | empresa_id | bigint unsigned | No | FK, única → empresas.id |  | ((persona_id is null) <> (empresa_id is null)) |  | Si es empresa |  |
| 4 | limite_credito | decimal(15,2) | Sí |  | 0.00 | (limite_credito >= 0) |  | Cupo en pesos; 0 si solo compra de contado |  |
| 5 | estado | enum('Activo','Inactivo','Bloqueado') | Sí |  | Activo | Activo, Inactivo, Bloqueado |  | Bloqueado no recibe credito |  |
| 6 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_clientes_titular`: ((persona_id is null) <> (empresa_id is null))
- `ck_clientes_credito`: (limite_credito >= 0)

**Depende de**

- `fk_clientes_empresa`: (empresa_id) → empresas (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_clientes_persona`: (persona_id) → personas (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- pagos por (cliente_id), al borrar RESTRICT
- ventas por (cliente_id), al borrar RESTRICT

**Índices**

- `PRIMARY` único: id
- `uq_clientes_empresa` único: empresa_id
- `uq_clientes_persona` único: persona_id

## compras

Factura del proveedor. Lo facturado va en sus lineas; lo que llego, en lotes_inventario

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK, única (con otras) | autonumérico |  |  | Identificador interno |  |
| 2 | sucursal_id | bigint unsigned | Sí | FK, única (con otras) → sucursales.id |  |  |  | Sede que compra |  |
| 3 | proveedor_id | bigint unsigned | Sí | FK, única (con otras) → proveedores.id |  |  |  | Quien factura |  |
| 4 | pedido_id | bigint unsigned | No | FK → pedidos.id |  |  |  | Pedido que la origino; NULL si fue compra directa |  |
| 5 | numero_factura | varchar(80) | Sí | única (con otras) |  |  |  | Numero de la factura del proveedor |  |
| 6 | empleado_id | bigint unsigned | Sí | FK → empleados.id |  |  |  | Quien la registra; trabaja en la misma sede |  |
| 7 | fecha | datetime | Sí |  |  |  |  | Fecha de la factura en UTC |  |
| 8 | metodo_pago | enum | Sí |  | Efectivo | Efectivo, Tarjeta_Debito, Tarjeta_Credito, Transferencia, Credito, Mixto |  | Como se paga al proveedor; informativo |  |
| 9 | estado | enum('Borrador','Finalizada','Anulada') | Sí |  | Borrador | Borrador, Finalizada, Anulada |  | Solo en Borrador se editan sus lineas |  |
| 10 | observaciones | varchar(1000) | No |  |  |  |  | Notas |  |
| 11 | anulada_en | datetime | No |  |  | (((estado = _utf8mb4'Anulada') and (anulada_en is not null) and (anulada_por_id is not null) and (motivo_anulacion is not null)) or ((estado <> _utf8mb4'Anulada') and (anulada_en is null) and (anulada_por_id is null) and (motivo_anulacion is null))) |  | Cuando se anulo, en UTC |  |
| 12 | anulada_por_id | bigint unsigned | No | FK → empleados.id |  | (((estado = _utf8mb4'Anulada') and (anulada_en is not null) and (anulada_por_id is not null) and (motivo_anulacion is not null)) or ((estado <> _utf8mb4'Anulada') and (anulada_en is null) and (anulada_por_id is null) and (motivo_anulacion is null))) |  | Quien la anulo |  |
| 13 | motivo_anulacion | varchar(300) | No |  |  | (((estado = _utf8mb4'Anulada') and (anulada_en is not null) and (anulada_por_id is not null) and (motivo_anulacion is not null)) or ((estado <> _utf8mb4'Anulada') and (anulada_en is null) and (anulada_por_id is null) and (motivo_anulacion is null))) |  | Por que se anulo |  |
| 14 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_compras_anulacion`: (((estado = _utf8mb4'Anulada') and (anulada_en is not null) and (anulada_por_id is not null) and (motivo_anulacion is not null)) or ((estado <> _utf8mb4'Anulada') and (anulada_en is null) and (anulada_por_id is null) and (motivo_anulacion is null)))

**Depende de**

- `fk_compras_anulador`: (anulada_por_id) → empleados (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_compras_empleado`: (empleado_id, sucursal_id) → empleados (id, sucursal_id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_compras_pedido`: (pedido_id, sucursal_id, proveedor_id) → pedidos (id, sucursal_id, proveedor_id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_compras_proveedor`: (proveedor_id) → proveedores (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_compras_sucursal`: (sucursal_id) → sucursales (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- detalles_compra por (compra_id), al borrar RESTRICT
- devoluciones_compra por (compra_id, sucursal_id), al borrar RESTRICT

**Índices**

- `fk_compras_anulador`: anulada_por_id
- `fk_compras_empleado`: empleado_id, sucursal_id
- `fk_compras_pedido`: pedido_id, sucursal_id, proveedor_id
- `idx_compras_sucursal`: sucursal_id, fecha
- `PRIMARY` único: id
- `uq_compras_factura` único: proveedor_id, numero_factura
- `uq_compras_sede` único: id, sucursal_id

**Disparadores**

- `tg_compras_nacer`
- `tg_compras_cambiar`

## datos_empresa

Datos modificables de la empresa duena del sistema. Sede principal y gerente se leen en v_empresa

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | tinyint unsigned | Sí | PK | 1 | (id = 1) |  | Siempre 1: cada empresa que usa el sistema tiene su propia base |  |
| 2 | razon_social | varchar(150) | Sí |  |  |  |  | Nombre legal que sale en la factura |  |
| 3 | nit | varchar(12) | Sí |  |  | regexp_like(nit,_utf8mb4'^[1-9][0-9]{5,9}-[0-9]$') |  | NIT con digito de verificacion |  |
| 4 | telefono | varchar(16) | Sí |  |  | regexp_like(telefono,_utf8mb4'^[+][1-9][0-9]{7,14}$') |  | Formato internacional | Dato de contacto de una empresa o sede, no de una persona |
| 5 | email | varchar(254) | No |  |  | (email like _utf8mb4'%_@_%') |  | Correo corporativo | Dato de contacto de una empresa o sede, no de una persona |
| 6 | actualizado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Ultimo cambio en UTC |  |

**Reglas**

- `ck_datos_empresa_unica`: (id = 1)
- `ck_datos_empresa_nit`: regexp_like(nit,_utf8mb4'^[1-9][0-9]{5,9}-[0-9]$')
- `ck_datos_empresa_telefono`: regexp_like(telefono,_utf8mb4'^[+][1-9][0-9]{7,14}$')
- `ck_datos_empresa_email`: (email like _utf8mb4'%_@_%')

**Índices**

- `PRIMARY` único: id

## departamentos

Departamentos de Colombia segun el DANE

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | nombre | varchar(100) | Sí | única |  |  |  | Nombre oficial |  |
| 3 | codigo_dane | char(2) | Sí | única |  | regexp_like(codigo_dane,_utf8mb4'^[0-9]{2}$') |  | Codigo DANE con su cero inicial: 05 es Antioquia |  |
| 4 | region | enum | Sí |  |  | Caribe, Centro Oriente, Centro Sur, Eje Cafetero - Antioquia, Llano, Pacífico |  | Region del pais |  |
| 5 | estado | enum('Activo','Inactivo') | Sí |  | Activo | Activo, Inactivo |  | Inactivo no se ofrece en formularios nuevos |  |
| 6 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_departamentos_dane`: regexp_like(codigo_dane,_utf8mb4'^[0-9]{2}$')

**La usan**

- municipios por (departamento_id), al borrar RESTRICT

**Índices**

- `PRIMARY` único: id
- `uq_departamentos_dane` único: codigo_dane
- `uq_departamentos_nombre` único: nombre

## detalles_compra

Renglones de la factura del proveedor

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | compra_id | bigint unsigned | Sí | FK, única (con otras) → compras.id |  |  |  | Compra |  |
| 3 | linea | smallint unsigned | Sí | única (con otras) |  |  |  | Renglon de la factura |  |
| 4 | producto_id | bigint unsigned | Sí | FK → productos.id |  |  |  | Producto facturado |  |
| 5 | cantidad | decimal(12,3) | Sí |  |  | (cantidad > 0); ((descuento >= 0) and (descuento <= round((cantidad * precio_unitario),2))) |  | Unidades facturadas |  |
| 6 | precio_unitario | decimal(15,2) | Sí |  |  | (precio_unitario >= 0); ((descuento >= 0) and (descuento <= round((cantidad * precio_unitario),2))) |  | Precio de compra en pesos, sin IVA |  |
| 7 | descuento | decimal(15,2) | Sí |  | 0.00 | ((descuento >= 0) and (descuento <= round((cantidad * precio_unitario),2))) |  | Descuento de la linea en pesos |  |
| 8 | impuesto_porcentaje | decimal(5,2) | Sí |  | 0.00 | (impuesto_porcentaje between 0 and 100) |  | IVA cobrado |  |
| 9 | subtotal | decimal(15,2) | No |  | calculada |  |  | Base sin IVA |  |
| 10 | impuesto | decimal(15,2) | No |  | calculada |  |  | IVA en pesos |  |
| 11 | observaciones | varchar(255) | No |  |  |  |  | Notas |  |

**Reglas**

- `ck_detalles_compra_cantidad`: (cantidad > 0)
- `ck_detalles_compra_precio`: (precio_unitario >= 0)
- `ck_detalles_compra_descuento`: ((descuento >= 0) and (descuento <= round((cantidad * precio_unitario),2)))
- `ck_detalles_compra_impuesto`: (impuesto_porcentaje between 0 and 100)

**Depende de**

- `fk_detalles_compra_compra`: (compra_id) → compras (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_detalles_compra_producto`: (producto_id) → productos (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- lotes_inventario por (detalle_compra_id), al borrar RESTRICT

**Índices**

- `fk_detalles_compra_producto`: producto_id
- `PRIMARY` único: id
- `uq_detalles_compra_linea` único: compra_id, linea

**Disparadores**

- `tg_detalles_compra_insertar`
- `tg_detalles_compra_cambiar`
- `tg_detalles_compra_borrar`

## detalles_devolucion

Lineas devueltas por el cliente

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | devolucion_id | bigint unsigned | Sí | FK, única (con otras) → devoluciones.id |  |  |  | Devolucion |  |
| 3 | venta_id | bigint unsigned | Sí | FK → detalles_venta.venta_id |  |  |  | Obliga a que la linea sea de la misma venta |  |
| 4 | detalle_venta_id | bigint unsigned | Sí | FK, única (con otras) → detalles_venta.id |  |  |  | Linea vendida; de ahi salen producto y precio |  |
| 5 | cantidad_devuelta | decimal(12,3) | Sí |  |  | (cantidad_devuelta > 0) |  | Unidades devueltas; sumadas no pasan de lo vendido |  |
| 6 | monto_reintegrado | decimal(15,2) | Sí |  |  | (monto_reintegrado >= 0) |  | Pesos con IVA; no pasa de lo que se pago por esas unidades |  |
| 7 | motivo | enum | Sí |  |  | Producto_Defectuoso, Error_Cantidad, Error_Producto, Cliente_No_Satisfecho, Vencimiento, Otro |  | Causa |  |
| 8 | retorna_a_inventario | tinyint(1) | Sí |  |  |  |  | Falso si el producto ya no se puede vender |  |
| 9 | observaciones | varchar(255) | No |  |  |  |  | Notas |  |

**Reglas**

- `ck_detalles_devolucion_cantidad`: (cantidad_devuelta > 0)
- `ck_detalles_devolucion_monto`: (monto_reintegrado >= 0)

**Depende de**

- `fk_detalles_devolucion_documento`: (devolucion_id, venta_id) → devoluciones (id, venta_id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_detalles_devolucion_linea`: (detalle_venta_id, venta_id) → detalles_venta (id, venta_id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- movimientos_inventario por (detalle_devolucion_id), al borrar RESTRICT

**Índices**

- `fk_detalles_devolucion_documento`: devolucion_id, venta_id
- `fk_detalles_devolucion_linea`: detalle_venta_id, venta_id
- `PRIMARY` único: id
- `uq_detalles_devolucion_linea` único: devolucion_id, detalle_venta_id

**Disparadores**

- `tg_detalles_devolucion_insertar`
- `tg_detalles_devolucion_cambiar`
- `tg_detalles_devolucion_borrar`

## detalles_devolucion_compra

Lotes devueltos al proveedor

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | devolucion_compra_id | bigint unsigned | Sí | FK, única (con otras) → devoluciones_compra.id |  |  |  | Devolucion |  |
| 3 | lote_id | bigint unsigned | Sí | FK, única (con otras) → lotes_inventario.id |  |  |  | Lote que se devuelve; debe venir de esa compra |  |
| 4 | cantidad_devuelta | decimal(12,3) | Sí |  |  | (cantidad_devuelta > 0) |  | Unidades devueltas |  |
| 5 | monto_reintegrado | decimal(15,2) | Sí |  |  | (monto_reintegrado >= 0) |  | Pesos que reconoce el proveedor |  |
| 6 | motivo | enum | Sí |  |  | Producto_Defectuoso, Error_Cantidad, Error_Producto, Vencimiento, Otro |  | Causa |  |

**Reglas**

- `ck_detalles_devolucion_compra_cantidad`: (cantidad_devuelta > 0)
- `ck_detalles_devolucion_compra_monto`: (monto_reintegrado >= 0)

**Depende de**

- `fk_detalles_devolucion_compra_documento`: (devolucion_compra_id) → devoluciones_compra (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_detalles_devolucion_compra_lote`: (lote_id) → lotes_inventario (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- movimientos_inventario por (detalle_devolucion_compra_id), al borrar RESTRICT

**Índices**

- `fk_detalles_devolucion_compra_lote`: lote_id
- `PRIMARY` único: id
- `uq_detalles_devolucion_compra_lote` único: devolucion_compra_id, lote_id

**Disparadores**

- `tg_detalles_devolucion_compra_insertar`
- `tg_detalles_devolucion_compra_cambiar`
- `tg_detalles_devolucion_compra_borrar`

## detalles_pedido

Productos de cada pedido

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | pedido_id | bigint unsigned | Sí | PK, FK → pedidos.id |  |  |  | Pedido |  |
| 2 | producto_id | bigint unsigned | Sí | PK, FK → productos.id |  |  |  | Producto pedido |  |
| 3 | cantidad | decimal(12,3) | Sí |  |  | (cantidad > 0) |  | Unidades pedidas |  |
| 4 | precio_unitario | decimal(15,2) | Sí |  |  | (precio_unitario >= 0) |  | Precio acordado en pesos, sin IVA |  |

**Reglas**

- `ck_detalles_pedido_cantidad`: (cantidad > 0)
- `ck_detalles_pedido_precio`: (precio_unitario >= 0)

**Depende de**

- `fk_detalles_pedido_pedido`: (pedido_id) → pedidos (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_detalles_pedido_producto`: (producto_id) → productos (id), al borrar RESTRICT, al cambiar NO ACTION

**Índices**

- `fk_detalles_pedido_producto`: producto_id
- `PRIMARY` único: pedido_id, producto_id

## detalles_venta

Renglones de la factura de venta

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK, única (con otras) | autonumérico |  |  | Identificador interno |  |
| 2 | venta_id | bigint unsigned | Sí | FK, única (con otras) → ventas.id |  |  |  | Venta |  |
| 3 | linea | smallint unsigned | Sí | única (con otras) |  |  |  | Renglon de la factura |  |
| 4 | producto_id | bigint unsigned | Sí | FK → productos.id |  |  |  | Producto vendido |  |
| 5 | cantidad | decimal(12,3) | Sí |  |  | (cantidad > 0); ((descuento >= 0) and (descuento <= round((cantidad * precio_unitario),2))) |  | Unidades vendidas |  |
| 6 | precio_unitario | decimal(15,2) | Sí |  |  | (precio_unitario >= 0); ((descuento >= 0) and (descuento <= round((cantidad * precio_unitario),2))) |  | Precio cobrado en pesos, sin IVA; copia del de la sede ese dia |  |
| 7 | descuento | decimal(15,2) | Sí |  | 0.00 | ((descuento >= 0) and (descuento <= round((cantidad * precio_unitario),2))) |  | Descuento de la linea en pesos |  |
| 8 | impuesto_porcentaje | decimal(5,2) | Sí |  |  | (impuesto_porcentaje between 0 and 100) |  | IVA cobrado ese dia |  |
| 9 | subtotal | decimal(15,2) | No |  | calculada |  |  | Base sin IVA |  |
| 10 | impuesto | decimal(15,2) | No |  | calculada |  |  | IVA en pesos |  |
| 11 | observaciones | varchar(255) | No |  |  |  |  | Notas |  |

**Reglas**

- `ck_detalles_venta_cantidad`: (cantidad > 0)
- `ck_detalles_venta_precio`: (precio_unitario >= 0)
- `ck_detalles_venta_descuento`: ((descuento >= 0) and (descuento <= round((cantidad * precio_unitario),2)))
- `ck_detalles_venta_impuesto`: (impuesto_porcentaje between 0 and 100)

**Depende de**

- `fk_detalles_venta_producto`: (producto_id) → productos (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_detalles_venta_venta`: (venta_id) → ventas (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- detalles_devolucion por (detalle_venta_id, venta_id), al borrar RESTRICT
- movimientos_inventario por (detalle_venta_id), al borrar RESTRICT

**Índices**

- `fk_detalles_venta_producto`: producto_id
- `PRIMARY` único: id
- `uq_detalles_venta_documento` único: id, venta_id
- `uq_detalles_venta_linea` único: venta_id, linea

**Disparadores**

- `tg_detalles_venta_insertar`
- `tg_detalles_venta_cambiar`
- `tg_detalles_venta_borrar`

## devoluciones

Devoluciones de clientes

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK, única (con otras) | autonumérico |  |  | Identificador interno |  |
| 2 | venta_id | bigint unsigned | Sí | FK, única (con otras) → ventas.id |  |  |  | Venta que se devuelve |  |
| 3 | sucursal_id | bigint unsigned | Sí | FK, única (con otras) → ventas.sucursal_id |  |  |  | La misma sede de la venta |  |
| 4 | numero | varchar(50) | Sí | única (con otras) |  |  |  | Consecutivo de la sede |  |
| 5 | empleado_id | bigint unsigned | Sí | FK → empleados.id |  |  |  | Quien la registra; trabaja en la misma sede |  |
| 6 | fecha | datetime | Sí |  |  |  |  | Momento en UTC |  |
| 7 | forma_reintegro | enum | Sí |  | Efectivo | Efectivo, Transferencia, Abono_Deuda |  | Abono_Deuda reduce lo que debe por esa venta |  |
| 8 | estado | enum | Sí |  | Pendiente | Pendiente, Aprobada, Rechazada |  | Se aprueba con aprobar_devolucion |  |
| 9 | observaciones | varchar(1000) | Sí |  |  |  |  | Que paso |  |
| 10 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Depende de**

- `fk_devoluciones_empleado`: (empleado_id, sucursal_id) → empleados (id, sucursal_id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_devoluciones_venta`: (venta_id, sucursal_id) → ventas (id, sucursal_id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- detalles_devolucion por (devolucion_id, venta_id), al borrar RESTRICT

**Índices**

- `fk_devoluciones_empleado`: empleado_id, sucursal_id
- `fk_devoluciones_venta`: venta_id, sucursal_id
- `PRIMARY` único: id
- `uq_devoluciones_numero` único: sucursal_id, numero
- `uq_devoluciones_venta` único: id, venta_id

**Disparadores**

- `tg_devoluciones_nacer`
- `tg_devoluciones_cambiar`

## devoluciones_compra

Devoluciones al proveedor

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | compra_id | bigint unsigned | Sí | FK → compras.id |  |  |  | Compra que se devuelve |  |
| 3 | sucursal_id | bigint unsigned | Sí | FK, única (con otras) → empleados.sucursal_id |  |  |  | La misma sede de la compra |  |
| 4 | numero | varchar(50) | Sí | única (con otras) |  |  |  | Consecutivo de la sede |  |
| 5 | empleado_id | bigint unsigned | Sí | FK → empleados.id |  |  |  | Quien la registra; trabaja en la misma sede |  |
| 6 | fecha | datetime | Sí |  |  |  |  | Momento en UTC |  |
| 7 | estado | enum | Sí |  | Pendiente | Pendiente, Aprobada, Rechazada |  | Se aprueba con aprobar_devolucion_compra |  |
| 8 | observaciones | varchar(1000) | Sí |  |  |  |  | Que paso |  |
| 9 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Depende de**

- `fk_devoluciones_compra_compra`: (compra_id, sucursal_id) → compras (id, sucursal_id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_devoluciones_compra_empleado`: (empleado_id, sucursal_id) → empleados (id, sucursal_id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- detalles_devolucion_compra por (devolucion_compra_id), al borrar RESTRICT

**Índices**

- `fk_devoluciones_compra_compra`: compra_id, sucursal_id
- `fk_devoluciones_compra_empleado`: empleado_id, sucursal_id
- `PRIMARY` único: id
- `uq_devoluciones_compra_numero` único: sucursal_id, numero

**Disparadores**

- `tg_devoluciones_compra_nacer`
- `tg_devoluciones_compra_cambiar`

## empleado_franjas

Horario semanal de cada empleado

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | empleado_id | bigint unsigned | Sí | PK, FK → empleados.id |  |  |  | Vinculacion |  |
| 2 | dia | enum | Sí | PK |  | Lunes, Martes, Miércoles, Jueves, Viernes, Sábado, Domingo |  | Dia de la semana |  |
| 3 | franja_id | bigint unsigned | Sí | PK, FK → franjas_horarias.id |  |  |  | Turno de ese dia |  |

**Depende de**

- `fk_empleado_franjas_empleado`: (empleado_id) → empleados (id), al borrar CASCADE, al cambiar NO ACTION
- `fk_empleado_franjas_franja`: (franja_id) → franjas_horarias (id), al borrar RESTRICT, al cambiar NO ACTION

**Índices**

- `fk_empleado_franjas_franja`: franja_id
- `PRIMARY` único: empleado_id, dia, franja_id

## empleados

Vinculaciones laborales: una fila por periodo y sede, asi no se pierde la historia

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK, única (con otras) | autonumérico |  |  | Identificador de la vinculacion |  |
| 2 | persona_id | bigint unsigned | Sí | FK → personas.id |  |  |  | Persona contratada |  |
| 3 | sucursal_id | bigint unsigned | Sí | FK, única (con otras) → sucursales.id |  |  |  | Sede durante esta vinculacion |  |
| 4 | codigo_empleado | varchar(20) | Sí | única |  |  |  | Codigo de esta vinculacion |  |
| 5 | cargo | varchar(60) | Sí |  | Vendedor |  |  | Cargo |  |
| 6 | fecha_contratacion | date | Sí |  |  | (fecha_terminacion >= fecha_contratacion) |  | Primer dia |  |
| 7 | fecha_terminacion | date | No |  |  | (fecha_terminacion >= fecha_contratacion); ((estado = _utf8mb4'Retirado') = (fecha_terminacion is not null)) |  | Ultimo dia; NULL si sigue. Un traslado cierra esta fila y abre otra |  |
| 8 | salario | decimal(12,2) | No |  |  | (salario > 0) |  | Salario mensual en pesos; NULL si no se registra | Identificar, contactar, facturar o contratar; se corrige a pedido y se anonimiza cuando vence la obligacion de conservar facturas |
| 9 | estado | enum | Sí |  | Activo | Activo, Inactivo, Vacaciones, Retirado |  | Retirado exige fecha de terminacion |  |
| 10 | persona_vigente | bigint unsigned | No | única | calculada |  |  | Permite una sola vinculacion abierta por persona |  |
| 11 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_empleados_fechas`: (fecha_terminacion >= fecha_contratacion)
- `ck_empleados_retiro`: ((estado = _utf8mb4'Retirado') = (fecha_terminacion is not null))
- `ck_empleados_salario`: (salario > 0)

**Depende de**

- `fk_empleados_persona`: (persona_id) → personas (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_empleados_sucursal`: (sucursal_id) → sucursales (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- asistencias por (corregida_por_id), al borrar RESTRICT
- asistencias por (empleado_id), al borrar RESTRICT
- compras por (anulada_por_id), al borrar RESTRICT
- compras por (empleado_id, sucursal_id), al borrar RESTRICT
- devoluciones por (empleado_id, sucursal_id), al borrar RESTRICT
- devoluciones_compra por (empleado_id, sucursal_id), al borrar RESTRICT
- empleado_franjas por (empleado_id), al borrar CASCADE
- movimientos_inventario por (empleado_id), al borrar RESTRICT
- pagos por (empleado_id, sucursal_id), al borrar RESTRICT
- pedidos por (administrador_id), al borrar RESTRICT
- sucursales por (administrador_id, id), al borrar RESTRICT
- traslados por (empleado_id), al borrar RESTRICT
- ventas por (anulada_por_id), al borrar RESTRICT
- ventas por (empleado_id, sucursal_id), al borrar RESTRICT

**Índices**

- `fk_empleados_persona`: persona_id
- `fk_empleados_sucursal`: sucursal_id
- `PRIMARY` único: id
- `uq_empleados_codigo` único: codigo_empleado
- `uq_empleados_sede` único: id, sucursal_id
- `uq_empleados_vigente` único: persona_vigente

## empresas

Empresas que compran o venden a Weber; la propia esta en datos_empresa

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | nombre | varchar(150) | Sí |  |  |  |  | Razon social |  |
| 3 | nit | varchar(12) | Sí | única |  | regexp_like(nit,_utf8mb4'^[1-9][0-9]{5,9}-[0-9]$') |  | NIT sin puntos y con digito de verificacion: 900123456-7 |  |
| 4 | telefono | varchar(16) | No |  |  | regexp_like(telefono,_utf8mb4'^[+][1-9][0-9]{7,14}$') |  | Formato internacional | Dato de contacto de una empresa o sede, no de una persona |
| 5 | email | varchar(254) | No |  |  | (email like _utf8mb4'%_@_%') |  | Correo corporativo | Dato de contacto de una empresa o sede, no de una persona |
| 6 | direccion | varchar(300) | No |  |  |  |  | Direccion principal | Dato de contacto de una empresa o sede, no de una persona |
| 7 | municipio_id | bigint unsigned | No | FK → municipios.id |  |  |  | Municipio de la direccion |  |
| 8 | tipo_empresa | enum | Sí |  | SAS | Persona Natural, SAS, LTDA, SA, Cooperativa, Fundación, Otro |  | Forma juridica |  |
| 9 | estado | enum('Activo','Inactivo','Suspendido') | Sí |  | Activo | Activo, Inactivo, Suspendido |  | Situacion comercial |  |
| 10 | metadatos | json | No |  |  | (json_type(metadatos) = _utf8mb4'OBJECT') |  | Datos adicionales no estructurados |  |
| 11 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |
| 12 | actualizado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Ultimo cambio en UTC |  |

**Reglas**

- `ck_empresas_nit`: regexp_like(nit,_utf8mb4'^[1-9][0-9]{5,9}-[0-9]$')
- `ck_empresas_telefono`: regexp_like(telefono,_utf8mb4'^[+][1-9][0-9]{7,14}$')
- `ck_empresas_email`: (email like _utf8mb4'%_@_%')
- `ck_empresas_metadatos`: (json_type(metadatos) = _utf8mb4'OBJECT')

**Depende de**

- `fk_empresas_municipio`: (municipio_id) → municipios (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- clientes por (empresa_id), al borrar RESTRICT
- proveedores por (empresa_id), al borrar RESTRICT

**Índices**

- `fk_empresas_municipio`: municipio_id
- `PRIMARY` único: id
- `uq_empresas_nit` único: nit

## franjas_horarias

Turnos de trabajo

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | nombre | varchar(60) | Sí | única |  |  |  | Nombre del turno |  |
| 3 | inicio | time | Sí |  |  | (fin <> inicio) |  | Hora local de entrada |  |
| 4 | fin | time | Sí |  |  | (fin <> inicio) |  | Hora local de salida; menor que inicio si pasa la medianoche |  |

**Reglas**

- `ck_franjas_horas`: (fin <> inicio)

**La usan**

- empleado_franjas por (franja_id), al borrar RESTRICT

**Índices**

- `PRIMARY` único: id
- `uq_franjas_nombre` único: nombre

## lotes_inventario

Mercancia recibida, con su costo y vencimiento

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | sucursal_id | bigint unsigned | Sí | FK → producto_sucursal.sucursal_id |  |  |  | Bodega donde esta |  |
| 3 | producto_id | bigint unsigned | Sí | FK → producto_sucursal.producto_id |  |  |  | Producto |  |
| 4 | detalle_compra_id | bigint unsigned | No | FK, única (con otras) → detalles_compra.id |  |  |  | Renglon de compra que lo trajo; NULL en saldos iniciales, sobrantes y traslados |  |
| 5 | numero_lote | varchar(50) | Sí | única (con otras) |  |  |  | Numero impreso por el fabricante |  |
| 6 | fecha_fabricacion | date | No |  |  | (fecha_vencimiento > fecha_fabricacion) |  | NULL si no la trae |  |
| 7 | fecha_vencimiento | date | No |  |  | (fecha_vencimiento > fecha_fabricacion) |  | Ultimo dia en que se puede vender; NULL si no vence |  |
| 8 | costo_unitario | decimal(15,4) | Sí |  |  | (costo_unitario >= 0) |  | Costo por unidad en pesos, sin IVA |  |
| 9 | cantidad_inicial | decimal(12,3) | Sí |  |  | (cantidad_inicial > 0); ((cantidad_disponible >= 0) and (cantidad_disponible <= cantidad_inicial)) |  | Unidades que llegaron |  |
| 10 | cantidad_disponible | decimal(12,3) | Sí |  | 0.000 | ((cantidad_disponible >= 0) and (cantidad_disponible <= cantidad_inicial)) |  | Saldo; solo lo cambian los movimientos y siempre es igual a su suma |  |
| 11 | estado | enum('Disponible','Cuarentena') | Sí |  | Disponible | Disponible, Cuarentena |  | Agotado y vencido se deducen del saldo y la fecha |  |
| 12 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Ingreso en UTC |  |

**Reglas**

- `ck_lotes_inicial`: (cantidad_inicial > 0)
- `ck_lotes_disponible`: ((cantidad_disponible >= 0) and (cantidad_disponible <= cantidad_inicial))
- `ck_lotes_costo`: (costo_unitario >= 0)
- `ck_lotes_fechas`: (fecha_vencimiento > fecha_fabricacion)

**Depende de**

- `fk_lotes_catalogo`: (sucursal_id, producto_id) → producto_sucursal (sucursal_id, producto_id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_lotes_detalle_compra`: (detalle_compra_id) → detalles_compra (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- detalles_devolucion_compra por (lote_id), al borrar RESTRICT
- movimientos_inventario por (lote_id), al borrar RESTRICT
- traslados por (lote_destino_id), al borrar RESTRICT
- traslados por (lote_origen_id), al borrar RESTRICT

**Índices**

- `idx_lotes_despacho`: sucursal_id, producto_id, fecha_vencimiento, creado_en
- `PRIMARY` único: id
- `uq_lotes_recepcion` único: detalle_compra_id, numero_lote

**Disparadores**

- `tg_lotes_recibir`
- `tg_lotes_cambiar`

## movimientos_inventario

Kardex: solo se agrega, nunca se cambia ni se borra

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | lote_id | bigint unsigned | Sí | FK → lotes_inventario.id |  |  |  | Lote afectado; de ahi salen sede, producto y costo |  |
| 3 | tipo_movimiento | enum | Sí |  |  | Entrada_Compra, Salida_Venta, Devolucion_Cliente, Devolucion_Proveedor, Anulacion_Venta, Anulacion_Compra, Ajuste_Entrada, Ajuste_Salida, Traslado_Entrada, Traslado_Salida |  | El tipo decide si suma o resta |  |
| 4 | cantidad | decimal(12,3) | Sí |  |  | (cantidad > 0) |  | Unidades, siempre positivas |  |
| 5 | efecto | decimal(12,3) | No |  | calculada |  |  | Cantidad con signo: su suma es el saldo del lote |  |
| 6 | detalle_venta_id | bigint unsigned | No | FK → detalles_venta.id |  | (((tipo_movimiento in (_utf8mb4'Salida_Venta',_utf8mb4'Anulacion_Venta')) = (detalle_venta_id is not null)) and ((tipo_movimiento = _utf8mb4'Devolucion_Cliente') = (detalle_devolucion_id is not null)) and ((tipo_movimiento = _utf8mb4'Devolucion_Proveedor') = (detalle_devolucion_compra_id is not null)) and ((tipo_movimiento in (_utf8mb4'Traslado_Entrada',_utf8mb4'Traslado_Salida')) = (traslado_id is not null))) |  | Linea vendida o anulada |  |
| 7 | detalle_devolucion_id | bigint unsigned | No | FK → detalles_devolucion.id |  | (((tipo_movimiento in (_utf8mb4'Salida_Venta',_utf8mb4'Anulacion_Venta')) = (detalle_venta_id is not null)) and ((tipo_movimiento = _utf8mb4'Devolucion_Cliente') = (detalle_devolucion_id is not null)) and ((tipo_movimiento = _utf8mb4'Devolucion_Proveedor') = (detalle_devolucion_compra_id is not null)) and ((tipo_movimiento in (_utf8mb4'Traslado_Entrada',_utf8mb4'Traslado_Salida')) = (traslado_id is not null))) |  | Linea devuelta por el cliente |  |
| 8 | detalle_devolucion_compra_id | bigint unsigned | No | FK → detalles_devolucion_compra.id |  | (((tipo_movimiento in (_utf8mb4'Salida_Venta',_utf8mb4'Anulacion_Venta')) = (detalle_venta_id is not null)) and ((tipo_movimiento = _utf8mb4'Devolucion_Cliente') = (detalle_devolucion_id is not null)) and ((tipo_movimiento = _utf8mb4'Devolucion_Proveedor') = (detalle_devolucion_compra_id is not null)) and ((tipo_movimiento in (_utf8mb4'Traslado_Entrada',_utf8mb4'Traslado_Salida')) = (traslado_id is not null))) |  | Linea devuelta al proveedor |  |
| 9 | traslado_id | bigint unsigned | No | FK → traslados.id |  | (((tipo_movimiento in (_utf8mb4'Salida_Venta',_utf8mb4'Anulacion_Venta')) = (detalle_venta_id is not null)) and ((tipo_movimiento = _utf8mb4'Devolucion_Cliente') = (detalle_devolucion_id is not null)) and ((tipo_movimiento = _utf8mb4'Devolucion_Proveedor') = (detalle_devolucion_compra_id is not null)) and ((tipo_movimiento in (_utf8mb4'Traslado_Entrada',_utf8mb4'Traslado_Salida')) = (traslado_id is not null))) |  | Traslado entre sedes |  |
| 10 | causa_ajuste | enum | No |  |  | Conteo, Vencimiento, Daño, Robo, Consumo_Interno, Saldo_Inicial |  | Solo en ajustes; todo menos Conteo y Saldo_Inicial es merma |  |
| 11 | empleado_id | bigint unsigned | Sí | FK → empleados.id |  |  |  | Quien lo hizo |  |
| 12 | fecha | datetime | Sí |  |  |  |  | Momento en UTC |  |
| 13 | observaciones | varchar(255) | No |  |  | (((tipo_movimiento in (_utf8mb4'Ajuste_Entrada',_utf8mb4'Ajuste_Salida')) = (causa_ajuste is not null)) and ((causa_ajuste is null) or (observaciones is not null))) |  | Obligatorias en ajustes |  |
| 14 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_movimientos_cantidad`: (cantidad > 0)
- `ck_movimientos_origen`: (((tipo_movimiento in (_utf8mb4'Salida_Venta',_utf8mb4'Anulacion_Venta')) = (detalle_venta_id is not null)) and ((tipo_movimiento = _utf8mb4'Devolucion_Cliente') = (detalle_devolucion_id is not null)) and ((tipo_movimiento = _utf8mb4'Devolucion_Proveedor') = (detalle_devolucion_compra_id is not null)) and ((tipo_movimiento in (_utf8mb4'Traslado_Entrada',_utf8mb4'Traslado_Salida')) = (traslado_id is not null)))
- `ck_movimientos_ajuste`: (((tipo_movimiento in (_utf8mb4'Ajuste_Entrada',_utf8mb4'Ajuste_Salida')) = (causa_ajuste is not null)) and ((causa_ajuste is null) or (observaciones is not null)))

**Depende de**

- `fk_movimientos_detalle_venta`: (detalle_venta_id) → detalles_venta (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_movimientos_devolucion`: (detalle_devolucion_id) → detalles_devolucion (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_movimientos_devolucion_compra`: (detalle_devolucion_compra_id) → detalles_devolucion_compra (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_movimientos_empleado`: (empleado_id) → empleados (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_movimientos_lote`: (lote_id) → lotes_inventario (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_movimientos_traslado`: (traslado_id) → traslados (id), al borrar RESTRICT, al cambiar NO ACTION

**Índices**

- `fk_movimientos_detalle_venta`: detalle_venta_id
- `fk_movimientos_devolucion`: detalle_devolucion_id
- `fk_movimientos_devolucion_compra`: detalle_devolucion_compra_id
- `fk_movimientos_empleado`: empleado_id
- `fk_movimientos_traslado`: traslado_id
- `idx_movimientos_ajustes`: causa_ajuste, fecha
- `idx_movimientos_lote`: lote_id, fecha
- `PRIMARY` único: id

**Disparadores**

- `tg_movimientos_validar`
- `tg_movimientos_aplicar`
- `tg_movimientos_cambiar`
- `tg_movimientos_borrar`

## municipios

Municipios de Colombia segun el DANE

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | departamento_id | bigint unsigned | Sí | FK, única (con otras) → departamentos.id |  |  |  | Departamento al que pertenece |  |
| 3 | nombre | varchar(100) | Sí | única (con otras) |  |  |  | Nombre oficial |  |
| 4 | codigo_dane | char(5) | Sí | única |  | regexp_like(codigo_dane,_utf8mb4'^[0-9]{5}$') |  | Codigo DANE completo: 05001 es Medellin |  |
| 5 | abreviatura | varchar(10) | No |  |  |  |  | Nombre acortado; NULL si no tiene |  |
| 6 | estado | enum('Activo','Inactivo') | Sí |  | Activo | Activo, Inactivo |  | Inactivo no se ofrece en formularios nuevos |  |
| 7 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_municipios_dane`: regexp_like(codigo_dane,_utf8mb4'^[0-9]{5}$')

**Depende de**

- `fk_municipios_departamento`: (departamento_id) → departamentos (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- empresas por (municipio_id), al borrar RESTRICT
- personas por (municipio_id), al borrar RESTRICT
- sucursales por (municipio_id), al borrar RESTRICT

**Índices**

- `PRIMARY` único: id
- `uq_municipios_dane` único: codigo_dane
- `uq_municipios_nombre` único: departamento_id, nombre

## pago_ventas

A que ventas se aplica cada pago; un abono puede cubrir varias

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | pago_id | bigint unsigned | Sí | PK, FK → pagos.id |  |  |  | Pago |  |
| 2 | venta_id | bigint unsigned | Sí | PK, FK → ventas.id |  |  |  | Venta que cubre |  |
| 3 | valor | decimal(15,2) | Sí |  |  | (valor > 0) |  | Parte del pago aplicada a esta venta |  |

**Reglas**

- `ck_pago_ventas_valor`: (valor > 0)

**Depende de**

- `fk_pago_ventas_pago`: (pago_id) → pagos (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_pago_ventas_venta`: (venta_id) → ventas (id), al borrar RESTRICT, al cambiar NO ACTION

**Índices**

- `fk_pago_ventas_venta`: venta_id
- `PRIMARY` único: pago_id, venta_id

**Disparadores**

- `tg_pago_ventas_aplicar`
- `tg_pago_ventas_cambiar`

## pagos

Dinero recibido de clientes: pagos de contado y abonos

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | cliente_id | bigint unsigned | Sí | FK → clientes.id |  |  |  | Quien paga |  |
| 3 | sucursal_id | bigint unsigned | Sí | FK → sucursales.id |  |  |  | Sede que recibe |  |
| 4 | empleado_id | bigint unsigned | Sí | FK → empleados.id |  |  |  | Quien recibe; trabaja en la misma sede |  |
| 5 | metodo | enum | Sí | única (con otras) |  | Efectivo, Tarjeta_Debito, Tarjeta_Credito, Transferencia, Otro |  | Un pago mixto son varias filas |  |
| 6 | valor | decimal(15,2) | Sí |  |  | (valor > 0) |  | Pesos recibidos |  |
| 7 | referencia | varchar(80) | No | única (con otras) |  |  |  | Numero de aprobacion o transferencia; NULL en efectivo |  |
| 8 | fecha | datetime | Sí |  |  |  |  | Momento del pago en UTC |  |
| 9 | anulado_en | datetime | No |  |  | ((anulado_en is null) = (motivo_anulacion is null)) |  | Cuando se anulo; un pago no se borra ni se edita |  |
| 10 | motivo_anulacion | varchar(300) | No |  |  | ((anulado_en is null) = (motivo_anulacion is null)) |  | Por que se anulo |  |
| 11 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_pagos_valor`: (valor > 0)
- `ck_pagos_anulacion`: ((anulado_en is null) = (motivo_anulacion is null))

**Depende de**

- `fk_pagos_cliente`: (cliente_id) → clientes (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_pagos_empleado`: (empleado_id, sucursal_id) → empleados (id, sucursal_id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_pagos_sucursal`: (sucursal_id) → sucursales (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- pago_ventas por (pago_id), al borrar RESTRICT

**Índices**

- `fk_pagos_cliente`: cliente_id
- `fk_pagos_empleado`: empleado_id, sucursal_id
- `fk_pagos_sucursal`: sucursal_id
- `PRIMARY` único: id
- `uq_pagos_referencia` único: metodo, referencia

**Disparadores**

- `tg_pagos_cambiar`

## pedidos

Lo que se le pide a un proveedor; todavia no es inventario

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK, única (con otras) | autonumérico |  |  | Numero del pedido |  |
| 2 | sucursal_id | bigint unsigned | Sí | FK, única (con otras) → sucursales.id |  |  |  | Sede que pide y recibe |  |
| 3 | proveedor_id | bigint unsigned | Sí | FK, única (con otras) → proveedores.id |  |  |  | A quien se pide |  |
| 4 | administrador_id | bigint unsigned | Sí | FK → empleados.id |  |  |  | Quien pide: el administrador de la sede o el gerente |  |
| 5 | fecha | datetime | Sí |  |  |  |  | Momento del pedido en UTC |  |
| 6 | estado | enum('Enviado','Cerrado','Cancelado') | Sí |  | Enviado | Enviado, Cerrado, Cancelado |  | Cerrado: no se espera nada mas |  |
| 7 | observaciones | varchar(1000) | No |  |  |  |  | Indicaciones al proveedor |  |
| 8 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Depende de**

- `fk_pedidos_administrador`: (administrador_id) → empleados (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_pedidos_proveedor`: (proveedor_id) → proveedores (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_pedidos_sucursal`: (sucursal_id) → sucursales (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- compras por (pedido_id, sucursal_id, proveedor_id), al borrar RESTRICT
- detalles_pedido por (pedido_id), al borrar RESTRICT

**Índices**

- `fk_pedidos_administrador`: administrador_id
- `fk_pedidos_proveedor`: proveedor_id
- `idx_pedidos_sucursal`: sucursal_id, estado, fecha
- `PRIMARY` único: id
- `uq_pedidos_origen` único: id, sucursal_id, proveedor_id

**Disparadores**

- `tg_pedidos_autorizar`

## permisos

Acciones que el sistema puede permitir

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | nombre | varchar(100) | Sí | única |  | regexp_like(nombre,_utf8mb4'^[A-Z][A-Za-z]+:[A-Z][A-Za-z]+$',_utf8mb4'c') |  | Accion y sobre que, por ejemplo Create:Producto |  |
| 3 | descripcion | varchar(300) | No |  |  |  |  | Explicacion para quien asigna permisos |  |

**Reglas**

- `ck_permisos_nombre`: regexp_like(nombre,_utf8mb4'^[A-Z][A-Za-z]+:[A-Z][A-Za-z]+$',_utf8mb4'c')

**La usan**

- rol_permisos por (permiso_id), al borrar CASCADE

**Índices**

- `PRIMARY` único: id
- `uq_permisos_nombre` único: nombre

## personas

Cada persona natural una sola vez, sea empleado, cliente, proveedor o varias cosas

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | tipo_documento | enum('CC','CE','TI','RC','PAS','PPT') | Sí | única (con otras) |  | CC, CE, TI, RC, PAS, PPT |  | Tipo de documento; el NIT es de empresas |  |
| 3 | documento | varchar(20) | Sí | única (con otras) |  | (((tipo_documento = _utf8mb4'PAS') and regexp_like(documento,_utf8mb4'^[A-Z0-9]{5,20}$',_utf8mb4'c')) or ((tipo_documento <> _utf8mb4'PAS') and regexp_like(documento,_utf8mb4'^[1-9][0-9]{2,14}$'))) |  | Numero sin puntos ni espacios; texto porque identifica | Identificar, contactar, facturar o contratar; se corrige a pedido y se anonimiza cuando vence la obligacion de conservar facturas |
| 4 | nombres | varchar(80) | Sí |  |  | (char_length(trim(nombres)) > 0) |  | Nombres |  |
| 5 | apellidos | varchar(80) | Sí |  |  |  |  | Apellidos | Identificar, contactar, facturar o contratar; se corrige a pedido y se anonimiza cuando vence la obligacion de conservar facturas |
| 6 | telefono | varchar(16) | No |  |  | regexp_like(telefono,_utf8mb4'^[+][1-9][0-9]{7,14}$') |  | Formato internacional: +573001234567 | Identificar, contactar, facturar o contratar; se corrige a pedido y se anonimiza cuando vence la obligacion de conservar facturas |
| 7 | email | varchar(254) | No |  |  | (email like _utf8mb4'%_@_%') |  | Correo de contacto; puede diferir del de ingreso | Identificar, contactar, facturar o contratar; se corrige a pedido y se anonimiza cuando vence la obligacion de conservar facturas |
| 8 | direccion | varchar(300) | No |  |  |  |  | Direccion de residencia o entrega | Identificar, contactar, facturar o contratar; se corrige a pedido y se anonimiza cuando vence la obligacion de conservar facturas |
| 9 | municipio_id | bigint unsigned | No | FK → municipios.id |  |  |  | Municipio de la direccion |  |
| 10 | fecha_nacimiento | date | No |  |  |  |  | Obligatoria en la aplicacion para empleados | Identificar, contactar, facturar o contratar; se corrige a pedido y se anonimiza cuando vence la obligacion de conservar facturas |
| 11 | genero | enum | Sí |  | No especifica | Masculino, Femenino, Otro, No especifica |  | Genero declarado |  |
| 12 | foto_id | bigint unsigned | No | FK → archivos.id |  |  |  | Foto; a los empleados se les pide por seguridad |  |
| 13 | estado | enum('Activo','Inactivo') | Sí |  | Activo | Activo, Inactivo |  | Inactivo reemplaza al borrado: la persona se reactiva |  |
| 14 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |
| 15 | actualizado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Ultimo cambio en UTC |  |

**Reglas**

- `ck_personas_documento`: (((tipo_documento = _utf8mb4'PAS') and regexp_like(documento,_utf8mb4'^[A-Z0-9]{5,20}$',_utf8mb4'c')) or ((tipo_documento <> _utf8mb4'PAS') and regexp_like(documento,_utf8mb4'^[1-9][0-9]{2,14}$')))
- `ck_personas_nombres`: (char_length(trim(nombres)) > 0)
- `ck_personas_telefono`: regexp_like(telefono,_utf8mb4'^[+][1-9][0-9]{7,14}$')
- `ck_personas_email`: (email like _utf8mb4'%_@_%')

**Depende de**

- `fk_personas_foto`: (foto_id) → archivos (id), al borrar SET NULL, al cambiar NO ACTION
- `fk_personas_municipio`: (municipio_id) → municipios (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- clientes por (persona_id), al borrar RESTRICT
- empleados por (persona_id), al borrar RESTRICT
- proveedores por (persona_id), al borrar RESTRICT
- usuarios por (persona_id), al borrar RESTRICT

**Índices**

- `fk_personas_foto`: foto_id
- `fk_personas_municipio`: municipio_id
- `PRIMARY` único: id
- `uq_personas_documento` único: tipo_documento, documento

## producto_categoria

Categorias de cada producto

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | producto_id | bigint unsigned | Sí | PK, FK → productos.id |  |  |  | Producto |  |
| 2 | categoria_id | bigint unsigned | Sí | PK, FK → categorias.id |  |  |  | Categoria |  |
| 3 | es_principal | tinyint(1) | Sí |  | 0 |  |  | Verdadero en una sola categoria por producto |  |
| 4 | orden | smallint unsigned | Sí |  | 0 |  |  | Orden al mostrar |  |
| 5 | producto_principal | bigint unsigned | No | única | calculada |  |  | Impide dos categorias principales |  |

**Depende de**

- `fk_producto_categoria_categoria`: (categoria_id) → categorias (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_producto_categoria_producto`: (producto_id) → productos (id), al borrar RESTRICT, al cambiar NO ACTION

**Índices**

- `fk_producto_categoria_categoria`: categoria_id
- `PRIMARY` único: producto_id, categoria_id
- `uq_producto_categoria_principal` único: producto_principal

## producto_fotos

Fotos de cada producto

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | producto_id | bigint unsigned | Sí | PK, FK, única (con otras) → productos.id |  |  |  | Producto |  |
| 2 | archivo_id | bigint unsigned | Sí | PK, FK → archivos.id |  |  |  | Foto |  |
| 3 | orden | smallint unsigned | Sí | única (con otras) |  |  |  | Orden al mostrar; la menor es la portada |  |

**Depende de**

- `fk_producto_fotos_archivo`: (archivo_id) → archivos (id), al borrar CASCADE, al cambiar NO ACTION
- `fk_producto_fotos_producto`: (producto_id) → productos (id), al borrar RESTRICT, al cambiar NO ACTION

**Índices**

- `fk_producto_fotos_archivo`: archivo_id
- `PRIMARY` único: producto_id, archivo_id
- `uq_producto_fotos_orden` único: producto_id, orden

## producto_sucursal

Catalogo, precio y topes propios de cada sede

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | sucursal_id | bigint unsigned | Sí | PK, FK → sucursales.id |  |  |  | Sede |  |
| 2 | producto_id | bigint unsigned | Sí | PK, FK → productos.id |  |  |  | Producto que maneja |  |
| 3 | precio_venta | decimal(15,2) | Sí |  |  | (precio_venta >= 0) |  | Precio de esta sede en pesos, sin IVA |  |
| 4 | stock_minimo | decimal(12,3) | Sí |  | 5.000 | ((stock_minimo >= 0) and ((stock_maximo is null) or ((stock_maximo >= 0) and (stock_maximo > stock_minimo)))) |  | Desde aqui se avisa que queda poco |  |
| 5 | stock_maximo | decimal(12,3) | No |  |  | ((stock_minimo >= 0) and ((stock_maximo is null) or ((stock_maximo >= 0) and (stock_maximo > stock_minimo)))) |  | Tope recomendado; NULL si no tiene |  |
| 6 | estado | enum('Activo','Inactivo') | Sí |  | Activo | Activo, Inactivo |  | Inactivo: la sede ya no lo vende |  |
| 7 | actualizado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Ultimo cambio en UTC |  |

**Reglas**

- `ck_producto_sucursal_precio`: (precio_venta >= 0)
- `ck_producto_sucursal_stock`: ((stock_minimo >= 0) and ((stock_maximo is null) or ((stock_maximo >= 0) and (stock_maximo > stock_minimo))))

**Depende de**

- `fk_producto_sucursal_producto`: (producto_id) → productos (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_producto_sucursal_sucursal`: (sucursal_id) → sucursales (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- lotes_inventario por (sucursal_id, producto_id), al borrar RESTRICT

**Índices**

- `fk_producto_sucursal_producto`: producto_id
- `PRIMARY` único: sucursal_id, producto_id

## productos

Catalogo comun a todas las sedes

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | codigo | varchar(50) | Sí | única |  |  |  | SKU o codigo de barras |  |
| 3 | nombre | varchar(150) | Sí |  |  |  |  | Nombre visible |  |
| 4 | descripcion | varchar(2000) | No |  |  |  |  | Descripcion comercial |  |
| 5 | precio_base | decimal(15,2) | Sí |  | 0.00 | (precio_base >= 0) |  | Costo de referencia en pesos, sin IVA |  |
| 6 | ganancia_sugerida | decimal(5,2) | Sí |  | 50.00 | (ganancia_sugerida >= 0) |  | Porcentaje de ganancia sugerido |  |
| 7 | precio_sugerido | decimal(15,2) | No |  | calculada |  |  | Se calcula; el precio real es el de cada sede |  |
| 8 | impuesto_porcentaje | decimal(5,2) | Sí |  | 19.00 | (impuesto_porcentaje between 0 and 100) |  | IVA vigente; cada venta copia el suyo |  |
| 9 | atributos | json | No |  |  | json_schema_valid(_utf8mb4'{"type": "object", "additionalProperties": {"type": ["string", "number", "boolean"]}}',atributos) |  | Color, tamano, presentacion: pares nombre y valor |  |
| 10 | estado | enum | Sí |  | Activo | Activo, Inactivo, Descontinuado |  | Situacion en el catalogo general |  |
| 11 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |
| 12 | actualizado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Ultimo cambio en UTC |  |

**Reglas**

- `ck_productos_precio`: (precio_base >= 0)
- `ck_productos_ganancia`: (ganancia_sugerida >= 0)
- `ck_productos_impuesto`: (impuesto_porcentaje between 0 and 100)
- `ck_productos_atributos`: json_schema_valid(_utf8mb4'{"type": "object", "additionalProperties": {"type": ["string", "number", "boolean"]}}',atributos)

**La usan**

- detalles_compra por (producto_id), al borrar RESTRICT
- detalles_pedido por (producto_id), al borrar RESTRICT
- detalles_venta por (producto_id), al borrar RESTRICT
- producto_categoria por (producto_id), al borrar RESTRICT
- producto_fotos por (producto_id), al borrar RESTRICT
- producto_sucursal por (producto_id), al borrar RESTRICT

**Índices**

- `ft_productos_busqueda`: nombre, descripcion
- `PRIMARY` único: id
- `uq_productos_codigo` único: codigo

## proveedores

A quien se compra: una persona o una empresa

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | persona_id | bigint unsigned | No | FK, única → personas.id |  | ((persona_id is null) <> (empresa_id is null)) |  | Si es persona natural |  |
| 3 | empresa_id | bigint unsigned | No | FK, única → empresas.id |  | ((persona_id is null) <> (empresa_id is null)) |  | Si es empresa |  |
| 4 | contacto_nombre | varchar(100) | No |  |  |  |  | Con quien se habla |  |
| 5 | contacto_telefono | varchar(16) | No |  |  | regexp_like(contacto_telefono,_utf8mb4'^[+][1-9][0-9]{7,14}$') |  | Formato internacional | Identificar, contactar, facturar o contratar; se corrige a pedido y se anonimiza cuando vence la obligacion de conservar facturas |
| 6 | plazo_pago_dias | smallint unsigned | Sí |  | 30 | (plazo_pago_dias <= 365) |  | Dias que da para pagar |  |
| 7 | estado | enum('Activo','Inactivo') | Sí |  | Activo | Activo, Inactivo |  | Inactivo no recibe pedidos |  |
| 8 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_proveedores_titular`: ((persona_id is null) <> (empresa_id is null))
- `ck_proveedores_telefono`: regexp_like(contacto_telefono,_utf8mb4'^[+][1-9][0-9]{7,14}$')
- `ck_proveedores_plazo`: (plazo_pago_dias <= 365)

**Depende de**

- `fk_proveedores_empresa`: (empresa_id) → empresas (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_proveedores_persona`: (persona_id) → personas (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- compras por (proveedor_id), al borrar RESTRICT
- pedidos por (proveedor_id), al borrar RESTRICT

**Índices**

- `PRIMARY` único: id
- `uq_proveedores_empresa` único: empresa_id
- `uq_proveedores_persona` único: persona_id

## rol_permisos

Que puede hacer cada rol

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | rol_id | bigint unsigned | Sí | PK, FK → roles.id |  |  |  | Rol que recibe el permiso |  |
| 2 | permiso_id | bigint unsigned | Sí | PK, FK → permisos.id |  |  |  | Permiso concedido |  |

**Depende de**

- `fk_rol_permisos_permiso`: (permiso_id) → permisos (id), al borrar CASCADE, al cambiar NO ACTION
- `fk_rol_permisos_rol`: (rol_id) → roles (id), al borrar CASCADE, al cambiar NO ACTION

**Índices**

- `fk_rol_permisos_permiso`: permiso_id
- `PRIMARY` único: rol_id, permiso_id

## roles

Roles del sistema

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | nombre | varchar(60) | Sí | única |  |  |  | Nombre del rol |  |
| 3 | descripcion | varchar(300) | Sí |  |  |  |  | Que puede hacer |  |

**La usan**

- rol_permisos por (rol_id), al borrar CASCADE
- usuario_roles por (rol_id), al borrar RESTRICT

**Índices**

- `PRIMARY` único: id
- `uq_roles_nombre` único: nombre

## sucursales

Sedes de Weber; cada una vende y tiene su propia bodega

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK, FK → empleados.sucursal_id | autonumérico |  |  | Identificador interno |  |
| 2 | codigo | varchar(30) | Sí | única |  |  |  | Codigo interno |  |
| 3 | nombre | varchar(100) | Sí |  |  |  |  | Nombre visible |  |
| 4 | direccion | varchar(300) | Sí |  |  |  |  | Direccion de la bodega | Dato de contacto de una empresa o sede, no de una persona |
| 5 | municipio_id | bigint unsigned | Sí | FK → municipios.id |  |  |  | Municipio donde queda |  |
| 6 | telefono | varchar(16) | Sí |  |  | regexp_like(telefono,_utf8mb4'^[+][1-9][0-9]{7,14}$') |  | Formato internacional | Dato de contacto de una empresa o sede, no de una persona |
| 7 | email | varchar(254) | No |  |  | (email like _utf8mb4'%_@_%') |  | Correo de la sede | Dato de contacto de una empresa o sede, no de una persona |
| 8 | tipo | enum | Sí |  | Punto de Venta | Principal, Subsede, Punto de Venta, Bodega |  | Solo una puede ser Principal |  |
| 9 | administrador_id | bigint unsigned | No | FK → empleados.id |  |  |  | Empleado de esta misma sede; el de la Principal es el gerente. NULL mientras se nombra |  |
| 10 | estado | enum | Sí |  | Activo | Activo, Inactivo, Mantenimiento |  | Situacion de la sede |  |
| 11 | configuracion | json | No |  |  | (json_type(configuracion) = _utf8mb4'OBJECT') |  | Preferencias de la sede |  |
| 12 | marca_principal | tinyint unsigned | No | única | calculada |  |  | Permite una sola sede principal |  |
| 13 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |
| 14 | actualizado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Ultimo cambio en UTC |  |

**Reglas**

- `ck_sucursales_configuracion`: (json_type(configuracion) = _utf8mb4'OBJECT')
- `ck_sucursales_email`: (email like _utf8mb4'%_@_%')
- `ck_sucursales_telefono`: regexp_like(telefono,_utf8mb4'^[+][1-9][0-9]{7,14}$')

**Depende de**

- `fk_sucursales_administrador`: (administrador_id, id) → empleados (id, sucursal_id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_sucursales_municipio`: (municipio_id) → municipios (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- compras por (sucursal_id), al borrar RESTRICT
- empleados por (sucursal_id), al borrar RESTRICT
- pagos por (sucursal_id), al borrar RESTRICT
- pedidos por (sucursal_id), al borrar RESTRICT
- producto_sucursal por (sucursal_id), al borrar RESTRICT
- usuario_roles por (sucursal_id), al borrar RESTRICT
- ventas por (sucursal_id), al borrar RESTRICT

**Índices**

- `fk_sucursales_administrador`: administrador_id, id
- `fk_sucursales_municipio`: municipio_id
- `PRIMARY` único: id
- `uq_sucursales_codigo` único: codigo
- `uq_sucursales_principal` único: marca_principal

## tokens_refresco

Sesiones abiertas de cada cuenta

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | usuario_id | bigint unsigned | Sí | FK → usuarios.id |  |  |  | Cuenta que inicio la sesion |  |
| 3 | token_hash | char(64) | Sí | única |  | regexp_like(token_hash,_utf8mb4'^[0-9a-f]{64}$',_utf8mb4'c') |  | Huella SHA-256 del token; el token nunca se guarda |  |
| 4 | familia | char(36) | Sí |  |  |  |  | Une los tokens de una misma sesion para cerrarla completa |  |
| 5 | expira_en | datetime(6) | Sí |  |  | (expira_en > creado_en) |  | Hasta cuando sirve, en UTC |  |
| 6 | revocado_en | datetime(6) | No |  |  |  |  | Cuando se cerro o se cambio por otro; NULL si sigue vigente |  |
| 7 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) | (expira_en > creado_en) |  | Registro en UTC |  |

**Reglas**

- `ck_tokens_refresco_hash`: regexp_like(token_hash,_utf8mb4'^[0-9a-f]{64}$',_utf8mb4'c')
- `ck_tokens_refresco_fechas`: (expira_en > creado_en)

**Depende de**

- `fk_tokens_refresco_usuario`: (usuario_id) → usuarios (id), al borrar CASCADE, al cambiar NO ACTION

**Índices**

- `idx_tokens_refresco_familia`: familia
- `idx_tokens_refresco_vigentes`: usuario_id, expira_en
- `PRIMARY` único: id
- `uq_tokens_refresco_hash` único: token_hash

## traslados

Mercancia que pasa de una sede a otra; se hace con trasladar_lote

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | lote_origen_id | bigint unsigned | Sí | FK → lotes_inventario.id |  |  |  | Lote de donde salen |  |
| 3 | lote_destino_id | bigint unsigned | Sí | FK, única → lotes_inventario.id |  |  |  | Lote creado en la otra sede, con el mismo costo y vencimiento |  |
| 4 | cantidad | decimal(12,3) | Sí |  |  | (cantidad > 0) |  | Unidades trasladadas |  |
| 5 | empleado_id | bigint unsigned | Sí | FK → empleados.id |  |  |  | Quien lo ordena |  |
| 6 | fecha | datetime | Sí |  |  |  |  | Momento en UTC |  |
| 7 | motivo | varchar(300) | Sí |  |  |  |  | Por que se mueve |  |
| 8 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_traslados_cantidad`: (cantidad > 0)

**Depende de**

- `fk_traslados_destino`: (lote_destino_id) → lotes_inventario (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_traslados_empleado`: (empleado_id) → empleados (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_traslados_origen`: (lote_origen_id) → lotes_inventario (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- movimientos_inventario por (traslado_id), al borrar RESTRICT

**Índices**

- `fk_traslados_empleado`: empleado_id
- `fk_traslados_origen`: lote_origen_id
- `PRIMARY` único: id
- `uq_traslados_destino` único: lote_destino_id

**Disparadores**

- `tg_traslados_validar`
- `tg_traslados_cambiar`

## usuario_roles

Que rol tiene cada cuenta y en que sede

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | usuario_id | bigint unsigned | Sí | FK, única (con otras) → usuarios.id |  |  |  | Cuenta |  |
| 3 | rol_id | bigint unsigned | Sí | FK, única (con otras) → roles.id |  |  |  | Rol asignado |  |
| 4 | sucursal_id | bigint unsigned | No | FK → sucursales.id |  |  |  | Sede donde aplica; NULL significa todas (gerente, auditor) |  |
| 5 | alcance | bigint unsigned | Sí | única (con otras) | calculada |  |  | Hace que NULL tambien cuente como repetido |  |
| 6 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Depende de**

- `fk_usuario_roles_rol`: (rol_id) → roles (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_usuario_roles_sucursal`: (sucursal_id) → sucursales (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_usuario_roles_usuario`: (usuario_id) → usuarios (id), al borrar CASCADE, al cambiar NO ACTION

**Índices**

- `fk_usuario_roles_rol`: rol_id
- `fk_usuario_roles_sucursal`: sucursal_id
- `PRIMARY` único: id
- `uq_usuario_roles` único: usuario_id, rol_id, alcance

## usuarios

Cuentas de ingreso; clientes y proveedores no tienen

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK | autonumérico |  |  | Identificador interno |  |
| 2 | persona_id | bigint unsigned | Sí | FK, única → personas.id |  |  |  | Duena de la cuenta; el nombre se lee de personas |  |
| 3 | email | varchar(254) | Sí | única |  | (email like _utf8mb4'%_@_%') |  | Correo con el que ingresa | Identificar, contactar, facturar o contratar; se corrige a pedido y se anonimiza cuando vence la obligacion de conservar facturas |
| 4 | password_hash | varchar(255) | Sí |  |  |  |  | Hash argon2 o bcrypt; nunca la clave |  |
| 5 | debe_cambiar_contrasena | tinyint(1) | Sí |  | 0 |  |  | Obliga a cambiarla al ingresar |  |
| 6 | estado | enum('Activo','Inactivo','Bloqueado') | Sí |  | Activo | Activo, Inactivo, Bloqueado |  | Situacion de la cuenta |  |
| 7 | ultimo_login | datetime(6) | No |  |  |  |  | Ultimo ingreso en UTC; NULL si nunca entro |  |
| 8 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_usuarios_email`: (email like _utf8mb4'%_@_%')

**Depende de**

- `fk_usuarios_persona`: (persona_id) → personas (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- tokens_refresco por (usuario_id), al borrar CASCADE
- usuario_roles por (usuario_id), al borrar CASCADE

**Índices**

- `PRIMARY` único: id
- `uq_usuarios_email` único: email
- `uq_usuarios_persona` único: persona_id

## ventas

Factura de venta. El total se calcula en v_ventas; no se borra, se anula

| # | Columna | Tipo | Obligatoria | Clave | Valor por defecto | Permitido | Ejemplo | Descripción | Dato personal |
|---|---|---|---|---|---|---|---|---|---|
| 1 | id | bigint unsigned | Sí | PK, única (con otras) | autonumérico |  |  | Identificador interno |  |
| 2 | sucursal_id | bigint unsigned | Sí | FK, única (con otras) → sucursales.id |  |  |  | Sede que vende |  |
| 3 | numero_factura | varchar(80) | Sí | única (con otras) |  |  |  | Numero de la factura expedida |  |
| 4 | cliente_id | bigint unsigned | Sí | FK → clientes.id |  |  |  | Quien compra; para mostrador se usa el cliente Consumidor Final |  |
| 5 | empleado_id | bigint unsigned | Sí | FK → empleados.id |  |  |  | Quien vende; trabaja en la misma sede |  |
| 6 | fecha | datetime | Sí |  |  |  |  | Momento de la venta en UTC |  |
| 7 | estado | enum('Borrador','Finalizada','Anulada') | Sí |  | Borrador | Borrador, Finalizada, Anulada |  | Se finaliza con finalizar_venta y se anula con anular_venta |  |
| 8 | observaciones | varchar(1000) | No |  |  |  |  | Notas |  |
| 9 | anulada_en | datetime | No |  |  | (((estado = _utf8mb4'Anulada') and (anulada_en is not null) and (anulada_por_id is not null) and (motivo_anulacion is not null)) or ((estado <> _utf8mb4'Anulada') and (anulada_en is null) and (anulada_por_id is null) and (motivo_anulacion is null))) |  | Cuando se anulo, en UTC |  |
| 10 | anulada_por_id | bigint unsigned | No | FK → empleados.id |  | (((estado = _utf8mb4'Anulada') and (anulada_en is not null) and (anulada_por_id is not null) and (motivo_anulacion is not null)) or ((estado <> _utf8mb4'Anulada') and (anulada_en is null) and (anulada_por_id is null) and (motivo_anulacion is null))) |  | Quien la anulo |  |
| 11 | motivo_anulacion | varchar(300) | No |  |  | (((estado = _utf8mb4'Anulada') and (anulada_en is not null) and (anulada_por_id is not null) and (motivo_anulacion is not null)) or ((estado <> _utf8mb4'Anulada') and (anulada_en is null) and (anulada_por_id is null) and (motivo_anulacion is null))) |  | Por que se anulo |  |
| 12 | creado_en | datetime(6) | Sí |  | CURRENT_TIMESTAMP(6) |  |  | Registro en UTC |  |

**Reglas**

- `ck_ventas_anulacion`: (((estado = _utf8mb4'Anulada') and (anulada_en is not null) and (anulada_por_id is not null) and (motivo_anulacion is not null)) or ((estado <> _utf8mb4'Anulada') and (anulada_en is null) and (anulada_por_id is null) and (motivo_anulacion is null)))

**Depende de**

- `fk_ventas_anulador`: (anulada_por_id) → empleados (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_ventas_cliente`: (cliente_id) → clientes (id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_ventas_empleado`: (empleado_id, sucursal_id) → empleados (id, sucursal_id), al borrar RESTRICT, al cambiar NO ACTION
- `fk_ventas_sucursal`: (sucursal_id) → sucursales (id), al borrar RESTRICT, al cambiar NO ACTION

**La usan**

- detalles_venta por (venta_id), al borrar RESTRICT
- devoluciones por (venta_id, sucursal_id), al borrar RESTRICT
- pago_ventas por (venta_id), al borrar RESTRICT

**Índices**

- `fk_ventas_anulador`: anulada_por_id
- `fk_ventas_empleado`: empleado_id, sucursal_id
- `idx_ventas_cliente`: cliente_id, fecha
- `idx_ventas_sucursal`: sucursal_id, fecha
- `PRIMARY` único: id
- `uq_ventas_factura` único: sucursal_id, numero_factura
- `uq_ventas_sede` único: id, sucursal_id

**Disparadores**

- `tg_ventas_nacer`
- `tg_ventas_cambiar`

# Estados y cambios permitidos

**departamentos.estado**

- Activo → Inactivo
- Inactivo → Activo

**municipios.estado**

- Activo → Inactivo
- Inactivo → Activo

**archivos.estado**

- activo → archivado
- archivado → activo

**personas.estado**

- Activo → Inactivo
- Inactivo → Activo

**empresas.estado**

- Activo → Inactivo, Suspendido
- Inactivo → Activo, Suspendido
- Suspendido → Activo, Inactivo

**sucursales.estado**

- Activo → Inactivo, Mantenimiento
- Inactivo → Activo, Mantenimiento
- Mantenimiento → Activo, Inactivo

**empleados.estado**

- Activo → Inactivo, Vacaciones, Retirado
- Inactivo → Activo, Retirado
- Vacaciones → Activo, Retirado
- Retirado → (final)

**usuarios.estado**

- Activo → Inactivo, Bloqueado
- Inactivo → Activo, Bloqueado
- Bloqueado → Activo, Inactivo

**clientes.estado**

- Activo → Inactivo, Bloqueado
- Inactivo → Activo, Bloqueado
- Bloqueado → Activo, Inactivo

**proveedores.estado**

- Activo → Inactivo
- Inactivo → Activo

**categorias.estado**

- Activo → Inactivo
- Inactivo → Activo

**productos.estado**

- Activo → Inactivo, Descontinuado
- Inactivo → Activo, Descontinuado
- Descontinuado → Activo, Inactivo

**producto_sucursal.estado**

- Activo → Inactivo
- Inactivo → Activo

**pedidos.estado**

- Enviado → Cerrado, Cancelado
- Cerrado → (final)
- Cancelado → (final)

**compras.estado**

- Borrador → Finalizada
- Finalizada → Anulada
- Anulada → (final)

**ventas.estado**

- Borrador → Finalizada
- Finalizada → Anulada
- Anulada → (final)

**devoluciones.estado**

- Pendiente → Aprobada, Rechazada
- Aprobada → (final)
- Rechazada → (final)

**devoluciones_compra.estado**

- Pendiente → Aprobada, Rechazada
- Aprobada → (final)
- Rechazada → (final)

**lotes_inventario.estado**

- Disponible → Cuarentena
- Cuarentena → Disponible

# Reglas del negocio y quién las garantiza

| Regla | La garantiza |
|---|---|
| No se vende lo que no hay | ck_lotes_disponible, tg_movimientos_validar |
| El saldo de un lote es siempre la suma de sus movimientos | tg_lotes_cambiar, tg_movimientos_aplicar, tg_movimientos_cambiar, tg_movimientos_borrar |
| No se vende un lote vencido o en cuarentena | tg_movimientos_validar |
| Una venta finalizada salio completa del inventario y no se edita | tg_ventas_cambiar, tg_detalles_venta_cambiar, tg_detalles_venta_borrar |
| No se devuelve mas de lo vendido ni de otra factura | tg_detalles_devolucion_insertar, fk_detalles_devolucion_linea |
| Lo que no se paga va a credito y no supera el cupo | tg_ventas_cambiar |
| Un abono no supera la deuda ni lo recibido | tg_pago_ventas_aplicar |
| Solo el administrador de la sede o el gerente hace pedidos | tg_pedidos_autorizar |
| Una sola sede principal; su administrador es el gerente | uq_sucursales_principal, fk_sucursales_administrador |
| Quien vende o compra trabaja en esa sede | fk_ventas_empleado, fk_compras_empleado |
| Cliente y proveedor son una persona o una empresa, una sola vez | ck_clientes_titular, uq_clientes_persona, uq_clientes_empresa, ck_proveedores_titular |
| No entra mas mercancia de la que se facturo | tg_lotes_recibir |
| La misma factura de un proveedor no se registra dos veces | uq_compras_factura |
| Una persona tiene una sola vinculacion abierta | uq_empleados_vigente |
| Se despacha primero lo que vence primero | La aplicación: Lo hace la operacion finalizar_venta; la base valida el lote, pero permite elegir otro si el vendedor debe entregar una unidad concreta |
| El numero de factura es consecutivo | La aplicación: Lo asigna la aplicacion o el facturador electronico; la base impide repetirlo en la sede |
| Todo empleado tiene foto y fecha de nacimiento | La aplicación: Se pide al contratar; la base la deja vacia para no bloquear el traslado de los empleados actuales |

# Requisitos y dónde quedaron

| Id | Requisito | Cubierto por |
|---|---|---|
| T1 | Inventario separado por sede y posibilidad de mas sedes | sucursales, lotes_inventario, producto_sucursal |
| T2 | Ubicacion de cada bodega con administrador, municipio y departamento | v_sucursales |
| T3 | Una sede principal cuyo administrador es el gerente | RN9, v_empresa |
| T4 | Solo los administradores hacen pedidos | RN8, pedidos |
| T5 | Empleado asociado a una sede y con foto | empleados, personas.foto_id |
| T6 | Proveedor persona natural o empresa | RN11, proveedores |
| T7 | Compra con factura, lote y vencimiento | compras, detalles_compra, lotes_inventario |
| T8 | Producto con varias categorias y varias fotos | producto_categoria, producto_fotos |
| T9 | Categoria con descripcion, foto y estado | categorias |
| T10 | Venta que actualiza el inventario | ventas, RN1, RN2 |
| T11 | Devolucion con base en el detalle, con empleado, fecha y monto | devoluciones, detalles_devolucion, RN5 |
| T12 | Datos de la empresa modificables y uso en otras empresas | datos_empresa |
| RF1-RF6 | Crear, consultar, filtrar, activar e inactivar usuarios | personas.estado, usuarios.estado, Q9 |
| RF7 | Diferentes roles | roles, usuario_roles, permisos, rol_permisos |
| RF8 | Ingreso con usuario y clave | usuarios, tokens_refresco |
| RF9-RF15 | Gestionar categorias y sus productos | categorias, producto_categoria |
| RF16 | Registrar ingreso de personal | asistencias |
| RF17 | Reportes de ingreso | Q11 |
| RF18 | Modificar ingreso de personal | ck_asistencias_correccion |
| RF19 | Definir franjas de horarios | franjas_horarias, empleado_franjas |
| RF20 | Reporte de ganancias y perdidas | Q5, Q6 |
| RF21 | Exportar a PDF, Excel, impresion y copia | Fuera de la base: Lo hace la aplicacion con el resultado de las consultas |

# Vistas

- `v_compras`
- `v_conciliacion_inventario`
- `v_despacho_lotes`
- `v_empresa`
- `v_inventario_sucursal`
- `v_rentabilidad_lineas`
- `v_rentabilidad_productos`
- `v_sucursales`
- `v_todas_transacciones`
- `v_ventas`

# Funciones y procedimientos

- `anular_compra`
- `anular_venta`
- `aprobar_devolucion`
- `aprobar_devolucion_compra`
- `finalizar_venta`
- `recibir_lote`
- `trasladar_lote`

