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
