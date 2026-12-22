-- Weber v3. MySQL 8.4. Fechas y horas en UTC: la conexion debe usar time_zone = '+00:00'. Colombia es UTC-5.
-- ===== Lugares =====
CREATE TABLE departamentos (
    id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    nombre      VARCHAR(100) NOT NULL COMMENT 'Nombre oficial',
    codigo_dane CHAR(2) NOT NULL COMMENT 'Codigo DANE con su cero inicial: 05 es Antioquia',
    region      ENUM('Caribe', 'Centro Oriente', 'Centro Sur', 'Eje Cafetero - Antioquia', 'Llano', 'Pacífico') NOT NULL COMMENT 'Region del pais',
    estado      ENUM('Activo', 'Inactivo') NOT NULL DEFAULT 'Activo' COMMENT 'Inactivo no se ofrece en formularios nuevos',
    creado_en   DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_departamentos_nombre UNIQUE (nombre),
    CONSTRAINT uq_departamentos_dane UNIQUE (codigo_dane),
    CONSTRAINT ck_departamentos_dane CHECK (REGEXP_LIKE(codigo_dane, '^[0-9]{2}$'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Departamentos de Colombia segun el DANE';

CREATE TABLE municipios (
    id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    departamento_id BIGINT UNSIGNED NOT NULL COMMENT 'Departamento al que pertenece',
    nombre          VARCHAR(100) NOT NULL COMMENT 'Nombre oficial',
    codigo_dane     CHAR(5) NOT NULL COMMENT 'Codigo DANE completo: 05001 es Medellin',
    abreviatura     VARCHAR(10) NULL COMMENT 'Nombre acortado; NULL si no tiene',
    estado          ENUM('Activo', 'Inactivo') NOT NULL DEFAULT 'Activo' COMMENT 'Inactivo no se ofrece en formularios nuevos',
    creado_en       DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_municipios_dane UNIQUE (codigo_dane),
    CONSTRAINT uq_municipios_nombre UNIQUE (departamento_id, nombre),
    CONSTRAINT ck_municipios_dane CHECK (REGEXP_LIKE(codigo_dane, '^[0-9]{5}$')),
    CONSTRAINT fk_municipios_departamento FOREIGN KEY (departamento_id) REFERENCES departamentos (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Municipios de Colombia segun el DANE';

-- ===== Archivos =====
CREATE TABLE archivos (
    id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    uuid            CHAR(36) NOT NULL COMMENT 'Identificador publico para las direcciones web',
    nombre_original VARCHAR(200) NOT NULL COMMENT 'Nombre con el que se subio',
    descripcion     VARCHAR(300) NULL COMMENT 'Que muestra; NULL si no se escribio',
    ruta_archivo    VARCHAR(500) NOT NULL COMMENT 'Ruta en el almacenamiento; el archivo no se guarda en la base',
    extension       VARCHAR(10) NOT NULL COMMENT 'Extension sin punto, en minusculas',
    tipo_archivo    ENUM('imagen', 'documento', 'video', 'otro') NOT NULL DEFAULT 'imagen' COMMENT 'Clase de archivo',
    metadatos       JSON NULL COMMENT 'Datos tecnicos: ancho, alto, camara',
    estado          ENUM('activo', 'archivado') NOT NULL DEFAULT 'activo' COMMENT 'Archivado no se muestra',
    creado_en       DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_archivos_uuid UNIQUE (uuid),
    CONSTRAINT uq_archivos_ruta UNIQUE (ruta_archivo),
    CONSTRAINT ck_archivos_extension CHECK (REGEXP_LIKE(extension, '^[a-z0-9]{1,10}$', 'c')),
    CONSTRAINT ck_archivos_metadatos CHECK (JSON_TYPE(metadatos) = 'OBJECT')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Fotos y documentos; quien los usa los apunta con una clave foranea';

-- ===== Personas y empresas =====
CREATE TABLE personas (
    id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    tipo_documento   ENUM('CC', 'CE', 'TI', 'RC', 'PAS', 'PPT') NOT NULL COMMENT 'Tipo de documento; el NIT es de empresas',
    documento        VARCHAR(20) NOT NULL COMMENT 'Numero sin puntos ni espacios; texto porque identifica',
    nombres          VARCHAR(80) NOT NULL COMMENT 'Nombres',
    apellidos        VARCHAR(80) NOT NULL COMMENT 'Apellidos',
    telefono         VARCHAR(16) NULL COMMENT 'Formato internacional: +573001234567',
    email            VARCHAR(254) NULL COMMENT 'Correo de contacto; puede diferir del de ingreso',
    direccion        VARCHAR(300) NULL COMMENT 'Direccion de residencia o entrega',
    municipio_id     BIGINT UNSIGNED NULL COMMENT 'Municipio de la direccion',
    fecha_nacimiento DATE NULL COMMENT 'Obligatoria en la aplicacion para empleados',
    genero           ENUM('Masculino', 'Femenino', 'Otro', 'No especifica') NOT NULL DEFAULT 'No especifica' COMMENT 'Genero declarado',
    foto_id          BIGINT UNSIGNED NULL COMMENT 'Foto; a los empleados se les pide por seguridad',
    estado           ENUM('Activo', 'Inactivo') NOT NULL DEFAULT 'Activo' COMMENT 'Inactivo reemplaza al borrado: la persona se reactiva',
    creado_en        DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    actualizado_en   DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6) COMMENT 'Ultimo cambio en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_personas_documento UNIQUE (tipo_documento, documento),
    CONSTRAINT ck_personas_documento CHECK ((tipo_documento = 'PAS' AND REGEXP_LIKE(documento, '^[A-Z0-9]{5,20}$', 'c')) OR (tipo_documento <> 'PAS' AND REGEXP_LIKE(documento, '^[1-9][0-9]{2,14}$'))),
    CONSTRAINT ck_personas_nombres CHECK (CHAR_LENGTH(TRIM(nombres)) > 0),
    CONSTRAINT ck_personas_telefono CHECK (REGEXP_LIKE(telefono, '^[+][1-9][0-9]{7,14}$')),
    CONSTRAINT ck_personas_email CHECK (email LIKE '%_@_%'),
    CONSTRAINT fk_personas_municipio FOREIGN KEY (municipio_id) REFERENCES municipios (id) ON DELETE RESTRICT,
    CONSTRAINT fk_personas_foto FOREIGN KEY (foto_id) REFERENCES archivos (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Cada persona natural una sola vez, sea empleado, cliente, proveedor o varias cosas';

CREATE TABLE empresas (
    id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    nombre         VARCHAR(150) NOT NULL COMMENT 'Razon social',
    nit            VARCHAR(12) NOT NULL COMMENT 'NIT sin puntos y con digito de verificacion: 900123456-7',
    telefono       VARCHAR(16) NULL COMMENT 'Formato internacional',
    email          VARCHAR(254) NULL COMMENT 'Correo corporativo',
    direccion      VARCHAR(300) NULL COMMENT 'Direccion principal',
    municipio_id   BIGINT UNSIGNED NULL COMMENT 'Municipio de la direccion',
    tipo_empresa   ENUM('Persona Natural', 'SAS', 'LTDA', 'SA', 'Cooperativa', 'Fundación', 'Otro') NOT NULL DEFAULT 'SAS' COMMENT 'Forma juridica',
    estado         ENUM('Activo', 'Inactivo', 'Suspendido') NOT NULL DEFAULT 'Activo' COMMENT 'Situacion comercial',
    metadatos      JSON NULL COMMENT 'Datos adicionales no estructurados',
    creado_en      DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    actualizado_en DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6) COMMENT 'Ultimo cambio en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_empresas_nit UNIQUE (nit),
    CONSTRAINT ck_empresas_nit CHECK (REGEXP_LIKE(nit, '^[1-9][0-9]{5,9}-[0-9]$')),
    CONSTRAINT ck_empresas_telefono CHECK (REGEXP_LIKE(telefono, '^[+][1-9][0-9]{7,14}$')),
    CONSTRAINT ck_empresas_email CHECK (email LIKE '%_@_%'),
    CONSTRAINT ck_empresas_metadatos CHECK (JSON_TYPE(metadatos) = 'OBJECT'),
    CONSTRAINT fk_empresas_municipio FOREIGN KEY (municipio_id) REFERENCES municipios (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Empresas que compran o venden a Weber; la propia esta en datos_empresa';

-- ===== Empresa propia y sedes =====
CREATE TABLE datos_empresa (
    id             TINYINT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Siempre 1: cada empresa que usa el sistema tiene su propia base',
    razon_social   VARCHAR(150) NOT NULL COMMENT 'Nombre legal que sale en la factura',
    nit            VARCHAR(12) NOT NULL COMMENT 'NIT con digito de verificacion',
    telefono       VARCHAR(16) NOT NULL COMMENT 'Formato internacional',
    email          VARCHAR(254) NULL COMMENT 'Correo corporativo',
    actualizado_en DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6) COMMENT 'Ultimo cambio en UTC',
    PRIMARY KEY (id),
    CONSTRAINT ck_datos_empresa_unica CHECK (id = 1),
    CONSTRAINT ck_datos_empresa_nit CHECK (REGEXP_LIKE(nit, '^[1-9][0-9]{5,9}-[0-9]$')),
    CONSTRAINT ck_datos_empresa_telefono CHECK (REGEXP_LIKE(telefono, '^[+][1-9][0-9]{7,14}$')),
    CONSTRAINT ck_datos_empresa_email CHECK (email LIKE '%_@_%')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Datos modificables de la empresa duena del sistema. Sede principal y gerente se leen en v_empresa';

CREATE TABLE sucursales (
    id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    codigo           VARCHAR(30) NOT NULL COMMENT 'Codigo interno',
    nombre           VARCHAR(100) NOT NULL COMMENT 'Nombre visible',
    direccion        VARCHAR(300) NOT NULL COMMENT 'Direccion de la bodega',
    municipio_id     BIGINT UNSIGNED NOT NULL COMMENT 'Municipio donde queda',
    telefono         VARCHAR(16) NOT NULL COMMENT 'Formato internacional',
    email            VARCHAR(254) NULL COMMENT 'Correo de la sede',
    tipo             ENUM('Principal', 'Subsede', 'Punto de Venta', 'Bodega') NOT NULL DEFAULT 'Punto de Venta' COMMENT 'Solo una puede ser Principal',
    administrador_id BIGINT UNSIGNED NULL COMMENT 'Empleado de esta misma sede; el de la Principal es el gerente. NULL mientras se nombra',
    estado           ENUM('Activo', 'Inactivo', 'Mantenimiento') NOT NULL DEFAULT 'Activo' COMMENT 'Situacion de la sede',
    configuracion    JSON NULL COMMENT 'Preferencias de la sede',
    marca_principal  TINYINT UNSIGNED GENERATED ALWAYS AS (IF(tipo = 'Principal', 1, NULL)) STORED COMMENT 'Permite una sola sede principal',
    creado_en        DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    actualizado_en   DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6) COMMENT 'Ultimo cambio en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_sucursales_codigo UNIQUE (codigo),
    CONSTRAINT uq_sucursales_principal UNIQUE (marca_principal),
    CONSTRAINT ck_sucursales_telefono CHECK (REGEXP_LIKE(telefono, '^[+][1-9][0-9]{7,14}$')),
    CONSTRAINT ck_sucursales_email CHECK (email LIKE '%_@_%'),
    CONSTRAINT ck_sucursales_configuracion CHECK (JSON_TYPE(configuracion) = 'OBJECT'),
    CONSTRAINT fk_sucursales_municipio FOREIGN KEY (municipio_id) REFERENCES municipios (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Sedes de Weber; cada una vende y tiene su propia bodega';

CREATE TABLE empleados (
    id                 BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la vinculacion',
    persona_id         BIGINT UNSIGNED NOT NULL COMMENT 'Persona contratada',
    sucursal_id        BIGINT UNSIGNED NOT NULL COMMENT 'Sede durante esta vinculacion',
    codigo_empleado    VARCHAR(20) NOT NULL COMMENT 'Codigo de esta vinculacion',
    cargo              VARCHAR(60) NOT NULL DEFAULT 'Vendedor' COMMENT 'Cargo',
    fecha_contratacion DATE NOT NULL COMMENT 'Primer dia',
    fecha_terminacion  DATE NULL COMMENT 'Ultimo dia; NULL si sigue. Un traslado cierra esta fila y abre otra',
    salario            DECIMAL(12,2) NULL COMMENT 'Salario mensual en pesos; NULL si no se registra',
    estado             ENUM('Activo', 'Inactivo', 'Vacaciones', 'Retirado') NOT NULL DEFAULT 'Activo' COMMENT 'Retirado exige fecha de terminacion',
    persona_vigente    BIGINT UNSIGNED GENERATED ALWAYS AS (IF(fecha_terminacion IS NULL, persona_id, NULL)) STORED COMMENT 'Permite una sola vinculacion abierta por persona',
    creado_en          DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_empleados_codigo UNIQUE (codigo_empleado),
    CONSTRAINT uq_empleados_vigente UNIQUE (persona_vigente),
    CONSTRAINT uq_empleados_sede UNIQUE (id, sucursal_id),
    CONSTRAINT ck_empleados_fechas CHECK (fecha_terminacion >= fecha_contratacion),
    CONSTRAINT ck_empleados_retiro CHECK ((estado = 'Retirado') = (fecha_terminacion IS NOT NULL)),
    CONSTRAINT ck_empleados_salario CHECK (salario > 0),
    CONSTRAINT fk_empleados_persona FOREIGN KEY (persona_id) REFERENCES personas (id) ON DELETE RESTRICT,
    CONSTRAINT fk_empleados_sucursal FOREIGN KEY (sucursal_id) REFERENCES sucursales (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Vinculaciones laborales: una fila por periodo y sede, asi no se pierde la historia';

ALTER TABLE sucursales ADD CONSTRAINT fk_sucursales_administrador FOREIGN KEY (administrador_id, id) REFERENCES empleados (id, sucursal_id) ON DELETE RESTRICT;

-- ===== Acceso =====
CREATE TABLE usuarios (
    id                      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    persona_id              BIGINT UNSIGNED NOT NULL COMMENT 'Duena de la cuenta; el nombre se lee de personas',
    email                   VARCHAR(254) NOT NULL COMMENT 'Correo con el que ingresa',
    password_hash           VARCHAR(255) NOT NULL COMMENT 'Hash argon2 o bcrypt; nunca la clave',
    debe_cambiar_contrasena BOOLEAN NOT NULL DEFAULT FALSE COMMENT 'Obliga a cambiarla al ingresar',
    estado                  ENUM('Activo', 'Inactivo', 'Bloqueado') NOT NULL DEFAULT 'Activo' COMMENT 'Situacion de la cuenta',
    ultimo_login            DATETIME(6) NULL COMMENT 'Ultimo ingreso en UTC; NULL si nunca entro',
    creado_en               DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_usuarios_persona UNIQUE (persona_id),
    CONSTRAINT uq_usuarios_email UNIQUE (email),
    CONSTRAINT ck_usuarios_email CHECK (email LIKE '%_@_%'),
    CONSTRAINT fk_usuarios_persona FOREIGN KEY (persona_id) REFERENCES personas (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Cuentas de ingreso; clientes y proveedores no tienen';

CREATE TABLE roles (
    id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    nombre      VARCHAR(60) NOT NULL COMMENT 'Nombre del rol',
    descripcion VARCHAR(300) NOT NULL COMMENT 'Que puede hacer',
    PRIMARY KEY (id),
    CONSTRAINT uq_roles_nombre UNIQUE (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Roles del sistema';

CREATE TABLE usuario_roles (
    id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    usuario_id  BIGINT UNSIGNED NOT NULL COMMENT 'Cuenta',
    rol_id      BIGINT UNSIGNED NOT NULL COMMENT 'Rol asignado',
    sucursal_id BIGINT UNSIGNED NULL COMMENT 'Sede donde aplica; NULL significa todas (gerente, auditor)',
    alcance     BIGINT UNSIGNED GENERATED ALWAYS AS (IFNULL(sucursal_id, 0)) STORED NOT NULL COMMENT 'Hace que NULL tambien cuente como repetido',
    creado_en   DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_usuario_roles UNIQUE (usuario_id, rol_id, alcance),
    CONSTRAINT fk_usuario_roles_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT fk_usuario_roles_rol FOREIGN KEY (rol_id) REFERENCES roles (id) ON DELETE RESTRICT,
    CONSTRAINT fk_usuario_roles_sucursal FOREIGN KEY (sucursal_id) REFERENCES sucursales (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Que rol tiene cada cuenta y en que sede';

-- ===== Asistencia =====
CREATE TABLE franjas_horarias (
    id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    nombre VARCHAR(60) NOT NULL COMMENT 'Nombre del turno',
    inicio TIME NOT NULL COMMENT 'Hora local de entrada',
    fin    TIME NOT NULL COMMENT 'Hora local de salida; menor que inicio si pasa la medianoche',
    PRIMARY KEY (id),
    CONSTRAINT uq_franjas_nombre UNIQUE (nombre),
    CONSTRAINT ck_franjas_horas CHECK (fin <> inicio)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Turnos de trabajo';

CREATE TABLE empleado_franjas (
    empleado_id BIGINT UNSIGNED NOT NULL COMMENT 'Vinculacion',
    dia         ENUM('Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo') NOT NULL COMMENT 'Dia de la semana',
    franja_id   BIGINT UNSIGNED NOT NULL COMMENT 'Turno de ese dia',
    PRIMARY KEY (empleado_id, dia, franja_id),
    CONSTRAINT fk_empleado_franjas_empleado FOREIGN KEY (empleado_id) REFERENCES empleados (id) ON DELETE CASCADE,
    CONSTRAINT fk_empleado_franjas_franja FOREIGN KEY (franja_id) REFERENCES franjas_horarias (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Horario semanal de cada empleado';

CREATE TABLE asistencias (
    id                BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    empleado_id       BIGINT UNSIGNED NOT NULL COMMENT 'Vinculacion que marca',
    entrada_en        DATETIME NOT NULL COMMENT 'Entrada en UTC',
    salida_en         DATETIME NULL COMMENT 'Salida en UTC; NULL si sigue adentro',
    corregida_por_id  BIGINT UNSIGNED NULL COMMENT 'Quien modifico la marca; NULL si nadie',
    motivo_correccion VARCHAR(300) NULL COMMENT 'Por que se modifico',
    empleado_adentro  BIGINT UNSIGNED GENERATED ALWAYS AS (IF(salida_en IS NULL, empleado_id, NULL)) STORED COMMENT 'Impide dos entradas abiertas',
    creado_en         DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_asistencias_entrada UNIQUE (empleado_id, entrada_en),
    CONSTRAINT uq_asistencias_abierta UNIQUE (empleado_adentro),
    CONSTRAINT ck_asistencias_horas CHECK (salida_en > entrada_en AND TIMESTAMPDIFF(HOUR, entrada_en, salida_en) < 24),
    CONSTRAINT ck_asistencias_correccion CHECK ((corregida_por_id IS NULL) = (motivo_correccion IS NULL)),
    CONSTRAINT fk_asistencias_empleado FOREIGN KEY (empleado_id) REFERENCES empleados (id) ON DELETE RESTRICT,
    CONSTRAINT fk_asistencias_corrector FOREIGN KEY (corregida_por_id) REFERENCES empleados (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Ingreso y salida del personal';

-- ===== Clientes y proveedores =====
CREATE TABLE clientes (
    id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    persona_id     BIGINT UNSIGNED NULL COMMENT 'Si es persona natural',
    empresa_id     BIGINT UNSIGNED NULL COMMENT 'Si es empresa',
    limite_credito DECIMAL(15,2) NOT NULL DEFAULT 0 COMMENT 'Cupo en pesos; 0 si solo compra de contado',
    estado         ENUM('Activo', 'Inactivo', 'Bloqueado') NOT NULL DEFAULT 'Activo' COMMENT 'Bloqueado no recibe credito',
    creado_en      DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_clientes_persona UNIQUE (persona_id),
    CONSTRAINT uq_clientes_empresa UNIQUE (empresa_id),
    CONSTRAINT ck_clientes_titular CHECK ((persona_id IS NULL) <> (empresa_id IS NULL)),
    CONSTRAINT ck_clientes_credito CHECK (limite_credito >= 0),
    CONSTRAINT fk_clientes_persona FOREIGN KEY (persona_id) REFERENCES personas (id) ON DELETE RESTRICT,
    CONSTRAINT fk_clientes_empresa FOREIGN KEY (empresa_id) REFERENCES empresas (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Quien compra: una persona o una empresa, nunca ambas. Lo que debe se lee en v_ventas';

CREATE TABLE proveedores (
    id                BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    persona_id        BIGINT UNSIGNED NULL COMMENT 'Si es persona natural',
    empresa_id        BIGINT UNSIGNED NULL COMMENT 'Si es empresa',
    contacto_nombre   VARCHAR(100) NULL COMMENT 'Con quien se habla',
    contacto_telefono VARCHAR(16) NULL COMMENT 'Formato internacional',
    plazo_pago_dias   SMALLINT UNSIGNED NOT NULL DEFAULT 30 COMMENT 'Dias que da para pagar',
    estado            ENUM('Activo', 'Inactivo') NOT NULL DEFAULT 'Activo' COMMENT 'Inactivo no recibe pedidos',
    creado_en         DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_proveedores_persona UNIQUE (persona_id),
    CONSTRAINT uq_proveedores_empresa UNIQUE (empresa_id),
    CONSTRAINT ck_proveedores_titular CHECK ((persona_id IS NULL) <> (empresa_id IS NULL)),
    CONSTRAINT ck_proveedores_telefono CHECK (REGEXP_LIKE(contacto_telefono, '^[+][1-9][0-9]{7,14}$')),
    CONSTRAINT ck_proveedores_plazo CHECK (plazo_pago_dias <= 365),
    CONSTRAINT fk_proveedores_persona FOREIGN KEY (persona_id) REFERENCES personas (id) ON DELETE RESTRICT,
    CONSTRAINT fk_proveedores_empresa FOREIGN KEY (empresa_id) REFERENCES empresas (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='A quien se compra: una persona o una empresa';

-- ===== Catalogo =====
CREATE TABLE categorias (
    id                 BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    nombre             VARCHAR(100) NOT NULL COMMENT 'Nombre visible',
    descripcion        VARCHAR(1000) NULL COMMENT 'Que agrupa',
    categoria_padre_id BIGINT UNSIGNED NULL COMMENT 'Categoria que la contiene; NULL si es de primer nivel',
    foto_id            BIGINT UNSIGNED NULL COMMENT 'Foto de la categoria',
    estado             ENUM('Activo', 'Inactivo') NOT NULL DEFAULT 'Activo' COMMENT 'Inactivo no se muestra',
    nivel              BIGINT UNSIGNED GENERATED ALWAYS AS (IFNULL(categoria_padre_id, 0)) STORED NOT NULL COMMENT 'Hace que dos de primer nivel tambien choquen',
    creado_en          DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_categorias_nombre UNIQUE (nivel, nombre),
    CONSTRAINT ck_categorias_nombre CHECK (CHAR_LENGTH(TRIM(nombre)) > 0),
    CONSTRAINT fk_categorias_padre FOREIGN KEY (categoria_padre_id) REFERENCES categorias (id) ON DELETE RESTRICT,
    CONSTRAINT fk_categorias_foto FOREIGN KEY (foto_id) REFERENCES archivos (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Categorias de productos, con subcategorias';

CREATE TABLE productos (
    id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    codigo              VARCHAR(50) NOT NULL COMMENT 'SKU o codigo de barras',
    nombre              VARCHAR(150) NOT NULL COMMENT 'Nombre visible',
    descripcion         VARCHAR(2000) NULL COMMENT 'Descripcion comercial',
    precio_base         DECIMAL(15,2) NOT NULL DEFAULT 0 COMMENT 'Costo de referencia en pesos, sin IVA',
    ganancia_sugerida   DECIMAL(5,2) NOT NULL DEFAULT 50 COMMENT 'Porcentaje de ganancia sugerido',
    precio_sugerido     DECIMAL(15,2) GENERATED ALWAYS AS (ROUND(precio_base * (1 + ganancia_sugerida / 100), 2)) STORED COMMENT 'Se calcula; el precio real es el de cada sede',
    impuesto_porcentaje DECIMAL(5,2) NOT NULL DEFAULT 19 COMMENT 'IVA vigente; cada venta copia el suyo',
    atributos           JSON NULL COMMENT 'Color, tamano, presentacion: pares nombre y valor',
    estado              ENUM('Activo', 'Inactivo', 'Descontinuado') NOT NULL DEFAULT 'Activo' COMMENT 'Situacion en el catalogo general',
    creado_en           DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    actualizado_en      DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6) COMMENT 'Ultimo cambio en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_productos_codigo UNIQUE (codigo),
    FULLTEXT KEY ft_productos_busqueda (nombre, descripcion),
    CONSTRAINT ck_productos_precio CHECK (precio_base >= 0),
    CONSTRAINT ck_productos_ganancia CHECK (ganancia_sugerida >= 0),
    CONSTRAINT ck_productos_impuesto CHECK (impuesto_porcentaje BETWEEN 0 AND 100),
    CONSTRAINT ck_productos_atributos CHECK (JSON_SCHEMA_VALID('{"type": "object", "additionalProperties": {"type": ["string", "number", "boolean"]}}', atributos))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Catalogo comun a todas las sedes';

CREATE TABLE producto_categoria (
    producto_id        BIGINT UNSIGNED NOT NULL COMMENT 'Producto',
    categoria_id       BIGINT UNSIGNED NOT NULL COMMENT 'Categoria',
    es_principal       BOOLEAN NOT NULL DEFAULT FALSE COMMENT 'Verdadero en una sola categoria por producto',
    orden              SMALLINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Orden al mostrar',
    producto_principal BIGINT UNSIGNED GENERATED ALWAYS AS (IF(es_principal, producto_id, NULL)) STORED COMMENT 'Impide dos categorias principales',
    PRIMARY KEY (producto_id, categoria_id),
    CONSTRAINT uq_producto_categoria_principal UNIQUE (producto_principal),
    CONSTRAINT fk_producto_categoria_producto FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE RESTRICT,
    CONSTRAINT fk_producto_categoria_categoria FOREIGN KEY (categoria_id) REFERENCES categorias (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Categorias de cada producto';

CREATE TABLE producto_fotos (
    producto_id BIGINT UNSIGNED NOT NULL COMMENT 'Producto',
    archivo_id  BIGINT UNSIGNED NOT NULL COMMENT 'Foto',
    orden       SMALLINT UNSIGNED NOT NULL COMMENT 'Orden al mostrar; la menor es la portada',
    PRIMARY KEY (producto_id, archivo_id),
    CONSTRAINT uq_producto_fotos_orden UNIQUE (producto_id, orden),
    CONSTRAINT fk_producto_fotos_producto FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE RESTRICT,
    CONSTRAINT fk_producto_fotos_archivo FOREIGN KEY (archivo_id) REFERENCES archivos (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Fotos de cada producto';

CREATE TABLE producto_sucursal (
    sucursal_id    BIGINT UNSIGNED NOT NULL COMMENT 'Sede',
    producto_id    BIGINT UNSIGNED NOT NULL COMMENT 'Producto que maneja',
    precio_venta   DECIMAL(15,2) NOT NULL COMMENT 'Precio de esta sede en pesos, sin IVA',
    stock_minimo   DECIMAL(12,3) NOT NULL DEFAULT 5 COMMENT 'Desde aqui se avisa que queda poco',
    stock_maximo   DECIMAL(12,3) NULL COMMENT 'Tope recomendado; NULL si no tiene',
    estado         ENUM('Activo', 'Inactivo') NOT NULL DEFAULT 'Activo' COMMENT 'Inactivo: la sede ya no lo vende',
    actualizado_en DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6) COMMENT 'Ultimo cambio en UTC',
    PRIMARY KEY (sucursal_id, producto_id),
    CONSTRAINT ck_producto_sucursal_precio CHECK (precio_venta >= 0),
    CONSTRAINT ck_producto_sucursal_stock CHECK (stock_minimo >= 0 AND (stock_maximo IS NULL OR (stock_maximo >= 0 AND stock_maximo > stock_minimo))),
    CONSTRAINT fk_producto_sucursal_sucursal FOREIGN KEY (sucursal_id) REFERENCES sucursales (id) ON DELETE RESTRICT,
    CONSTRAINT fk_producto_sucursal_producto FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Catalogo, precio y topes propios de cada sede';

-- ===== Compras =====
CREATE TABLE pedidos (
    id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Numero del pedido',
    sucursal_id      BIGINT UNSIGNED NOT NULL COMMENT 'Sede que pide y recibe',
    proveedor_id     BIGINT UNSIGNED NOT NULL COMMENT 'A quien se pide',
    administrador_id BIGINT UNSIGNED NOT NULL COMMENT 'Quien pide: el administrador de la sede o el gerente',
    fecha            DATETIME NOT NULL COMMENT 'Momento del pedido en UTC',
    estado           ENUM('Enviado', 'Cerrado', 'Cancelado') NOT NULL DEFAULT 'Enviado' COMMENT 'Cerrado: no se espera nada mas',
    observaciones    VARCHAR(1000) NULL COMMENT 'Indicaciones al proveedor',
    creado_en        DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    KEY idx_pedidos_sucursal (sucursal_id, estado, fecha),
    CONSTRAINT uq_pedidos_origen UNIQUE (id, sucursal_id, proveedor_id),
    CONSTRAINT fk_pedidos_sucursal FOREIGN KEY (sucursal_id) REFERENCES sucursales (id) ON DELETE RESTRICT,
    CONSTRAINT fk_pedidos_proveedor FOREIGN KEY (proveedor_id) REFERENCES proveedores (id) ON DELETE RESTRICT,
    CONSTRAINT fk_pedidos_administrador FOREIGN KEY (administrador_id) REFERENCES empleados (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Lo que se le pide a un proveedor; todavia no es inventario';

CREATE TABLE detalles_pedido (
    pedido_id       BIGINT UNSIGNED NOT NULL COMMENT 'Pedido',
    producto_id     BIGINT UNSIGNED NOT NULL COMMENT 'Producto pedido',
    cantidad        DECIMAL(12,3) NOT NULL COMMENT 'Unidades pedidas',
    precio_unitario DECIMAL(15,2) NOT NULL COMMENT 'Precio acordado en pesos, sin IVA',
    PRIMARY KEY (pedido_id, producto_id),
    CONSTRAINT ck_detalles_pedido_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_detalles_pedido_precio CHECK (precio_unitario >= 0),
    CONSTRAINT fk_detalles_pedido_pedido FOREIGN KEY (pedido_id) REFERENCES pedidos (id) ON DELETE RESTRICT,
    CONSTRAINT fk_detalles_pedido_producto FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Productos de cada pedido';

CREATE TABLE compras (
    id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    sucursal_id      BIGINT UNSIGNED NOT NULL COMMENT 'Sede que compra',
    proveedor_id     BIGINT UNSIGNED NOT NULL COMMENT 'Quien factura',
    pedido_id        BIGINT UNSIGNED NULL COMMENT 'Pedido que la origino; NULL si fue compra directa',
    numero_factura   VARCHAR(80) NOT NULL COMMENT 'Numero de la factura del proveedor',
    empleado_id      BIGINT UNSIGNED NOT NULL COMMENT 'Quien la registra; trabaja en la misma sede',
    fecha            DATETIME NOT NULL COMMENT 'Fecha de la factura en UTC',
    metodo_pago      ENUM('Efectivo', 'Tarjeta_Debito', 'Tarjeta_Credito', 'Transferencia', 'Credito', 'Mixto') NOT NULL DEFAULT 'Efectivo' COMMENT 'Como se paga al proveedor; informativo',
    estado           ENUM('Borrador', 'Finalizada', 'Anulada') NOT NULL DEFAULT 'Borrador' COMMENT 'Solo en Borrador se editan sus lineas',
    observaciones    VARCHAR(1000) NULL COMMENT 'Notas',
    anulada_en       DATETIME NULL COMMENT 'Cuando se anulo, en UTC',
    anulada_por_id   BIGINT UNSIGNED NULL COMMENT 'Quien la anulo',
    motivo_anulacion VARCHAR(300) NULL COMMENT 'Por que se anulo',
    creado_en        DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    KEY idx_compras_sucursal (sucursal_id, fecha),
    CONSTRAINT uq_compras_factura UNIQUE (proveedor_id, numero_factura),
    CONSTRAINT uq_compras_sede UNIQUE (id, sucursal_id),
    CONSTRAINT ck_compras_anulacion CHECK ((estado = 'Anulada' AND anulada_en IS NOT NULL AND anulada_por_id IS NOT NULL AND motivo_anulacion IS NOT NULL) OR (estado <> 'Anulada' AND anulada_en IS NULL AND anulada_por_id IS NULL AND motivo_anulacion IS NULL)),
    CONSTRAINT fk_compras_sucursal FOREIGN KEY (sucursal_id) REFERENCES sucursales (id) ON DELETE RESTRICT,
    CONSTRAINT fk_compras_proveedor FOREIGN KEY (proveedor_id) REFERENCES proveedores (id) ON DELETE RESTRICT,
    CONSTRAINT fk_compras_pedido FOREIGN KEY (pedido_id, sucursal_id, proveedor_id) REFERENCES pedidos (id, sucursal_id, proveedor_id) ON DELETE RESTRICT,
    CONSTRAINT fk_compras_empleado FOREIGN KEY (empleado_id, sucursal_id) REFERENCES empleados (id, sucursal_id) ON DELETE RESTRICT,
    CONSTRAINT fk_compras_anulador FOREIGN KEY (anulada_por_id) REFERENCES empleados (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Factura del proveedor. Lo facturado va en sus lineas; lo que llego, en lotes_inventario';

CREATE TABLE detalles_compra (
    id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    compra_id           BIGINT UNSIGNED NOT NULL COMMENT 'Compra',
    linea               SMALLINT UNSIGNED NOT NULL COMMENT 'Renglon de la factura',
    producto_id         BIGINT UNSIGNED NOT NULL COMMENT 'Producto facturado',
    cantidad            DECIMAL(12,3) NOT NULL COMMENT 'Unidades facturadas',
    precio_unitario     DECIMAL(15,2) NOT NULL COMMENT 'Precio de compra en pesos, sin IVA',
    descuento           DECIMAL(15,2) NOT NULL DEFAULT 0 COMMENT 'Descuento de la linea en pesos',
    impuesto_porcentaje DECIMAL(5,2) NOT NULL DEFAULT 0 COMMENT 'IVA cobrado',
    subtotal            DECIMAL(15,2) GENERATED ALWAYS AS (ROUND(cantidad * precio_unitario, 2) - descuento) STORED COMMENT 'Base sin IVA',
    impuesto            DECIMAL(15,2) GENERATED ALWAYS AS (ROUND((ROUND(cantidad * precio_unitario, 2) - descuento) * impuesto_porcentaje / 100, 2)) STORED COMMENT 'IVA en pesos',
    observaciones       VARCHAR(255) NULL COMMENT 'Notas',
    PRIMARY KEY (id),
    CONSTRAINT uq_detalles_compra_linea UNIQUE (compra_id, linea),
    CONSTRAINT ck_detalles_compra_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_detalles_compra_precio CHECK (precio_unitario >= 0),
    CONSTRAINT ck_detalles_compra_descuento CHECK (descuento >= 0 AND descuento <= ROUND(cantidad * precio_unitario, 2)),
    CONSTRAINT ck_detalles_compra_impuesto CHECK (impuesto_porcentaje BETWEEN 0 AND 100),
    CONSTRAINT fk_detalles_compra_compra FOREIGN KEY (compra_id) REFERENCES compras (id) ON DELETE RESTRICT,
    CONSTRAINT fk_detalles_compra_producto FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Renglones de la factura del proveedor';

-- ===== Ventas =====
CREATE TABLE ventas (
    id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    sucursal_id      BIGINT UNSIGNED NOT NULL COMMENT 'Sede que vende',
    numero_factura   VARCHAR(80) NOT NULL COMMENT 'Numero de la factura expedida',
    cliente_id       BIGINT UNSIGNED NOT NULL COMMENT 'Quien compra; para mostrador se usa el cliente Consumidor Final',
    empleado_id      BIGINT UNSIGNED NOT NULL COMMENT 'Quien vende; trabaja en la misma sede',
    fecha            DATETIME NOT NULL COMMENT 'Momento de la venta en UTC',
    estado           ENUM('Borrador', 'Finalizada', 'Anulada') NOT NULL DEFAULT 'Borrador' COMMENT 'Se finaliza con finalizar_venta y se anula con anular_venta',
    observaciones    VARCHAR(1000) NULL COMMENT 'Notas',
    anulada_en       DATETIME NULL COMMENT 'Cuando se anulo, en UTC',
    anulada_por_id   BIGINT UNSIGNED NULL COMMENT 'Quien la anulo',
    motivo_anulacion VARCHAR(300) NULL COMMENT 'Por que se anulo',
    creado_en        DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    KEY idx_ventas_sucursal (sucursal_id, fecha),
    KEY idx_ventas_cliente (cliente_id, fecha),
    CONSTRAINT uq_ventas_factura UNIQUE (sucursal_id, numero_factura),
    CONSTRAINT uq_ventas_sede UNIQUE (id, sucursal_id),
    CONSTRAINT ck_ventas_anulacion CHECK ((estado = 'Anulada' AND anulada_en IS NOT NULL AND anulada_por_id IS NOT NULL AND motivo_anulacion IS NOT NULL) OR (estado <> 'Anulada' AND anulada_en IS NULL AND anulada_por_id IS NULL AND motivo_anulacion IS NULL)),
    CONSTRAINT fk_ventas_sucursal FOREIGN KEY (sucursal_id) REFERENCES sucursales (id) ON DELETE RESTRICT,
    CONSTRAINT fk_ventas_cliente FOREIGN KEY (cliente_id) REFERENCES clientes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_ventas_empleado FOREIGN KEY (empleado_id, sucursal_id) REFERENCES empleados (id, sucursal_id) ON DELETE RESTRICT,
    CONSTRAINT fk_ventas_anulador FOREIGN KEY (anulada_por_id) REFERENCES empleados (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Factura de venta. El total se calcula en v_ventas; no se borra, se anula';

CREATE TABLE detalles_venta (
    id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    venta_id            BIGINT UNSIGNED NOT NULL COMMENT 'Venta',
    linea               SMALLINT UNSIGNED NOT NULL COMMENT 'Renglon de la factura',
    producto_id         BIGINT UNSIGNED NOT NULL COMMENT 'Producto vendido',
    cantidad            DECIMAL(12,3) NOT NULL COMMENT 'Unidades vendidas',
    precio_unitario     DECIMAL(15,2) NOT NULL COMMENT 'Precio cobrado en pesos, sin IVA; copia del de la sede ese dia',
    descuento           DECIMAL(15,2) NOT NULL DEFAULT 0 COMMENT 'Descuento de la linea en pesos',
    impuesto_porcentaje DECIMAL(5,2) NOT NULL COMMENT 'IVA cobrado ese dia',
    subtotal            DECIMAL(15,2) GENERATED ALWAYS AS (ROUND(cantidad * precio_unitario, 2) - descuento) STORED COMMENT 'Base sin IVA',
    impuesto            DECIMAL(15,2) GENERATED ALWAYS AS (ROUND((ROUND(cantidad * precio_unitario, 2) - descuento) * impuesto_porcentaje / 100, 2)) STORED COMMENT 'IVA en pesos',
    observaciones       VARCHAR(255) NULL COMMENT 'Notas',
    PRIMARY KEY (id),
    CONSTRAINT uq_detalles_venta_linea UNIQUE (venta_id, linea),
    CONSTRAINT uq_detalles_venta_documento UNIQUE (id, venta_id),
    CONSTRAINT ck_detalles_venta_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_detalles_venta_precio CHECK (precio_unitario >= 0),
    CONSTRAINT ck_detalles_venta_descuento CHECK (descuento >= 0 AND descuento <= ROUND(cantidad * precio_unitario, 2)),
    CONSTRAINT ck_detalles_venta_impuesto CHECK (impuesto_porcentaje BETWEEN 0 AND 100),
    CONSTRAINT fk_detalles_venta_venta FOREIGN KEY (venta_id) REFERENCES ventas (id) ON DELETE RESTRICT,
    CONSTRAINT fk_detalles_venta_producto FOREIGN KEY (producto_id) REFERENCES productos (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Renglones de la factura de venta';

CREATE TABLE pagos (
    id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    cliente_id       BIGINT UNSIGNED NOT NULL COMMENT 'Quien paga',
    sucursal_id      BIGINT UNSIGNED NOT NULL COMMENT 'Sede que recibe',
    empleado_id      BIGINT UNSIGNED NOT NULL COMMENT 'Quien recibe; trabaja en la misma sede',
    metodo           ENUM('Efectivo', 'Tarjeta_Debito', 'Tarjeta_Credito', 'Transferencia', 'Otro') NOT NULL COMMENT 'Un pago mixto son varias filas',
    valor            DECIMAL(15,2) NOT NULL COMMENT 'Pesos recibidos',
    referencia       VARCHAR(80) NULL COMMENT 'Numero de aprobacion o transferencia; NULL en efectivo',
    fecha            DATETIME NOT NULL COMMENT 'Momento del pago en UTC',
    anulado_en       DATETIME NULL COMMENT 'Cuando se anulo; un pago no se borra ni se edita',
    motivo_anulacion VARCHAR(300) NULL COMMENT 'Por que se anulo',
    creado_en        DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_pagos_referencia UNIQUE (metodo, referencia),
    CONSTRAINT ck_pagos_valor CHECK (valor > 0),
    CONSTRAINT ck_pagos_anulacion CHECK ((anulado_en IS NULL) = (motivo_anulacion IS NULL)),
    CONSTRAINT fk_pagos_cliente FOREIGN KEY (cliente_id) REFERENCES clientes (id) ON DELETE RESTRICT,
    CONSTRAINT fk_pagos_sucursal FOREIGN KEY (sucursal_id) REFERENCES sucursales (id) ON DELETE RESTRICT,
    CONSTRAINT fk_pagos_empleado FOREIGN KEY (empleado_id, sucursal_id) REFERENCES empleados (id, sucursal_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Dinero recibido de clientes: pagos de contado y abonos';

CREATE TABLE pago_ventas (
    pago_id  BIGINT UNSIGNED NOT NULL COMMENT 'Pago',
    venta_id BIGINT UNSIGNED NOT NULL COMMENT 'Venta que cubre',
    valor    DECIMAL(15,2) NOT NULL COMMENT 'Parte del pago aplicada a esta venta',
    PRIMARY KEY (pago_id, venta_id),
    CONSTRAINT ck_pago_ventas_valor CHECK (valor > 0),
    CONSTRAINT fk_pago_ventas_pago FOREIGN KEY (pago_id) REFERENCES pagos (id) ON DELETE RESTRICT,
    CONSTRAINT fk_pago_ventas_venta FOREIGN KEY (venta_id) REFERENCES ventas (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='A que ventas se aplica cada pago; un abono puede cubrir varias';

CREATE TABLE devoluciones (
    id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    venta_id        BIGINT UNSIGNED NOT NULL COMMENT 'Venta que se devuelve',
    sucursal_id     BIGINT UNSIGNED NOT NULL COMMENT 'La misma sede de la venta',
    numero          VARCHAR(50) NOT NULL COMMENT 'Consecutivo de la sede',
    empleado_id     BIGINT UNSIGNED NOT NULL COMMENT 'Quien la registra; trabaja en la misma sede',
    fecha           DATETIME NOT NULL COMMENT 'Momento en UTC',
    forma_reintegro ENUM('Efectivo', 'Transferencia', 'Abono_Deuda') NOT NULL DEFAULT 'Efectivo' COMMENT 'Abono_Deuda reduce lo que debe por esa venta',
    estado          ENUM('Pendiente', 'Aprobada', 'Rechazada') NOT NULL DEFAULT 'Pendiente' COMMENT 'Se aprueba con aprobar_devolucion',
    observaciones   VARCHAR(1000) NOT NULL COMMENT 'Que paso',
    creado_en       DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_devoluciones_numero UNIQUE (sucursal_id, numero),
    CONSTRAINT uq_devoluciones_venta UNIQUE (id, venta_id),
    CONSTRAINT fk_devoluciones_venta FOREIGN KEY (venta_id, sucursal_id) REFERENCES ventas (id, sucursal_id) ON DELETE RESTRICT,
    CONSTRAINT fk_devoluciones_empleado FOREIGN KEY (empleado_id, sucursal_id) REFERENCES empleados (id, sucursal_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Devoluciones de clientes';

CREATE TABLE detalles_devolucion (
    id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    devolucion_id       BIGINT UNSIGNED NOT NULL COMMENT 'Devolucion',
    venta_id            BIGINT UNSIGNED NOT NULL COMMENT 'Obliga a que la linea sea de la misma venta',
    detalle_venta_id    BIGINT UNSIGNED NOT NULL COMMENT 'Linea vendida; de ahi salen producto y precio',
    cantidad_devuelta   DECIMAL(12,3) NOT NULL COMMENT 'Unidades devueltas; sumadas no pasan de lo vendido',
    monto_reintegrado   DECIMAL(15,2) NOT NULL COMMENT 'Pesos con IVA; no pasa de lo que se pago por esas unidades',
    motivo              ENUM('Producto_Defectuoso', 'Error_Cantidad', 'Error_Producto', 'Cliente_No_Satisfecho', 'Vencimiento', 'Otro') NOT NULL COMMENT 'Causa',
    retorna_a_inventario BOOLEAN NOT NULL COMMENT 'Falso si el producto ya no se puede vender',
    observaciones       VARCHAR(255) NULL COMMENT 'Notas',
    PRIMARY KEY (id),
    CONSTRAINT uq_detalles_devolucion_linea UNIQUE (devolucion_id, detalle_venta_id),
    CONSTRAINT ck_detalles_devolucion_cantidad CHECK (cantidad_devuelta > 0),
    CONSTRAINT ck_detalles_devolucion_monto CHECK (monto_reintegrado >= 0),
    CONSTRAINT fk_detalles_devolucion_documento FOREIGN KEY (devolucion_id, venta_id) REFERENCES devoluciones (id, venta_id) ON DELETE RESTRICT,
    CONSTRAINT fk_detalles_devolucion_linea FOREIGN KEY (detalle_venta_id, venta_id) REFERENCES detalles_venta (id, venta_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Lineas devueltas por el cliente';

-- ===== Inventario =====
CREATE TABLE lotes_inventario (
    id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    sucursal_id         BIGINT UNSIGNED NOT NULL COMMENT 'Bodega donde esta',
    producto_id         BIGINT UNSIGNED NOT NULL COMMENT 'Producto',
    detalle_compra_id   BIGINT UNSIGNED NULL COMMENT 'Renglon de compra que lo trajo; NULL en saldos iniciales, sobrantes y traslados',
    numero_lote         VARCHAR(50) NOT NULL COMMENT 'Numero impreso por el fabricante',
    fecha_fabricacion   DATE NULL COMMENT 'NULL si no la trae',
    fecha_vencimiento   DATE NULL COMMENT 'Ultimo dia en que se puede vender; NULL si no vence',
    costo_unitario      DECIMAL(15,4) NOT NULL COMMENT 'Costo por unidad en pesos, sin IVA',
    cantidad_inicial    DECIMAL(12,3) NOT NULL COMMENT 'Unidades que llegaron',
    cantidad_disponible DECIMAL(12,3) NOT NULL DEFAULT 0 COMMENT 'Saldo; solo lo cambian los movimientos y siempre es igual a su suma',
    estado              ENUM('Disponible', 'Cuarentena') NOT NULL DEFAULT 'Disponible' COMMENT 'Agotado y vencido se deducen del saldo y la fecha',
    creado_en           DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Ingreso en UTC',
    PRIMARY KEY (id),
    KEY idx_lotes_despacho (sucursal_id, producto_id, fecha_vencimiento, creado_en),
    CONSTRAINT uq_lotes_recepcion UNIQUE (detalle_compra_id, numero_lote),
    CONSTRAINT ck_lotes_inicial CHECK (cantidad_inicial > 0),
    CONSTRAINT ck_lotes_disponible CHECK (cantidad_disponible >= 0 AND cantidad_disponible <= cantidad_inicial),
    CONSTRAINT ck_lotes_costo CHECK (costo_unitario >= 0),
    CONSTRAINT ck_lotes_fechas CHECK (fecha_vencimiento > fecha_fabricacion),
    CONSTRAINT fk_lotes_catalogo FOREIGN KEY (sucursal_id, producto_id) REFERENCES producto_sucursal (sucursal_id, producto_id) ON DELETE RESTRICT,
    CONSTRAINT fk_lotes_detalle_compra FOREIGN KEY (detalle_compra_id) REFERENCES detalles_compra (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Mercancia recibida, con su costo y vencimiento';

CREATE TABLE devoluciones_compra (
    id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    compra_id     BIGINT UNSIGNED NOT NULL COMMENT 'Compra que se devuelve',
    sucursal_id   BIGINT UNSIGNED NOT NULL COMMENT 'La misma sede de la compra',
    numero        VARCHAR(50) NOT NULL COMMENT 'Consecutivo de la sede',
    empleado_id   BIGINT UNSIGNED NOT NULL COMMENT 'Quien la registra; trabaja en la misma sede',
    fecha         DATETIME NOT NULL COMMENT 'Momento en UTC',
    estado        ENUM('Pendiente', 'Aprobada', 'Rechazada') NOT NULL DEFAULT 'Pendiente' COMMENT 'Se aprueba con aprobar_devolucion_compra',
    observaciones VARCHAR(1000) NOT NULL COMMENT 'Que paso',
    creado_en     DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_devoluciones_compra_numero UNIQUE (sucursal_id, numero),
    CONSTRAINT fk_devoluciones_compra_compra FOREIGN KEY (compra_id, sucursal_id) REFERENCES compras (id, sucursal_id) ON DELETE RESTRICT,
    CONSTRAINT fk_devoluciones_compra_empleado FOREIGN KEY (empleado_id, sucursal_id) REFERENCES empleados (id, sucursal_id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Devoluciones al proveedor';

CREATE TABLE detalles_devolucion_compra (
    id                   BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    devolucion_compra_id BIGINT UNSIGNED NOT NULL COMMENT 'Devolucion',
    lote_id              BIGINT UNSIGNED NOT NULL COMMENT 'Lote que se devuelve; debe venir de esa compra',
    cantidad_devuelta    DECIMAL(12,3) NOT NULL COMMENT 'Unidades devueltas',
    monto_reintegrado    DECIMAL(15,2) NOT NULL COMMENT 'Pesos que reconoce el proveedor',
    motivo               ENUM('Producto_Defectuoso', 'Error_Cantidad', 'Error_Producto', 'Vencimiento', 'Otro') NOT NULL COMMENT 'Causa',
    PRIMARY KEY (id),
    CONSTRAINT uq_detalles_devolucion_compra_lote UNIQUE (devolucion_compra_id, lote_id),
    CONSTRAINT ck_detalles_devolucion_compra_cantidad CHECK (cantidad_devuelta > 0),
    CONSTRAINT ck_detalles_devolucion_compra_monto CHECK (monto_reintegrado >= 0),
    CONSTRAINT fk_detalles_devolucion_compra_documento FOREIGN KEY (devolucion_compra_id) REFERENCES devoluciones_compra (id) ON DELETE RESTRICT,
    CONSTRAINT fk_detalles_devolucion_compra_lote FOREIGN KEY (lote_id) REFERENCES lotes_inventario (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Lotes devueltos al proveedor';

CREATE TABLE traslados (
    id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    lote_origen_id  BIGINT UNSIGNED NOT NULL COMMENT 'Lote de donde salen',
    lote_destino_id BIGINT UNSIGNED NOT NULL COMMENT 'Lote creado en la otra sede, con el mismo costo y vencimiento',
    cantidad        DECIMAL(12,3) NOT NULL COMMENT 'Unidades trasladadas',
    empleado_id     BIGINT UNSIGNED NOT NULL COMMENT 'Quien lo ordena',
    fecha           DATETIME NOT NULL COMMENT 'Momento en UTC',
    motivo          VARCHAR(300) NOT NULL COMMENT 'Por que se mueve',
    creado_en       DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    CONSTRAINT uq_traslados_destino UNIQUE (lote_destino_id),
    CONSTRAINT ck_traslados_cantidad CHECK (cantidad > 0),
    CONSTRAINT fk_traslados_origen FOREIGN KEY (lote_origen_id) REFERENCES lotes_inventario (id) ON DELETE RESTRICT,
    CONSTRAINT fk_traslados_destino FOREIGN KEY (lote_destino_id) REFERENCES lotes_inventario (id) ON DELETE RESTRICT,
    CONSTRAINT fk_traslados_empleado FOREIGN KEY (empleado_id) REFERENCES empleados (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Mercancia que pasa de una sede a otra; se hace con trasladar_lote';

CREATE TABLE movimientos_inventario (
    id                           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    lote_id                      BIGINT UNSIGNED NOT NULL COMMENT 'Lote afectado; de ahi salen sede, producto y costo',
    tipo_movimiento              ENUM('Entrada_Compra', 'Salida_Venta', 'Devolucion_Cliente', 'Devolucion_Proveedor', 'Anulacion_Venta', 'Anulacion_Compra', 'Ajuste_Entrada', 'Ajuste_Salida', 'Traslado_Entrada', 'Traslado_Salida') NOT NULL COMMENT 'El tipo decide si suma o resta',
    cantidad                     DECIMAL(12,3) NOT NULL COMMENT 'Unidades, siempre positivas',
    efecto                       DECIMAL(12,3) GENERATED ALWAYS AS (IF(tipo_movimiento IN ('Entrada_Compra', 'Devolucion_Cliente', 'Anulacion_Venta', 'Ajuste_Entrada', 'Traslado_Entrada'), cantidad, -cantidad)) STORED COMMENT 'Cantidad con signo: su suma es el saldo del lote',
    detalle_venta_id             BIGINT UNSIGNED NULL COMMENT 'Linea vendida o anulada',
    detalle_devolucion_id        BIGINT UNSIGNED NULL COMMENT 'Linea devuelta por el cliente',
    detalle_devolucion_compra_id BIGINT UNSIGNED NULL COMMENT 'Linea devuelta al proveedor',
    traslado_id                  BIGINT UNSIGNED NULL COMMENT 'Traslado entre sedes',
    causa_ajuste                 ENUM('Conteo', 'Vencimiento', 'Daño', 'Robo', 'Consumo_Interno', 'Saldo_Inicial') NULL COMMENT 'Solo en ajustes; todo menos Conteo y Saldo_Inicial es merma',
    empleado_id                  BIGINT UNSIGNED NOT NULL COMMENT 'Quien lo hizo',
    fecha                        DATETIME NOT NULL COMMENT 'Momento en UTC',
    observaciones                VARCHAR(255) NULL COMMENT 'Obligatorias en ajustes',
    creado_en                    DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    KEY idx_movimientos_lote (lote_id, fecha),
    KEY idx_movimientos_ajustes (causa_ajuste, fecha),
    CONSTRAINT ck_movimientos_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_movimientos_origen CHECK ((tipo_movimiento IN ('Salida_Venta', 'Anulacion_Venta')) = (detalle_venta_id IS NOT NULL)
        AND (tipo_movimiento = 'Devolucion_Cliente') = (detalle_devolucion_id IS NOT NULL)
        AND (tipo_movimiento = 'Devolucion_Proveedor') = (detalle_devolucion_compra_id IS NOT NULL)
        AND (tipo_movimiento IN ('Traslado_Entrada', 'Traslado_Salida')) = (traslado_id IS NOT NULL)),
    CONSTRAINT ck_movimientos_ajuste CHECK ((tipo_movimiento IN ('Ajuste_Entrada', 'Ajuste_Salida')) = (causa_ajuste IS NOT NULL) AND (causa_ajuste IS NULL OR observaciones IS NOT NULL)),
    CONSTRAINT fk_movimientos_lote FOREIGN KEY (lote_id) REFERENCES lotes_inventario (id) ON DELETE RESTRICT,
    CONSTRAINT fk_movimientos_detalle_venta FOREIGN KEY (detalle_venta_id) REFERENCES detalles_venta (id) ON DELETE RESTRICT,
    CONSTRAINT fk_movimientos_devolucion FOREIGN KEY (detalle_devolucion_id) REFERENCES detalles_devolucion (id) ON DELETE RESTRICT,
    CONSTRAINT fk_movimientos_devolucion_compra FOREIGN KEY (detalle_devolucion_compra_id) REFERENCES detalles_devolucion_compra (id) ON DELETE RESTRICT,
    CONSTRAINT fk_movimientos_traslado FOREIGN KEY (traslado_id) REFERENCES traslados (id) ON DELETE RESTRICT,
    CONSTRAINT fk_movimientos_empleado FOREIGN KEY (empleado_id) REFERENCES empleados (id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Kardex: solo se agrega, nunca se cambia ni se borra';
