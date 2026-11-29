/* ============================================================================
   01_crear_logins_usuarios_permisos.sql
   RentaTica - Control de acceso en SQL Server (logins, usuarios, roles, permisos)
   Universidad Latina de Costa Rica - BTI23 Bases de Datos II
   ============================================================================
   Requiere: base RentaTicaDB ya instalada (00_instalar_todo.sql).
   Re-ejecutable: no duplica logins, usuarios ni roles.

   MODELO (principio de minimo privilegio)
   --------------------------------------------------------------------------
   Login / Usuario   Rol de base de datos   Que puede hacer
   ---------------   ---------------------  ----------------------------------
   app_admin         rol_renta_admin        EXECUTE sobre TODOS los SP del
                                            esquema renta (administracion).
   app_user          rol_renta_app          EXECUTE solo sobre los 21 SP que
                                            usa el API. ES EL USUARIO DEL API.
   app_readonly      rol_renta_lectura      EXECUTE solo sobre SP de consulta
                                            (Listar, ObtenerPorId, Reportes).

   Ningun usuario tiene permisos sobre las tablas: SELECT/INSERT/UPDATE/DELETE
   estan denegados sobre el esquema renta. Los SP si pueden leer y escribir las
   tablas gracias al encadenamiento de propiedad (SP y tablas pertenecen al
   mismo dueno), asi que toda la logica pasa por los procedimientos.
   Ninguno es sysadmin, db_owner ni dbo. El API NO debe usar sa.

   CLAVES: las de abajo son SOLO para desarrollo y demostracion. Cambielas con
       ALTER LOGIN app_user WITH PASSWORD = N'<clave nueva>';
   y actualice DB_PASSWORD en backend/.env (que no se sube a Git).
   ============================================================================ */

USE master;
GO

/* ---------------------------- 1. LOGINS (servidor) ---------------------------- */
IF SUSER_ID(N'app_admin') IS NULL
    CREATE LOGIN app_admin WITH PASSWORD = N'RentaTica#Admin2026',
        DEFAULT_DATABASE = RentaTicaDB, CHECK_POLICY = ON, CHECK_EXPIRATION = OFF;
IF SUSER_ID(N'app_user') IS NULL
    CREATE LOGIN app_user WITH PASSWORD = N'RentaTica#User2026',
        DEFAULT_DATABASE = RentaTicaDB, CHECK_POLICY = ON, CHECK_EXPIRATION = OFF;
IF SUSER_ID(N'app_readonly') IS NULL
    CREATE LOGIN app_readonly WITH PASSWORD = N'RentaTica#Lectura2026',
        DEFAULT_DATABASE = RentaTicaDB, CHECK_POLICY = ON, CHECK_EXPIRATION = OFF;
GO

USE RentaTicaDB;
GO

/* ------------------------ 2. USUARIOS (base de datos) ------------------------ */
IF DATABASE_PRINCIPAL_ID(N'app_admin') IS NULL
    CREATE USER app_admin FOR LOGIN app_admin WITH DEFAULT_SCHEMA = renta;
IF DATABASE_PRINCIPAL_ID(N'app_user') IS NULL
    CREATE USER app_user FOR LOGIN app_user WITH DEFAULT_SCHEMA = renta;
IF DATABASE_PRINCIPAL_ID(N'app_readonly') IS NULL
    CREATE USER app_readonly FOR LOGIN app_readonly WITH DEFAULT_SCHEMA = renta;
GO

/* ---------------------------------- 3. ROLES ---------------------------------- */
IF DATABASE_PRINCIPAL_ID(N'rol_renta_admin') IS NULL   CREATE ROLE rol_renta_admin;
IF DATABASE_PRINCIPAL_ID(N'rol_renta_app') IS NULL     CREATE ROLE rol_renta_app;
IF DATABASE_PRINCIPAL_ID(N'rol_renta_lectura') IS NULL CREATE ROLE rol_renta_lectura;
GO

IF IS_ROLEMEMBER(N'rol_renta_admin',  N'app_admin')    = 0 ALTER ROLE rol_renta_admin   ADD MEMBER app_admin;
IF IS_ROLEMEMBER(N'rol_renta_app',    N'app_user')     = 0 ALTER ROLE rol_renta_app     ADD MEMBER app_user;
IF IS_ROLEMEMBER(N'rol_renta_lectura',N'app_readonly') = 0 ALTER ROLE rol_renta_lectura ADD MEMBER app_readonly;
GO

/* -------------------- 4. DENEGAR acceso directo a las tablas -------------------- */
DENY SELECT, INSERT, UPDATE, DELETE ON SCHEMA::renta
    TO rol_renta_admin, rol_renta_app, rol_renta_lectura;
GO

/* ------------------------ 5. PERMISOS: administrador ------------------------ */
GRANT EXECUTE ON SCHEMA::renta TO rol_renta_admin;
GO

/* ------------------- 6. PERMISOS: usuario del API (21 SP) ------------------- */
GRANT EXECUTE ON renta.usp_Auth_ValidarCredenciales        TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Equipo_Devolver                 TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Equipo_ListarPorEstado          TO rol_renta_app;
GRANT EXECUTE ON renta.usp_MetodoPago_Listar               TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Pago_Registrar                  TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Reporte_InventarioPorCategoria  TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Reserva_Crear                   TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Reserva_Listar                  TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Reserva_ObtenerPorId            TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Reserva_Proximas                TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Rol_Listar                      TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Usuario_Listar                  TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Equipo_ConsultarDisponibilidad       TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Equipo_Listar                        TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Equipo_ListarConMantenimientoAbierto TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Equipo_ObtenerPorId                  TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Mantenimiento_Crear                  TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Mantenimiento_Finalizar              TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Mantenimiento_ListarPorEquipo        TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Reserva_Entregar                     TO rol_renta_app;
GRANT EXECUTE ON renta.usp_Reserva_Modificar                    TO rol_renta_app;
GO

/* ---------------- 7. PERMISOS: solo lectura (SP de consulta) ---------------- */
/* Lista revisada a mano: ninguno de estos SP hace INSERT/UPDATE/DELETE ni llama
   a otros SP. Quedan fuera usp_Auth_ValidarCredenciales, usp_Usuario_Registrar
   y usp_Usuario_CrearEmpleado. */
DECLARE @sql NVARCHAR(MAX) = N'';
SELECT @sql += N'GRANT EXECUTE ON renta.' + QUOTENAME(p.name) + N' TO rol_renta_lectura;' + CHAR(10)
FROM (VALUES
    (N'usp_AuditoriaEquipo_Listar'), (N'usp_AuditoriaEquipo_ListarPorEquipo'), (N'usp_AuditoriaEquipo_ListarPorUsuario'),
    (N'usp_CategoriaEquipo_Listar'), (N'usp_CategoriaEquipo_ObtenerPorId'),
    (N'usp_Deposito_Listar'), (N'usp_Deposito_ObtenerPorReserva'), (N'usp_Deposito_ResumenPendientes'),
    (N'usp_DetalleReserva_ListarPorReserva'), (N'usp_DetalleReserva_ObtenerPorId'),
    (N'usp_Equipo_ConsultarDisponibilidad'), (N'usp_Equipo_Listar'), (N'usp_Equipo_ListarConMantenimientoAbierto'),
    (N'usp_Equipo_ListarPorEstado'), (N'usp_Equipo_ObtenerPorId'),
    (N'usp_Mantenimiento_Listar'), (N'usp_Mantenimiento_ListarPorEquipo'), (N'usp_Mantenimiento_ObtenerPorId'),
    (N'usp_MetodoPago_Listar'), (N'usp_MetodoPago_ObtenerPorId'),
    (N'usp_Negocio_Listar'), (N'usp_Negocio_ObtenerPorId'),
    (N'usp_Pago_Listar'), (N'usp_Pago_ListarPorCliente'), (N'usp_Pago_ListarPorReserva'),
    (N'usp_Pago_ObtenerPorId'), (N'usp_Pago_ResumenPorMetodo'),
    (N'usp_Reporte_ClientesFrecuentes'), (N'usp_Reporte_IngresosPorDia'), (N'usp_Reporte_InventarioPorCategoria'),
    (N'usp_Reporte_MantenimientoCostos'), (N'usp_Reporte_OcupacionEquipo'),
    (N'usp_Reserva_CantidadPorEstado'), (N'usp_Reserva_DisponibilidadPorCategoria'), (N'usp_Reserva_Listar'),
    (N'usp_Reserva_ListarPorCliente'), (N'usp_Reserva_ListarVencidas'), (N'usp_Reserva_ObtenerPorId'),
    (N'usp_Reserva_Proximas'),
    (N'usp_Rol_Listar'), (N'usp_Rol_ObtenerPorId'),
    (N'usp_Usuario_Listar'), (N'usp_Usuario_ObtenerPorId')
) AS v(nombre)
JOIN sys.procedures p ON p.name = v.nombre AND p.schema_id = SCHEMA_ID(N'renta');
EXEC sp_executesql @sql;
GO

/* --------------------- 8. RESUMEN: quien pertenece a que rol --------------------- */
SELECT r.name AS rol, m.name AS usuario
FROM sys.database_role_members rm
JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
WHERE r.name LIKE N'rol[_]renta[_]%'
ORDER BY r.name, m.name;

SELECT r.name AS rol, COUNT(*) AS sp_con_execute
FROM sys.database_permissions dp
JOIN sys.database_principals r ON r.principal_id = dp.grantee_principal_id
WHERE r.name LIKE N'rol[_]renta[_]%' AND dp.permission_name = N'EXECUTE' AND dp.state = N'G'
GROUP BY r.name ORDER BY r.name;
PRINT 'Control de acceso configurado. Ejecute 02_verificar_permisos.sql para comprobarlo.';
GO
