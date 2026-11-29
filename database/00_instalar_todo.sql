/* ============================================================================
   00_instalar_todo.sql  -  RentaTica
   Instala TODO en una base de datos NUEVA (tablas incluidas). No ejecutar sobre
   una base que ya tiene las tablas: para eso use 00_actualizar_objetos.sql.
   ARCHIVO GENERADO por tools/generar_instalador.py: no editar a mano.
   ============================================================================ */
GO

/* >>>>> 00_schema/00_base_datos_y_esquema.sql */
/* ============================================================================
   00_base_datos_y_esquema.sql
   RentaTica - Creacion de la base de datos y del esquema [renta]
   Universidad Latina de Costa Rica - BTI23 Bases de Datos II
   ============================================================================
   Re-ejecutable: no borra nada si la base de datos ya existe.
   Todos los objetos del proyecto viven en el esquema [renta] (nunca en dbo).

   CONVENCIONES DEL PROYECTO (aplican a todos los scripts)
   --------------------------------------------------------------------------
   Nombres:   usp_<Entidad>_<Accion>   Ej: usp_Negocio_Crear
              fn_<Nombre>              funciones
              trg_<Tabla>_<Accion>     triggers
   Acciones CRUD por entidad: Crear, Modificar, Eliminar, ObtenerPorId, Listar
   (mas acciones especificas como CambiarEstado cuando aplica).

   Codigos de error propios (THROW). El API los traduce a codigos HTTP:
     50001  El registro no existe ................. HTTP 404
     50002  Conflicto (duplicado o con dependencias) HTTP 409
     50003  Datos invalidos / validacion ........... HTTP 400
     50004  Operacion no permitida por regla de negocio / estado .. HTTP 422
     50005  Credenciales invalidas (login o cambio de contrasena) . HTTP 401
   Cualquier otro error de SQL Server => HTTP 500.

   Todo SP inicia con SET NOCOUNT ON, usa TRY...CATCH y lleva un comentario
   de cabecera con nombre, descripcion, parametros, autor y fecha.
   ============================================================================ */

USE master;
GO

IF DB_ID('RentaTicaDB') IS NULL
BEGIN
    CREATE DATABASE RentaTicaDB;
    PRINT 'Base de datos RentaTicaDB creada.';
END
ELSE
    PRINT 'La base de datos RentaTicaDB ya existe.';
GO

USE RentaTicaDB;
GO

IF SCHEMA_ID('renta') IS NULL
BEGIN
    EXEC('CREATE SCHEMA renta');
    PRINT 'Esquema renta creado.';
END
ELSE
    PRINT 'El esquema renta ya existe.';
GO
GO

/* >>>>> 00_schema/01_tablas/01_rol.sql */
/* Tabla renta.Rol. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.Rol (
    rol_id   INT IDENTITY(1,1) PRIMARY KEY,
    nombre   VARCHAR(30) NOT NULL,
    CONSTRAINT UQ_Rol_nombre   UNIQUE (nombre)
);
GO
GO

/* >>>>> 00_schema/01_tablas/02_metodo_pago.sql */
/* Tabla renta.MetodoPago. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.MetodoPago (
    metodo_pago_id INT IDENTITY(1,1) PRIMARY KEY,
    nombre         VARCHAR(30) NOT NULL,
    CONSTRAINT UQ_MetodoPago_nombre  UNIQUE (nombre)
);
GO
GO

/* >>>>> 00_schema/01_tablas/03_negocio.sql */
/* Tabla renta.Negocio. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.Negocio (
    negocio_id     INT IDENTITY(1,1) PRIMARY KEY,
    nombre         VARCHAR(100) NOT NULL,
    direccion      VARCHAR(200) NULL,
    telefono       VARCHAR(20)  NULL,
    email_contacto VARCHAR(100) NOT NULL,
    fecha_registro DATETIME NOT NULL DEFAULT GETDATE(),
    estado         VARCHAR(20) NOT NULL DEFAULT 'Activo',
    CONSTRAINT UQ_Negocio_email  UNIQUE (email_contacto),
    CONSTRAINT CHK_Negocio_estado CHECK (estado IN ('Activo','Suspendido'))
);
GO
GO

/* >>>>> 00_schema/01_tablas/04_usuario.sql */
/* Tabla renta.Usuario. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.Usuario (
    usuario_id          INT IDENTITY(1,1) PRIMARY KEY,
    nombre_completo      VARCHAR(100) NOT NULL,
    email                VARCHAR(100) NOT NULL,
    password_hash        VARCHAR(256) NOT NULL,
    telefono             VARCHAR(20)  NULL,
    documento_identidad  VARCHAR(30)  NULL,
    rol_id               INT NOT NULL,
    negocio_id           INT NULL,
    fecha_creacion       DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT UQ_Usuario_email      UNIQUE (email),
    CONSTRAINT FK_Usuario_Rol        FOREIGN KEY (rol_id) REFERENCES renta.Rol(rol_id),
    CONSTRAINT FK_Usuario_Negocio    FOREIGN KEY (negocio_id) REFERENCES renta.Negocio(negocio_id)
);
GO
GO

/* >>>>> 00_schema/01_tablas/05_categoria_equipo.sql */
/* Tabla renta.CategoriaEquipo. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.CategoriaEquipo (
    categoria_id   INT IDENTITY(1,1) PRIMARY KEY,
    negocio_id     INT NOT NULL,
    nombre         VARCHAR(80) NOT NULL,
    descripcion    VARCHAR(300) NULL,
    tarifa_hora    DECIMAL(10,2) NOT NULL,
    tarifa_dia     DECIMAL(10,2) NOT NULL,
    monto_deposito DECIMAL(10,2) NOT NULL,
    CONSTRAINT FK_CategoriaEquipo_Negocio   FOREIGN KEY (negocio_id) REFERENCES renta.Negocio(negocio_id),
    CONSTRAINT CHK_CategoriaEquipo_tarifah  CHECK (tarifa_hora > 0),
    CONSTRAINT CHK_CategoriaEquipo_tarifad  CHECK (tarifa_dia > 0),
    CONSTRAINT CHK_CategoriaEquipo_deposito CHECK (monto_deposito >= 0)
);
GO
GO

/* >>>>> 00_schema/01_tablas/06_equipo.sql */
/* Tabla renta.Equipo. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.Equipo (
    equipo_id         INT IDENTITY(1,1) PRIMARY KEY,
    categoria_id      INT NOT NULL,
    codigo_interno    VARCHAR(20) NOT NULL,
    descripcion       VARCHAR(200) NULL,
    estado            VARCHAR(20) NOT NULL DEFAULT 'Disponible',
    notas             VARCHAR(300) NULL,
    fecha_adquisicion DATE NULL,
    CONSTRAINT UQ_Equipo_codigo   UNIQUE (categoria_id, codigo_interno),
    CONSTRAINT FK_Equipo_Categoria FOREIGN KEY (categoria_id) REFERENCES renta.CategoriaEquipo(categoria_id),
    CONSTRAINT CHK_Equipo_estado  CHECK (estado IN ('Disponible','Reservado','Alquilado','Mantenimiento','Averiado','Fuera de servicio'))
);
GO
GO

/* >>>>> 00_schema/01_tablas/07_reserva.sql */
/* Tabla renta.Reserva. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.Reserva (
    reserva_id    INT IDENTITY(1,1) PRIMARY KEY,
    negocio_id    INT NOT NULL,
    cliente_id    INT NOT NULL,
    operador_id   INT NULL,
    tipo_reserva  VARCHAR(20) NOT NULL,
    fecha_reserva DATETIME NOT NULL DEFAULT GETDATE(),
    fecha_inicio  DATETIME NOT NULL,
    fecha_fin     DATETIME NOT NULL,
    estado        VARCHAR(20) NOT NULL DEFAULT 'Pendiente',
    monto_final   DECIMAL(10,2) NOT NULL DEFAULT 0,
    CONSTRAINT FK_Reserva_Negocio  FOREIGN KEY (negocio_id) REFERENCES renta.Negocio(negocio_id),
    CONSTRAINT FK_Reserva_Cliente  FOREIGN KEY (cliente_id) REFERENCES renta.Usuario(usuario_id),
    CONSTRAINT FK_Reserva_Operador FOREIGN KEY (operador_id) REFERENCES renta.Usuario(usuario_id),
    CONSTRAINT CHK_Reserva_tipo    CHECK (tipo_reserva IN ('Anticipada','Walk-in')),
    CONSTRAINT CHK_Reserva_estado  CHECK (estado IN ('Pendiente','Confirmada','En curso','Completada','Cancelada')),
    CONSTRAINT CHK_Reserva_monto   CHECK (monto_final >= 0),
    CONSTRAINT CHK_Reserva_fechas  CHECK (fecha_fin >= fecha_inicio)
);
GO
GO

/* >>>>> 00_schema/01_tablas/08_detalle_reserva.sql */
/* Tabla renta.DetalleReserva. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.DetalleReserva (
    detalle_id              INT IDENTITY(1,1) PRIMARY KEY,
    reserva_id              INT NOT NULL,
    equipo_id               INT NOT NULL,
    tarifa_aplicada         DECIMAL(10,2) NOT NULL,
    fecha_hora_entrega      DATETIME NULL,
    fecha_hora_devolucion   DATETIME NULL,
    estado_equipo_devolucion VARCHAR(20) NULL,
    CONSTRAINT FK_DetalleReserva_Reserva FOREIGN KEY (reserva_id) REFERENCES renta.Reserva(reserva_id),
    CONSTRAINT FK_DetalleReserva_Equipo  FOREIGN KEY (equipo_id) REFERENCES renta.Equipo(equipo_id),
    CONSTRAINT CHK_DetalleReserva_tarifa CHECK (tarifa_aplicada >= 0),
    CONSTRAINT CHK_DetalleReserva_estado CHECK (estado_equipo_devolucion IS NULL OR estado_equipo_devolucion IN ('Bueno','Averiado','Perdido'))
);
GO
GO

/* >>>>> 00_schema/01_tablas/09_pago.sql */
/* Tabla renta.Pago. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.Pago (
    pago_id        INT IDENTITY(1,1) PRIMARY KEY,
    reserva_id     INT NOT NULL,
    metodo_pago_id INT NOT NULL,
    monto          DECIMAL(10,2) NOT NULL,
    fecha_pago     DATETIME NOT NULL DEFAULT GETDATE(),
    estado         VARCHAR(20) NOT NULL DEFAULT 'Completado',
    CONSTRAINT FK_Pago_Reserva     FOREIGN KEY (reserva_id) REFERENCES renta.Reserva(reserva_id),
    CONSTRAINT FK_Pago_MetodoPago  FOREIGN KEY (metodo_pago_id) REFERENCES renta.MetodoPago(metodo_pago_id),
    CONSTRAINT CHK_Pago_monto      CHECK (monto > 0),
    CONSTRAINT CHK_Pago_estado     CHECK (estado IN ('Completado','Reembolsado'))
);
GO
GO

/* >>>>> 00_schema/01_tablas/10_deposito.sql */
/* Tabla renta.Deposito. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.Deposito (
    deposito_id      INT IDENTITY(1,1) PRIMARY KEY,
    reserva_id       INT NOT NULL,
    monto_cobrado    DECIMAL(10,2) NOT NULL,
    monto_devuelto   DECIMAL(10,2) NULL,
    monto_retencion  DECIMAL(10,2) NULL,
    fecha_devolucion DATETIME NULL,
    CONSTRAINT UQ_Deposito_Reserva  UNIQUE (reserva_id),
    CONSTRAINT FK_Deposito_Reserva  FOREIGN KEY (reserva_id) REFERENCES renta.Reserva(reserva_id),
    CONSTRAINT CHK_Deposito_cobrado CHECK (monto_cobrado >= 0),
    CONSTRAINT CHK_Deposito_cuadre  CHECK (
        monto_devuelto IS NULL
        OR monto_retencion IS NULL
        OR monto_cobrado = monto_devuelto + monto_retencion
    )
);
GO
GO

/* >>>>> 00_schema/01_tablas/11_mantenimiento.sql */
/* Tabla renta.Mantenimiento. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.Mantenimiento (
    mantenimiento_id INT IDENTITY(1,1) PRIMARY KEY,
    equipo_id        INT NOT NULL,
    operador_id      INT NULL,
    tipo             VARCHAR(20) NOT NULL,
    descripcion      VARCHAR(300) NULL,
    costo            DECIMAL(10,2) NOT NULL DEFAULT 0,
    fecha_inicio     DATE NOT NULL,
    fecha_fin        DATE NULL,
    CONSTRAINT FK_Mantenimiento_Equipo  FOREIGN KEY (equipo_id) REFERENCES renta.Equipo(equipo_id),
    CONSTRAINT FK_Mantenimiento_Usuario FOREIGN KEY (operador_id) REFERENCES renta.Usuario(usuario_id),
    CONSTRAINT CHK_Mantenimiento_tipo   CHECK (tipo IN ('Preventivo','Correctivo')),
    CONSTRAINT CHK_Mantenimiento_costo  CHECK (costo >= 0)
);
GO
GO

/* >>>>> 00_schema/01_tablas/12_auditoria_equipo.sql */
/* Tabla renta.AuditoriaEquipo. Ejecutar en el orden numerado de esta carpeta. */
USE RentaTicaDB;
GO

CREATE TABLE renta.AuditoriaEquipo (
    auditoria_id    INT IDENTITY(1,1) PRIMARY KEY,
    equipo_id       INT NOT NULL,
    usuario_id      INT NULL,
    estado_anterior VARCHAR(20) NULL,
    estado_nuevo    VARCHAR(20) NOT NULL,
    fecha_hora      DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_AuditoriaEquipo_Equipo   FOREIGN KEY (equipo_id) REFERENCES renta.Equipo(equipo_id),
    CONSTRAINT FK_AuditoriaEquipo_Usuario  FOREIGN KEY (usuario_id) REFERENCES renta.Usuario(usuario_id)
);
GO
GO

/* >>>>> 01_seed/02_datos_iniciales.sql */
/* ============================================================================
   02_datos_iniciales.sql
   RentaTica - Datos de catalogo obligatorios para que el sistema funcione
   ============================================================================
   Requiere: todas las tablas de 00_schema/01_tablas/ instaladas.
   Re-ejecutable: solo inserta lo que falta.
   No se insertan negocios ni usuarios de demostracion.

   ============================================================================ */

USE RentaTicaDB;
GO

/* Roles base del sistema. Los stored procedures y el trigger de Usuario
   dependen de estos tres nombres exactos. */
INSERT INTO renta.Rol (nombre)
SELECT v.nombre
FROM (VALUES ('Administrador'), ('Operador'), ('Cliente')) AS v(nombre)
WHERE NOT EXISTS (SELECT 1 FROM renta.Rol r WHERE r.nombre = v.nombre);
GO

/* Metodos de pago iniciales. */
INSERT INTO renta.MetodoPago (nombre)
SELECT v.nombre
FROM (VALUES ('Efectivo'), ('Tarjeta'), ('SINPE Movil')) AS v(nombre)
WHERE NOT EXISTS (SELECT 1 FROM renta.MetodoPago m WHERE m.nombre = v.nombre);
GO
GO

/* >>>>> 02_functions/Usuario/fn_HashPassword.sql */
USE RentaTicaDB;
GO

/* ----------------------------------------------------------------------------
   fn_HashPassword
   Descripcion: devuelve 'salt:hash', donde hash = SHA2-256 de (salt + password).
                El salt lo genera el SP que llama (una funcion no puede generar
                valores aleatorios), uno distinto por usuario.
   Parametros:  @password (texto plano), @salt (32 caracteres hexadecimales)
   Autor: <integrante>     Fecha: 2026-10-19
---------------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION renta.fn_HashPassword
(
    @password NVARCHAR(100),
    @salt     VARCHAR(32)
)
RETURNS VARCHAR(256)
AS
BEGIN
    RETURN CONCAT(@salt, ':',
                  CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', CONCAT(@salt, @password)), 2));
END
GO
GO

/* >>>>> 02_functions/Usuario/fn_VerificarPassword.sql */
USE RentaTicaDB;
GO

/* ----------------------------------------------------------------------------
   fn_VerificarPassword
   Descripcion: 1 si la contrasena coincide con el valor guardado 'salt:hash',
                0 en cualquier otro caso.
   Parametros:  @password (texto plano), @almacenado (valor de Usuario.password_hash)
   Autor: <integrante>     Fecha: 2026-10-19
---------------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION renta.fn_VerificarPassword
(
    @password   NVARCHAR(100),
    @almacenado VARCHAR(256)
)
RETURNS BIT
AS
BEGIN
    DECLARE @pos INT = CHARINDEX(':', @almacenado);
    IF @pos IS NULL OR @pos = 0
        RETURN 0;

    DECLARE @salt VARCHAR(32) = LEFT(@almacenado, @pos - 1);

    IF renta.fn_HashPassword(@password, @salt) = @almacenado
        RETURN 1;

    RETURN 0;
END
GO
GO

/* >>>>> 02_functions/Usuario/fn_RolRequiereNegocio.sql */
USE RentaTicaDB;
GO

/* ----------------------------------------------------------------------------
   fn_RolRequiereNegocio
   Descripcion: regla de negocio de la multi-tenencia. Administrador, Operador y
                cualquier rol de personal pertenecen a un negocio; el Cliente
                no (puede alquilar en cualquier negocio de la plataforma).
   Retorna:     1 si el rol exige negocio_id, 0 si no (o si el rol no existe)
   Autor: <integrante>     Fecha: 2026-10-19
---------------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION renta.fn_RolRequiereNegocio
(
    @rol_id INT
)
RETURNS BIT
AS
BEGIN
    DECLARE @requiere BIT = 0;

    IF EXISTS (SELECT 1 FROM renta.Rol WHERE rol_id = @rol_id AND nombre <> 'Cliente')
        SET @requiere = 1;

    RETURN @requiere;
END
GO
GO

/* >>>>> 02_functions/CategoriaEquipo/fn_CalcularMontoAlquiler.sql */
USE RentaTicaDB;
GO

/* ----------------------------------------------------------------------------
   fn_CalcularMontoAlquiler
   Descripcion: costo de alquilar un equipo entre dos momentos.
                Regla: se cobra por hora iniciada (se redondea hacia arriba);
                cada 24 horas completas se cobran como un dia; las horas
                restantes se cobran por hora pero nunca mas que una tarifa diaria.
   Parametros:  @tarifa_hora, @tarifa_dia, @fecha_inicio, @fecha_fin
   Retorna:     monto en DECIMAL(10,2); 0 si el rango es invalido
   Ejemplos (hora=15, dia=50): 2 h = 30 | 4 h = 50 | 24 h = 50 | 26 h = 80
   Autor: <integrante>     Fecha: 2026-10-19
---------------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION renta.fn_CalcularMontoAlquiler
(
    @tarifa_hora  DECIMAL(10,2),
    @tarifa_dia   DECIMAL(10,2),
    @fecha_inicio DATETIME,
    @fecha_fin    DATETIME
)
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @minutos INT = DATEDIFF(MINUTE, @fecha_inicio, @fecha_fin);

    IF @minutos IS NULL OR @minutos <= 0
        RETURN 0;

    DECLARE @horas       INT = CEILING(@minutos / 60.0);
    DECLARE @dias        INT = @horas / 24;
    DECLARE @horas_resto INT = @horas % 24;
    DECLARE @costo_resto DECIMAL(10,2) = @horas_resto * @tarifa_hora;

    IF @costo_resto > @tarifa_dia
        SET @costo_resto = @tarifa_dia;

    RETURN (@dias * @tarifa_dia) + @costo_resto;
END
GO
GO

/* >>>>> 02_functions/Equipo/fn_EquipoEstaDisponible.sql */
USE RentaTicaDB;
GO

/* ----------------------------------------------------------------------------
   fn_EquipoEstaDisponible
   Descripcion: indica si un equipo puede alquilarse en el rango dado: no esta
                Averiado ni Fuera de servicio y no tiene una reserva activa
                (Pendiente, Confirmada, En curso) que se solape y cuyo equipo
                siga sin devolverse.
   Parametros:  @equipo_id, @fecha_inicio, @fecha_fin
   Retorna:     1 disponible, 0 no disponible
   Autor: <integrante>     Fecha: 2026-10-19
---------------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION renta.fn_EquipoEstaDisponible
(
    @equipo_id    INT,
    @fecha_inicio DATETIME,
    @fecha_fin    DATETIME
)
RETURNS BIT
AS
BEGIN
    DECLARE @disponible BIT = 0;

    IF EXISTS (SELECT 1 FROM renta.Equipo
               WHERE equipo_id = @equipo_id
                 AND estado NOT IN ('Averiado', 'Mantenimiento', 'Fuera de servicio'))
       AND NOT EXISTS (SELECT 1
                       FROM renta.DetalleReserva dr
                       INNER JOIN renta.Reserva r ON r.reserva_id = dr.reserva_id
                       WHERE dr.equipo_id = @equipo_id
                         AND dr.fecha_hora_devolucion IS NULL
                         AND r.estado IN ('Pendiente', 'Confirmada', 'En curso')
                         AND r.fecha_inicio < @fecha_fin
                         AND r.fecha_fin    > @fecha_inicio)
        SET @disponible = 1;

    RETURN @disponible;
END
GO
GO

/* >>>>> 02_functions/Equipo/fn_EquiposDisponibles.sql */
USE RentaTicaDB;
GO

/* ----------------------------------------------------------------------------
   fn_EquiposDisponibles  (funcion de tabla en linea)
   Descripcion: equipos de un negocio disponibles en un rango, con las tarifas
                de su categoria. Misma regla que fn_EquipoEstaDisponible.
   Parametros:  @negocio_id, @categoria_id (NULL = todas), @fecha_inicio, @fecha_fin
   Retorna:     equipo_id, codigo_interno, descripcion, estado, categoria_id,
                categoria, tarifa_hora, tarifa_dia, monto_deposito
   Autor: <integrante>     Fecha: 2026-10-19
---------------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION renta.fn_EquiposDisponibles
(
    @negocio_id   INT,
    @categoria_id INT,
    @fecha_inicio DATETIME,
    @fecha_fin    DATETIME
)
RETURNS TABLE
AS
RETURN
(
    SELECT e.equipo_id, e.codigo_interno, e.descripcion, e.estado,
           c.categoria_id, c.nombre AS categoria,
           c.tarifa_hora, c.tarifa_dia, c.monto_deposito
    FROM renta.Equipo e
    INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
    WHERE c.negocio_id = @negocio_id
      AND (@categoria_id IS NULL OR e.categoria_id = @categoria_id)
      AND e.estado NOT IN ('Averiado', 'Mantenimiento', 'Fuera de servicio')
      AND NOT EXISTS (SELECT 1
                      FROM renta.DetalleReserva dr
                      INNER JOIN renta.Reserva r ON r.reserva_id = dr.reserva_id
                      WHERE dr.equipo_id = e.equipo_id
                        AND dr.fecha_hora_devolucion IS NULL
                        AND r.estado IN ('Pendiente', 'Confirmada', 'En curso')
                        AND r.fecha_inicio < @fecha_fin
                        AND r.fecha_fin    > @fecha_inicio)
);
GO
GO

/* >>>>> 03_procedures/Rol/procedures/usp_Rol_Crear.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   ROL
   Los 3 roles base (Administrador, Operador, Cliente) estan protegidos: no se
   pueden modificar ni eliminar, porque la logica del sistema depende de ellos.
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_Rol_Crear
    @nombre VARCHAR(30),
    @rol_id INT OUTPUT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Rol_Crear
   Descripcion: Crea un rol nuevo en el catalogo de roles.
   Parametros:  @nombre (entrada), @rol_id (salida: id generado)
   Errores:     50003 nombre vacio; 50002 nombre duplicado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @nombre IS NULL OR LTRIM(RTRIM(@nombre)) = ''
            THROW 50003, 'El nombre del rol es obligatorio.', 1;

        INSERT INTO renta.Rol (nombre) VALUES (LTRIM(RTRIM(@nombre)));
        SET @rol_id = SCOPE_IDENTITY();
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'Ya existe un rol con ese nombre.', 1;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Rol/procedures/usp_Rol_Eliminar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Rol_Eliminar
    @rol_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Rol_Eliminar
   Descripcion: Elimina un rol que no sea base y que no tenga usuarios.
   Parametros:  @rol_id (entrada)
   Errores:     50001 no existe; 50004 rol base; 50002 tiene usuarios
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Rol WHERE rol_id = @rol_id)
            THROW 50001, 'El rol no existe.', 1;

        IF EXISTS (SELECT 1 FROM renta.Rol
                   WHERE rol_id = @rol_id
                     AND nombre IN ('Administrador', 'Operador', 'Cliente'))
            THROW 50004, 'Los roles base del sistema no se pueden eliminar.', 1;

        IF EXISTS (SELECT 1 FROM renta.Usuario WHERE rol_id = @rol_id)
            THROW 50002, 'No se puede eliminar: hay usuarios con este rol.', 1;

        DELETE FROM renta.Rol WHERE rol_id = @rol_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Rol/procedures/usp_Rol_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Rol_Listar
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Rol_Listar
   Descripcion: Lista todos los roles ordenados por nombre.
   Retorna:     rol_id, nombre
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT rol_id, nombre FROM renta.Rol ORDER BY nombre;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Rol/procedures/usp_Rol_Modificar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Rol_Modificar
    @rol_id INT,
    @nombre VARCHAR(30)
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Rol_Modificar
   Descripcion: Cambia el nombre de un rol. No permite tocar los roles base.
   Parametros:  @rol_id, @nombre (entrada)
   Errores:     50001 no existe; 50003 nombre vacio; 50004 rol base;
                50002 nombre duplicado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @nombre IS NULL OR LTRIM(RTRIM(@nombre)) = ''
            THROW 50003, 'El nombre del rol es obligatorio.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.Rol WHERE rol_id = @rol_id)
            THROW 50001, 'El rol no existe.', 1;

        IF EXISTS (SELECT 1 FROM renta.Rol
                   WHERE rol_id = @rol_id
                     AND nombre IN ('Administrador', 'Operador', 'Cliente'))
            THROW 50004, 'Los roles base del sistema no se pueden modificar.', 1;

        UPDATE renta.Rol SET nombre = LTRIM(RTRIM(@nombre)) WHERE rol_id = @rol_id;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'Ya existe un rol con ese nombre.', 1;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Rol/procedures/usp_Rol_ObtenerPorId.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Rol_ObtenerPorId
    @rol_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Rol_ObtenerPorId
   Descripcion: Devuelve un rol por su id.
   Parametros:  @rol_id (entrada)
   Retorna:     rol_id, nombre
   Errores:     50001 no existe
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Rol WHERE rol_id = @rol_id)
            THROW 50001, 'El rol no existe.', 1;

        SELECT rol_id, nombre FROM renta.Rol WHERE rol_id = @rol_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/MetodoPago/procedures/usp_MetodoPago_Crear.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   METODO DE PAGO
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_MetodoPago_Crear
    @nombre         VARCHAR(30),
    @metodo_pago_id INT OUTPUT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_MetodoPago_Crear
   Descripcion: Registra un nuevo metodo de pago aceptado por la plataforma.
   Parametros:  @nombre (entrada), @metodo_pago_id (salida)
   Errores:     50003 nombre vacio; 50002 nombre duplicado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @nombre IS NULL OR LTRIM(RTRIM(@nombre)) = ''
            THROW 50003, 'El nombre del metodo de pago es obligatorio.', 1;

        INSERT INTO renta.MetodoPago (nombre) VALUES (LTRIM(RTRIM(@nombre)));
        SET @metodo_pago_id = SCOPE_IDENTITY();
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'Ya existe un metodo de pago con ese nombre.', 1;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/MetodoPago/procedures/usp_MetodoPago_Eliminar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_MetodoPago_Eliminar
    @metodo_pago_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_MetodoPago_Eliminar
   Descripcion: Elimina un metodo de pago que no tenga pagos registrados.
   Parametros:  @metodo_pago_id (entrada)
   Errores:     50001 no existe; 50002 tiene pagos asociados
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.MetodoPago WHERE metodo_pago_id = @metodo_pago_id)
            THROW 50001, 'El metodo de pago no existe.', 1;

        IF EXISTS (SELECT 1 FROM renta.Pago WHERE metodo_pago_id = @metodo_pago_id)
            THROW 50002, 'No se puede eliminar: hay pagos registrados con este metodo.', 1;

        DELETE FROM renta.MetodoPago WHERE metodo_pago_id = @metodo_pago_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/MetodoPago/procedures/usp_MetodoPago_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_MetodoPago_Listar
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_MetodoPago_Listar
   Descripcion: Lista los metodos de pago ordenados por nombre.
   Retorna:     metodo_pago_id, nombre
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT metodo_pago_id, nombre FROM renta.MetodoPago ORDER BY nombre;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/MetodoPago/procedures/usp_MetodoPago_Modificar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_MetodoPago_Modificar
    @metodo_pago_id INT,
    @nombre         VARCHAR(30)
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_MetodoPago_Modificar
   Descripcion: Cambia el nombre de un metodo de pago.
   Parametros:  @metodo_pago_id, @nombre (entrada)
   Errores:     50001 no existe; 50003 nombre vacio; 50002 nombre duplicado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @nombre IS NULL OR LTRIM(RTRIM(@nombre)) = ''
            THROW 50003, 'El nombre del metodo de pago es obligatorio.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.MetodoPago WHERE metodo_pago_id = @metodo_pago_id)
            THROW 50001, 'El metodo de pago no existe.', 1;

        UPDATE renta.MetodoPago
        SET nombre = LTRIM(RTRIM(@nombre))
        WHERE metodo_pago_id = @metodo_pago_id;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'Ya existe un metodo de pago con ese nombre.', 1;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/MetodoPago/procedures/usp_MetodoPago_ObtenerPorId.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_MetodoPago_ObtenerPorId
    @metodo_pago_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_MetodoPago_ObtenerPorId
   Descripcion: Devuelve un metodo de pago por su id.
   Parametros:  @metodo_pago_id (entrada)
   Retorna:     metodo_pago_id, nombre
   Errores:     50001 no existe
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.MetodoPago WHERE metodo_pago_id = @metodo_pago_id)
            THROW 50001, 'El metodo de pago no existe.', 1;

        SELECT metodo_pago_id, nombre
        FROM renta.MetodoPago
        WHERE metodo_pago_id = @metodo_pago_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Negocio/procedures/usp_Negocio_CambiarEstado.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Negocio_CambiarEstado
    @negocio_id INT,
    @estado     VARCHAR(20)
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Negocio_CambiarEstado
   Descripcion: Activa o suspende un negocio (baja logica).
   Parametros:  @negocio_id, @estado ('Activo' o 'Suspendido')
   Errores:     50003 estado invalido; 50001 no existe
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @estado IS NULL OR @estado NOT IN ('Activo', 'Suspendido')
            THROW 50003, 'El estado debe ser Activo o Suspendido.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id = @negocio_id)
            THROW 50001, 'El negocio no existe.', 1;

        UPDATE renta.Negocio SET estado = @estado WHERE negocio_id = @negocio_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Negocio/procedures/usp_Negocio_Crear.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   NEGOCIO (tenant de la plataforma)
   La baja normal de un negocio es suspenderlo (CambiarEstado), para conservar
   su historial. Eliminar solo procede si el negocio no tiene nada asociado.
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_Negocio_Crear
    @nombre         VARCHAR(100),
    @direccion      VARCHAR(200) = NULL,
    @telefono       VARCHAR(20)  = NULL,
    @email_contacto VARCHAR(100),
    @negocio_id     INT OUTPUT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Negocio_Crear
   Descripcion: Registra un negocio nuevo (tenant) en la plataforma, en estado
                Activo.
   Parametros:  @nombre, @direccion, @telefono, @email_contacto (entrada),
                @negocio_id (salida)
   Errores:     50003 nombre o correo vacios; 50002 correo duplicado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @nombre IS NULL OR LTRIM(RTRIM(@nombre)) = ''
            THROW 50003, 'El nombre del negocio es obligatorio.', 1;
        IF @email_contacto IS NULL OR LTRIM(RTRIM(@email_contacto)) = ''
            THROW 50003, 'El correo de contacto es obligatorio.', 1;

        INSERT INTO renta.Negocio (nombre, direccion, telefono, email_contacto)
        VALUES (LTRIM(RTRIM(@nombre)), @direccion, @telefono, LTRIM(RTRIM(@email_contacto)));

        SET @negocio_id = SCOPE_IDENTITY();
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'Ya existe un negocio con ese correo de contacto.', 1;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Negocio/procedures/usp_Negocio_Eliminar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Negocio_Eliminar
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Negocio_Eliminar
   Descripcion: Elimina un negocio que no tenga usuarios, categorias ni
                reservas. Si ya tiene historial se debe suspender.
   Parametros:  @negocio_id (entrada)
   Errores:     50001 no existe; 50002 tiene datos asociados
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id = @negocio_id)
            THROW 50001, 'El negocio no existe.', 1;

        IF EXISTS (SELECT 1 FROM renta.Usuario         WHERE negocio_id = @negocio_id)
           OR EXISTS (SELECT 1 FROM renta.CategoriaEquipo WHERE negocio_id = @negocio_id)
           OR EXISTS (SELECT 1 FROM renta.Reserva         WHERE negocio_id = @negocio_id)
            THROW 50002, 'El negocio tiene datos asociados. Suspendalo en lugar de eliminarlo.', 1;

        DELETE FROM renta.Negocio WHERE negocio_id = @negocio_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Negocio/procedures/usp_Negocio_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Negocio_Listar
    @estado VARCHAR(20) = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Negocio_Listar
   Descripcion: Lista los negocios de la plataforma, con filtro opcional por
                estado.
   Parametros:  @estado (opcional: 'Activo' o 'Suspendido'; NULL = todos)
   Retorna:     negocio_id, nombre, direccion, telefono, email_contacto,
                fecha_registro, estado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT negocio_id, nombre, direccion, telefono, email_contacto,
               fecha_registro, estado
        FROM renta.Negocio
        WHERE @estado IS NULL OR estado = @estado
        ORDER BY nombre;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Negocio/procedures/usp_Negocio_Modificar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Negocio_Modificar
    @negocio_id     INT,
    @nombre         VARCHAR(100),
    @direccion      VARCHAR(200) = NULL,
    @telefono       VARCHAR(20)  = NULL,
    @email_contacto VARCHAR(100)
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Negocio_Modificar
   Descripcion: Actualiza los datos generales de un negocio. No cambia el
                estado (para eso esta usp_Negocio_CambiarEstado).
   Parametros:  @negocio_id, @nombre, @direccion, @telefono, @email_contacto
   Errores:     50001 no existe; 50003 datos vacios; 50002 correo duplicado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @nombre IS NULL OR LTRIM(RTRIM(@nombre)) = ''
            THROW 50003, 'El nombre del negocio es obligatorio.', 1;
        IF @email_contacto IS NULL OR LTRIM(RTRIM(@email_contacto)) = ''
            THROW 50003, 'El correo de contacto es obligatorio.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id = @negocio_id)
            THROW 50001, 'El negocio no existe.', 1;

        UPDATE renta.Negocio
        SET nombre         = LTRIM(RTRIM(@nombre)),
            direccion      = @direccion,
            telefono       = @telefono,
            email_contacto = LTRIM(RTRIM(@email_contacto))
        WHERE negocio_id = @negocio_id;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'Ya existe un negocio con ese correo de contacto.', 1;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Negocio/procedures/usp_Negocio_ObtenerPorId.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Negocio_ObtenerPorId
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Negocio_ObtenerPorId
   Descripcion: Devuelve los datos de un negocio.
   Parametros:  @negocio_id (entrada)
   Retorna:     negocio_id, nombre, direccion, telefono, email_contacto,
                fecha_registro, estado
   Errores:     50001 no existe
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id = @negocio_id)
            THROW 50001, 'El negocio no existe.', 1;

        SELECT negocio_id, nombre, direccion, telefono, email_contacto,
               fecha_registro, estado
        FROM renta.Negocio
        WHERE negocio_id = @negocio_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Usuario/procedures/usp_Auth_ValidarCredenciales.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   AUTENTICACION
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_Auth_ValidarCredenciales
    @email    VARCHAR(100),
    @password NVARCHAR(100)
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Auth_ValidarCredenciales
   Descripcion: Valida correo y contrasena. Si son correctos devuelve los datos
                que el API necesita para firmar el JWT (id, rol, negocio).
                No distingue entre "correo inexistente" y "contrasena
                incorrecta" para no revelar que correos estan registrados.
                Un usuario de un negocio suspendido no puede iniciar sesion.
   Parametros:  @email, @password (texto plano)
   Retorna:     usuario_id, nombre_completo, email, rol, negocio_id
   Errores:     50005 credenciales invalidas; 50004 negocio suspendido
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @usuario_id INT, @almacenado VARCHAR(256), @negocio_id INT;

        SELECT @usuario_id = usuario_id, @almacenado = password_hash, @negocio_id = negocio_id
        FROM renta.Usuario
        WHERE email = @email;

        IF @usuario_id IS NULL OR renta.fn_VerificarPassword(@password, @almacenado) = 0
            THROW 50005, 'Credenciales invalidas.', 1;

        IF @negocio_id IS NOT NULL
           AND EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id = @negocio_id AND estado = 'Suspendido')
            THROW 50004, 'El negocio del usuario esta suspendido.', 1;

        SELECT u.usuario_id, u.nombre_completo, u.email, r.nombre AS rol, u.negocio_id
        FROM renta.Usuario u
        INNER JOIN renta.Rol r ON r.rol_id = u.rol_id
        WHERE u.usuario_id = @usuario_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Usuario/procedures/usp_Usuario_CambiarPassword.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Usuario_CambiarPassword
    @usuario_id     INT,
    @password_actual NVARCHAR(100),
    @password_nueva  NVARCHAR(100)
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Usuario_CambiarPassword
   Descripcion: Cambia la contrasena verificando primero la actual. Genera un
                salt nuevo.
   Parametros:  @usuario_id, @password_actual, @password_nueva
   Errores:     50001 no existe; 50003 contrasena nueva invalida o igual a la
                actual; 50005 contrasena actual incorrecta
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @almacenado VARCHAR(256) =
            (SELECT password_hash FROM renta.Usuario WHERE usuario_id = @usuario_id);

        IF @almacenado IS NULL
            THROW 50001, 'El usuario no existe.', 1;

        IF renta.fn_VerificarPassword(@password_actual, @almacenado) = 0
            THROW 50005, 'La contrasena actual es incorrecta.', 1;

        IF @password_nueva IS NULL OR LEN(@password_nueva) < 8
            THROW 50003, 'La contrasena nueva debe tener al menos 8 caracteres.', 1;
        IF @password_nueva = @password_actual
            THROW 50003, 'La contrasena nueva debe ser distinta de la actual.', 1;

        DECLARE @salt VARCHAR(32) = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

        UPDATE renta.Usuario
        SET password_hash = renta.fn_HashPassword(@password_nueva, @salt)
        WHERE usuario_id = @usuario_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Usuario/procedures/usp_Usuario_CambiarRol.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Usuario_CambiarRol
    @usuario_id INT,
    @rol_id     INT,
    @negocio_id INT = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Usuario_CambiarRol
   Descripcion: Cambia el rol (y el negocio) de un usuario respetando la regla
                multi-tenant. No permite convertir en personal a quien tiene
                reservas como cliente, ni en cliente a quien tiene historial
                como operador.
   Parametros:  @usuario_id, @rol_id, @negocio_id
   Errores:     50001 usuario/rol/negocio inexistente; 50003 combinacion
                rol-negocio invalida; 50004 el usuario tiene historial
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Usuario WHERE usuario_id = @usuario_id)
            THROW 50001, 'El usuario no existe.', 1;
        IF NOT EXISTS (SELECT 1 FROM renta.Rol WHERE rol_id = @rol_id)
            THROW 50001, 'El rol no existe.', 1;

        DECLARE @requiere BIT = renta.fn_RolRequiereNegocio(@rol_id);

        IF @requiere = 1 AND @negocio_id IS NULL
            THROW 50003, 'Este rol debe pertenecer a un negocio.', 1;
        IF @requiere = 0 AND @negocio_id IS NOT NULL
            THROW 50003, 'Un cliente no puede pertenecer a un negocio.', 1;
        IF @negocio_id IS NOT NULL
           AND NOT EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id = @negocio_id)
            THROW 50001, 'El negocio no existe.', 1;

        IF @requiere = 1
           AND EXISTS (SELECT 1 FROM renta.Reserva WHERE cliente_id = @usuario_id)
            THROW 50004, 'El usuario tiene reservas como cliente; no puede pasar a ser personal.', 1;

        IF @requiere = 0
           AND (EXISTS (SELECT 1 FROM renta.Reserva       WHERE operador_id = @usuario_id)
             OR EXISTS (SELECT 1 FROM renta.Mantenimiento WHERE operador_id = @usuario_id))
            THROW 50004, 'El usuario tiene historial como personal; no puede pasar a ser cliente.', 1;

        UPDATE renta.Usuario
        SET rol_id = @rol_id, negocio_id = @negocio_id
        WHERE usuario_id = @usuario_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Usuario/procedures/usp_Usuario_Crear.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   USUARIO
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_Usuario_Crear
    @nombre_completo     VARCHAR(100),
    @email               VARCHAR(100),
    @password            NVARCHAR(100),
    @telefono            VARCHAR(20) = NULL,
    @documento_identidad VARCHAR(30) = NULL,
    @rol_id              INT,
    @negocio_id          INT = NULL,
    @usuario_id          INT OUTPUT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Usuario_Crear
   Descripcion: Crea un usuario aplicando todas las reglas: correo valido,
                contrasena de al menos 8 caracteres y la regla multi-tenant
                (el personal pertenece a un negocio; el cliente no).
   Parametros:  datos del usuario (entrada), @usuario_id (salida)
   Errores:     50003 datos invalidos; 50001 rol o negocio inexistente;
                50002 correo duplicado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @nombre_completo IS NULL OR LTRIM(RTRIM(@nombre_completo)) = ''
            THROW 50003, 'El nombre completo es obligatorio.', 1;
        IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
            THROW 50003, 'El correo no tiene un formato valido.', 1;
        IF @password IS NULL OR LEN(@password) < 8
            THROW 50003, 'La contrasena debe tener al menos 8 caracteres.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.Rol WHERE rol_id = @rol_id)
            THROW 50001, 'El rol no existe.', 1;

        DECLARE @requiere BIT = renta.fn_RolRequiereNegocio(@rol_id);

        IF @requiere = 1 AND @negocio_id IS NULL
            THROW 50003, 'Este rol debe pertenecer a un negocio.', 1;
        IF @requiere = 0 AND @negocio_id IS NOT NULL
            THROW 50003, 'Un cliente no puede pertenecer a un negocio.', 1;
        IF @negocio_id IS NOT NULL
           AND NOT EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id = @negocio_id)
            THROW 50001, 'El negocio no existe.', 1;

        DECLARE @salt VARCHAR(32) = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

        INSERT INTO renta.Usuario
            (nombre_completo, email, password_hash, telefono, documento_identidad, rol_id, negocio_id)
        VALUES
            (LTRIM(RTRIM(@nombre_completo)), LTRIM(RTRIM(@email)),
             renta.fn_HashPassword(@password, @salt),
             @telefono, @documento_identidad, @rol_id, @negocio_id);

        SET @usuario_id = SCOPE_IDENTITY();
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'Ya existe un usuario con ese correo.', 1;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Usuario/procedures/usp_Usuario_CrearEmpleado.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Usuario_CrearEmpleado
    @nombre_completo VARCHAR(100),
    @email           VARCHAR(100),
    @password        NVARCHAR(100),
    @telefono        VARCHAR(20) = NULL,
    @rol_nombre      VARCHAR(30),
    @negocio_id      INT,
    @usuario_id      INT OUTPUT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Usuario_CrearEmpleado
   Descripcion: Da de alta personal de un negocio. Solo permite los roles
                Administrador y Operador.
   Parametros:  datos del empleado, @rol_nombre ('Administrador' u 'Operador'),
                @negocio_id (entrada); @usuario_id (salida)
   Errores:     50003 rol no permitido; los de usp_Usuario_Crear
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @rol_nombre IS NULL OR @rol_nombre NOT IN ('Administrador', 'Operador')
            THROW 50003, 'El rol debe ser Administrador u Operador.', 1;

        DECLARE @rol_id INT = (SELECT rol_id FROM renta.Rol WHERE nombre = @rol_nombre);

        EXEC renta.usp_Usuario_Crear
            @nombre_completo = @nombre_completo,
            @email           = @email,
            @password        = @password,
            @telefono        = @telefono,
            @rol_id          = @rol_id,
            @negocio_id      = @negocio_id,
            @usuario_id      = @usuario_id OUTPUT;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Usuario/procedures/usp_Usuario_Eliminar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Usuario_Eliminar
    @usuario_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Usuario_Eliminar
   Descripcion: Elimina un usuario que no tenga reservas, mantenimientos ni
                auditoria asociados.
   Parametros:  @usuario_id
   Errores:     50001 no existe; 50002 tiene historial asociado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Usuario WHERE usuario_id = @usuario_id)
            THROW 50001, 'El usuario no existe.', 1;

        IF EXISTS (SELECT 1 FROM renta.Reserva WHERE cliente_id = @usuario_id OR operador_id = @usuario_id)
           OR EXISTS (SELECT 1 FROM renta.Mantenimiento  WHERE operador_id = @usuario_id)
           OR EXISTS (SELECT 1 FROM renta.AuditoriaEquipo WHERE usuario_id  = @usuario_id)
            THROW 50002, 'El usuario tiene historial asociado y no se puede eliminar.', 1;

        DELETE FROM renta.Usuario WHERE usuario_id = @usuario_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Usuario/procedures/usp_Usuario_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Usuario_Listar
    @negocio_id INT = NULL,
    @rol_id     INT = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Usuario_Listar
   Descripcion: Lista usuarios con filtros opcionales por negocio y por rol.
                Un Administrador lo usa con su @negocio_id para ver su personal.
   Parametros:  @negocio_id (NULL = todos), @rol_id (NULL = todos)
   Retorna:     usuario_id, nombre_completo, email, telefono, rol, negocio_id,
                fecha_creacion
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT u.usuario_id, u.nombre_completo, u.email, u.telefono,
               r.nombre AS rol, u.negocio_id, u.fecha_creacion
        FROM renta.Usuario u
        INNER JOIN renta.Rol r ON r.rol_id = u.rol_id
        WHERE (@negocio_id IS NULL OR u.negocio_id = @negocio_id)
          AND (@rol_id     IS NULL OR u.rol_id     = @rol_id)
        ORDER BY u.nombre_completo;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Usuario/procedures/usp_Usuario_Modificar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Usuario_Modificar
    @usuario_id          INT,
    @nombre_completo     VARCHAR(100),
    @email               VARCHAR(100),
    @telefono            VARCHAR(20) = NULL,
    @documento_identidad VARCHAR(30) = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Usuario_Modificar
   Descripcion: Actualiza los datos personales. No cambia contrasena ni rol
                (existen SPs especificos para eso).
   Parametros:  @usuario_id, @nombre_completo, @email, @telefono,
                @documento_identidad
   Errores:     50001 no existe; 50003 datos invalidos; 50002 correo duplicado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @nombre_completo IS NULL OR LTRIM(RTRIM(@nombre_completo)) = ''
            THROW 50003, 'El nombre completo es obligatorio.', 1;
        IF @email IS NULL OR @email NOT LIKE '%_@_%._%'
            THROW 50003, 'El correo no tiene un formato valido.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.Usuario WHERE usuario_id = @usuario_id)
            THROW 50001, 'El usuario no existe.', 1;

        UPDATE renta.Usuario
        SET nombre_completo     = LTRIM(RTRIM(@nombre_completo)),
            email               = LTRIM(RTRIM(@email)),
            telefono            = @telefono,
            documento_identidad = @documento_identidad
        WHERE usuario_id = @usuario_id;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'Ya existe un usuario con ese correo.', 1;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Usuario/procedures/usp_Usuario_ObtenerPorId.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Usuario_ObtenerPorId
    @usuario_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Usuario_ObtenerPorId
   Descripcion: Devuelve los datos de un usuario. Nunca devuelve el hash de
                la contrasena.
   Parametros:  @usuario_id
   Retorna:     usuario_id, nombre_completo, email, telefono,
                documento_identidad, rol_id, rol, negocio_id, fecha_creacion
   Errores:     50001 no existe
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Usuario WHERE usuario_id = @usuario_id)
            THROW 50001, 'El usuario no existe.', 1;

        SELECT u.usuario_id, u.nombre_completo, u.email, u.telefono,
               u.documento_identidad, u.rol_id, r.nombre AS rol,
               u.negocio_id, u.fecha_creacion
        FROM renta.Usuario u
        INNER JOIN renta.Rol r ON r.rol_id = u.rol_id
        WHERE u.usuario_id = @usuario_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Usuario/procedures/usp_Usuario_Registrar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Usuario_Registrar
    @nombre_completo     VARCHAR(100),
    @email               VARCHAR(100),
    @password            NVARCHAR(100),
    @telefono            VARCHAR(20) = NULL,
    @documento_identidad VARCHAR(30) = NULL,
    @usuario_id          INT OUTPUT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Usuario_Registrar
   Descripcion: Autorregistro publico de un Cliente (turista). El rol queda
                fijo en Cliente y no tiene negocio.
   Parametros:  datos del cliente (entrada), @usuario_id (salida)
   Errores:     los de usp_Usuario_Crear
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @rol_cliente INT = (SELECT rol_id FROM renta.Rol WHERE nombre = 'Cliente');

        EXEC renta.usp_Usuario_Crear
            @nombre_completo     = @nombre_completo,
            @email               = @email,
            @password            = @password,
            @telefono            = @telefono,
            @documento_identidad = @documento_identidad,
            @rol_id              = @rol_cliente,
            @negocio_id          = NULL,
            @usuario_id          = @usuario_id OUTPUT;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/CategoriaEquipo/procedures/usp_CategoriaEquipo_Crear.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   CATEGORIA EQUIPO
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_CategoriaEquipo_Crear
    @negocio_id     INT,
    @nombre         VARCHAR(80),
    @descripcion    VARCHAR(300) = NULL,
    @tarifa_hora    DECIMAL(10,2),
    @tarifa_dia     DECIMAL(10,2),
    @monto_deposito DECIMAL(10,2),
    @categoria_id   INT OUTPUT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_CategoriaEquipo_Crear
   Descripcion: Crea una categoria de equipo con sus tarifas y deposito.
   Parametros:  datos de la categoria (entrada), @categoria_id (salida)
   Errores:     50003 datos invalidos; 50001 negocio inexistente; 50004 negocio
                suspendido; 50002 nombre repetido en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @nombre IS NULL OR LTRIM(RTRIM(@nombre)) = ''
            THROW 50003, 'El nombre de la categoria es obligatorio.', 1;
        IF @tarifa_hora IS NULL OR @tarifa_hora <= 0
            THROW 50003, 'La tarifa por hora debe ser mayor que cero.', 1;
        IF @tarifa_dia IS NULL OR @tarifa_dia <= 0
            THROW 50003, 'La tarifa por dia debe ser mayor que cero.', 1;
        IF @tarifa_dia < @tarifa_hora
            THROW 50003, 'La tarifa por dia no puede ser menor que la tarifa por hora.', 1;
        IF @monto_deposito IS NULL OR @monto_deposito < 0
            THROW 50003, 'El monto del deposito no puede ser negativo.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id = @negocio_id)
            THROW 50001, 'El negocio no existe.', 1;
        IF EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id = @negocio_id AND estado = 'Suspendido')
            THROW 50004, 'El negocio esta suspendido.', 1;
        IF EXISTS (SELECT 1 FROM renta.CategoriaEquipo
                   WHERE negocio_id = @negocio_id AND nombre = LTRIM(RTRIM(@nombre)))
            THROW 50002, 'Ya existe una categoria con ese nombre en el negocio.', 1;

        INSERT INTO renta.CategoriaEquipo (negocio_id, nombre, descripcion, tarifa_hora, tarifa_dia, monto_deposito)
        VALUES (@negocio_id, LTRIM(RTRIM(@nombre)), @descripcion, @tarifa_hora, @tarifa_dia, @monto_deposito);

        SET @categoria_id = SCOPE_IDENTITY();
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/CategoriaEquipo/procedures/usp_CategoriaEquipo_Eliminar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_CategoriaEquipo_Eliminar
    @categoria_id INT,
    @negocio_id   INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_CategoriaEquipo_Eliminar
   Descripcion: Elimina una categoria que no tenga equipos.
   Parametros:  @categoria_id, @negocio_id
   Errores:     50001 no existe en el negocio; 50002 tiene equipos
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.CategoriaEquipo
                       WHERE categoria_id = @categoria_id AND negocio_id = @negocio_id)
            THROW 50001, 'La categoria no existe en este negocio.', 1;
        IF EXISTS (SELECT 1 FROM renta.Equipo WHERE categoria_id = @categoria_id)
            THROW 50002, 'La categoria tiene equipos asociados.', 1;

        DELETE FROM renta.CategoriaEquipo WHERE categoria_id = @categoria_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/CategoriaEquipo/procedures/usp_CategoriaEquipo_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_CategoriaEquipo_Listar
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_CategoriaEquipo_Listar
   Descripcion: Lista las categorias del negocio con la cantidad de equipos.
   Parametros:  @negocio_id
   Retorna:     categoria_id, nombre, descripcion, tarifa_hora, tarifa_dia,
                monto_deposito, total_equipos
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT c.categoria_id, c.nombre, c.descripcion, c.tarifa_hora, c.tarifa_dia, c.monto_deposito,
               (SELECT COUNT(*) FROM renta.Equipo e WHERE e.categoria_id = c.categoria_id) AS total_equipos
        FROM renta.CategoriaEquipo c
        WHERE c.negocio_id = @negocio_id
        ORDER BY c.nombre;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/CategoriaEquipo/procedures/usp_CategoriaEquipo_Modificar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_CategoriaEquipo_Modificar
    @categoria_id   INT,
    @negocio_id     INT,
    @nombre         VARCHAR(80),
    @descripcion    VARCHAR(300) = NULL,
    @tarifa_hora    DECIMAL(10,2),
    @tarifa_dia     DECIMAL(10,2),
    @monto_deposito DECIMAL(10,2)
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_CategoriaEquipo_Modificar
   Descripcion: Actualiza nombre, descripcion y tarifas. Las reservas ya hechas
                conservan su monto (tarifa_aplicada es una copia del momento).
   Parametros:  @categoria_id, @negocio_id y los datos nuevos
   Errores:     50003 datos invalidos; 50001 no existe en el negocio;
                50002 nombre repetido
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @nombre IS NULL OR LTRIM(RTRIM(@nombre)) = ''
            THROW 50003, 'El nombre de la categoria es obligatorio.', 1;
        IF @tarifa_hora IS NULL OR @tarifa_hora <= 0
            THROW 50003, 'La tarifa por hora debe ser mayor que cero.', 1;
        IF @tarifa_dia IS NULL OR @tarifa_dia <= 0
            THROW 50003, 'La tarifa por dia debe ser mayor que cero.', 1;
        IF @tarifa_dia < @tarifa_hora
            THROW 50003, 'La tarifa por dia no puede ser menor que la tarifa por hora.', 1;
        IF @monto_deposito IS NULL OR @monto_deposito < 0
            THROW 50003, 'El monto del deposito no puede ser negativo.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.CategoriaEquipo
                       WHERE categoria_id = @categoria_id AND negocio_id = @negocio_id)
            THROW 50001, 'La categoria no existe en este negocio.', 1;
        IF EXISTS (SELECT 1 FROM renta.CategoriaEquipo
                   WHERE negocio_id = @negocio_id AND nombre = LTRIM(RTRIM(@nombre))
                     AND categoria_id <> @categoria_id)
            THROW 50002, 'Ya existe otra categoria con ese nombre en el negocio.', 1;

        UPDATE renta.CategoriaEquipo
        SET nombre = LTRIM(RTRIM(@nombre)), descripcion = @descripcion,
            tarifa_hora = @tarifa_hora, tarifa_dia = @tarifa_dia, monto_deposito = @monto_deposito
        WHERE categoria_id = @categoria_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/CategoriaEquipo/procedures/usp_CategoriaEquipo_ObtenerPorId.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_CategoriaEquipo_ObtenerPorId
    @categoria_id INT,
    @negocio_id   INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_CategoriaEquipo_ObtenerPorId
   Descripcion: Devuelve una categoria del negocio.
   Parametros:  @categoria_id, @negocio_id
   Retorna:     categoria_id, negocio_id, nombre, descripcion, tarifa_hora,
                tarifa_dia, monto_deposito
   Errores:     50001 no existe en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.CategoriaEquipo
                       WHERE categoria_id = @categoria_id AND negocio_id = @negocio_id)
            THROW 50001, 'La categoria no existe en este negocio.', 1;

        SELECT categoria_id, negocio_id, nombre, descripcion, tarifa_hora, tarifa_dia, monto_deposito
        FROM renta.CategoriaEquipo
        WHERE categoria_id = @categoria_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Equipo/procedures/usp_Equipo_ActualizarEstado.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Equipo_ActualizarEstado
    @equipo_id    INT,
    @negocio_id   INT,
    @nuevo_estado VARCHAR(20),
    @usuario_id   INT = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Equipo_ActualizarEstado
   Descripcion: Cambia el estado de un equipo entre Disponible, Averiado y
                Fuera de servicio. Reservado, Alquilado y Mantenimiento los
                asigna el propio sistema, por lo que no se pueden poner ni
                quitar a mano. Deja en la sesion quien hizo el cambio para
                que el trigger de auditoria (script 10) lo registre.
   Parametros:  @equipo_id, @negocio_id, @nuevo_estado, @usuario_id (quien cambia)
   Errores:     50001 no existe en el negocio; 50003 estado no permitido;
                50004 el equipo esta Reservado/Alquilado/Mantenimiento o ya
                tiene ese estado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @estado_actual VARCHAR(20);

        SELECT @estado_actual = e.estado
        FROM renta.Equipo e
        INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
        WHERE e.equipo_id = @equipo_id AND c.negocio_id = @negocio_id;

        IF @estado_actual IS NULL
            THROW 50001, 'El equipo no existe en este negocio.', 1;

        IF @nuevo_estado IS NULL OR @nuevo_estado NOT IN ('Disponible', 'Averiado', 'Fuera de servicio')
            THROW 50003, 'Estado no permitido. Use Disponible, Averiado o Fuera de servicio.', 1;

        IF @estado_actual IN ('Reservado', 'Alquilado', 'Mantenimiento')
            THROW 50004, 'El equipo esta reservado, alquilado o en mantenimiento; ese estado lo gestiona el sistema.', 1;

        IF @estado_actual = @nuevo_estado
            THROW 50004, 'El equipo ya tiene ese estado.', 1;

        EXEC sp_set_session_context @key = N'usuario_actual', @value = @usuario_id;

        UPDATE renta.Equipo SET estado = @nuevo_estado WHERE equipo_id = @equipo_id;
        EXEC sys.sp_set_session_context @key = N'usuario_actual', @value = NULL;
    END TRY
    BEGIN CATCH
        EXEC sys.sp_set_session_context @key = N'usuario_actual', @value = NULL;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Equipo/procedures/usp_Equipo_ConsultarDisponibilidad.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Equipo_ConsultarDisponibilidad
    @negocio_id   INT,
    @categoria_id INT = NULL,
    @fecha_inicio DATETIME,
    @fecha_fin    DATETIME
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Equipo_ConsultarDisponibilidad
   Descripcion: Lista los equipos libres del negocio en un rango de fechas,
                con el monto estimado de alquilarlos en ese rango. Usa
                fn_EquiposDisponibles y fn_CalcularMontoAlquiler.
   Parametros:  @negocio_id, @categoria_id (NULL = todas), @fecha_inicio, @fecha_fin
   Retorna:     equipo_id, codigo_interno, descripcion, categoria_id, categoria,
                tarifa_hora, tarifa_dia, monto_deposito, monto_estimado
   Errores:     50003 rango invalido; 50001 negocio inexistente
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @fecha_inicio IS NULL OR @fecha_fin IS NULL OR @fecha_fin <= @fecha_inicio
            THROW 50003, 'El rango de fechas es invalido: la fecha final debe ser posterior a la inicial.', 1;
        IF NOT EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id = @negocio_id)
            THROW 50001, 'El negocio no existe.', 1;

        SELECT d.equipo_id, d.codigo_interno, d.descripcion, d.categoria_id, d.categoria,
               d.tarifa_hora, d.tarifa_dia, d.monto_deposito,
               renta.fn_CalcularMontoAlquiler(d.tarifa_hora, d.tarifa_dia, @fecha_inicio, @fecha_fin) AS monto_estimado
        FROM renta.fn_EquiposDisponibles(@negocio_id, @categoria_id, @fecha_inicio, @fecha_fin) d
        ORDER BY d.categoria, d.codigo_interno;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Equipo/procedures/usp_Equipo_Crear.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   EQUIPO
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_Equipo_Crear
    @negocio_id        INT,
    @categoria_id      INT,
    @codigo_interno    VARCHAR(20),
    @descripcion       VARCHAR(200) = NULL,
    @notas             VARCHAR(300) = NULL,
    @fecha_adquisicion DATE = NULL,
    @equipo_id         INT OUTPUT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Equipo_Crear
   Descripcion: Registra un equipo nuevo en estado Disponible. El codigo
                interno debe ser unico dentro del negocio.
   Parametros:  datos del equipo (entrada), @equipo_id (salida)
   Errores:     50003 datos invalidos; 50001 categoria inexistente en el
                negocio; 50002 codigo repetido
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @codigo_interno IS NULL OR LTRIM(RTRIM(@codigo_interno)) = ''
            THROW 50003, 'El codigo interno es obligatorio.', 1;
        IF @fecha_adquisicion IS NOT NULL AND @fecha_adquisicion > CAST(GETDATE() AS DATE)
            THROW 50003, 'La fecha de adquisicion no puede ser futura.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.CategoriaEquipo
                       WHERE categoria_id = @categoria_id AND negocio_id = @negocio_id)
            THROW 50001, 'La categoria no existe en este negocio.', 1;
        IF EXISTS (SELECT 1 FROM renta.Equipo e
                   INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
                   WHERE c.negocio_id = @negocio_id AND e.codigo_interno = LTRIM(RTRIM(@codigo_interno)))
            THROW 50002, 'Ya existe un equipo con ese codigo en el negocio.', 1;

        INSERT INTO renta.Equipo (categoria_id, codigo_interno, descripcion, estado, notas, fecha_adquisicion)
        VALUES (@categoria_id, LTRIM(RTRIM(@codigo_interno)), @descripcion, 'Disponible', @notas, @fecha_adquisicion);

        SET @equipo_id = SCOPE_IDENTITY();
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'Ya existe un equipo con ese codigo.', 1;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Equipo/procedures/usp_Equipo_Eliminar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Equipo_Eliminar
    @equipo_id  INT,
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Equipo_Eliminar
   Descripcion: Elimina un equipo que nunca se haya alquilado, mantenido ni
                auditado. Si tiene historial, debe marcarse Fuera de servicio.
   Parametros:  @equipo_id, @negocio_id
   Errores:     50001 no existe en el negocio; 50002 tiene historial
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Equipo e
                       INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
                       WHERE e.equipo_id = @equipo_id AND c.negocio_id = @negocio_id)
            THROW 50001, 'El equipo no existe en este negocio.', 1;

        IF EXISTS (SELECT 1 FROM renta.DetalleReserva  WHERE equipo_id = @equipo_id)
           OR EXISTS (SELECT 1 FROM renta.Mantenimiento   WHERE equipo_id = @equipo_id)
           OR EXISTS (SELECT 1 FROM renta.AuditoriaEquipo WHERE equipo_id = @equipo_id)
            THROW 50002, 'El equipo tiene historial. Marquelo como Fuera de servicio en lugar de eliminarlo.', 1;

        DELETE FROM renta.Equipo WHERE equipo_id = @equipo_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Equipo/procedures/usp_Equipo_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Equipo_Listar
    @negocio_id   INT,
    @categoria_id INT = NULL,
    @estado       VARCHAR(20) = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Equipo_Listar
   Descripcion: Lista los equipos del negocio, con filtros opcionales por
                categoria y por estado.
   Parametros:  @negocio_id, @categoria_id (NULL = todas), @estado (NULL = todos)
   Retorna:     equipo_id, codigo_interno, descripcion, estado, notas,
                fecha_adquisicion, categoria_id, categoria, tarifa_hora, tarifa_dia
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT e.equipo_id, e.codigo_interno, e.descripcion, e.estado, e.notas, e.fecha_adquisicion,
               c.categoria_id, c.nombre AS categoria, c.tarifa_hora, c.tarifa_dia
        FROM renta.Equipo e
        INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
        WHERE c.negocio_id = @negocio_id
          AND (@categoria_id IS NULL OR e.categoria_id = @categoria_id)
          AND (@estado       IS NULL OR e.estado       = @estado)
        ORDER BY c.nombre, e.codigo_interno;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Equipo/procedures/usp_Equipo_ListarConMantenimientoAbierto.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Equipo_ListarConMantenimientoAbierto
   Descripcion: Lista equipos con una orden de mantenimiento abierta
   Parametros: @negocio_id
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Equipo_ListarConMantenimientoAbierto @negocio_id INT
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 SELECT e.equipo_id,e.codigo_interno,c.nombre AS categoria,m.mantenimiento_id,m.tipo,m.fecha_inicio,m.costo
 FROM renta.Mantenimiento m JOIN renta.Equipo e ON e.equipo_id=m.equipo_id
 JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id
 WHERE c.negocio_id=@negocio_id AND m.fecha_fin IS NULL ORDER BY m.fecha_inicio,e.codigo_interno;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Equipo/procedures/usp_Equipo_ListarPorEstado.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Equipo_ListarPorEstado
   Descripcion: Lista el inventario del negocio filtrado por estado
   Parametros: @negocio_id, @estado
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Equipo_ListarPorEstado @negocio_id INT,@estado VARCHAR(20)
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 IF @estado NOT IN('Disponible','Reservado','Alquilado','Mantenimiento','Averiado','Fuera de servicio')
   THROW 50003,'Estado de equipo invalido.',1;
 SELECT e.equipo_id,e.codigo_interno,e.descripcion,e.estado,c.categoria_id,c.nombre AS categoria
 FROM renta.Equipo e JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id
 WHERE c.negocio_id=@negocio_id AND e.estado=@estado ORDER BY c.nombre,e.codigo_interno;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Equipo/procedures/usp_Equipo_Modificar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Equipo_Modificar
    @equipo_id         INT,
    @negocio_id        INT,
    @categoria_id      INT,
    @codigo_interno    VARCHAR(20),
    @descripcion       VARCHAR(200) = NULL,
    @notas             VARCHAR(300) = NULL,
    @fecha_adquisicion DATE = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Equipo_Modificar
   Descripcion: Actualiza los datos de un equipo (no su estado: para eso esta
                usp_Equipo_ActualizarEstado). La categoria nueva debe ser del
                mismo negocio.
   Parametros:  @equipo_id, @negocio_id y los datos nuevos
   Errores:     50003 datos invalidos; 50001 equipo o categoria inexistente en
                el negocio; 50002 codigo repetido
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @codigo_interno IS NULL OR LTRIM(RTRIM(@codigo_interno)) = ''
            THROW 50003, 'El codigo interno es obligatorio.', 1;
        IF @fecha_adquisicion IS NOT NULL AND @fecha_adquisicion > CAST(GETDATE() AS DATE)
            THROW 50003, 'La fecha de adquisicion no puede ser futura.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.Equipo e
                       INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
                       WHERE e.equipo_id = @equipo_id AND c.negocio_id = @negocio_id)
            THROW 50001, 'El equipo no existe en este negocio.', 1;
        IF NOT EXISTS (SELECT 1 FROM renta.CategoriaEquipo
                       WHERE categoria_id = @categoria_id AND negocio_id = @negocio_id)
            THROW 50001, 'La categoria no existe en este negocio.', 1;
        IF EXISTS (SELECT 1 FROM renta.Equipo e
                   INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
                   WHERE c.negocio_id = @negocio_id
                     AND e.codigo_interno = LTRIM(RTRIM(@codigo_interno))
                     AND e.equipo_id <> @equipo_id)
            THROW 50002, 'Ya existe otro equipo con ese codigo en el negocio.', 1;

        UPDATE renta.Equipo
        SET categoria_id = @categoria_id, codigo_interno = LTRIM(RTRIM(@codigo_interno)),
            descripcion = @descripcion, notas = @notas, fecha_adquisicion = @fecha_adquisicion
        WHERE equipo_id = @equipo_id;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'Ya existe un equipo con ese codigo.', 1;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Equipo/procedures/usp_Equipo_ObtenerPorId.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Equipo_ObtenerPorId
    @equipo_id  INT,
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Equipo_ObtenerPorId
   Descripcion: Devuelve un equipo con los datos y tarifas de su categoria.
   Parametros:  @equipo_id, @negocio_id
   Errores:     50001 no existe en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Equipo e
                       INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
                       WHERE e.equipo_id = @equipo_id AND c.negocio_id = @negocio_id)
            THROW 50001, 'El equipo no existe en este negocio.', 1;

        SELECT e.equipo_id, e.codigo_interno, e.descripcion, e.estado, e.notas, e.fecha_adquisicion,
               c.categoria_id, c.nombre AS categoria, c.tarifa_hora, c.tarifa_dia, c.monto_deposito
        FROM renta.Equipo e
        INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
        WHERE e.equipo_id = @equipo_id;
        SELECT r.reserva_id,r.estado,r.fecha_inicio,r.fecha_fin,u.nombre_completo AS cliente
        FROM renta.DetalleReserva d JOIN renta.Reserva r ON r.reserva_id=d.reserva_id
        JOIN renta.Usuario u ON u.usuario_id=r.cliente_id
        WHERE d.equipo_id=@equipo_id AND r.negocio_id=@negocio_id
          AND r.estado IN ('Pendiente','Confirmada','En curso') AND d.fecha_hora_devolucion IS NULL
        ORDER BY r.fecha_inicio;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Mantenimiento/procedures/usp_Mantenimiento_Eliminar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Mantenimiento_Eliminar
    @mantenimiento_id INT,
    @negocio_id       INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Mantenimiento_Eliminar
   Descripcion: Elimina un registro de mantenimiento ya finalizado. Uno abierto
                no se puede eliminar porque dejaria el equipo trabado en
                estado Mantenimiento.
   Parametros:  @mantenimiento_id, @negocio_id
   Errores:     50001 no existe en el negocio; 50004 sigue abierto
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Mantenimiento m
                       INNER JOIN renta.Equipo e ON e.equipo_id = m.equipo_id
                       INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
                       WHERE m.mantenimiento_id = @mantenimiento_id AND c.negocio_id = @negocio_id)
            THROW 50001, 'El mantenimiento no existe en este negocio.', 1;
        IF EXISTS (SELECT 1 FROM renta.Mantenimiento
                   WHERE mantenimiento_id = @mantenimiento_id AND fecha_fin IS NULL)
            THROW 50004, 'El mantenimiento sigue abierto. Finalicelo antes de eliminarlo.', 1;

        DELETE FROM renta.Mantenimiento WHERE mantenimiento_id = @mantenimiento_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Mantenimiento/procedures/usp_Mantenimiento_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Mantenimiento_Listar
    @negocio_id    INT,
    @equipo_id     INT = NULL,
    @solo_abiertos BIT = 0
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Mantenimiento_Listar
   Descripcion: Lista los mantenimientos del negocio, mas recientes primero.
   Parametros:  @negocio_id, @equipo_id (NULL = todos), @solo_abiertos
                (1 = solo los que siguen en curso)
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT m.mantenimiento_id, m.equipo_id, e.codigo_interno, m.tipo, m.descripcion, m.costo,
               m.fecha_inicio, m.fecha_fin, m.operador_id, u.nombre_completo AS operador,
               CASE WHEN m.fecha_fin IS NULL THEN 'En curso' ELSE 'Finalizado' END AS situacion
        FROM renta.Mantenimiento m
        INNER JOIN renta.Equipo e ON e.equipo_id = m.equipo_id
        INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
        LEFT JOIN renta.Usuario u ON u.usuario_id = m.operador_id
        WHERE c.negocio_id = @negocio_id
          AND (@equipo_id IS NULL OR m.equipo_id = @equipo_id)
          AND (@solo_abiertos = 0 OR m.fecha_fin IS NULL)
        ORDER BY m.fecha_inicio DESC, m.mantenimiento_id DESC;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Mantenimiento/procedures/usp_Mantenimiento_ListarPorEquipo.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Mantenimiento_ListarPorEquipo
   Descripcion: Lista el historial de mantenimiento de un equipo
   Parametros: @negocio_id, @equipo_id
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Mantenimiento_ListarPorEquipo @negocio_id INT,@equipo_id INT
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 IF NOT EXISTS(SELECT 1 FROM renta.Equipo e JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id
               WHERE e.equipo_id=@equipo_id AND c.negocio_id=@negocio_id) THROW 50001,'Equipo no existe en el negocio.',1;
 SELECT m.mantenimiento_id,m.tipo,m.descripcion,m.costo,m.fecha_inicio,m.fecha_fin,u.nombre_completo AS operador
 FROM renta.Mantenimiento m LEFT JOIN renta.Usuario u ON u.usuario_id=m.operador_id
 WHERE m.equipo_id=@equipo_id ORDER BY m.fecha_inicio DESC,m.mantenimiento_id DESC;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Mantenimiento/procedures/usp_Mantenimiento_Modificar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Mantenimiento_Modificar
    @mantenimiento_id INT,
    @negocio_id       INT,
    @tipo             VARCHAR(20),
    @descripcion      VARCHAR(300) = NULL,
    @costo            DECIMAL(10,2)
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Mantenimiento_Modificar
   Descripcion: Corrige tipo, descripcion y costo de un mantenimiento.
   Parametros:  @mantenimiento_id, @negocio_id, @tipo, @descripcion, @costo
   Errores:     50003 datos invalidos; 50001 no existe en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @tipo IS NULL OR @tipo NOT IN ('Preventivo', 'Correctivo')
            THROW 50003, 'El tipo debe ser Preventivo o Correctivo.', 1;
        IF @costo IS NULL OR @costo < 0
            THROW 50003, 'El costo no puede ser negativo.', 1;

        IF NOT EXISTS (SELECT 1 FROM renta.Mantenimiento m
                       INNER JOIN renta.Equipo e ON e.equipo_id = m.equipo_id
                       INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
                       WHERE m.mantenimiento_id = @mantenimiento_id AND c.negocio_id = @negocio_id)
            THROW 50001, 'El mantenimiento no existe en este negocio.', 1;

        UPDATE renta.Mantenimiento
        SET tipo = @tipo, descripcion = @descripcion, costo = @costo
        WHERE mantenimiento_id = @mantenimiento_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Mantenimiento/procedures/usp_Mantenimiento_ObtenerPorId.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Mantenimiento_ObtenerPorId
    @mantenimiento_id INT,
    @negocio_id       INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Mantenimiento_ObtenerPorId
   Descripcion: Devuelve un mantenimiento con el equipo y el operador.
   Parametros:  @mantenimiento_id, @negocio_id
   Errores:     50001 no existe en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Mantenimiento m
                       INNER JOIN renta.Equipo e ON e.equipo_id = m.equipo_id
                       INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
                       WHERE m.mantenimiento_id = @mantenimiento_id AND c.negocio_id = @negocio_id)
            THROW 50001, 'El mantenimiento no existe en este negocio.', 1;

        SELECT m.mantenimiento_id, m.equipo_id, e.codigo_interno, m.tipo, m.descripcion, m.costo,
               m.fecha_inicio, m.fecha_fin, m.operador_id, u.nombre_completo AS operador,
               CASE WHEN m.fecha_fin IS NULL THEN 'En curso' ELSE 'Finalizado' END AS situacion
        FROM renta.Mantenimiento m
        INNER JOIN renta.Equipo e ON e.equipo_id = m.equipo_id
        LEFT JOIN renta.Usuario u ON u.usuario_id = m.operador_id
        WHERE m.mantenimiento_id = @mantenimiento_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Reserva/procedures/usp_Reserva_CantidadPorEstado.sql */
USE RentaTicaDB;
GO

/* Cada procedimiento devuelve un result set y aplica el filtro de tenant. */
/* Nombre: usp_Reserva_CantidadPorEstado
   Descripcion: Agrupa las reservas del negocio por estado
   Parametros: @negocio_id
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Reserva_CantidadPorEstado @negocio_id INT
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 SELECT estado,COUNT(*) AS total FROM renta.Reserva WHERE negocio_id=@negocio_id GROUP BY estado ORDER BY estado;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Reserva/procedures/usp_Reserva_DisponibilidadPorCategoria.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Reserva_DisponibilidadPorCategoria
   Descripcion: Cuenta equipos disponibles por categoria para un rango
   Parametros: @negocio_id, @fecha_inicio, @fecha_fin
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Reserva_DisponibilidadPorCategoria
 @negocio_id INT,@fecha_inicio DATETIME,@fecha_fin DATETIME
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 IF @fecha_inicio IS NULL OR @fecha_fin<=@fecha_inicio THROW 50003,'Rango de fechas invalido.',1;
 SELECT c.categoria_id,c.nombre,COUNT(*) AS total_equipo,
        SUM(CASE WHEN renta.fn_EquipoEstaDisponible(e.equipo_id,@fecha_inicio,@fecha_fin)=1 THEN 1 ELSE 0 END) AS disponibles
 FROM renta.CategoriaEquipo c JOIN renta.Equipo e ON e.categoria_id=c.categoria_id
 WHERE c.negocio_id=@negocio_id GROUP BY c.categoria_id,c.nombre ORDER BY c.nombre;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Reserva/procedures/usp_Reserva_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Reserva_Listar
    @negocio_id INT,
    @estado     VARCHAR(20) = NULL,
    @cliente_id INT = NULL,
    @desde      DATETIME = NULL,
    @hasta      DATETIME = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Reserva_Listar
   Descripcion: Lista las reservas del negocio con filtros opcionales por
                estado, cliente y rango de fecha de inicio [desde, hasta).
   Parametros:  @negocio_id, @estado, @cliente_id, @desde, @hasta
   Errores:     50003 estado o rango invalido
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @estado IS NOT NULL AND @estado NOT IN ('Pendiente','Confirmada','En curso','Completada','Cancelada')
            THROW 50003, 'Estado de reserva invalido.', 1;
        IF @desde IS NOT NULL AND @hasta IS NOT NULL AND @hasta <= @desde
            THROW 50003, 'El rango de fechas es invalido.', 1;

        SELECT r.reserva_id, r.tipo_reserva, r.estado, r.fecha_reserva, r.fecha_inicio, r.fecha_fin,
               r.monto_final, r.cliente_id, uc.nombre_completo AS cliente,
               r.operador_id, uo.nombre_completo AS operador,
               (SELECT COUNT(*) FROM renta.DetalleReserva d WHERE d.reserva_id = r.reserva_id) AS total_equipos
        FROM renta.Reserva r
        INNER JOIN renta.Usuario uc ON uc.usuario_id = r.cliente_id
        LEFT JOIN renta.Usuario uo ON uo.usuario_id = r.operador_id
        WHERE r.negocio_id = @negocio_id
          AND (@estado     IS NULL OR r.estado     = @estado)
          AND (@cliente_id IS NULL OR r.cliente_id = @cliente_id)
          AND (@desde      IS NULL OR r.fecha_inicio >= @desde)
          AND (@hasta      IS NULL OR r.fecha_inicio <  @hasta)
        ORDER BY r.fecha_inicio DESC, r.reserva_id DESC;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Reserva/procedures/usp_Reserva_ListarPorCliente.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Reserva_ListarPorCliente
    @cliente_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Reserva_ListarPorCliente
   Descripcion: Historial de reservas de un cliente en TODOS los negocios de la
                plataforma (el cliente es compartido entre negocios).
   Parametros:  @cliente_id
   Errores:     50001 el cliente no existe
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Usuario WHERE usuario_id = @cliente_id)
            THROW 50001, 'El cliente no existe.', 1;

        SELECT r.reserva_id, r.negocio_id, n.nombre AS negocio, r.tipo_reserva, r.estado,
               r.fecha_inicio, r.fecha_fin, r.monto_final,
               (SELECT COUNT(*) FROM renta.DetalleReserva d WHERE d.reserva_id = r.reserva_id) AS total_equipos
        FROM renta.Reserva r
        INNER JOIN renta.Negocio n ON n.negocio_id = r.negocio_id
        WHERE r.cliente_id = @cliente_id
        ORDER BY r.fecha_inicio DESC, r.reserva_id DESC;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Reserva/procedures/usp_Reserva_ListarVencidas.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Reserva_ListarVencidas
   Descripcion: Lista reservas activas cuya fecha final ya paso
   Parametros: @negocio_id
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Reserva_ListarVencidas @negocio_id INT
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 SELECT r.reserva_id,r.fecha_fin,r.estado,u.nombre_completo AS cliente
 FROM renta.Reserva r JOIN renta.Usuario u ON u.usuario_id=r.cliente_id
 WHERE r.negocio_id=@negocio_id AND r.estado IN('Pendiente','Confirmada','En curso') AND r.fecha_fin<GETDATE()
 ORDER BY r.fecha_fin;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Reserva/procedures/usp_Reserva_ObtenerPorId.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   RESERVA
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_Reserva_ObtenerPorId
    @reserva_id INT,
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Reserva_ObtenerPorId
   Descripcion: Devuelve la reserva completa en 4 result sets:
                1) encabezado (con total pagado y saldo)  2) equipos
                3) pagos  4) deposito
   Parametros:  @reserva_id, @negocio_id
   Errores:     50001 no existe en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Reserva WHERE reserva_id = @reserva_id AND negocio_id = @negocio_id)
            THROW 50001, 'La reserva no existe en este negocio.', 1;

        SELECT r.reserva_id, r.negocio_id, r.tipo_reserva, r.estado, r.fecha_reserva,
               r.fecha_inicio, r.fecha_fin, r.monto_final, GETDATE() AS hora_servidor,
               ISNULL((SELECT SUM(p.monto) FROM renta.Pago p
                       WHERE p.reserva_id = r.reserva_id AND p.estado = 'Completado'), 0) AS total_pagado,
               r.monto_final - ISNULL((SELECT SUM(p.monto) FROM renta.Pago p
                       WHERE p.reserva_id = r.reserva_id AND p.estado = 'Completado'), 0) AS saldo,
               r.cliente_id, uc.nombre_completo AS cliente,
               r.operador_id, uo.nombre_completo AS operador
        FROM renta.Reserva r
        INNER JOIN renta.Usuario uc ON uc.usuario_id = r.cliente_id
        LEFT JOIN renta.Usuario uo ON uo.usuario_id = r.operador_id
        WHERE r.reserva_id = @reserva_id;

        SELECT d.detalle_id, d.equipo_id, e.codigo_interno, c.nombre AS categoria,
               e.estado AS estado_equipo, d.tarifa_aplicada, d.fecha_hora_entrega, d.fecha_hora_devolucion,
               d.estado_equipo_devolucion
        FROM renta.DetalleReserva d
        INNER JOIN renta.Equipo e ON e.equipo_id = d.equipo_id
        INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
        WHERE d.reserva_id = @reserva_id;

        SELECT p.pago_id, p.monto, m.nombre AS metodo_pago, p.fecha_pago, p.estado
        FROM renta.Pago p
        INNER JOIN renta.MetodoPago m ON m.metodo_pago_id = p.metodo_pago_id
        WHERE p.reserva_id = @reserva_id
        ORDER BY p.fecha_pago;

        SELECT deposito_id, monto_cobrado, monto_devuelto, monto_retencion, fecha_devolucion
        FROM renta.Deposito
        WHERE reserva_id = @reserva_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Reserva/procedures/usp_Reserva_Proximas.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Reserva_Proximas
   Descripcion: Lista reservas futuras dentro de un horizonte de dias
   Parametros: @negocio_id, @dias
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Reserva_Proximas @negocio_id INT,@dias INT=7
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 IF @dias<0 OR @dias>365 THROW 50003,'El numero de dias debe estar entre 0 y 365.',1;
 SELECT r.reserva_id,r.estado,r.tipo_reserva,r.fecha_inicio,r.fecha_fin,u.nombre_completo AS cliente,
        (SELECT COUNT(*) FROM renta.DetalleReserva d WHERE d.reserva_id=r.reserva_id) AS equipos
 FROM renta.Reserva r JOIN renta.Usuario u ON u.usuario_id=r.cliente_id
 WHERE r.negocio_id=@negocio_id AND r.estado IN('Pendiente','Confirmada')
   AND r.fecha_inicio>=GETDATE() AND r.fecha_inicio<DATEADD(DAY,@dias+1,CONVERT(date,GETDATE()))
 ORDER BY r.fecha_inicio,r.reserva_id;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/DetalleReserva/procedures/usp_DetalleReserva_ListarPorReserva.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_DetalleReserva_ListarPorReserva
    @reserva_id INT,
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_DetalleReserva_ListarPorReserva
   Descripcion: Lista los equipos de una reserva.
   Parametros:  @reserva_id, @negocio_id
   Errores:     50001 la reserva no existe en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Reserva WHERE reserva_id = @reserva_id AND negocio_id = @negocio_id)
            THROW 50001, 'La reserva no existe en este negocio.', 1;

        SELECT d.detalle_id, d.equipo_id, e.codigo_interno, c.nombre AS categoria,
               d.tarifa_aplicada, d.fecha_hora_entrega, d.fecha_hora_devolucion,
               d.estado_equipo_devolucion
        FROM renta.DetalleReserva d
        INNER JOIN renta.Equipo e ON e.equipo_id = d.equipo_id
        INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
        WHERE d.reserva_id = @reserva_id
        ORDER BY d.detalle_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/DetalleReserva/procedures/usp_DetalleReserva_ObtenerPorId.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   DETALLE RESERVA
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_DetalleReserva_ObtenerPorId
    @detalle_id INT,
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_DetalleReserva_ObtenerPorId
   Descripcion: Devuelve una linea de reserva (un equipo dentro de una reserva).
   Parametros:  @detalle_id, @negocio_id
   Errores:     50001 no existe en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.DetalleReserva d
                       INNER JOIN renta.Reserva r ON r.reserva_id = d.reserva_id
                       WHERE d.detalle_id = @detalle_id AND r.negocio_id = @negocio_id)
            THROW 50001, 'El detalle de reserva no existe en este negocio.', 1;

        SELECT d.detalle_id, d.reserva_id, d.equipo_id, e.codigo_interno, c.nombre AS categoria,
               d.tarifa_aplicada, d.fecha_hora_entrega, d.fecha_hora_devolucion,
               d.estado_equipo_devolucion
        FROM renta.DetalleReserva d
        INNER JOIN renta.Equipo e ON e.equipo_id = d.equipo_id
        INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
        WHERE d.detalle_id = @detalle_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Pago/procedures/usp_Pago_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Pago_Listar
    @negocio_id     INT,
    @desde          DATETIME = NULL,
    @hasta          DATETIME = NULL,
    @metodo_pago_id INT = NULL,
    @estado         VARCHAR(20) = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Pago_Listar
   Descripcion: Lista los pagos del negocio con filtros opcionales por rango de
                fechas [desde, hasta), metodo de pago y estado.
   Parametros:  @negocio_id, @desde, @hasta, @metodo_pago_id, @estado
   Errores:     50003 estado o rango invalido
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @estado IS NOT NULL AND @estado NOT IN ('Completado', 'Reembolsado')
            THROW 50003, 'Estado de pago invalido.', 1;
        IF @desde IS NOT NULL AND @hasta IS NOT NULL AND @hasta <= @desde
            THROW 50003, 'El rango de fechas es invalido.', 1;

        SELECT p.pago_id, p.reserva_id, p.monto, m.nombre AS metodo_pago, p.fecha_pago, p.estado,
               uc.nombre_completo AS cliente
        FROM renta.Pago p
        INNER JOIN renta.Reserva r ON r.reserva_id = p.reserva_id
        INNER JOIN renta.MetodoPago m ON m.metodo_pago_id = p.metodo_pago_id
        INNER JOIN renta.Usuario uc ON uc.usuario_id = r.cliente_id
        WHERE r.negocio_id = @negocio_id
          AND (@desde          IS NULL OR p.fecha_pago >= @desde)
          AND (@hasta          IS NULL OR p.fecha_pago <  @hasta)
          AND (@metodo_pago_id IS NULL OR p.metodo_pago_id = @metodo_pago_id)
          AND (@estado         IS NULL OR p.estado = @estado)
        ORDER BY p.fecha_pago DESC, p.pago_id DESC;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Pago/procedures/usp_Pago_ListarPorCliente.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Pago_ListarPorCliente
   Descripcion: Lista pagos de un cliente dentro del negocio
   Parametros: @negocio_id, @cliente_id
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Pago_ListarPorCliente @negocio_id INT,@cliente_id INT
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 SELECT p.pago_id,p.reserva_id,p.monto,p.estado,p.fecha_pago,m.nombre AS metodo_pago
 FROM renta.Pago p JOIN renta.Reserva r ON r.reserva_id=p.reserva_id
 JOIN renta.MetodoPago m ON m.metodo_pago_id=p.metodo_pago_id
 WHERE r.negocio_id=@negocio_id AND r.cliente_id=@cliente_id ORDER BY p.fecha_pago DESC,p.pago_id DESC;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Pago/procedures/usp_Pago_ListarPorReserva.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Pago_ListarPorReserva
    @reserva_id INT,
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Pago_ListarPorReserva
   Descripcion: Lista los pagos de una reserva.
   Parametros:  @reserva_id, @negocio_id
   Errores:     50001 la reserva no existe en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Reserva WHERE reserva_id = @reserva_id AND negocio_id = @negocio_id)
            THROW 50001, 'La reserva no existe en este negocio.', 1;

        SELECT p.pago_id, p.monto, p.metodo_pago_id, m.nombre AS metodo_pago, p.fecha_pago, p.estado
        FROM renta.Pago p
        INNER JOIN renta.MetodoPago m ON m.metodo_pago_id = p.metodo_pago_id
        WHERE p.reserva_id = @reserva_id
        ORDER BY p.fecha_pago, p.pago_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Pago/procedures/usp_Pago_ObtenerPorId.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   PAGO
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_Pago_ObtenerPorId
    @pago_id    INT,
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Pago_ObtenerPorId
   Descripcion: Devuelve un pago.
   Parametros:  @pago_id, @negocio_id
   Errores:     50001 no existe en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Pago p
                       INNER JOIN renta.Reserva r ON r.reserva_id = p.reserva_id
                       WHERE p.pago_id = @pago_id AND r.negocio_id = @negocio_id)
            THROW 50001, 'El pago no existe en este negocio.', 1;

        SELECT p.pago_id, p.reserva_id, p.monto, p.metodo_pago_id, m.nombre AS metodo_pago,
               p.fecha_pago, p.estado
        FROM renta.Pago p
        INNER JOIN renta.MetodoPago m ON m.metodo_pago_id = p.metodo_pago_id
        WHERE p.pago_id = @pago_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Pago/procedures/usp_Pago_ResumenPorMetodo.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Pago_ResumenPorMetodo
   Descripcion: Resume montos cobrados por metodo de pago y periodo
   Parametros: @negocio_id, @desde, @hasta
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Pago_ResumenPorMetodo
 @negocio_id INT,@desde DATETIME=NULL,@hasta DATETIME=NULL
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 IF @desde IS NOT NULL AND @hasta IS NOT NULL AND @hasta<=@desde THROW 50003,'Rango de fechas invalido.',1;
 SELECT m.metodo_pago_id,m.nombre AS metodo_pago,COUNT(*) AS cantidad_pagos,SUM(p.monto) AS monto_total
 FROM renta.Pago p JOIN renta.MetodoPago m ON m.metodo_pago_id=p.metodo_pago_id
 JOIN renta.Reserva r ON r.reserva_id=p.reserva_id
 WHERE r.negocio_id=@negocio_id AND p.estado='Completado'
   AND (@desde IS NULL OR p.fecha_pago>=@desde) AND (@hasta IS NULL OR p.fecha_pago<@hasta)
 GROUP BY m.metodo_pago_id,m.nombre ORDER BY monto_total DESC;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Deposito/procedures/usp_Deposito_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Deposito_Listar
    @negocio_id      INT,
    @solo_pendientes BIT = 0
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Deposito_Listar
   Descripcion: Lista los depositos del negocio. Con @solo_pendientes = 1
                muestra solo los que aun no se liquidan, es decir, el dinero
                de clientes que el negocio mantiene en custodia.
   Parametros:  @negocio_id, @solo_pendientes
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        SELECT d.deposito_id, d.reserva_id, uc.nombre_completo AS cliente, r.estado AS estado_reserva,
               d.monto_cobrado, d.monto_devuelto, d.monto_retencion, d.fecha_devolucion,
               CASE WHEN d.fecha_devolucion IS NULL THEN 'Pendiente de liquidar' ELSE 'Liquidado' END AS situacion
        FROM renta.Deposito d
        INNER JOIN renta.Reserva r ON r.reserva_id = d.reserva_id
        INNER JOIN renta.Usuario uc ON uc.usuario_id = r.cliente_id
        WHERE r.negocio_id = @negocio_id
          AND (@solo_pendientes = 0 OR d.fecha_devolucion IS NULL)
        ORDER BY d.deposito_id DESC;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Deposito/procedures/usp_Deposito_ObtenerPorReserva.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   DEPOSITO
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_Deposito_ObtenerPorReserva
    @reserva_id INT,
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Deposito_ObtenerPorReserva
   Descripcion: Devuelve el deposito de garantia de una reserva (relacion 1:1).
   Parametros:  @reserva_id, @negocio_id
   Errores:     50001 la reserva no existe en el negocio o no tiene deposito
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Deposito d
                       INNER JOIN renta.Reserva r ON r.reserva_id = d.reserva_id
                       WHERE d.reserva_id = @reserva_id AND r.negocio_id = @negocio_id)
            THROW 50001, 'La reserva no existe en este negocio o no tiene deposito.', 1;

        SELECT d.deposito_id, d.reserva_id, d.monto_cobrado, d.monto_devuelto,
               d.monto_retencion, d.fecha_devolucion,
               CASE WHEN d.fecha_devolucion IS NULL THEN 'Pendiente de liquidar' ELSE 'Liquidado' END AS situacion
        FROM renta.Deposito d
        WHERE d.reserva_id = @reserva_id;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Deposito/procedures/usp_Deposito_ResumenPendientes.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Deposito_ResumenPendientes
   Descripcion: Resume garantias que siguen en custodia
   Parametros: @negocio_id
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Deposito_ResumenPendientes @negocio_id INT
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 SELECT COUNT(*) AS cantidad,SUM(d.monto_cobrado) AS monto_en_custodia
 FROM renta.Deposito d JOIN renta.Reserva r ON r.reserva_id=d.reserva_id
 WHERE r.negocio_id=@negocio_id AND d.fecha_devolucion IS NULL;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/AuditoriaEquipo/procedures/usp_AuditoriaEquipo_Listar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_AuditoriaEquipo_Listar
    @negocio_id INT,
    @desde      DATETIME = NULL,
    @hasta      DATETIME = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_AuditoriaEquipo_Listar
   Descripcion: Bitacora de cambios de estado de todos los equipos del negocio
                en un rango de fechas [desde, hasta).
   Parametros:  @negocio_id, @desde, @hasta
   Errores:     50003 rango invalido
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @desde IS NOT NULL AND @hasta IS NOT NULL AND @hasta <= @desde
            THROW 50003, 'El rango de fechas es invalido.', 1;

        SELECT a.auditoria_id, a.equipo_id, e.codigo_interno, a.estado_anterior, a.estado_nuevo,
               a.fecha_hora, a.usuario_id, u.nombre_completo AS usuario
        FROM renta.AuditoriaEquipo a
        INNER JOIN renta.Equipo e ON e.equipo_id = a.equipo_id
        INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
        LEFT JOIN renta.Usuario u ON u.usuario_id = a.usuario_id
        WHERE c.negocio_id = @negocio_id
          AND (@desde IS NULL OR a.fecha_hora >= @desde)
          AND (@hasta IS NULL OR a.fecha_hora <  @hasta)
        ORDER BY a.fecha_hora DESC, a.auditoria_id DESC;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/AuditoriaEquipo/procedures/usp_AuditoriaEquipo_ListarPorEquipo.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   AUDITORIA EQUIPO (solo lectura: la llena el trigger del script 10)
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_AuditoriaEquipo_ListarPorEquipo
    @equipo_id  INT,
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_AuditoriaEquipo_ListarPorEquipo
   Descripcion: Bitacora de cambios de estado de un equipo, del mas reciente al
                mas antiguo.
   Parametros:  @equipo_id, @negocio_id
   Errores:     50001 el equipo no existe en el negocio
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM renta.Equipo e
                       INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
                       WHERE e.equipo_id = @equipo_id AND c.negocio_id = @negocio_id)
            THROW 50001, 'El equipo no existe en este negocio.', 1;

        SELECT a.auditoria_id, a.equipo_id, a.estado_anterior, a.estado_nuevo, a.fecha_hora,
               a.usuario_id, u.nombre_completo AS usuario
        FROM renta.AuditoriaEquipo a
        LEFT JOIN renta.Usuario u ON u.usuario_id = a.usuario_id
        WHERE a.equipo_id = @equipo_id
        ORDER BY a.fecha_hora DESC, a.auditoria_id DESC;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/AuditoriaEquipo/procedures/usp_AuditoriaEquipo_ListarPorUsuario.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_AuditoriaEquipo_ListarPorUsuario
   Descripcion: Lista cambios de equipo atribuibles a un usuario
   Parametros: @negocio_id, @usuario_id
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_AuditoriaEquipo_ListarPorUsuario
 @negocio_id INT,@usuario_id INT
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 SELECT a.auditoria_id,a.equipo_id,e.codigo_interno,a.estado_anterior,a.estado_nuevo,a.fecha_hora
 FROM renta.AuditoriaEquipo a JOIN renta.Equipo e ON e.equipo_id=a.equipo_id
 JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id
 WHERE c.negocio_id=@negocio_id AND a.usuario_id=@usuario_id
 ORDER BY a.fecha_hora DESC,a.auditoria_id DESC;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Reportes/procedures/usp_Reporte_ClientesFrecuentes.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Reporte_ClientesFrecuentes
   Descripcion: Ordena clientes por reservas y alquiler completado
   Parametros: @negocio_id, @desde, @hasta
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Reporte_ClientesFrecuentes
 @negocio_id INT,@desde DATE=NULL,@hasta DATE=NULL
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 SELECT u.usuario_id,u.nombre_completo,COUNT(*) AS reservas,
        SUM(CASE WHEN r.estado='Completada' THEN r.monto_final ELSE 0 END) AS alquiler_completado
 FROM renta.Reserva r JOIN renta.Usuario u ON u.usuario_id=r.cliente_id
 WHERE r.negocio_id=@negocio_id AND r.estado<>'Cancelada'
  AND (@desde IS NULL OR r.fecha_reserva>=@desde) AND (@hasta IS NULL OR r.fecha_reserva<DATEADD(DAY,1,@hasta))
 GROUP BY u.usuario_id,u.nombre_completo ORDER BY reservas DESC,alquiler_completado DESC;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Reportes/procedures/usp_Reporte_IngresosPorDia.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Reporte_IngresosPorDia
   Descripcion: Agrupa los pagos completados por dia
   Parametros: @negocio_id, @desde, @hasta
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Reporte_IngresosPorDia
 @negocio_id INT,@desde DATE,@hasta DATE
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 IF @desde IS NULL OR @hasta IS NULL OR @hasta<@desde THROW 50003,'Rango de fechas invalido.',1;
 SELECT CONVERT(date,p.fecha_pago) AS fecha,COUNT(*) AS pagos,SUM(p.monto) AS ingresos
 FROM renta.Pago p JOIN renta.Reserva r ON r.reserva_id=p.reserva_id
 WHERE r.negocio_id=@negocio_id AND p.estado='Completado'
   AND p.fecha_pago>=@desde AND p.fecha_pago<DATEADD(DAY,1,@hasta)
 GROUP BY CONVERT(date,p.fecha_pago) ORDER BY fecha;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Reportes/procedures/usp_Reporte_InventarioPorCategoria.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Reporte_InventarioPorCategoria
   Descripcion: Resume el inventario y sus estados por categoria
   Parametros: @negocio_id
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Reporte_InventarioPorCategoria @negocio_id INT
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 SELECT c.categoria_id,c.nombre,COUNT(e.equipo_id) AS total,
        SUM(CASE WHEN e.estado='Disponible' THEN 1 ELSE 0 END) AS disponibles,
        SUM(CASE WHEN e.estado='Alquilado' THEN 1 ELSE 0 END) AS alquilados,
        SUM(CASE WHEN e.estado='Reservado' THEN 1 ELSE 0 END) AS reservados,
        SUM(CASE WHEN e.estado IN('Mantenimiento','Averiado','Fuera de servicio') THEN 1 ELSE 0 END) AS fuera_operacion
 FROM renta.CategoriaEquipo c LEFT JOIN renta.Equipo e ON e.categoria_id=c.categoria_id
 WHERE c.negocio_id=@negocio_id GROUP BY c.categoria_id,c.nombre ORDER BY c.nombre;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Reportes/procedures/usp_Reporte_MantenimientoCostos.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Reporte_MantenimientoCostos
   Descripcion: Agrupa trabajos y costos de mantenimiento
   Parametros: @negocio_id, @desde, @hasta
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Reporte_MantenimientoCostos
 @negocio_id INT,@desde DATE=NULL,@hasta DATE=NULL
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 SELECT m.tipo,COUNT(*) AS trabajos,SUM(m.costo) AS costo_total
 FROM renta.Mantenimiento m JOIN renta.Equipo e ON e.equipo_id=m.equipo_id
 JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id
 WHERE c.negocio_id=@negocio_id AND (@desde IS NULL OR m.fecha_inicio>=@desde)
  AND (@hasta IS NULL OR m.fecha_inicio<=@hasta)
 GROUP BY m.tipo ORDER BY m.tipo;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Reportes/procedures/usp_Reporte_OcupacionEquipo.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Reporte_OcupacionEquipo
   Descripcion: Calcula minutos reservados por equipo en un rango
   Parametros: @negocio_id, @desde, @hasta
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Reporte_OcupacionEquipo
 @negocio_id INT,@desde DATETIME,@hasta DATETIME
AS BEGIN SET NOCOUNT ON; BEGIN TRY
 IF @desde IS NULL OR @hasta<=@desde THROW 50003,'Rango de fechas invalido.',1;
 SELECT e.equipo_id,e.codigo_interno,c.nombre AS categoria,
        COUNT(DISTINCT r.reserva_id) AS reservas_en_rango,
        SUM(CASE WHEN r.reserva_id IS NULL THEN 0 ELSE DATEDIFF(MINUTE,
             CASE WHEN r.fecha_inicio<@desde THEN @desde ELSE r.fecha_inicio END,
             CASE WHEN r.fecha_fin>@hasta THEN @hasta ELSE r.fecha_fin END) END) AS minutos_reservados
 FROM renta.Equipo e JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id
 LEFT JOIN renta.DetalleReserva d ON d.equipo_id=e.equipo_id
 LEFT JOIN renta.Reserva r ON r.reserva_id=d.reserva_id AND r.estado IN('Pendiente','Confirmada','En curso')
  AND r.fecha_inicio<@hasta AND r.fecha_fin>@desde
 WHERE c.negocio_id=@negocio_id GROUP BY e.equipo_id,e.codigo_interno,c.nombre
 ORDER BY minutos_reservados DESC,e.codigo_interno;
END TRY BEGIN CATCH THROW; END CATCH END
GO
GO

/* >>>>> 03_procedures/Mantenimiento/transactions/usp_Mantenimiento_Crear.sql */
USE RentaTicaDB;
GO

/* ############################################################################
   MANTENIMIENTO
   Crear y Finalizar son transacciones explicitas: cambian dos tablas
   (Mantenimiento y Equipo) y deben quedar las dos o ninguna.
   ############################################################################ */

CREATE OR ALTER PROCEDURE renta.usp_Mantenimiento_Crear
    @negocio_id       INT,
    @equipo_id        INT,
    @operador_id      INT,
    @tipo             VARCHAR(20),
    @descripcion      VARCHAR(300) = NULL,
    @costo            DECIMAL(10,2) = 0,
    @fecha_inicio     DATE = NULL,
    @mantenimiento_id INT OUTPUT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Mantenimiento_Crear
   Descripcion: TRANSACCION. Registra un mantenimiento y pasa el equipo a
                estado Mantenimiento. Solo procede si el equipo esta
                Disponible o Averiado (no si esta reservado o alquilado).
                Bloquea la fila del equipo (UPDLOCK) para que dos operadores
                no lo manden a mantenimiento a la vez.
   Parametros:  @negocio_id, @equipo_id, @operador_id (quien registra), @tipo
                ('Preventivo'/'Correctivo'), @descripcion, @costo,
                @fecha_inicio (NULL = hoy), @mantenimiento_id (salida)
   Errores:     50003 datos invalidos; 50001 equipo u operador inexistente en
                el negocio; 50004 estado del equipo no permite mantenimiento
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF @tipo IS NULL OR @tipo NOT IN ('Preventivo', 'Correctivo')
            THROW 50003, 'El tipo debe ser Preventivo o Correctivo.', 1;
        IF @costo IS NULL OR @costo < 0
            THROW 50003, 'El costo no puede ser negativo.', 1;
        IF NOT EXISTS (SELECT 1 FROM renta.Usuario u JOIN renta.Rol r ON r.rol_id=u.rol_id
            JOIN renta.Negocio n ON n.negocio_id=u.negocio_id
            WHERE u.usuario_id=@operador_id AND u.negocio_id=@negocio_id AND r.nombre IN ('Administrador','Operador') AND n.estado='Activo')
            THROW 50001, 'El operador no pertenece a este negocio.', 1;

        SET @fecha_inicio = ISNULL(@fecha_inicio, CAST(GETDATE() AS DATE));

        BEGIN TRANSACTION;

        DECLARE @estado_actual VARCHAR(20);

        SELECT @estado_actual = e.estado
        FROM renta.Equipo e WITH (UPDLOCK, ROWLOCK)
        INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
        WHERE e.equipo_id = @equipo_id AND c.negocio_id = @negocio_id;

        IF @estado_actual IS NULL
            THROW 50001, 'El equipo no existe en este negocio.', 1;
        IF EXISTS(SELECT 1 FROM renta.Mantenimiento WITH(UPDLOCK,HOLDLOCK) WHERE equipo_id=@equipo_id AND fecha_fin IS NULL)
            THROW 50004, 'El equipo ya tiene un mantenimiento abierto.', 1;
        IF EXISTS(SELECT 1 FROM renta.DetalleReserva WITH(HOLDLOCK) WHERE equipo_id=@equipo_id AND fecha_hora_entrega IS NOT NULL AND fecha_hora_devolucion IS NULL)
            THROW 50004, 'El equipo sigue pendiente de devolucion en un alquiler.', 1;
        IF @estado_actual NOT IN ('Disponible', 'Averiado')
            THROW 50004, 'Solo se puede enviar a mantenimiento un equipo Disponible o Averiado.', 1;

        INSERT INTO renta.Mantenimiento (equipo_id, operador_id, tipo, descripcion, costo, fecha_inicio)
        VALUES (@equipo_id, @operador_id, @tipo, @descripcion, @costo, @fecha_inicio);

        SET @mantenimiento_id = SCOPE_IDENTITY();

        EXEC sp_set_session_context @key = N'usuario_actual', @value = @operador_id;

        UPDATE renta.Equipo SET estado = 'Mantenimiento' WHERE equipo_id = @equipo_id;
        EXEC sys.sp_set_session_context @key = N'usuario_actual', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        EXEC sys.sp_set_session_context @key = N'usuario_actual', @value = NULL;
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Mantenimiento/transactions/usp_Mantenimiento_Finalizar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Mantenimiento_Finalizar
    @mantenimiento_id INT,
    @negocio_id       INT,
    @fecha_fin        DATE = NULL,
    @costo            DECIMAL(10,2) = NULL,
    @estado_equipo    VARCHAR(20) = 'Disponible',
    @usuario_id       INT = NULL
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Mantenimiento_Finalizar
   Descripcion: TRANSACCION. Cierra un mantenimiento abierto (fecha_fin, costo
                final opcional) y deja el equipo en el estado indicado.
   Parametros:  @mantenimiento_id, @negocio_id, @fecha_fin (NULL = hoy),
                @costo (NULL = conserva el actual), @estado_equipo
                ('Disponible', 'Averiado' o 'Fuera de servicio'), @usuario_id
   Errores:     50003 datos invalidos; 50001 no existe en el negocio;
                50004 el mantenimiento ya estaba finalizado
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF @estado_equipo IS NULL OR @estado_equipo NOT IN ('Disponible', 'Averiado', 'Fuera de servicio')
            THROW 50003, 'El equipo debe quedar Disponible, Averiado o Fuera de servicio.', 1;
        IF @costo IS NOT NULL AND @costo < 0
            THROW 50003, 'El costo no puede ser negativo.', 1;

        IF NOT EXISTS(SELECT 1 FROM renta.Usuario u JOIN renta.Rol r ON r.rol_id=u.rol_id
            JOIN renta.Negocio n ON n.negocio_id=u.negocio_id
            WHERE u.usuario_id=@usuario_id AND u.negocio_id=@negocio_id AND r.nombre IN ('Administrador','Operador') AND n.estado='Activo')
            THROW 50004,'El usuario no puede finalizar mantenimientos de este negocio.',1;
        BEGIN TRANSACTION;
        -- Same lock order as creation: equipment, then maintenance.
        DECLARE @equipo_bloqueado INT;
        SELECT @equipo_bloqueado=e.equipo_id FROM renta.Equipo e WITH(UPDLOCK,HOLDLOCK)
        JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id
        WHERE c.negocio_id=@negocio_id AND e.equipo_id=(SELECT equipo_id FROM renta.Mantenimiento WHERE mantenimiento_id=@mantenimiento_id);
        IF @equipo_bloqueado IS NULL THROW 50001,'El mantenimiento no existe en este negocio.',1;

        DECLARE @equipo_id INT, @fecha_inicio DATE, @fecha_fin_actual DATE;

        SELECT @equipo_id = m.equipo_id, @fecha_inicio = m.fecha_inicio, @fecha_fin_actual = m.fecha_fin
        FROM renta.Mantenimiento m WITH (UPDLOCK, ROWLOCK)
        INNER JOIN renta.Equipo e ON e.equipo_id = m.equipo_id
        INNER JOIN renta.CategoriaEquipo c ON c.categoria_id = e.categoria_id
        WHERE m.mantenimiento_id = @mantenimiento_id AND c.negocio_id = @negocio_id;

        IF @equipo_id IS NULL
            THROW 50001, 'El mantenimiento no existe en este negocio.', 1;
        IF @fecha_fin_actual IS NOT NULL
            THROW 50004, 'El mantenimiento ya fue finalizado.', 1;

        SET @fecha_fin = ISNULL(@fecha_fin, CAST(GETDATE() AS DATE));
        IF @fecha_fin < @fecha_inicio
            THROW 50003, 'La fecha de fin no puede ser anterior a la de inicio.', 1;

        IF EXISTS(SELECT 1 FROM renta.Mantenimiento WITH(HOLDLOCK) WHERE equipo_id=@equipo_id AND mantenimiento_id<>@mantenimiento_id AND fecha_fin IS NULL)
            THROW 50004,'Existe otro mantenimiento abierto para este equipo.',1;
        IF EXISTS(SELECT 1 FROM renta.DetalleReserva WITH(HOLDLOCK) WHERE equipo_id=@equipo_id AND fecha_hora_entrega IS NOT NULL AND fecha_hora_devolucion IS NULL)
            THROW 50004,'El equipo sigue pendiente de devolucion en un alquiler.',1;
        IF @estado_equipo='Disponible' AND EXISTS(
            SELECT 1 FROM renta.DetalleReserva d WITH(HOLDLOCK) JOIN renta.Reserva r WITH(HOLDLOCK) ON r.reserva_id=d.reserva_id
            WHERE d.equipo_id=@equipo_id AND d.fecha_hora_devolucion IS NULL AND r.estado IN ('Pendiente','Confirmada','En curso'))
            SET @estado_equipo='Reservado';
        UPDATE renta.Mantenimiento
        SET fecha_fin = @fecha_fin, costo = ISNULL(@costo, costo)
        WHERE mantenimiento_id = @mantenimiento_id;

        EXEC sp_set_session_context @key = N'usuario_actual', @value = @usuario_id;

        UPDATE renta.Equipo SET estado = @estado_equipo WHERE equipo_id = @equipo_id;
        EXEC sys.sp_set_session_context @key = N'usuario_actual', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        EXEC sys.sp_set_session_context @key = N'usuario_actual', @value = NULL;
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Reserva/transactions/usp_Reserva_Crear.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Reserva_Crear
   Descripcion: Crea una reserva con uno o mas equipos disponibles y calcula
                el precio desde las tarifas vigentes. La operacion es atomica.
   Parametros: negocio, cliente, operador opcional, tipo, rango, equipos JSON,
               reserva_id OUTPUT.
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Reserva_Crear
    @negocio_id INT, @cliente_id INT, @operador_id INT = NULL,
    @tipo_reserva VARCHAR(20), @fecha_inicio DATETIME, @fecha_fin DATETIME,
    @equipos_json NVARCHAR(MAX), @reserva_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        -- El reloj de SQL Server es la fuente de verdad para una atencion inmediata.
        -- Asi no depende del reloj ni de la zona horaria del cliente/API.
        IF @tipo_reserva='Walk-in' SET @fecha_inicio=GETDATE();
        IF @tipo_reserva IS NULL OR @tipo_reserva NOT IN ('Anticipada','Walk-in') OR @fecha_inicio IS NULL
           OR @fecha_fin IS NULL OR @fecha_fin <= @fecha_inicio
           OR ISJSON(@equipos_json) <> 1 OR LEFT(LTRIM(@equipos_json),1) <> '['
            THROW 50003, 'Tipo, fechas o lista JSON de equipos invalida.', 1;
        IF @tipo_reserva='Walk-in' AND @operador_id IS NULL
            THROW 50003, 'Una reserva Walk-in requiere el operador que atiende.', 1;
        IF NOT EXISTS (SELECT 1 FROM renta.Usuario u JOIN renta.Rol r ON r.rol_id=u.rol_id
                       WHERE u.usuario_id=@cliente_id AND r.nombre='Cliente' AND u.negocio_id IS NULL)
            THROW 50003, 'El usuario indicado no es un cliente valido.', 1;
        IF @operador_id IS NOT NULL AND NOT EXISTS
           (SELECT 1 FROM renta.Usuario u JOIN renta.Rol r ON r.rol_id=u.rol_id
            WHERE u.usuario_id=@operador_id AND u.negocio_id=@negocio_id AND r.nombre='Operador')
            THROW 50001, 'El operador no pertenece al negocio.', 1;
        IF NOT EXISTS (SELECT 1 FROM renta.Negocio WHERE negocio_id=@negocio_id AND estado='Activo')
            THROW 50004, 'El negocio no existe o esta suspendido.', 1;

        DECLARE @equipos_json_ids TABLE(equipo_id INT NULL);
        INSERT INTO @equipos_json_ids(equipo_id)
        SELECT TRY_CONVERT(INT,[value]) FROM OPENJSON(@equipos_json);
        IF NOT EXISTS (SELECT 1 FROM @equipos_json_ids)
            THROW 50003, 'Debe incluir al menos un equipo.', 1;
        IF EXISTS (SELECT 1 FROM @equipos_json_ids WHERE equipo_id IS NULL OR equipo_id<=0)
            THROW 50003, 'La lista contiene un identificador de equipo invalido.', 1;
        IF EXISTS (SELECT equipo_id FROM @equipos_json_ids GROUP BY equipo_id HAVING COUNT(*)>1)
            THROW 50003, 'La lista contiene equipos duplicados.', 1;
        DECLARE @equipos TABLE(equipo_id INT PRIMARY KEY);
        INSERT INTO @equipos(equipo_id) SELECT equipo_id FROM @equipos_json_ids;

        BEGIN TRANSACTION;
        IF (SELECT COUNT(*) FROM renta.Equipo e WITH (UPDLOCK,HOLDLOCK)
            JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id
            JOIN @equipos x ON x.equipo_id=e.equipo_id WHERE c.negocio_id=@negocio_id)
           <> (SELECT COUNT(*) FROM @equipos)
            THROW 50001, 'Uno o mas equipos no existen en el negocio.', 1;
        IF EXISTS (
            SELECT 1 FROM @equipos x JOIN renta.Equipo e ON e.equipo_id=x.equipo_id
            JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id
            WHERE e.estado IN ('Averiado','Mantenimiento','Fuera de servicio')
               OR EXISTS (SELECT 1 FROM renta.DetalleReserva d JOIN renta.Reserva r ON r.reserva_id=d.reserva_id
                          WHERE d.equipo_id=e.equipo_id AND d.fecha_hora_devolucion IS NULL
                            AND r.estado IN ('Pendiente','Confirmada','En curso')
                            AND r.fecha_inicio < @fecha_fin AND r.fecha_fin > @fecha_inicio))
            THROW 50004, 'Uno o mas equipos no estan disponibles en ese rango.', 1;

        DECLARE @estado VARCHAR(20)=CASE WHEN @tipo_reserva='Walk-in' THEN 'En curso' ELSE 'Pendiente' END;
        INSERT INTO renta.Reserva(negocio_id,cliente_id,operador_id,tipo_reserva,fecha_inicio,fecha_fin,estado,monto_final)
        VALUES(@negocio_id,@cliente_id,@operador_id,@tipo_reserva,@fecha_inicio,@fecha_fin,@estado,0);
        SET @reserva_id=CONVERT(INT,SCOPE_IDENTITY());
        INSERT INTO renta.DetalleReserva(reserva_id,equipo_id,tarifa_aplicada,fecha_hora_entrega)
        SELECT @reserva_id,e.equipo_id,
               renta.fn_CalcularMontoAlquiler(c.tarifa_hora,c.tarifa_dia,@fecha_inicio,@fecha_fin),
               CASE WHEN @tipo_reserva='Walk-in' THEN GETDATE() END
        FROM @equipos x JOIN renta.Equipo e ON e.equipo_id=x.equipo_id
        JOIN renta.CategoriaEquipo c ON c.categoria_id=e.categoria_id;
        UPDATE r SET monto_final=(SELECT SUM(d.tarifa_aplicada) FROM renta.DetalleReserva d WHERE d.reserva_id=@reserva_id)
        FROM renta.Reserva r WHERE r.reserva_id=@reserva_id;
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=@operador_id;
        UPDATE e SET estado=CASE WHEN @tipo_reserva='Walk-in' THEN 'Alquilado' ELSE 'Reservado' END
        FROM renta.Equipo e JOIN @equipos x ON x.equipo_id=e.equipo_id;
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=NULL;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=NULL;
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Reserva/transactions/usp_Reserva_Eliminar.sql */
USE RentaTicaDB;
GO

CREATE OR ALTER PROCEDURE renta.usp_Reserva_Eliminar
    @reserva_id INT,
    @negocio_id INT
AS
/* ----------------------------------------------------------------------------
   Nombre:      usp_Reserva_Eliminar
   Descripcion: TRANSACCION. Elimina una reserva CANCELADA que nunca tuvo pagos
                ni deposito, junto con su detalle. Toca dos tablas, por eso
                es atomica: o se borran ambas o ninguna.
   Parametros:  @reserva_id, @negocio_id
   Errores:     50001 no existe en el negocio; 50004 no esta cancelada;
                50002 tiene pagos o deposito
   Autor:       <integrante>        Fecha: 2026-10-19
---------------------------------------------------------------------------- */
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @estado VARCHAR(20) =
            (SELECT estado FROM renta.Reserva WHERE reserva_id = @reserva_id AND negocio_id = @negocio_id);

        IF @estado IS NULL
            THROW 50001, 'La reserva no existe en este negocio.', 1;
        IF @estado <> 'Cancelada'
            THROW 50004, 'Solo se pueden eliminar reservas canceladas.', 1;
        IF EXISTS (SELECT 1 FROM renta.Pago     WHERE reserva_id = @reserva_id)
           OR EXISTS (SELECT 1 FROM renta.Deposito WHERE reserva_id = @reserva_id)
            THROW 50002, 'La reserva tiene pagos o deposito registrados y debe conservarse.', 1;

        BEGIN TRANSACTION;

        DELETE FROM renta.DetalleReserva WHERE reserva_id = @reserva_id;
        DELETE FROM renta.Reserva        WHERE reserva_id = @reserva_id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Reserva/transactions/usp_Reserva_Entregar.sql */
USE RentaTicaDB;
GO
/* Entrega completa de una anticipada. Pagos y deposito son independientes.
   Los IDs de equipos se leen de la reserva, nunca del cliente HTTP. */
CREATE OR ALTER PROCEDURE renta.usp_Reserva_Entregar
    @reserva_id INT, @negocio_id INT, @usuario_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @estado VARCHAR(20), @tipo VARCHAR(20), @inicio DATETIME, @fin DATETIME,
                @total DECIMAL(10,2), @pagado DECIMAL(38,2), @ahora DATETIME;
        SELECT @estado=estado,@tipo=tipo_reserva,@inicio=fecha_inicio,@fin=fecha_fin,@total=monto_final
        FROM renta.Reserva WITH(UPDLOCK,HOLDLOCK)
        WHERE reserva_id=@reserva_id AND negocio_id=@negocio_id;
        IF @estado IS NULL THROW 50001,'La reserva no existe en este negocio.',1;
        IF NOT EXISTS(SELECT 1 FROM renta.Usuario u JOIN renta.Rol r ON r.rol_id=u.rol_id
            WHERE u.usuario_id=@usuario_id AND u.negocio_id=@negocio_id AND r.nombre IN ('Administrador','Operador'))
            THROW 50004,'El usuario no puede entregar equipos de este negocio.',1;
        IF NOT EXISTS(SELECT 1 FROM renta.Negocio WHERE negocio_id=@negocio_id AND estado='Activo')
            THROW 50004,'El negocio no esta activo.',1;
        IF @tipo<>'Anticipada' OR @estado<>'Confirmada'
            THROW 50004,'La entrega requiere una reserva anticipada Confirmada.',1;
        SELECT @pagado=ISNULL(SUM(monto),0) FROM renta.Pago WITH(HOLDLOCK)
        WHERE reserva_id=@reserva_id AND estado='Completado';
        IF @total-@pagado<>0 THROW 50004,'Debe completar el pago del alquiler antes de entregar. La garantia no cuenta como abono.',1;

        DECLARE @detalles TABLE(detalle_id INT PRIMARY KEY,equipo_id INT,
            entrega DATETIME,devolucion DATETIME);
        INSERT INTO @detalles
        SELECT detalle_id,equipo_id,fecha_hora_entrega,fecha_hora_devolucion
        FROM renta.DetalleReserva WITH(UPDLOCK,HOLDLOCK) WHERE reserva_id=@reserva_id;
        IF NOT EXISTS(SELECT 1 FROM @detalles)
            THROW 50004,'La reserva no tiene equipos asignados.',1;
        IF EXISTS(SELECT 1 FROM @detalles WHERE entrega IS NOT NULL OR devolucion IS NOT NULL)
            THROW 50004,'La reserva contiene equipos ya entregados o devueltos.',1;
        DECLARE @equipos TABLE(equipo_id INT PRIMARY KEY,estado VARCHAR(20),negocio_id INT);
        INSERT INTO @equipos
        SELECT e.equipo_id,e.estado,c.negocio_id
        FROM renta.Equipo e WITH(UPDLOCK,HOLDLOCK)
        JOIN renta.CategoriaEquipo c WITH(HOLDLOCK) ON c.categoria_id=e.categoria_id
        WHERE e.equipo_id IN (SELECT equipo_id FROM @detalles);
        IF (SELECT COUNT(*) FROM @equipos)<>(SELECT COUNT(*) FROM @detalles)
           OR EXISTS(SELECT 1 FROM @equipos WHERE negocio_id<>@negocio_id)
            THROW 50004,'La asignacion de equipos de la reserva no es valida para este negocio.',1;
        IF EXISTS(SELECT 1 FROM @equipos WHERE estado NOT IN ('Disponible','Reservado'))
            THROW 50004,'Uno o mas equipos no estan en condiciones de salir.',1;
        IF EXISTS(SELECT 1 FROM renta.Mantenimiento m WITH(HOLDLOCK)
            JOIN @equipos e ON e.equipo_id=m.equipo_id WHERE m.fecha_fin IS NULL)
            THROW 50004,'Uno o mas equipos tienen mantenimiento abierto.',1;
        IF EXISTS(SELECT 1 FROM renta.DetalleReserva d WITH(HOLDLOCK)
            JOIN @equipos e ON e.equipo_id=d.equipo_id
            WHERE d.reserva_id<>@reserva_id AND d.fecha_hora_entrega IS NOT NULL AND d.fecha_hora_devolucion IS NULL)
            THROW 50004,'Un equipo sigue pendiente de devolucion en otro alquiler.',1;
        -- Read SQL time after acquiring locks: a wait must not extend the allowed window.
        SET @ahora=GETDATE();
        IF @ahora<@inicio OR @ahora>=@fin
            THROW 50004,'La entrega se permite desde el inicio previsto y antes del fin de la reserva.',1;
        UPDATE d SET fecha_hora_entrega=@ahora
        FROM renta.DetalleReserva d JOIN @detalles x ON x.detalle_id=d.detalle_id
        WHERE d.reserva_id=@reserva_id;
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=@usuario_id;
        UPDATE e SET estado='Alquilado' FROM renta.Equipo e JOIN @equipos x ON x.equipo_id=e.equipo_id;
        UPDATE renta.Reserva SET estado='En curso' WHERE reserva_id=@reserva_id AND negocio_id=@negocio_id;
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=NULL;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=NULL;
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 03_procedures/Reserva/transactions/usp_Reserva_Modificar.sql */
USE RentaTicaDB;
GO
/* Shared preview/commit calculation. Preview never writes. Confirmation binds to a
   fingerprint of the current reservation, payments and calculated proposal. */
CREATE OR ALTER PROCEDURE renta.usp_Reserva_Modificar
 @reserva_id INT,@negocio_id INT,@usuario_id INT,
 @fecha_inicio DATETIME,@fecha_fin DATETIME,@equipos_json NVARCHAR(MAX),
 @confirmar BIT=0,@version_esperada VARCHAR(64)=NULL
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @fecha_inicio IS NULL OR @fecha_fin IS NULL OR @fecha_fin<=@fecha_inicio
     OR ISJSON(@equipos_json)<>1 OR LEFT(LTRIM(@equipos_json),1)<>'['
   THROW 50003,'Indique fechas validas y una lista de equipos.',1;
  DECLARE @ids TABLE(id INT);
  INSERT @ids SELECT TRY_CONVERT(INT,value) FROM OPENJSON(@equipos_json);
  IF NOT EXISTS(SELECT 1 FROM @ids) OR (SELECT COUNT(*) FROM @ids)>20
     OR EXISTS(SELECT 1 FROM @ids WHERE id IS NULL OR id<=0)
     OR EXISTS(SELECT id FROM @ids GROUP BY id HAVING COUNT(*)>1)
   THROW 50003,'Seleccione entre 1 y 20 equipos sin repetir.',1;
  BEGIN TRANSACTION;
  DECLARE @tipo VARCHAR(20),@estado VARCHAR(20),@inicio DATETIME,@fin DATETIME,
    @anterior DECIMAL(10,2),@nuevo DECIMAL(10,2),@pagado DECIMAL(38,2),@cambios BIT=1;
  SELECT @tipo=tipo_reserva,@estado=estado,@inicio=fecha_inicio,@fin=fecha_fin,@anterior=monto_final
  FROM renta.Reserva WITH(UPDLOCK,HOLDLOCK) WHERE reserva_id=@reserva_id AND negocio_id=@negocio_id;
  IF @tipo IS NULL THROW 50001,'La reserva no existe en este negocio.',1;
  IF @tipo<>'Anticipada' OR @estado NOT IN ('Pendiente','Confirmada')
   THROW 50004,'Solo puede modificar anticipadas Pendiente o Confirmada.',1;
  IF NOT EXISTS(SELECT 1 FROM renta.Usuario u JOIN renta.Rol r ON r.rol_id=u.rol_id
    JOIN renta.Negocio n ON n.negocio_id=u.negocio_id
    WHERE u.usuario_id=@usuario_id AND n.negocio_id=@negocio_id AND n.estado='Activo'
    AND r.nombre IN ('Administrador','Operador'))
   THROW 50004,'El empleado o negocio no puede modificar reservas.',1;
  DECLARE @original TABLE(detalle_id INT,equipo_id INT,tarifa DECIMAL(10,2),entrega DATETIME,devolucion DATETIME);
  INSERT @original SELECT detalle_id,equipo_id,tarifa_aplicada,fecha_hora_entrega,fecha_hora_devolucion
  FROM renta.DetalleReserva WITH(UPDLOCK,HOLDLOCK) WHERE reserva_id=@reserva_id;
  IF EXISTS(SELECT 1 FROM @original WHERE entrega IS NOT NULL OR devolucion IS NOT NULL)
   THROW 50004,'No puede modificar una reserva con equipos entregados.',1;
  IF @inicio=@fecha_inicio AND @fin=@fecha_fin
     AND NOT EXISTS(SELECT equipo_id FROM @original EXCEPT SELECT id FROM @ids)
     AND NOT EXISTS(SELECT id FROM @ids EXCEPT SELECT equipo_id FROM @original)
   SET @cambios=0;
  DECLARE @equipos TABLE(id INT PRIMARY KEY,codigo VARCHAR(20),estado VARCHAR(20),negocio INT,tarifa DECIMAL(10,2));
  INSERT @equipos SELECT e.equipo_id,e.codigo_interno,e.estado,c.negocio_id,
    renta.fn_CalcularMontoAlquiler(c.tarifa_hora,c.tarifa_dia,@fecha_inicio,@fecha_fin)
  FROM renta.Equipo e WITH(UPDLOCK,HOLDLOCK) JOIN renta.CategoriaEquipo c WITH(HOLDLOCK) ON c.categoria_id=e.categoria_id
  WHERE e.equipo_id IN (SELECT id FROM @ids UNION SELECT equipo_id FROM @original);
  IF (SELECT COUNT(*) FROM @equipos e JOIN @ids i ON i.id=e.id WHERE e.negocio=@negocio_id)<>(SELECT COUNT(*) FROM @ids)
   THROW 50001,'Un equipo seleccionado no pertenece a este negocio.',1;
  IF EXISTS(SELECT 1 FROM @equipos e JOIN @ids i ON i.id=e.id WHERE e.estado IN ('Averiado','Mantenimiento','Fuera de servicio'))
   THROW 50004,'Un equipo seleccionado no esta en condiciones de reservarse.',1;
  IF EXISTS(SELECT 1 FROM renta.Mantenimiento m WITH(HOLDLOCK) JOIN @ids i ON i.id=m.equipo_id WHERE m.fecha_fin IS NULL)
   THROW 50004,'Un equipo seleccionado tiene mantenimiento abierto.',1;
  IF EXISTS(SELECT 1 FROM renta.DetalleReserva d WITH(HOLDLOCK)
    JOIN renta.Reserva r WITH(HOLDLOCK) ON r.reserva_id=d.reserva_id JOIN @ids i ON i.id=d.equipo_id
    WHERE r.reserva_id<>@reserva_id AND d.fecha_hora_devolucion IS NULL
    AND r.estado IN ('Pendiente','Confirmada','En curso') AND r.fecha_inicio<@fecha_fin AND r.fecha_fin>@fecha_inicio)
   THROW 50004,'Un equipo ya esta reservado en ese periodo. Su propia reserva no se cuenta como conflicto.',1;
  SELECT @pagado=ISNULL(SUM(monto),0) FROM renta.Pago WITH(HOLDLOCK) WHERE reserva_id=@reserva_id AND estado='Completado';
  IF @cambios=0 SET @nuevo=@anterior;
  ELSE SELECT @nuevo=SUM(CONVERT(DECIMAL(38,2),e.tarifa)) FROM @equipos e JOIN @ids i ON i.id=e.id;
  IF @nuevo<@pagado THROW 50004,'El nuevo total es menor que los abonos. No se admiten cambios que requieran reembolso.',1;
  DECLARE @version VARCHAR(64),@contenido NVARCHAR(MAX);
  SET @contenido=(SELECT @inicio inicio_original,@fin fin_original,@estado estado,@anterior total_anterior,
    @fecha_inicio inicio_nuevo,@fecha_fin fin_nuevo,@nuevo total_nuevo,@pagado abonos,
    (SELECT detalle_id,equipo_id,tarifa FROM @original ORDER BY detalle_id FOR JSON PATH) originales,
    (SELECT e.id,e.codigo,CASE WHEN @cambios=0 THEN o.tarifa ELSE e.tarifa END tarifa
      FROM @equipos e JOIN @ids i ON i.id=e.id LEFT JOIN @original o ON o.equipo_id=e.id ORDER BY e.id FOR JSON PATH) propuestos
    FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
  SET @version=CONVERT(VARCHAR(64),HASHBYTES('SHA2_256',@contenido),2);
  IF GETDATE()>=@inicio OR GETDATE()>=@fecha_inicio
   THROW 50004,'Debe modificar antes del inicio original y el nuevo inicio debe seguir siendo futuro.',1;
  IF @confirmar=1 AND (@version_esperada IS NULL OR @version_esperada<>@version)
   THROW 50002,'La reserva, el precio o los abonos cambiaron. Revise el resumen y confirme otra vez.',1;
  IF @confirmar=1 AND @cambios=1
  BEGIN
   DELETE d FROM renta.DetalleReserva d WHERE d.reserva_id=@reserva_id AND NOT EXISTS(SELECT 1 FROM @ids i WHERE i.id=d.equipo_id);
   UPDATE d SET tarifa_aplicada=e.tarifa FROM renta.DetalleReserva d JOIN @equipos e ON e.id=d.equipo_id WHERE d.reserva_id=@reserva_id;
   INSERT renta.DetalleReserva(reserva_id,equipo_id,tarifa_aplicada)
   SELECT @reserva_id,e.id,e.tarifa FROM @equipos e JOIN @ids i ON i.id=e.id
   WHERE NOT EXISTS(SELECT 1 FROM renta.DetalleReserva d WHERE d.reserva_id=@reserva_id AND d.equipo_id=e.id);
   UPDATE renta.Reserva SET fecha_inicio=@fecha_inicio,fecha_fin=@fecha_fin,monto_final=@nuevo,
    estado=CASE WHEN @nuevo-@pagado=0 THEN 'Confirmada' ELSE 'Pendiente' END WHERE reserva_id=@reserva_id;
   EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=@usuario_id;
   -- Reconcile old and new units without freeing equipment in another rental.
   UPDATE e SET estado=CASE
     WHEN EXISTS(SELECT 1 FROM renta.DetalleReserva d WHERE d.equipo_id=e.equipo_id AND d.fecha_hora_entrega IS NOT NULL AND d.fecha_hora_devolucion IS NULL) THEN 'Alquilado'
     WHEN EXISTS(SELECT 1 FROM renta.DetalleReserva d JOIN renta.Reserva r ON r.reserva_id=d.reserva_id
       WHERE d.equipo_id=e.equipo_id AND d.fecha_hora_devolucion IS NULL AND r.estado IN ('Pendiente','Confirmada','En curso')) THEN 'Reservado'
     ELSE 'Disponible' END
   FROM renta.Equipo e JOIN @equipos x ON x.id=e.equipo_id
   WHERE e.estado IN ('Disponible','Reservado','Alquilado');
   EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=NULL;
  END
  COMMIT;
  SELECT @anterior total_anterior,@nuevo total_nuevo,@pagado abonos,@nuevo-@pagado saldo,
    @cambios cambios,@version version,@fecha_inicio fecha_inicio,@fecha_fin fecha_fin;
  SELECT e.id equipo_id,e.codigo codigo_interno,CASE WHEN @cambios=0 THEN o.tarifa ELSE e.tarifa END tarifa
   FROM @equipos e JOIN @ids i ON i.id=e.id LEFT JOIN @original o ON o.equipo_id=e.id ORDER BY e.id;
 END TRY
 BEGIN CATCH
  EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=NULL;
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH
END
GO
GO

/* >>>>> 03_procedures/Pago/transactions/usp_Pago_Registrar.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Pago_Registrar
   Descripcion: Registra un abono y confirma la reserva cuando queda pagada.
   Parametros: reserva_id, negocio_id, metodo_pago_id, monto, pago_id OUTPUT.
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Pago_Registrar
    @reserva_id INT,@negocio_id INT,@metodo_pago_id INT,@monto DECIMAL(10,2),@pago_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF @monto IS NULL OR @monto<=0 THROW 50003,'El monto debe ser mayor que cero.',1;
        BEGIN TRANSACTION;
        DECLARE @total DECIMAL(10,2),@pagado DECIMAL(10,2),@estado VARCHAR(20);
        SELECT @total=monto_final,@estado=estado FROM renta.Reserva WITH(UPDLOCK,HOLDLOCK)
        WHERE reserva_id=@reserva_id AND negocio_id=@negocio_id;
        IF @total IS NULL THROW 50001,'La reserva no existe en el negocio.',1;
        IF @estado='Cancelada' THROW 50004,'No se puede cobrar una reserva cancelada.',1;
        IF NOT EXISTS(SELECT 1 FROM renta.MetodoPago WHERE metodo_pago_id=@metodo_pago_id)
            THROW 50003,'El metodo de pago no existe.',1;
        SELECT @pagado=ISNULL(SUM(monto),0) FROM renta.Pago WHERE reserva_id=@reserva_id AND estado='Completado';
        IF @pagado+@monto>@total THROW 50004,'El pago supera el saldo pendiente.',1;
        INSERT INTO renta.Pago(reserva_id,metodo_pago_id,monto) VALUES(@reserva_id,@metodo_pago_id,@monto);
        SET @pago_id=CONVERT(INT,SCOPE_IDENTITY());
        IF @pagado+@monto=@total AND @estado='Pendiente'
            UPDATE renta.Reserva SET estado='Confirmada' WHERE reserva_id=@reserva_id;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION; THROW; END CATCH
END
GO
GO

/* >>>>> 03_procedures/Equipo/transactions/usp_Equipo_Devolver.sql */
USE RentaTicaDB;
GO

/* Nombre: usp_Equipo_Devolver
   Descripcion: Registra la devolucion de un detalle, actualiza el equipo,
                cierra la reserva al devolver todos sus equipos y liquida la
                garantia en la ultima devolucion cuando existe.
   Parametros: detalle_id, negocio_id, estado de devolucion, montos del deposito,
               usuario_id opcional.
   Autor: equipo RentaTica  Fecha: 2026-10-19 */
CREATE OR ALTER PROCEDURE renta.usp_Equipo_Devolver
    @detalle_id INT,@negocio_id INT,@estado_devolucion VARCHAR(20),
    @monto_devuelto DECIMAL(10,2)=NULL,@monto_retencion DECIMAL(10,2)=NULL,@usuario_id INT=NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF @estado_devolucion IS NULL OR @estado_devolucion NOT IN ('Bueno','Averiado','Perdido')
            THROW 50003,'Estado de devolucion invalido.',1;
        BEGIN TRANSACTION;
        DECLARE @reserva_id INT,@equipo_id INT,@devuelta DATETIME,@entrega DATETIME,@estado VARCHAR(20);
        -- Serialize returns for the same reservation before locking individual details.
        SELECT @reserva_id=r.reserva_id,@estado=r.estado
        FROM renta.Reserva r WITH(UPDLOCK,HOLDLOCK)
        WHERE r.negocio_id=@negocio_id AND r.reserva_id=(
            SELECT reserva_id FROM renta.DetalleReserva WHERE detalle_id=@detalle_id);
        IF @reserva_id IS NULL THROW 50001,'El detalle no existe en el negocio.',1;
        SELECT @reserva_id=d.reserva_id,@equipo_id=d.equipo_id,@devuelta=d.fecha_hora_devolucion,@entrega=d.fecha_hora_entrega
        FROM renta.DetalleReserva d WITH(UPDLOCK,HOLDLOCK)
        JOIN renta.Reserva r ON r.reserva_id=d.reserva_id
        WHERE d.detalle_id=@detalle_id AND r.negocio_id=@negocio_id;
        IF @reserva_id IS NULL THROW 50001,'El detalle no existe en el negocio.',1;
        IF @devuelta IS NOT NULL THROW 50004,'El equipo ya fue devuelto.',1;
        IF @estado<>'En curso' OR @entrega IS NULL THROW 50004,'Solo se puede devolver un equipo entregado de una reserva en curso.',1;
        UPDATE renta.DetalleReserva SET fecha_hora_devolucion=GETDATE(),estado_equipo_devolucion=@estado_devolucion
        WHERE detalle_id=@detalle_id;
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=@usuario_id;
        UPDATE renta.Equipo SET estado=CASE @estado_devolucion WHEN 'Bueno' THEN 'Disponible'
                       WHEN 'Averiado' THEN 'Averiado' ELSE 'Fuera de servicio' END
        WHERE equipo_id=@equipo_id;
        IF NOT EXISTS(SELECT 1 FROM renta.DetalleReserva WHERE reserva_id=@reserva_id AND fecha_hora_devolucion IS NULL)
        BEGIN
            UPDATE renta.Reserva SET estado='Completada' WHERE reserva_id=@reserva_id;
            IF EXISTS(SELECT 1 FROM renta.Deposito WHERE reserva_id=@reserva_id AND fecha_devolucion IS NULL)
            BEGIN
                IF @monto_devuelto IS NULL OR @monto_retencion IS NULL OR @monto_devuelto<0 OR @monto_retencion<0
                    THROW 50003,'Indique montos validos para liquidar el deposito.',1;
                IF NOT EXISTS(SELECT 1 FROM renta.Deposito WHERE reserva_id=@reserva_id
                              AND monto_cobrado=@monto_devuelto+@monto_retencion AND fecha_devolucion IS NULL)
                    THROW 50003,'La devolucion y retencion deben sumar el deposito cobrado.',1;
                UPDATE renta.Deposito SET monto_devuelto=@monto_devuelto,monto_retencion=@monto_retencion,
                       fecha_devolucion=GETDATE() WHERE reserva_id=@reserva_id AND fecha_devolucion IS NULL;
            END
        END
        ELSE IF @monto_devuelto IS NOT NULL OR @monto_retencion IS NOT NULL
            THROW 50004,'La garantia se liquida con la ultima devolucion.',1;
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=NULL;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        EXEC sys.sp_set_session_context @key=N'usuario_actual',@value=NULL;
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO
GO

/* >>>>> 04_triggers/Usuario/trg_Usuario_ValidarNegocio.sql */
USE RentaTicaDB;
GO

/* Nombre: trg_Usuario_ValidarNegocio
   Descripcion: Aplica la regla de pertenencia a negocio segun el rol.
   Evento: INSERT, UPDATE de Usuario. Autor: equipo RentaTica. Fecha: 2026-10-19 */
CREATE OR ALTER TRIGGER renta.trg_Usuario_ValidarNegocio
ON renta.Usuario
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN renta.Rol r ON r.rol_id=i.rol_id
        WHERE (r.nombre='Cliente' AND i.negocio_id IS NOT NULL)
           OR (r.nombre<>'Cliente' AND i.negocio_id IS NULL)
    )
    BEGIN
        THROW 50003, 'Cliente debe tener negocio NULL; Administrador y Operador requieren negocio.', 1;
    END
END
GO
GO

/* >>>>> 04_triggers/Equipo/trg_Equipo_AuditarEstado.sql */
USE RentaTicaDB;
GO

/* Nombre: trg_Equipo_AuditarEstado
   Descripcion: Registra cada cambio real de estado de equipo y el usuario actual.
   Evento: UPDATE de Equipo.estado. Autor: equipo RentaTica. Fecha: 2026-10-19 */
CREATE OR ALTER TRIGGER renta.trg_Equipo_AuditarEstado
ON renta.Equipo
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(estado)
    BEGIN
        INSERT INTO renta.AuditoriaEquipo(equipo_id,usuario_id,estado_anterior,estado_nuevo)
        SELECT i.equipo_id,TRY_CONVERT(INT,SESSION_CONTEXT(N'usuario_actual')),d.estado,i.estado
        FROM inserted i
        JOIN deleted d ON d.equipo_id=i.equipo_id
        WHERE i.estado<>d.estado;
    END
END
GO
GO

/* >>>>> 06_validation/01_verificar_inventario_objetos.sql */
/* Inventario fuente del proyecto: 78 SP (incluye 8 transaccionales), 6 funciones y 2 triggers.
   Ejecutar despues de instalar los scripts de database/02_functions, 03_procedures y 04_triggers.
   Detecta nombres ausentes y objetos inesperados dentro del esquema renta.
*/
USE RentaTicaDB;
GO
SET NOCOUNT ON;
DECLARE @Esperados TABLE(tipo VARCHAR(12) NOT NULL, nombre SYSNAME NOT NULL, PRIMARY KEY(tipo,nombre));
INSERT INTO @Esperados(tipo,nombre) VALUES
    ('FUNCTION', N'fn_CalcularMontoAlquiler'),
    ('FUNCTION', N'fn_EquipoEstaDisponible'),
    ('FUNCTION', N'fn_EquiposDisponibles'),
    ('FUNCTION', N'fn_HashPassword'),
    ('FUNCTION', N'fn_RolRequiereNegocio'),
    ('FUNCTION', N'fn_VerificarPassword'),
    ('PROCEDURE', N'usp_AuditoriaEquipo_Listar'),
    ('PROCEDURE', N'usp_AuditoriaEquipo_ListarPorEquipo'),
    ('PROCEDURE', N'usp_AuditoriaEquipo_ListarPorUsuario'),
    ('PROCEDURE', N'usp_CategoriaEquipo_Crear'),
    ('PROCEDURE', N'usp_CategoriaEquipo_Eliminar'),
    ('PROCEDURE', N'usp_CategoriaEquipo_Listar'),
    ('PROCEDURE', N'usp_CategoriaEquipo_Modificar'),
    ('PROCEDURE', N'usp_CategoriaEquipo_ObtenerPorId'),
    ('PROCEDURE', N'usp_Deposito_Listar'),
    ('PROCEDURE', N'usp_Deposito_ObtenerPorReserva'),
    ('PROCEDURE', N'usp_Deposito_ResumenPendientes'),
    ('PROCEDURE', N'usp_DetalleReserva_ListarPorReserva'),
    ('PROCEDURE', N'usp_DetalleReserva_ObtenerPorId'),
    ('PROCEDURE', N'usp_Equipo_ActualizarEstado'),
    ('PROCEDURE', N'usp_Equipo_ConsultarDisponibilidad'),
    ('PROCEDURE', N'usp_Equipo_Crear'),
    ('PROCEDURE', N'usp_Equipo_Eliminar'),
    ('PROCEDURE', N'usp_Equipo_Listar'),
    ('PROCEDURE', N'usp_Equipo_ListarConMantenimientoAbierto'),
    ('PROCEDURE', N'usp_Equipo_ListarPorEstado'),
    ('PROCEDURE', N'usp_Equipo_Modificar'),
    ('PROCEDURE', N'usp_Equipo_ObtenerPorId'),
    ('PROCEDURE', N'usp_Equipo_Devolver'),
    ('PROCEDURE', N'usp_Mantenimiento_Eliminar'),
    ('PROCEDURE', N'usp_Mantenimiento_Listar'),
    ('PROCEDURE', N'usp_Mantenimiento_ListarPorEquipo'),
    ('PROCEDURE', N'usp_Mantenimiento_Modificar'),
    ('PROCEDURE', N'usp_Mantenimiento_ObtenerPorId'),
    ('PROCEDURE', N'usp_Mantenimiento_Crear'),
    ('PROCEDURE', N'usp_Mantenimiento_Finalizar'),
    ('PROCEDURE', N'usp_MetodoPago_Crear'),
    ('PROCEDURE', N'usp_MetodoPago_Eliminar'),
    ('PROCEDURE', N'usp_MetodoPago_Listar'),
    ('PROCEDURE', N'usp_MetodoPago_Modificar'),
    ('PROCEDURE', N'usp_MetodoPago_ObtenerPorId'),
    ('PROCEDURE', N'usp_Negocio_CambiarEstado'),
    ('PROCEDURE', N'usp_Negocio_Crear'),
    ('PROCEDURE', N'usp_Negocio_Eliminar'),
    ('PROCEDURE', N'usp_Negocio_Listar'),
    ('PROCEDURE', N'usp_Negocio_Modificar'),
    ('PROCEDURE', N'usp_Negocio_ObtenerPorId'),
    ('PROCEDURE', N'usp_Pago_Listar'),
    ('PROCEDURE', N'usp_Pago_ListarPorCliente'),
    ('PROCEDURE', N'usp_Pago_ListarPorReserva'),
    ('PROCEDURE', N'usp_Pago_ObtenerPorId'),
    ('PROCEDURE', N'usp_Pago_ResumenPorMetodo'),
    ('PROCEDURE', N'usp_Pago_Registrar'),
    ('PROCEDURE', N'usp_Reporte_ClientesFrecuentes'),
    ('PROCEDURE', N'usp_Reporte_IngresosPorDia'),
    ('PROCEDURE', N'usp_Reporte_InventarioPorCategoria'),
    ('PROCEDURE', N'usp_Reporte_MantenimientoCostos'),
    ('PROCEDURE', N'usp_Reporte_OcupacionEquipo'),
    ('PROCEDURE', N'usp_Reserva_CantidadPorEstado'),
    ('PROCEDURE', N'usp_Reserva_DisponibilidadPorCategoria'),
    ('PROCEDURE', N'usp_Reserva_Listar'),
    ('PROCEDURE', N'usp_Reserva_ListarPorCliente'),
    ('PROCEDURE', N'usp_Reserva_ListarVencidas'),
    ('PROCEDURE', N'usp_Reserva_ObtenerPorId'),
    ('PROCEDURE', N'usp_Reserva_Proximas'),
    ('PROCEDURE', N'usp_Reserva_Crear'),
    ('PROCEDURE', N'usp_Reserva_Entregar'),
    ('PROCEDURE', N'usp_Reserva_Modificar'),
    ('PROCEDURE', N'usp_Reserva_Eliminar'),
    ('PROCEDURE', N'usp_Rol_Crear'),
    ('PROCEDURE', N'usp_Rol_Eliminar'),
    ('PROCEDURE', N'usp_Rol_Listar'),
    ('PROCEDURE', N'usp_Rol_Modificar'),
    ('PROCEDURE', N'usp_Rol_ObtenerPorId'),
    ('PROCEDURE', N'usp_Auth_ValidarCredenciales'),
    ('PROCEDURE', N'usp_Usuario_CambiarPassword'),
    ('PROCEDURE', N'usp_Usuario_CambiarRol'),
    ('PROCEDURE', N'usp_Usuario_Crear'),
    ('PROCEDURE', N'usp_Usuario_CrearEmpleado'),
    ('PROCEDURE', N'usp_Usuario_Eliminar'),
    ('PROCEDURE', N'usp_Usuario_Listar'),
    ('PROCEDURE', N'usp_Usuario_Modificar'),
    ('PROCEDURE', N'usp_Usuario_ObtenerPorId'),
    ('PROCEDURE', N'usp_Usuario_Registrar'),
    ('TRIGGER', N'trg_Equipo_AuditarEstado'),
    ('TRIGGER', N'trg_Usuario_ValidarNegocio');
DECLARE @Actuales TABLE(tipo VARCHAR(12) NOT NULL, nombre SYSNAME NOT NULL, PRIMARY KEY(tipo,nombre));
INSERT INTO @Actuales(tipo,nombre)
SELECT 'PROCEDURE', p.name FROM sys.procedures p JOIN sys.schemas s ON s.schema_id=p.schema_id WHERE s.name='renta';
INSERT INTO @Actuales(tipo,nombre)
SELECT 'FUNCTION', o.name FROM sys.objects o JOIN sys.schemas s ON s.schema_id=o.schema_id WHERE s.name='renta' AND o.type IN('FN','IF','TF');
INSERT INTO @Actuales(tipo,nombre)
SELECT 'TRIGGER', t.name FROM sys.triggers t JOIN sys.objects o ON o.object_id=t.object_id WHERE OBJECT_SCHEMA_NAME(t.object_id)='renta' AND t.parent_class=1;

SELECT tipos.tipo, ISNULL(e.total,0) AS esperados, ISNULL(a.total,0) AS encontrados
FROM (VALUES ('PROCEDURE'),('FUNCTION'),('TRIGGER')) tipos(tipo)
LEFT JOIN (SELECT tipo,COUNT(*) total FROM @Esperados GROUP BY tipo) e ON e.tipo=tipos.tipo
LEFT JOIN (SELECT tipo,COUNT(*) total FROM @Actuales GROUP BY tipo) a ON a.tipo=tipos.tipo
ORDER BY tipos.tipo;

SELECT e.tipo,e.nombre,'FALTA EN SQL SERVER' AS estado
FROM @Esperados e LEFT JOIN @Actuales a ON a.tipo=e.tipo AND a.nombre=e.nombre WHERE a.nombre IS NULL
UNION ALL
SELECT a.tipo,a.nombre,'NO ESTA EN LOS SCRIPTS' AS estado
FROM @Actuales a LEFT JOIN @Esperados e ON e.tipo=a.tipo AND e.nombre=a.nombre WHERE e.nombre IS NULL;

IF EXISTS(SELECT 1 FROM @Esperados e LEFT JOIN @Actuales a ON a.tipo=e.tipo AND a.nombre=e.nombre WHERE a.nombre IS NULL)
   OR EXISTS(SELECT 1 FROM @Actuales a LEFT JOIN @Esperados e ON e.tipo=a.tipo AND e.nombre=a.nombre WHERE e.nombre IS NULL)
    THROW 51001,'El catalogo de objetos de SQL Server no coincide con el inventario fuente.',1;
PRINT 'Inventario SQL coincide: 78 procedimientos, 6 funciones y 2 triggers.';
GO
GO
