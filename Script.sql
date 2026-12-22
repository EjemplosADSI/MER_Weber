-- Weber v3.1 para MySQL 8.0.16 o posterior (certificado en 8.4). Solo para una base nueva; si ya usa la v2, siga traslado/.
CREATE DATABASE weber_v3 CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE weber_v3;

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

-- ===== Permisos y sesiones (v3.1) =====
CREATE TABLE permisos (
    id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    nombre      VARCHAR(100) NOT NULL COMMENT 'Accion y sobre que, por ejemplo Create:Producto',
    descripcion VARCHAR(300) NULL COMMENT 'Explicacion para quien asigna permisos',
    PRIMARY KEY (id),
    CONSTRAINT uq_permisos_nombre UNIQUE (nombre),
    CONSTRAINT ck_permisos_nombre CHECK (REGEXP_LIKE(nombre, '^[A-Z][A-Za-z]+:[A-Z][A-Za-z]+$', 'c'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Acciones que el sistema puede permitir';

CREATE TABLE rol_permisos (
    rol_id     BIGINT UNSIGNED NOT NULL COMMENT 'Rol que recibe el permiso',
    permiso_id BIGINT UNSIGNED NOT NULL COMMENT 'Permiso concedido',
    PRIMARY KEY (rol_id, permiso_id),
    CONSTRAINT fk_rol_permisos_rol FOREIGN KEY (rol_id) REFERENCES roles (id) ON DELETE CASCADE,
    CONSTRAINT fk_rol_permisos_permiso FOREIGN KEY (permiso_id) REFERENCES permisos (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Que puede hacer cada rol';

CREATE TABLE tokens_refresco (
    id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno',
    usuario_id  BIGINT UNSIGNED NOT NULL COMMENT 'Cuenta que inicio la sesion',
    token_hash  CHAR(64) NOT NULL COMMENT 'Huella SHA-256 del token; el token nunca se guarda',
    familia     CHAR(36) NOT NULL COMMENT 'Une los tokens de una misma sesion para cerrarla completa',
    expira_en   DATETIME(6) NOT NULL COMMENT 'Hasta cuando sirve, en UTC',
    revocado_en DATETIME(6) NULL COMMENT 'Cuando se cerro o se cambio por otro; NULL si sigue vigente',
    creado_en   DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT 'Registro en UTC',
    PRIMARY KEY (id),
    KEY idx_tokens_refresco_vigentes (usuario_id, expira_en),
    KEY idx_tokens_refresco_familia (familia),
    CONSTRAINT uq_tokens_refresco_hash UNIQUE (token_hash),
    CONSTRAINT ck_tokens_refresco_hash CHECK (REGEXP_LIKE(token_hash, '^[0-9a-f]{64}$', 'c')),
    CONSTRAINT ck_tokens_refresco_fechas CHECK (expira_en > creado_en),
    CONSTRAINT fk_tokens_refresco_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Sesiones abiertas de cada cuenta';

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

-- Roles del sistema
INSERT INTO roles (id, nombre, descripcion) VALUES (1, 'Gerente', 'Ve y administra todas las sedes'), (2, 'Administrador', 'Administra su sede y hace pedidos'), (3, 'Vendedor', 'Vende y registra devoluciones'), (4, 'Auditor', 'Solo consulta'), (5, 'SuperAdmin', 'Configura el sistema');
