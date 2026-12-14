# Cobertura CRUD de RentaTica

## Qué se evalúa

**Documento del curso.** Las páginas 2 a 5 sitúan la lógica y las transacciones en SQL Server. El API autentica, comprueba el rol del JWT, invoca procedimientos y traduce resultados y errores a HTTP. La página 6 pide ejemplos JSON y una demostración en vivo. La página 8 recomienda documentar los endpoints con Swagger u OpenAPI. Véase [Instrucciones del proyecto](Instrucciones-del-proyecto.pdf).

**Petición del profesor.** Según la indicación recibida, la defensa debe recorrer las tablas desde Swagger y reproducir las operaciones de negocio de Razor mediante el mismo API. Para las tablas dependientes o con historial, la demostración sigue el proceso que escribe sus filas. Los botones de navegación, el calendario y el cierre local de sesión son funciones del cliente.

## Punto de partida

| Tabla | Disponible al revisar SQL, Express, Swagger y Razor | Trabajo o decisión |
|---|---|---|
| Usuario | Login y listado global de clientes para reservas | Acotar por gestor o historial y conectar CRUD en Clientes |
| Equipo | Lista por estado, disponibilidad, ficha y mantenimiento | Alta, edición general y borrado con historial protegido |
| Reserva | Crear, listar, consultar, revisar y confirmar cambios, entregar | Conectar eliminación y crear cancelación transaccional |
| CategoriaEquipo | CRUD en SQL | Conectar por negocio |
| Mantenimiento | Apertura, historial y cierre en ficha | Consultas, corrección y eliminación de órdenes cerradas |
| DetalleReserva | Ficha y devolución | Consultas y escritura por flujo de reserva |
| Pago | Abonar y ver en ficha | Consultas separadas, conservar movimientos |
| Deposito | Ficha y liquidación por devolución | Consultas separadas, pendiente definir cobro de garantía |
| AuditoriaEquipo | Trigger SQL | Consulta por negocio y equipo |
| Rol | Catálogo global SQL | Solo lectura para personal de negocios |
| MetodoPago | Catálogo para pago | Consulta individual, administración global pendiente |
| Negocio | SQL, sin ruta HTTP dedicada | Consulta y edición propias, altas y bajas de plataforma pendientes |

## Matriz final de las doce tablas

Todas las rutas de la tabla comienzan con `/api`. **A** significa Administrador de un negocio y **O**, Operador. Los nombres de procedimiento llevan el prefijo `renta.usp_`. Los parámetros de ruta identifican registros, mientras que el negocio y el usuario autenticado proceden del JWT. Swagger muestra las entradas y respuestas de cada operación en [el contrato](../backend/openapi.yaml).

| Tabla | Métodos y rutas | Procedimientos en el mismo orden | Permisos, interfaz y límites |
|---|---|---|---|
| Usuario | GET y POST `/clientes`; GET, PUT y DELETE `/clientes/{id}`; POST `/auth/login` | Usuario_Listar, Usuario_Registrar (llama a Usuario_Crear), Usuario_ObtenerPorId, Usuario_Modificar, Usuario_Eliminar; Auth_ValidarCredenciales | A/O gestionan exclusivamente clientes. Razor tiene listado, ficha, alta, edición y eliminación. Nueva reserva conserva el selector. Los históricos visibles son de solo lectura. Login acepta credenciales de usuario. |
| Equipo | GET y POST `/equipos`; GET `/equipos/{id}/ficha`; PUT y DELETE `/equipos/{id}`; GET `/equipos/disponibilidad` y `/reportes/inventario` | Equipo_ListarPorEstado o Equipo_Listar con `estado=Todo`, Equipo_Crear, Equipo_ObtenerPorId + Mantenimiento_ListarPorEquipo, Equipo_Modificar, Equipo_Eliminar, Equipo_ConsultarDisponibilidad, Reporte_InventarioPorCategoria | A/O. Inventario conserva los filtros, ficha y mantenimiento. Agregar desde inventario, editar o eliminar desde ficha. Reservas, mantenimiento y auditoría bloquean el borrado. La edición general conserva el estado. |
| Reserva | GET y POST `/reservas`; GET, PUT y DELETE `/reservas/{id}`; GET `/reservas/proximas`; POST `/reservas/{id}/cancelacion` y `/reservas/{id}/entrega` | Reserva_Listar, Reserva_Crear, Reserva_ObtenerPorId, Reserva_Modificar, Reserva_Eliminar, Reserva_Proximas, Reserva_Cancelar, Reserva_Entregar | Solo O crea. A/O pueden consultar, modificar anticipadas revisadas, entregar, cancelar y eliminar en las condiciones de SQL. Razor ofrece creación, lista, calendario y ficha. Cancelar conserva la reserva; eliminar exige Cancelada y ausencia de pagos y depósito. |
| DetalleReserva | GET `/reservas/{id}/detalles` y `/detalles/{id}`; POST `/devoluciones/{detalle_id}` | DetalleReserva_ListarPorReserva, DetalleReserva_ObtenerPorId, Equipo_Devolver | A/O consultan y devuelven desde la ficha. Reserva_Crear, Reserva_Modificar y Reserva_Eliminar administran las líneas en la misma transacción que el encabezado. Reserva_Entregar marca la entrega. |
| CategoriaEquipo | GET y POST `/categorias`; GET, PUT y DELETE `/categorias/{id}` | CategoriaEquipo_Listar, Crear, ObtenerPorId, Modificar y Eliminar (mismo prefijo CategoriaEquipo_) | A/O leen; A escribe. El formulario de inventario selecciona una categoría. Swagger permite administrar tarifas y garantía. Las categorías con equipos tienen protección SQL. |
| Mantenimiento | GET `/mantenimientos`; GET, PUT y DELETE `/mantenimientos/{id}`; POST `/equipos/{id}/mantenimientos` y `/mantenimientos/{id}/finalizar` | Mantenimiento_Listar, ObtenerPorId, Modificar, Eliminar, Crear, Finalizar (prefijo Mantenimiento_) | A/O abren, consultan y cierran desde la ficha del equipo. En Swagger, A corrige tipo, descripción y costo, y puede eliminar una orden finalizada. SQL bloquea eliminar una abierta. |
| Pago | GET `/pagos` y `/pagos/{id}`; POST `/reservas/{id}/pagos` | Pago_Listar, Pago_ObtenerPorId, Pago_Registrar | A/O. La ficha registra abonos y muestra pagos y saldo. Los pagos se conservan como historial financiero. |
| Deposito | GET `/depositos` y `/reservas/{id}/deposito`; POST `/devoluciones/{detalle_id}` | Deposito_Listar, Deposito_ObtenerPorReserva, Equipo_Devolver | A/O. La ficha muestra la garantía y su liquidación en la última devolución. Falta definir y aprobar el cobro inicial de garantías. SQL comprueba la suma de devolución y retención. |
| AuditoriaEquipo | GET `/auditoria` y `/equipos/{id}/auditoria` | AuditoriaEquipo_Listar, AuditoriaEquipo_ListarPorEquipo | A/O pueden leer en Swagger. El trigger trg_Equipo_AuditarEstado escribe al cambiar efectivamente el estado. Razor origina entradas mediante entrega, devolución, mantenimiento y cancelación. |
| MetodoPago | GET `/metodos-pago` y `/metodos-pago/{id}` | MetodoPago_Listar, MetodoPago_ObtenerPorId | A/O consultan; Razor usa el catálogo al pagar. Su alta, modificación y baja son decisiones globales de plataforma. |
| Rol | GET `/roles` y `/roles/{id}` | Rol_Listar, Rol_ObtenerPorId | A/O consultan en Swagger. SQL protege los roles base. Los roles se comparten entre negocios y el modelo actual carece de administrador de plataforma. |
| Negocio | GET y PUT `/negocio` | Negocio_ObtenerPorId, Negocio_Modificar | A/O consultan su propio negocio y A edita sus datos desde Swagger. El alta de otro negocio, su suspensión y su baja corresponden a administración de plataforma, pendiente de definir. |

**Modificación de anticipadas.** La ficha llama a GET `/reservas/{id}/modificacion/equipos` (Reserva_ObtenerPorId, Equipo_Listar, Equipo_ListarConMantenimientoAbierto), POST `/reservas/{id}/modificacion/revisar` y PUT `/reservas/{id}`. Estas dos últimas ejecutan Reserva_Modificar en revisión y confirmación. El PUT recibe el token de la propuesta que devolvió la revisión. POST `/reservas/{id}/modificacion/confirmar` sigue disponible para clientes anteriores. Si cambia el precio, la reserva o el saldo, hay que revisar de nuevo.

## Decisiones y cambios SQL

### Calendario y correcciones posteriores al CRUD

El calendario agrupa los resultados de `GET /api/reservas` por el día de `fecha_inicio`. Cada día abre todas sus fichas y permite al operador iniciar una reserva para hoy o una anticipada para una fecha futura. En la consulta de solo lectura de la base compartida había seis reservas del negocio 23. Cinco pertenecían al cliente 34, cuya cuenta coincide con el escenario 13. La #134 pertenecía al cliente 68. La vista anterior repetía además cada ficha en todos los días del alquiler.

La revisión y el PUT firmado admiten un `cliente_id` opcional del negocio. Corregir solo el cliente conserva el precio pactado. Cambiar fechas o equipos recalcula el período completo por unidad con las tarifas vigentes. Cada bloque de 24 horas tiene tarifa diaria y el resto se cobra por hora iniciada hasta el tope diario. SQL vuelve a comprobar cliente, solapamientos, estado, mantenimiento y pagos al confirmar. Un total inferior a los abonos requiere reembolso y bloquea el cambio.

Una anticipada pendiente o confirmada admite cambios antes del inicio original y del propuesto, con todos sus equipos sin entregar. En curso, todos deben estar entregados y pendientes de devolución. Se conservan inicio, equipos, entregas, pagos y estado. Puede corregirse el cliente o cambiar el fin a un momento futuro. Para sustituir una unidad se devuelve su detalle y el operador crea un Walk-in del mismo cliente con el reemplazo. Cada alquiler mantiene su precio, saldo e historial.

La actualización posterior al CRUD actualiza `renta.usp_Reserva_Modificar` y `renta.usp_Reserva_Crear` en una transacción. Al crear se comprueban las fechas tras bloquear los equipos. Un Walk-in exige que se haya devuelto cualquier entrega anterior, incluso si ya venció su plazo. En el cierre para la entrega del 14 de diciembre de 2026 se comprobó mediante `OBJECT_DEFINITION` que ambos procedimientos de la base compartida coinciden con los scripts del checkout. El siguiente comando corresponde a instalaciones anteriores que aún requieran esa actualización.

```powershell
sqlcmd -S "CCC\MSSQLSERVER01" -E -C -b -f 65001 -i database/actualizar_correcciones.sql
```

**Verificación de las correcciones.** Swagger CLI validó OpenAPI y las 51 operaciones del API coincidieron por método y ruta con Express. Pasaron la comprobación de sintaxis y la compilación de .NET con cero advertencias y errores. En SQL Server aislado pasaron `modificacion.cjs`, `entrega.cjs`, `mantenimiento.cjs`, `horas-inventario.cjs`, `ficha.cjs`, `disponibilidad.cjs` y `crud-swagger.cjs`. En Edge se comprobó la aparición única en el calendario, la fecha precargada, el filtro automático, la corrección de cliente y fin con un abono previo y la creación del Walk-in de reemplazo tras devolver el original. También se comprobó el rechazo de una segunda entrega de un equipo vencido sin devolver. Al terminar se retiró la base desechable y se verificaron las seis reservas en la base compartida.

### Decisiones de la entrega CRUD inicial

- **Clientes.** El trigger y el diccionario mantienen `Usuario.negocio_id` en NULL para Cliente. La FK opcional `negocio_gestor_id` permite un alta antes de la primera reserva. La migración conserva las cuentas existentes sin gestor. La función `fn_ClientesDelNegocio` incluye esas cuentas únicamente cuando existe historial en el negocio consultante. Los SP de clientes y creación de reservas aplican ese alcance. El gestor se asigna en el alta y queda fuera del formulario de edición.
- **Cancelación.** Al iniciar la revisión, tanto el repositorio como el catálogo de la instancia carecían de un SP de cancelación. El nuevo SP bloquea el encabezado en la transacción, exige anticipada pendiente o confirmada sin entrega, pagos ni depósito y conserva detalles. Libera equipos reservados sin otras asignaciones activas y atribuye el cambio al usuario para auditoría. Las anulaciones con dinero requieren una política de reembolsos. El SP de eliminación existente conserva sus condiciones y ahora las comprueba dentro de la transacción.
- **Administración global.** Existen SP SQL de escritura para Rol, MetodoPago y Negocio. Un administrador del negocio A carece de autoridad sobre el catálogo compartido o la cuenta del negocio B. La matriz deja visible esta decisión para la defensa.

## Demostración breve

1. Iniciar el API desde `backend` con `npm.cmd start` y el cliente con `dotnet run --project cliente-dotnet/ClienteRentaTica`. Abrir [Swagger](http://localhost:3000/docs/) y [Razor](http://localhost:5180). En Swagger ejecutar POST `/api/auth/login`, copiar el campo `token` a **Authorize** e iniciar sesión en Razor con el mismo operador.
2. En **Clientes**, crear un cliente con correo único. Copiar su ID del listado Swagger, ejecutar PUT con nombre y correo y recargar la ficha Razor. Para enseñar un borrado permitido, usar un segundo cliente recién creado.
3. Consultar `GET /api/categorias`. Agregar un equipo en **Inventario**, revisar el código en Swagger con `estado=Todo` y editar las notas desde la ficha. Para demostrar la eliminación física, usar una unidad sin historial.
4. Crear una anticipada futura con el cliente y equipo de demostración. En la ficha, revisar y confirmar un cambio. Para reproducirlo en Swagger, usar las rutas de revisión y PUT descritas arriba. Cancelar sin abonos, verificar en Swagger el estado Cancelada y ejecutar DELETE. El equipo conserva cualquier otra reserva.
5. En otra reserva, registrar un abono y mostrar el bloqueo al cancelar. Desde la ficha de una unidad con historial, intentar su eliminación para ver la razón. En Swagger consultar pagos y auditoría del equipo. Si se quiere demostrar la entrega, usar una anticipada confirmada, pagada y dentro de su horario SQL. Tras entregar, devolver cada detalle; una devolución averiada permite mostrar apertura y cierre de mantenimiento.
6. Para reproducir el aislamiento, iniciar sesión con otro negocio e intentar consultar el mismo ID. El servidor devuelve 404. Con un Cliente, el acceso a gestión devuelve 403. Usar escenarios desechables para los movimientos que dejan historial.

## Instalación y verificación

Se aplicó `database/actualizar_crud.sql` en la instancia compartida `CCC\MSSQLSERVER01`, base `RentaTicaDB`. Se compararon primero las versiones instaladas de los nueve SP que se reemplazaban con la base del repositorio. El conteo antes y después coincidió en cada una de las 12 tablas (42 filas en total). El inventario instalado coincidió por nombre con los 79 procedimientos, siete funciones y dos triggers. La base nueva se instala en el orden del [README de SQL Server](../database/README.md). Para actualizar otra instalación existente, ejecutar desde la raíz:

```powershell
sqlcmd -S "CCC\MSSQLSERVER01" -E -C -b -f 65001 -i database/actualizar_crud.sql
sqlcmd -S "CCC\MSSQLSERVER01" -E -C -b -f 65001 -i database/06_validation/01_verificar_inventario_objetos.sql
```

### Pruebas ejecutadas

| Verificación | Resultado observado |
|---|---|
| OpenAPI 3.0.3 y Express | `swagger-cli validate backend/openapi.yaml` aprobó. Comparación de método y ruta con los routers cargados: 51 operaciones bajo /api en ambos lados, cero diferencias. La especificación también documenta cuatro rutas de sistema. |
| Compilación y sintaxis | La compilación final de la solución .NET terminó con cero errores y cero advertencias. Pasaron `npm.cmd run check` y la comprobación de sintaxis de `crud-swagger.cjs`. |
| Swagger UI y Razor en Edge | `crud-swagger.cjs` terminó con código 0. Se crearon, leyeron, editaron y eliminaron clientes y equipos desde ambas interfaces. Se confirmaron cambios de reserva con el PUT y se probaron cancelación y eliminación separadas. Un equipo con otra reserva siguió Reservado; al cancelar la última pasó a Disponible. Razor mostró el bloqueo por historial de cliente y equipo. |
| Permisos y dinero | Con sesiones autenticadas de dos negocios, una lectura, edición o cancelación ajena devolvió 404. Una cuenta Cliente recibió 403 en gestión. El histórico compartido fue visible para el negocio con reserva y rechazó edición y eliminación con 409. Se probaron por separado un pago y un depósito existentes: ambos bloquearon cancelar la anticipada y borrar el expediente ya cancelado. |
| Entrega, mantenimiento y modificación | `entrega.cjs`, `mantenimiento.cjs` y `modificacion.cjs` aprobados contra SQL y con Razor por HTTP (sesión y antiforgery). Incluyen reservas ajenas, roles, conflictos concurrentes, cambios de precio entre revisión y confirmación y rollback. |
| Fechas, filtros y disponibilidad | `horas-inventario.cjs` y `disponibilidad.cjs` aprobados. Se comprobaron horas locales, estimación, solapamientos, períodos contiguos, listado Todo, filtro por estado y resultado vacío. |
| Pagos y devoluciones | `ficha.cjs` aprobado con dos reservas temporales. Abonos parciales y totales, devolución por detalle, inventario, dos fichas abiertas y denegación de operaciones de otro negocio. |
| Administración y lectura de historial | HTTP real: lectura y edición del negocio propio, lista y consulta individual de roles y métodos de pago, creación, lectura, edición, finalización y eliminación de mantenimiento, rechazo al borrar una orden abierta, auditoría de negocio/equipo y listados financieros. |
| Nueva reserva en Razor | En Edge se eligieron cliente y equipo del negocio, se creó un Walk-in y se abrió su ficha. Se comprobaron además los detalles por reserva, el detalle por ID y el pago individual en el API. |

### Repetir la prueba de navegador

Las pruebas funcionales de esta entrega se ejecutaron en una base SQL Server desechable. Al terminar se cerraron los servicios de prueba y se eliminó esa base con todos sus datos temporales. En la base compartida se instaló la migración y se verificaron objetos y conteos.

El script de navegador crea dos negocios exclusivos, inicia su propio API, pulsa **Try it out** y **Execute** en Swagger, usa Edge y devuelve los formularios Razor con su sesión. Requiere Edge, Playwright para Node, las dependencias de backend y una base de pruebas con el esquema instalado y nombre `RentaTica_PruebaCRUD_<identificador>`. Crear esa base en una instancia de laboratorio o restaurar una copia con ese nombre. El script comprueba el nombre de base antes de generar datos.

1. En una terminal PowerShell, desde la raíz, establecer `$env:RentaTicaApi__BaseUrl='http://127.0.0.1:3001/'` y ejecutar `dotnet run --project cliente-dotnet/ClienteRentaTica --no-launch-profile --urls http://localhost:5182`.
2. En otra terminal, establecer `DB_SERVER` y `DB_NAME` para la instancia de prueba. Usar `TEST_API_PORT=3001` y `CLIENT_URL=http://localhost:5182`. Playwright debe estar disponible para Node (si se instaló por separado, `NODE_PATH` apunta al directorio node_modules correspondiente). Ejecutar `node backend/tests/crud-swagger.cjs`. El API del test necesita el `JWT_SECRET` habitual del entorno.
3. Con el mismo cliente y puerto se pueden ejecutar individualmente `entrega.cjs`, `mantenimiento.cjs`, `modificacion.cjs` y `horas-inventario.cjs`. Cada uno inicia y cierra su propio API. Para `ficha.cjs`, usar un API ya iniciado, indicar `API_URL` y preparar el escenario 13 exclusivamente en una base desechable. Para `disponibilidad.cjs`, crear allí una anticipada futura.

## Archivos modificados o agregados

**API y pruebas**

- [backend/README.md](../backend/README.md)
- [backend/openapi.yaml](../backend/openapi.yaml)
- [backend/package.json](../backend/package.json)
- [backend/src/app.js](../backend/src/app.js)
- [backend/src/routes/equipos.js](../backend/src/routes/equipos.js)
- [backend/src/routes/modificaciones.js](../backend/src/routes/modificaciones.js)
- [backend/src/routes/operaciones.js](../backend/src/routes/operaciones.js)
- [backend/tests/entrega.cjs](../backend/tests/entrega.cjs)
- [backend/tests/ficha.cjs](../backend/tests/ficha.cjs)
- [backend/tests/horas-inventario.cjs](../backend/tests/horas-inventario.cjs)
- [backend/tests/mantenimiento.cjs](../backend/tests/mantenimiento.cjs)
- [backend/tests/modificacion.cjs](../backend/tests/modificacion.cjs)
- [backend/src/routes/gestion.js](../backend/src/routes/gestion.js)
- [backend/tests/crud-swagger.cjs](../backend/tests/crud-swagger.cjs)

**Cliente Razor**

- [cliente-dotnet/ClienteRentaTica/Pages/Equipo.cshtml](../cliente-dotnet/ClienteRentaTica/Pages/Equipo.cshtml)
- [cliente-dotnet/ClienteRentaTica/Pages/Equipo.cshtml.cs](../cliente-dotnet/ClienteRentaTica/Pages/Equipo.cshtml.cs)
- [cliente-dotnet/ClienteRentaTica/Pages/Inventario.cshtml](../cliente-dotnet/ClienteRentaTica/Pages/Inventario.cshtml)
- [cliente-dotnet/ClienteRentaTica/Pages/Inventario.cshtml.cs](../cliente-dotnet/ClienteRentaTica/Pages/Inventario.cshtml.cs)
- [cliente-dotnet/ClienteRentaTica/Pages/ModificarReserva.cshtml.cs](../cliente-dotnet/ClienteRentaTica/Pages/ModificarReserva.cshtml.cs)
- [cliente-dotnet/ClienteRentaTica/Pages/Reserva.cshtml](../cliente-dotnet/ClienteRentaTica/Pages/Reserva.cshtml)
- [cliente-dotnet/ClienteRentaTica/Pages/Reserva.cshtml.cs](../cliente-dotnet/ClienteRentaTica/Pages/Reserva.cshtml.cs)
- [cliente-dotnet/ClienteRentaTica/Pages/Shared/_AppNavigation.cshtml](../cliente-dotnet/ClienteRentaTica/Pages/Shared/_AppNavigation.cshtml)
- [cliente-dotnet/README.md](../cliente-dotnet/README.md)
- [cliente-dotnet/ClienteRentaTica/Pages/Clientes.cshtml](../cliente-dotnet/ClienteRentaTica/Pages/Clientes.cshtml)
- [cliente-dotnet/ClienteRentaTica/Pages/Clientes.cshtml.cs](../cliente-dotnet/ClienteRentaTica/Pages/Clientes.cshtml.cs)
- [cliente-dotnet/ClienteRentaTica/Pages/EditarEquipo.cshtml](../cliente-dotnet/ClienteRentaTica/Pages/EditarEquipo.cshtml)
- [cliente-dotnet/ClienteRentaTica/Pages/EditarEquipo.cshtml.cs](../cliente-dotnet/ClienteRentaTica/Pages/EditarEquipo.cshtml.cs)

**Base de datos**

- [database/00_schema/01_tablas/04_usuario.sql](../database/00_schema/01_tablas/04_usuario.sql)
- [database/03_procedures/Negocio/procedures/usp_Negocio_Eliminar.sql](../database/03_procedures/Negocio/procedures/usp_Negocio_Eliminar.sql)
- [database/03_procedures/Reserva/transactions/usp_Reserva_Crear.sql](../database/03_procedures/Reserva/transactions/usp_Reserva_Crear.sql)
- [database/03_procedures/Reserva/transactions/usp_Reserva_Eliminar.sql](../database/03_procedures/Reserva/transactions/usp_Reserva_Eliminar.sql)
- [database/03_procedures/Usuario/procedures/usp_Usuario_Crear.sql](../database/03_procedures/Usuario/procedures/usp_Usuario_Crear.sql)
- [database/03_procedures/Usuario/procedures/usp_Usuario_Eliminar.sql](../database/03_procedures/Usuario/procedures/usp_Usuario_Eliminar.sql)
- [database/03_procedures/Usuario/procedures/usp_Usuario_Listar.sql](../database/03_procedures/Usuario/procedures/usp_Usuario_Listar.sql)
- [database/03_procedures/Usuario/procedures/usp_Usuario_Modificar.sql](../database/03_procedures/Usuario/procedures/usp_Usuario_Modificar.sql)
- [database/03_procedures/Usuario/procedures/usp_Usuario_ObtenerPorId.sql](../database/03_procedures/Usuario/procedures/usp_Usuario_ObtenerPorId.sql)
- [database/03_procedures/Usuario/procedures/usp_Usuario_Registrar.sql](../database/03_procedures/Usuario/procedures/usp_Usuario_Registrar.sql)
- [database/05_tests/08_pruebas_transaccionales.sql](../database/05_tests/08_pruebas_transaccionales.sql)
- [database/05_tests/11_preparar_escenario_rendimiento.sql](../database/05_tests/11_preparar_escenario_rendimiento.sql)
- [database/05_tests/13_preparar_flujo_api.sql](../database/05_tests/13_preparar_flujo_api.sql)
- [database/06_validation/01_verificar_inventario_objetos.sql](../database/06_validation/01_verificar_inventario_objetos.sql)
- [database/README.md](../database/README.md)
- [database/00_schema/02_gestor_clientes.sql](../database/00_schema/02_gestor_clientes.sql)
- [database/02_functions/Usuario/fn_ClientesDelNegocio.sql](../database/02_functions/Usuario/fn_ClientesDelNegocio.sql)
- [database/03_procedures/Reserva/transactions/usp_Reserva_Cancelar.sql](../database/03_procedures/Reserva/transactions/usp_Reserva_Cancelar.sql)
- [database/actualizar_crud.sql](../database/actualizar_crud.sql)

**Documentación**

- [README.md](../README.md)
- [docs/README.md](../docs/README.md)
- [docs/diccionario-datos-rentatica.md](../docs/diccionario-datos-rentatica.md)
- [docs/cobertura-crud.md](../docs/cobertura-crud.md)
