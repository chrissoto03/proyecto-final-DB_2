[CmdletBinding()]
param([Parameter(Mandatory)][string]$Servidor)
$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path "$PSScriptRoot/../..").Path
$sufijo = [Guid]::NewGuid().ToString('N')
$base = "RentaTica_Cierre_$sufijo"
$prefijo = "rt_${sufijo}_"
function NuevaClave { [Convert]::ToBase64String([Security.Cryptography.RandomNumberGenerator]::GetBytes(36)) + 'aA1!' }
function Conexion($catalogo, $login, $clave) {
    $b = [Data.SqlClient.SqlConnectionStringBuilder]::new()
    $b.psbase.DataSource = $Servidor
    $b.psbase.InitialCatalog = $catalogo
    $b.psbase.Encrypt = $true
    $b.psbase.TrustServerCertificate = $true
    $b.psbase.Pooling = $false
    if ($login) { $b.psbase.UserID = $login; $b.psbase.Password = $clave } else { $b.psbase.IntegratedSecurity = $true }
    $c = [Data.SqlClient.SqlConnection]::new($b.ConnectionString)
    $c.Open()
    return $c
}
function Ejecutar($c, $sql) {
    $cmd = $c.CreateCommand()
    $cmd.CommandText = $sql
    try { [void]$cmd.ExecuteNonQuery() } finally { $cmd.Dispose() }
}
function InstalarArchivo($archivo) {
    $sql = [IO.File]::ReadAllText($archivo.FullName) -replace '(?im)^\s*USE\s+RentaTicaDB\s*;?\s*$', ''
    if ($sql -match '(?im)^\s*(USE\s|:connect|:r\s)') { throw "Contexto SQL inesperado en $archivo" }
    foreach ($lote in ($sql -split '(?im)^\s*GO\s*$')) {
        if ($lote.Trim()) { Ejecutar $db $lote }
    }
}
function PuertoLibre {
    $s = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
    $s.Start()
    try { return $s.LocalEndpoint.Port } finally { $s.Stop() }
}
function Esperar($url, $proceso) {
    for ($i=0; $i -lt 75; $i++) {
        if ($proceso.HasExited) { throw "Terminó el servicio para $url" }
        try { if ((Invoke-WebRequest $url -TimeoutSec 2).StatusCode -eq 200) { return } } catch {}
        Start-Sleep -Milliseconds 400
    }
    throw "Tiempo agotado para $url"
}
function Iniciar($exe, $carpeta, $argumentos, $variables) {
    $p = [Diagnostics.ProcessStartInfo]::new()
    $p.FileName = $exe
    $p.WorkingDirectory = $carpeta
    $p.UseShellExecute = $false
    $p.CreateNoWindow = $true
    foreach ($arg in $argumentos) { $p.ArgumentList.Add($arg) }
    foreach ($k in $variables.Keys) { $p.Environment[$k] = $variables[$k] }
    return [Diagnostics.Process]::Start($p)
}
$master = Conexion master
$claves = @{}
$perfiles = 'app_admin','app_user','app_readonly'
foreach ($perfil in $perfiles) { $claves[$perfil] = NuevaClave }
try {
    Ejecutar $master "CREATE DATABASE [$base]"
    $creada = $true
    $db = Conexion $base
    Ejecutar $db 'CREATE SCHEMA renta AUTHORIZATION dbo'
    $dir = "$raiz/database"
    Get-ChildItem "$dir/00_schema/01_tablas/*.sql" | Sort-Object Name | ForEach-Object { InstalarArchivo $_ }
    InstalarArchivo (Get-Item "$dir/01_seed/02_datos_iniciales.sql")
    foreach ($fn in 'fn_HashPassword','fn_VerificarPassword','fn_ClientesDelNegocio','fn_RolRequiereNegocio','fn_CalcularMontoAlquiler','fn_EquipoEstaDisponible','fn_EquiposDisponibles') {
        InstalarArchivo (Get-ChildItem "$dir/02_functions" -Recurse -Filter "$fn.sql")
    }
    Get-ChildItem "$dir/03_procedures","$dir/04_triggers" -Recurse -Filter '*.sql' | Sort-Object FullName | ForEach-Object { InstalarArchivo $_ }
    InstalarArchivo (Get-Item "$dir/06_validation/01_verificar_inventario_objetos.sql")
    Ejecutar $db "IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('renta'))<>12 THROW 51010,'Inventario de tablas incorrecto.',1"
    $argsInst = @{Servidor=$Servidor; Base=$base; Prefijo=$prefijo; ConfiarCertificadoLocal=$true}
    foreach ($par in @(@('ClaveAdmin','app_admin'),@('ClaveApi','app_user'),@('ClaveLectura','app_readonly'))) {
        $argsInst[$par[0]] = ConvertTo-SecureString $claves[$par[1]] -AsPlainText -Force
    }
    & "$PSScriptRoot/instalar.ps1" @argsInst
    $instalado = $true
    $rutas = (Get-ChildItem "$raiz/backend/src/routes/*.js" | Get-Content -Raw) -join "`n"
    $directos = [regex]::Matches($rutas,"'renta\.(usp_\w+)'") | ForEach-Object { $_.Groups[1].Value }
    $gestion = [regex]::Matches($rutas,"operation\('(\w+)'") | ForEach-Object { 'usp_'+$_.Groups[1].Value }
    $esperados = @($directos + $gestion | Sort-Object -Unique)
    $grants = [regex]::Matches((Get-Content "$PSScriptRoot/permisos.sql" -Raw),'renta\.(\w+) TO rt_api;') | ForEach-Object { $_.Groups[1].Value }
    if (Compare-Object $esperados $grants) { throw 'Las rutas difieren de los grants.' }
    Ejecutar $db "IF EXISTS (SELECT 1 FROM sys.sql_expression_dependencies d JOIN sys.objects o ON o.object_id=d.referencing_id WHERE o.schema_id=SCHEMA_ID('renta') AND d.referenced_schema_name='renta' AND d.referenced_id IS NULL) THROW 51010,'Dependencia sin resolver.',1;"
    foreach ($perfil in $perfiles) {
        $cuenta = Conexion $base ($prefijo+$perfil) $claves[$perfil]
        try {
            Ejecutar $cuenta "IF ORIGINAL_LOGIN() <> '$prefijo$perfil' OR USER_NAME() <> '$prefijo$perfil' OR IS_SRVROLEMEMBER('sysadmin')<>0 OR IS_ROLEMEMBER('db_owner')<>0 THROW 51010,'Perfil incorrecto.',1"
            $permitido = switch ($perfil) {
                app_admin { "EXEC renta.usp_Mantenimiento_Listar @negocio_id=1" }
                app_user { "EXEC renta.usp_Rol_Listar" }
                app_readonly { "EXEC renta.usp_Reporte_InventarioPorCategoria @negocio_id=1" }
            }
            Ejecutar $cuenta $permitido
            $rol = @{app_admin='rt_admin';app_user='rt_api';app_readonly='rt_lectura'}[$perfil]
            $lista = [regex]::Matches((Get-Content "$PSScriptRoot/permisos.sql" -Raw), "renta\.(\w+) TO ${rol};")
            foreach ($obj in $lista) {
                $nombre = $obj.Groups[1].Value
                Ejecutar $cuenta "IF COALESCE(HAS_PERMS_BY_NAME('renta.$nombre','OBJECT','EXECUTE'),0)<>1 THROW 51010,'Falta privilegio de objeto.',1"
            }
            $denegado = if ($perfil -eq 'app_admin') { 'renta.usp_Pago_Registrar' } else { 'renta.usp_Usuario_CrearEmpleado' }
            foreach ($q in @('SELECT TOP(0) * FROM renta.Usuario', "EXEC $denegado")) {
                try { Ejecutar $cuenta $q; throw 'Operación fuera de perfil permitida.' }
                catch [Data.SqlClient.SqlException] { if ($_.Exception.Number -ne 229) { throw } }
            }
        } finally { $cuenta.Dispose() }
    }
    Write-Host "Tres perfiles verificados; $($esperados.Count) procedimientos del API; dependencias resueltas."
    $claveWeb = NuevaClave
    $cmd = $db.CreateCommand()
    $cmd.CommandText = @"
DECLARE @n int,@u int;
EXEC renta.usp_Negocio_Crear @nombre='Cierre',@email_contacto='cierre@prueba.test',@negocio_id=@n OUTPUT;
EXEC renta.usp_Usuario_CrearEmpleado @nombre_completo='Admin',@email='admin@prueba.test',@password=@clave,@rol_nombre='Administrador',@negocio_id=@n,@usuario_id=@u OUTPUT;
EXEC renta.usp_Usuario_CrearEmpleado @nombre_completo='Operador',@email='operador@prueba.test',@password=@clave,@rol_nombre='Operador',@negocio_id=@n,@usuario_id=@u OUTPUT;
"@
    [void]$cmd.Parameters.AddWithValue('@clave',$claveWeb)
    [void]$cmd.ExecuteNonQuery()
    $port = PuertoLibre
    $api = "http://localhost:$port"
    $apiEnv = @{PORT="$port"; DB_SERVER=$Servidor; DB_NAME=$base; DB_USER=$prefijo+'app_user'; DB_PASSWORD=$claves.app_user; JWT_SECRET=(NuevaClave); DB_TRUST_CERTIFICATE='true'; DB_EXPECT_LOGIN=$prefijo+'app_user'}
    $node = Iniciar 'node' "$raiz/backend" @('src/server.js') $apiEnv
    Esperar "$api/health" $node
    function Peticion($ruta,$metodo='GET',$datos,$jwt,$status=200) {
        $headers = @{}
        if ($jwt) { $headers.Authorization = "Bearer $jwt" }
        $opt = @{Uri="$api/api/$ruta";Method=$metodo;Headers=$headers;SkipHttpErrorCheck=$true}
        if ($datos) { $opt.ContentType='application/json'; $opt.Body=$datos | ConvertTo-Json -Compress }
        $r=Invoke-WebRequest @opt
        if ($r.StatusCode -ne $status) { throw "$metodo $ruta HTTP $($r.StatusCode) (esperado $status)" }
        return ($r.Content | ConvertFrom-Json)
    }
    $admin = (Peticion 'auth/login' POST @{email='admin@prueba.test';password=$claveWeb}).token
    $op = (Peticion 'auth/login' POST @{email='operador@prueba.test';password=$claveWeb}).token
    $categoria = @{nombre='Temporal';tarifa_hora=10;tarifa_dia=40;monto_deposito=0}
    $id = (Peticion categorias POST $categoria $admin 201).categoria_id
    $categoria.nombre='Actualizada'
    $null=Peticion "categorias/$id" PUT $categoria $admin
    if ((Peticion "categorias/$id" GET $null $admin).nombre -ne $categoria.nombre) { throw 'Categoría incorrecta.' }
    $null=Peticion "categorias/$id" DELETE $null $admin
    $null=Peticion categorias POST $categoria $op 403
    $id = (Peticion categorias POST $categoria $admin 201).categoria_id
    $equipo=(Peticion equipos POST @{categoria_id=$id;codigo_interno='CIERRE'} $op 201).equipo_id
    $cliente=(Peticion clientes POST @{nombre_completo='Cliente';email='cliente@prueba.test';password=(NuevaClave)} $op 201).usuario_id
    $pago=(Peticion metodos-pago GET $null $op).datos[0].metodo_pago_id
    $fecha=Get-Date
    $res=Peticion reservas POST @{cliente_id=$cliente;equipo_ids=@($equipo);tipo_reserva='Walk-in';fecha_inicio=$fecha.ToString('s');fecha_fin=$fecha.AddDays(1).ToString('s')} $op 201
    $null=Peticion "devoluciones/$($res.detalles[0].detalle_id)" POST @{estado_devolucion='Bueno'} $op
    $ruta="reservas/$($res.reserva_id)"
    $saldo=(Peticion $ruta GET $null $op).reserva.saldo
    $cobro=Peticion "$ruta/pagos" POST @{metodo_pago_id=$pago;monto=$saldo} $op 201
    if ($saldo -le 0 -or $cobro.reserva.saldo -ne 0) { throw 'Saldo final incorrecto.' }
    $webPort=PuertoLibre
    $web="http://localhost:$webPort"
    $razorDir="$raiz/cliente-dotnet/ClienteRentaTica"
    $razor=Iniciar 'dotnet' $razorDir @('run','--no-build','--no-launch-profile','--urls',$web) @{RentaTicaApi__BaseUrl=$api}
    Esperar $web $razor
    $html=Invoke-WebRequest $web -SessionVariable sesion
    $csrf=[regex]::Match($html.Content,'name="__RequestVerificationToken"[^>]*value="([^"]+)"').Groups[1].Value
    $inicio=Invoke-WebRequest "$web/?handler=Login" -Method Post -WebSession $sesion -Body @{'Input.Email'='operador@prueba.test';'Input.Password'=$claveWeb;__RequestVerificationToken=$csrf}
    if ($inicio.Content -notmatch 'Cerrar sesión') { throw 'Razor no confirmó la sesión.' }
    Write-Host 'Health, ambos logins, CRUD, rechazo 403, Walk-in, devolución, saldo cero y login Razor verificados.'
} finally {
    foreach ($p in @($razor,$node)) { if ($p -and !$p.HasExited) { $p.Kill($true); $p.WaitForExit() } }
    if ($db) { $db.Dispose() }
    try {
        if ($creada) { Ejecutar $master "ALTER DATABASE [$base] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$base]" }
        if ($instalado) { foreach ($perfil in $perfiles) { Ejecutar $master "DROP LOGIN [$prefijo$perfil]" } }
        if ($creada) { Ejecutar $master "IF DB_ID('$base') IS NOT NULL OR EXISTS (SELECT 1 FROM sys.server_principals WHERE LEFT(name,LEN('$prefijo'))='$prefijo') THROW 51010,'Limpieza incompleta.',1"; Write-Host 'Limpieza confirmada en los catálogos.' }
    } finally { $master.Dispose() }
}
