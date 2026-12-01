# Proyecto Integrador · Sistemas Distribuidos (7CV1 - ESCOM IPN)

**Tema:** Sistema Distribuido en la Nube para Reservas de Hoteles y Casas de Huéspedes  
**Equipo 1:**
* Saul Andres Bernal Jardon
* Carlos Antonio Hernández Villeda
* Jorge Alberto Paniagua Escamilla  
**Profesor:** Rodrigo Ojeda Santillán  
**Repositorio:** https://github.com/Jpani1251/Proyecto_Integrador_7CV1_SD

---

## Arquitectura de Microservicios y Bases de Datos

Construido con la misma pila tecnológica de `proyecto_azure_docker` (**Spring Boot 3.2.5 + Java 17 + JdbcTemplate + MySQL 8.0 + Nginx API Gateway + Docker Compose**), dividido en los 4 microservicios definidos en el alcance de la propuesta:

| Componente | Puerto Host | Base de Datos | Responsabilidad (Alcance de la Propuesta) |
|---|---|---|---|
| **mysql-db** | `3307` | 4 esquemas MySQL | Motor MySQL 8.0 inicializado automáticamente con [`bd/scripts_bd.sql`](./bd/scripts_bd.sql). |
| **frontend** | `3000` | N/A (Nginx SPA) | Interfaz web de Login y Registro para **Huéspedes** y **Administradores de hotel**. |
| **ms-usuarios** | `8081` | `bdgu_2022630310` | **Autenticación:** Registro (`/alta_usuario`), login (`/login`) y validación de sesión (`/verifica_acceso`) con roles `huesped` y `administrador`. |
| *(Siguiente módulo)* **ms-catalogo** | `8082` | `bdgc_2022630310` | **Catálogo:** Hoteles por ciudad, habitaciones (tipo, capacidad, precio) y fotografías (`LONGBLOB`). |
| *(Siguiente módulo)* **ms-reservas** | `8083` | `bdgr_2022630310` | **Reservas:** Búsqueda de disponibilidad por fechas, motor de reservas con control de concurrencia (sin traslapes/sobreventa), bloqueo de fechas y panel de ocupación. |
| *(Siguiente módulo)* **ms-notificaciones** | `8084` | `bdgn_2022630310` | **Notificaciones:** Envío y registro de correos de confirmación y cancelación procesados mediante cola de mensajes. |

---

## Despliegue Rápido con Docker (un solo comando)

Desde la raíz del proyecto, ejecuta:

```bash
docker compose up --build
```

O en segundo plano:
```bash
docker compose up -d --build
```

* **Frontend (Login y Panel Base):** http://localhost:3000
* **Microservicio `ms-usuarios`:** http://localhost:8081/usuarios
* **MySQL 8.0:** `localhost:3307` (usuario: `root`, contraseña: `root`)

---

## Cuentas Precargadas en `bd/scripts_bd.sql`

| Integrante | Correo (`email`) | Contraseña | Rol |
|---|---|---|---|
| Jorge Alberto Paniagua Escamilla | `jpa@alumno.mx` | `admin123` | `administrador` |
| Saul Andres Bernal Jardon | `sbe@alumno.mx` | `admin123` | `administrador` |
| Carlos Antonio Hernández Villeda | `che@alumno.mx` | `huesped123` | `huesped` |

---

## Endpoints de `ms-usuarios` (`:8081`)

### 1. `POST /usuarios/alta_usuario`
Registra un nuevo usuario (`huesped` o `administrador`) cifrando su contraseña con `SHA2(password, 256)`.
```json
{
  "nombre": "Carlos Antonio",
  "apellidos": "Hernández Villeda",
  "email": "nuevo@alumno.ipn.mx",
  "password": "miPassword123",
  "rol": "huesped"
}
```

### 2. `GET /usuarios/login` (también soporta `POST`)
Autentica al usuario, genera un token de 40 caracteres en MySQL y devuelve sus datos:
* **URL:** `/usuarios/login?email=jpa@alumno.ipn.mx&password=admin123`
* **Respuesta:**
```json
{
  "id_usuario": 1,
  "token": "aB9x...",
  "rol": "administrador",
  "nombre": "Jorge Alberto",
  "apellidos": "Paniagua Escamilla",
  "email": "jpaniaguae1800@alumno.ipn.mx"
}
```

### 3. `GET /usuarios/verifica_acceso`
Permite a los microservicios siguientes (`ms-catalogo`, `ms-reservas`, `ms-notificaciones`) validar el token activo y el rol del usuario:
* **URL:** `/usuarios/verifica_acceso?id_usuario=1&token=TOKEN_DE_40_CARACTERES`
* **Respuesta:**
```json
{
  "acceso": true,
  "rol": "administrador",
  "nombre": "Jorge Alberto",
  "apellidos": "Paniagua Escamilla",
  "email": "jpa@alumno.ipn.mx"
}
```
