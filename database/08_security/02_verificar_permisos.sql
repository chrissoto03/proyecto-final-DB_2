/* ============================================================================
   02_verificar_permisos.sql
   RentaTica - Comprueba que cada usuario tiene SOLO los permisos esperados.
   Util para la demostracion en la defensa. Ejecutar despues de
   01_crear_logins_usuarios_permisos.sql. Todas las filas deben decir OK.
   ============================================================================ */
USE RentaTicaDB;
GO
SET NOCOUNT ON;

DECLARE @r TABLE(usuario SYSNAME, objeto NVARCHAR(200), permiso NVARCHAR(20),
                 esperado BIT, obtenido BIT);

/* app_user: usuario del API */
EXECUTE AS USER = 'app_user';
INSERT @r SELECT USER_NAME(), v.objeto, v.permiso, v.esperado, HAS_PERMS_BY_NAME(v.objeto, 'OBJECT', v.permiso)
FROM (VALUES
    (N'renta.usp_Reserva_Crear', N'EXECUTE', 1), (N'renta.usp_Pago_Registrar', N'EXECUTE', 1),
    (N'renta.usp_Auth_ValidarCredenciales', N'EXECUTE', 1),
    (N'renta.usp_Rol_Crear', N'EXECUTE', 0), (N'renta.usp_Usuario_Eliminar', N'EXECUTE', 0),
    (N'renta.Rol', N'SELECT', 0), (N'renta.Usuario', N'SELECT', 0), (N'renta.Pago', N'INSERT', 0),
    (N'renta.Reserva', N'DELETE', 0), (N'renta.Equipo', N'UPDATE', 0)
) v(objeto, permiso, esperado);
REVERT;

/* app_readonly: solo consultas */
EXECUTE AS USER = 'app_readonly';
INSERT @r SELECT USER_NAME(), v.objeto, v.permiso, v.esperado, HAS_PERMS_BY_NAME(v.objeto, 'OBJECT', v.permiso)
FROM (VALUES
    (N'renta.usp_Rol_Listar', N'EXECUTE', 1), (N'renta.usp_Reporte_IngresosPorDia', N'EXECUTE', 1),
    (N'renta.usp_Reserva_Crear', N'EXECUTE', 0), (N'renta.usp_Pago_Registrar', N'EXECUTE', 0),
    (N'renta.usp_Equipo_Devolver', N'EXECUTE', 0), (N'renta.usp_Auth_ValidarCredenciales', N'EXECUTE', 0),
    (N'renta.Pago', N'SELECT', 0), (N'renta.Reserva', N'UPDATE', 0)
) v(objeto, permiso, esperado);
REVERT;

/* app_admin: todos los SP, pero tampoco toca tablas directamente */
EXECUTE AS USER = 'app_admin';
INSERT @r SELECT USER_NAME(), v.objeto, v.permiso, v.esperado, HAS_PERMS_BY_NAME(v.objeto, 'OBJECT', v.permiso)
FROM (VALUES
    (N'renta.usp_Rol_Crear', N'EXECUTE', 1), (N'renta.usp_Usuario_Eliminar', N'EXECUTE', 1),
    (N'renta.usp_Reserva_Crear', N'EXECUTE', 1),
    (N'renta.Rol', N'SELECT', 0), (N'renta.Usuario', N'DELETE', 0)
) v(objeto, permiso, esperado);
REVERT;

SELECT usuario, objeto, permiso,
       CASE esperado WHEN 1 THEN 'PERMITIDO' ELSE 'DENEGADO' END AS esperado,
       CASE obtenido WHEN 1 THEN 'PERMITIDO' ELSE 'DENEGADO' END AS obtenido,
       CASE WHEN esperado = obtenido THEN 'OK' ELSE 'FALLA' END AS resultado
FROM @r
ORDER BY usuario, esperado DESC, objeto;

IF EXISTS (SELECT 1 FROM @r WHERE esperado <> obtenido)
    THROW 51002, 'Hay permisos que no coinciden con lo esperado. Revise la tabla anterior.', 1;
PRINT 'Permisos verificados: todo coincide con el diseno de minimo privilegio.';
GO

/* Prueba real: app_user ejecuta un SP aunque NO puede leer la tabla directamente
   (encadenamiento de propiedad). Debe devolver los roles. */
EXECUTE AS USER = 'app_user';
EXEC renta.usp_Rol_Listar;
REVERT;
GO
