# Acceso SQL para la defensa

La página 4 de las instrucciones exige al menos tres logins con usuarios de base, privilegios de objeto y la cuenta de menor privilegio suficiente para el API. La sección 7.2 del manual asigna administración, operación y consulta a tres perfiles. La identidad que instala los objetos es una cuarta identidad de Windows con autorización administrativa.

| Login y usuario | Rol SQL | Operaciones autorizadas |
|---|---|---|
| `app_admin` | `rt_admin` | Crear negocios y empleados. Listar, consultar y modificar mantenimiento. |
| `app_user` | `rt_api` | Ejecutar los 51 procedimientos que llaman las rutas Express de esta entrega. |
| `app_readonly` | `rt_lectura` | Consultar auditoría por equipo y el reporte de inventario por categoría. |

[permisos.sql](../database/08_security/permisos.sql) enumera cada objeto. Las tablas, funciones y procedimientos internos se alcanzan por la cadena de propiedad del esquema. Los procedimientos de cambios de estado también usan el contexto de sesión para la auditoría. El API toma negocio, usuario y rol de la sesión autenticada, y los pasa al procedimiento. La cuenta de servicio es privada del servidor. Un operador de la aplicación entra con su propia cuenta web.

## Instalación y arranque

1. Preparar una base nueva con el orden de [database/README.md](../database/README.md). Para la prueba automatizada, el script de la siguiente sección crea e instala su propia base.
2. En PowerShell 7 y desde la raíz, ejecutar `./database/08_security/instalar.ps1 -Servidor 'SERVIDOR\INSTANCIA' -Base 'BASE_ELEGIDA'` con la identidad Windows de instalación. El script solicita tres claves ocultas. Usar claves distintas, guardarlas en el gestor privado y verificar el certificado del servidor. Para la instancia local de demostración se usó `-ConfiarCertificadoLocal`. Los roles y principales deben estar libres. Una colisión revierte la transacción completa y conserva los accesos existentes.
3. En backend, copiar .env.example a .env privado y configurar DB_SERVER, DB_NAME, DB_USER y DB_EXPECT_LOGIN. Estos dos últimos identifican a app_user o al login exclusivo del laboratorio. Inyectar DB_PASSWORD y un JWT_SECRET aleatorio de al menos 32 bytes desde el entorno privado. ODBC Driver 18 debe estar instalado. Para identidad Windows dedicada, omitir DB_USER y DB_PASSWORD y asignar el usuario al rol operativo. Las suites que preparan datos directamente usan su propia sesión de instalación en una base temporal.
4. Ejecutar `npm.cmd ci`, `npm.cmd run check` y `npm.cmd start` en backend. El arranque consulta ORIGINAL_LOGIN(), USER_NAME(), sysadmin, db_owner y rt_api en su propio pool. DB_EXPECT_LOGIN exige coincidencia del login y el usuario. El API abre el puerto una vez superada la comprobación. Consultar /health y abrir /docs/. En Razor, configurar RentaTicaApi__BaseUrl con la URL de ese API y arrancar el proyecto.

## Reproducción en una copia limpia

Desde la raíz, con PowerShell 7, SQL Server en modo mixto y permisos de instalación:

```powershell
Push-Location backend
npm.cmd ci
npm.cmd run check
Pop-Location
dotnet build cliente-dotnet/ClienteRentaTica.sln
./database/08_security/probar.ps1 -Servidor 'CCC\MSSQLSERVER01'
```

La prueba genera una base y tres logins con un identificador aleatorio. Instala los objetos, coteja rutas directas y rutas de gestión con los grants, comprueba dependencias del esquema y abre conexiones reales para cada perfil. Verifica una operación permitida, el rechazo SQL 229 a consultar Usuario y el rechazo a un procedimiento fuera de perfil. El instalador prepara los empleados. El servidor Express arranca con la identidad operativa. En la salida se resumen los resultados.

En la copia limpia se instalaron las dependencias del lockfile y se compiló Razor con cero advertencias y errores. Versiones observadas: Node 24.20.0, npm 11.19.0, SDK .NET 10.0.401 y SQL Server 17.0.1000.7. Pasaron /health, ambos logins web, CRUD de categorías como Administrador, rechazo HTTP 403 como Operador, Walk-in, devolución, pago con saldo cero y login Razor con antifalsificación. Al finalizar se verificó la ausencia de la base y de los logins temporales en los catálogos.

## Despliegue del 14 de diciembre de 2026

Se ejecutó el instalador transaccional en `RentaTicaDB`, instancia `CCC\MSSQLSERVER01`, tras comprobar que los tres logins, usuarios y roles estaban libres. El modo de autenticación mixta ya estaba habilitado. Con conexiones reales se comprobaron los 5, 51 y 2 permisos de objeto de `app_admin`, `app_user` y `app_readonly`, respectivamente. Cada cuenta pudo ejecutar un procedimiento autorizado y recibió el error SQL 229 al intentar consultar directamente `renta.Usuario` o ejecutar un procedimiento ajeno a su rol.

El API quedó en [Swagger](http://localhost:3000/docs/) con su configuración privada. El pool devolvió `RentaTicaDB` como base, `app_user` como login y usuario, `rt_api=1`, `sysadmin=0` y `db_owner=0`. La comprobación de arranque usa ese mismo pool. En la compartida, `/health` y `/docs/` respondieron HTTP 200 y el login de un usuario inexistente devolvió HTTP 401. Se conservó un respaldo local del archivo de configuración anterior. Si una terminal tiene un `DB_PASSWORD` heredado y se quiere usar el valor del archivo privado, retirar la variable de esa sesión con `Remove-Item Env:DB_PASSWORD -ErrorAction SilentlyContinue` antes de arrancar.

Desde Swagger UI en Edge se usó una base desechable con el mismo login `app_user` y rol `rt_api` para los dos logins web válidos, el CRUD de categorías como Administrador, los rechazos HTTP 403 al crear, editar y eliminar como Operador, y el Walk-in hasta devolución y saldo cero. Razor abrió la ficha y mostró **Devolución registrada** y **Al día**. Se confirmó en los catálogos que la base temporal se eliminó. Los ensayos de escritura quedaron dentro de esa base.

## Archivos de entrega

- **API y Swagger.** Código de Express, incluida `backend/src/routes/gestion.js`, contrato OpenAPI, configuración de ejemplo, manifiesto y lockfile, pruebas de operaciones y `backend/tests/crud-swagger.cjs`.
- **Razor.** Cambios de calendario, reservas e inventario, navegación y sus recursos, más `Clientes` y `EditarEquipo` con sus respectivos modelos de página.
- **SQL.** Esquema, procedimientos y validaciones actualizados, incluido el script de la columna de gestor, `fn_ClientesDelNegocio`, `usp_Reserva_Cancelar`, las dos migraciones `actualizar_*.sql` y los cuatro archivos de `database/08_security`.
- **Documentación.** Manual técnico de 62 páginas, guías existentes actualizadas, diccionario y los documentos `acceso-sql.md`, `cierre-defensa.md` y `cobertura-crud.md`.

El conjunto contiene 67 archivos, 52 modificados y 15 nuevos, incluido el PDF. El lockfile ya versionado se mantiene. El detalle por archivo está en `git status --short`. Git excluye la configuración privada, su respaldo, los registros de arranque y las carpetas de dependencias y compilación. Los tres archivos locales con credenciales tienen permisos de Windows limitados al usuario de despliegue, SYSTEM y Administradores. El commit y la publicación quedan sujetos a aprobación.
