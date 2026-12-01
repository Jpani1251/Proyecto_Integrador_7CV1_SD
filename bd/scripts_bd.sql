-- =============================================================================
-- PROYECTO INTEGRADOR - SISTEMAS DISTRIBUIDOS
-- Sistema Distribuido de Reservas de Hoteles y Casas de Huéspedes
-- Equipo 1:
--   - Saul Andres Bernal Jardon
--   - Carlos Antonio Hernández Villeda
--   - Jorge Alberto Paniagua Escamilla
-- Profesor: Rodrigo Ojeda Santillán
-- =============================================================================

SET NAMES utf8mb4;
SET CHARACTER SET utf8mb4;

-- =============================================================================
-- 1. BASE DE DATOS: MICROSERVICIO DE AUTENTICACIÓN / USUARIOS (ms-usuarios)
-- =============================================================================
CREATE DATABASE IF NOT EXISTS bdgu_2022630310
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE bdgu_2022630310;

CREATE TABLE IF NOT EXISTS usuarios (
    id_usuario INT AUTO_INCREMENT NOT NULL,
    email VARCHAR(100) NOT NULL,
    password VARCHAR(64) NOT NULL,
    token VARCHAR(40) NULL,
    nombre VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    rol VARCHAR(20) NOT NULL, -- 'huesped' o 'administrador'
    fecha_registro DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_usuario),
    UNIQUE INDEX idx_email (email)
);

-- Usuarios iniciales del Equipo 1 (contraseñas cifradas con SHA-256)
-- 1) jpa@alumno.mx -> password: admin123   (rol: administrador)
-- 2) sbe@alumno.mx       -> password: admin123   (rol: administrador)
-- 3) che@alumno.mx    -> password: huesped123 (rol: huesped)
INSERT IGNORE INTO usuarios (id_usuario, email, password, token, nombre, apellidos, rol) VALUES
(1, 'jpa@alumno.mx', SHA2('admin123', 256),   NULL, 'Jorge Alberto',  'Paniagua Escamilla', 'administrador'),
(2, 'sbe@alumno.mx',       SHA2('admin123', 256),   NULL, 'Saul Andres',    'Bernal Jardon',      'administrador'),
(3, 'che@alumno.mx',    SHA2('huesped123', 256), NULL, 'Carlos Antonio', 'Hernández Villeda',  'huesped');


-- =============================================================================
-- 2. BASE DE DATOS: MICROSERVICIO DE CATÁLOGO (ms-catalogo)
--    Hoteles, Habitaciones y Fotografías
-- =============================================================================
CREATE DATABASE IF NOT EXISTS bdgc_2022630310
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE bdgc_2022630310;

CREATE TABLE IF NOT EXISTS hoteles (
    id_hotel INT AUTO_INCREMENT NOT NULL,
    id_administrador INT NOT NULL,
    nombre VARCHAR(150) NOT NULL,
    ciudad VARCHAR(100) NOT NULL,
    direccion VARCHAR(256) NOT NULL,
    descripcion VARCHAR(500) NOT NULL,
    telefono VARCHAR(30) NULL,
    activo TINYINT(1) NOT NULL DEFAULT 1,
    fecha_alta DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_hotel),
    INDEX idx_hotel_ciudad (ciudad),
    INDEX idx_hotel_admin (id_administrador)
);

CREATE TABLE IF NOT EXISTS habitaciones (
    id_habitacion INT AUTO_INCREMENT NOT NULL,
    id_hotel INT NOT NULL,
    numero_habitacion VARCHAR(20) NOT NULL,
    tipo VARCHAR(60) NOT NULL, -- 'Sencilla', 'Doble', 'Suite', 'Familiar'
    capacidad INT NOT NULL,
    precio_noche DECIMAL(10,2) NOT NULL,
    descripcion VARCHAR(300) NOT NULL,
    activa TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (id_habitacion),
    UNIQUE INDEX idx_hotel_num_hab (id_hotel, numero_habitacion),
    INDEX idx_hab_tipo_capacidad (tipo, capacidad),
    CONSTRAINT fk_habitacion_hotel FOREIGN KEY (id_hotel) REFERENCES hoteles (id_hotel) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS fotos_habitaciones (
    id_foto INT AUTO_INCREMENT NOT NULL,
    id_habitacion INT NOT NULL,
    foto LONGBLOB NOT NULL,
    PRIMARY KEY (id_foto),
    INDEX idx_foto_habitacion (id_habitacion),
    CONSTRAINT fk_foto_habitacion FOREIGN KEY (id_habitacion) REFERENCES habitaciones (id_habitacion) ON DELETE CASCADE
);

-- Datos semilla del catálogo de hoteles y habitaciones
INSERT IGNORE INTO hoteles (id_hotel, id_administrador, nombre, ciudad, direccion, descripcion, telefono) VALUES
(1, 1, 'Casa de Huéspedes La Villa Colonial', 'Oaxaca', 'Calle Macedonio Alcalá 412, Centro Histórico', 'Casa de huéspedes tradicional con patio central, ideal para puentes y temporadas culturales.', '951-514-2200'),
(2, 2, 'Hotel Boutique Mirador del Valle', 'Valle de Bravo', 'Av. del Carmen 108, Centro', 'Hotel pequeño con vista al lago, habitaciones familiares y terraza.', '726-262-1145');

INSERT IGNORE INTO habitaciones (id_habitacion, id_hotel, numero_habitacion, tipo, capacidad, precio_noche, descripcion) VALUES
(1, 1, '101', 'Sencilla', 2, 950.00,  'Habitación sencilla con cama matrimonial, Wi-Fi y baño privado.'),
(2, 1, '102', 'Doble',    4, 1450.00, 'Habitación doble con dos camas matrimoniales y balcón al patio central.'),
(3, 2, '201', 'Suite',    2, 2100.00, 'Suite con terraza privada, chimenea y vista panorámica al lago.');


-- =============================================================================
-- 3. BASE DE DATOS: MICROSERVICIO DE RESERVAS Y OCUPACIÓN (ms-reservas)
--    Motor de reservas con control de concurrencia y bloqueo de fechas
-- =============================================================================
CREATE DATABASE IF NOT EXISTS bdgr_2022630310
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE bdgr_2022630310;

CREATE TABLE IF NOT EXISTS reservas (
    id_reserva INT AUTO_INCREMENT NOT NULL,
    id_habitacion INT NOT NULL,
    id_hotel INT NOT NULL,
    id_huesped INT NOT NULL,
    fecha_entrada DATE NOT NULL,
    fecha_salida DATE NOT NULL,
    num_huespedes INT NOT NULL DEFAULT 1,
    precio_total DECIMAL(10,2) NOT NULL,
    estado VARCHAR(25) NOT NULL DEFAULT 'confirmada', -- 'confirmada', 'cancelada', 'completada'
    version_concurrencia INT NOT NULL DEFAULT 1,      -- Control de concurrencia optimista contra sobreventa
    fecha_creacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id_reserva),
    INDEX idx_disponibilidad_fechas (id_habitacion, estado, fecha_entrada, fecha_salida),
    INDEX idx_reservas_huesped (id_huesped),
    INDEX idx_reservas_hotel (id_hotel)
);

-- Tabla para que el administrador bloquee fechas no disponibles (mantenimiento o bloqueo manual)
CREATE TABLE IF NOT EXISTS bloqueos_fechas (
    id_bloqueo INT AUTO_INCREMENT NOT NULL,
    id_habitacion INT NOT NULL,
    id_hotel INT NOT NULL,
    id_administrador INT NOT NULL,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE NOT NULL,
    motivo VARCHAR(256) NOT NULL,
    activo TINYINT(1) NOT NULL DEFAULT 1,
    fecha_registro DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_bloqueo),
    INDEX idx_bloqueo_fechas (id_habitacion, activo, fecha_inicio, fecha_fin)
);

-- Ejemplo de reserva inicial y bloqueo de fechas
INSERT IGNORE INTO reservas (
    id_reserva, id_habitacion, id_hotel, id_huesped,
    fecha_entrada, fecha_salida, num_huespedes, precio_total, estado
) VALUES
(1, 1, 1, 3, '2026-12-18', '2026-12-21', 2, 2850.00, 'confirmada');

INSERT IGNORE INTO bloqueos_fechas (
    id_bloqueo, id_habitacion, id_hotel, id_administrador,
    fecha_inicio, fecha_fin, motivo
) VALUES
(1, 2, 1, 1, '2026-12-24', '2026-12-26', 'Mantenimiento programado de temporada decembrina');


-- =============================================================================
-- 4. BASE DE DATOS: MICROSERVICIO DE NOTIFICACIONES (ms-notificaciones)
--    Notificaciones por correo de confirmación y cancelación vía cola de mensajes
-- =============================================================================
CREATE DATABASE IF NOT EXISTS bdgn_2022630310
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE bdgn_2022630310;

CREATE TABLE IF NOT EXISTS notificaciones_correo (
    id_notificacion INT AUTO_INCREMENT NOT NULL,
    id_reserva INT NOT NULL,
    id_usuario INT NOT NULL,
    email_destino VARCHAR(100) NOT NULL,
    tipo_evento VARCHAR(40) NOT NULL, -- 'CONFIRMACION_RESERVA', 'CANCELACION_RESERVA'
    asunto VARCHAR(200) NOT NULL,
    cuerpo_mensaje VARCHAR(500) NOT NULL,
    estado_cola VARCHAR(25) NOT NULL DEFAULT 'EN_COLA', -- 'EN_COLA', 'PROCESANDO', 'ENVIADO', 'ERROR'
    intentos INT NOT NULL DEFAULT 0,
    fecha_encolado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_envio DATETIME NULL,
    PRIMARY KEY (id_notificacion),
    INDEX idx_cola_estado (estado_cola, fecha_encolado),
    INDEX idx_notif_reserva (id_reserva)
);

INSERT IGNORE INTO notificaciones_correo (
    id_notificacion, id_reserva, id_usuario, email_destino,
    tipo_evento, asunto, cuerpo_mensaje, estado_cola, intentos, fecha_envio
) VALUES
(1, 1, 3, 'che@alumno.mx', 'CONFIRMACION_RESERVA',
 'Confirmación de Reserva #1 - Casa de Huéspedes La Villa Colonial',
 'Su reserva para la habitación 101 del 2026-12-18 al 2026-12-21 ha sido confirmada exitosamente.',
 'ENVIADO', 1, CURRENT_TIMESTAMP);
