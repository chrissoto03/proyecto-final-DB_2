[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Servidor,
    [Parameter(Mandatory)][string]$Base,
    [ValidatePattern('^[a-zA-Z0-9_]{0,80}$')][string]$Prefijo = '',
    [Security.SecureString]$ClaveAdmin,
    [Security.SecureString]$ClaveApi,
    [Security.SecureString]$ClaveLectura,
    [switch]$ConfiarCertificadoLocal
)
$ErrorActionPreference = 'Stop'
if (!$ClaveAdmin) { $ClaveAdmin = Read-Host 'Clave para administración' -AsSecureString }
if (!$ClaveApi) { $ClaveApi = Read-Host 'Clave para el API' -AsSecureString }
if (!$ClaveLectura) { $ClaveLectura = Read-Host 'Clave para auditoría' -AsSecureString }
$builder = [Data.SqlClient.SqlConnectionStringBuilder]::new()
$builder.psbase.DataSource = $Servidor
$builder.psbase.InitialCatalog = $Base
$builder.psbase.IntegratedSecurity = $true
$builder.psbase.Encrypt = $true
$builder.psbase.TrustServerCertificate = $ConfiarCertificadoLocal.IsPresent
$cn = [Data.SqlClient.SqlConnection]::new($builder.ConnectionString)
try {
    $cn.Open()
    $tx = $cn.BeginTransaction()
    $cmd = $cn.CreateCommand()
    $cmd.Transaction = $tx
    $cmd.CommandText = Get-Content "$PSScriptRoot/permisos.sql" -Raw -Encoding utf8
    [void]$cmd.ExecuteNonQuery()
    $cmd.CommandText = Get-Content "$PSScriptRoot/principal.sql" -Raw -Encoding utf8
    foreach ($parametro in 'nombre', 'rol', 'clave') {
        [void]$cmd.Parameters.Add("@$parametro", [Data.SqlDbType]::NVarChar, 128)
    }
    foreach ($perfil in @(
        @('app_admin','rt_admin',$ClaveAdmin),
        @('app_user','rt_api',$ClaveApi),
        @('app_readonly','rt_lectura',$ClaveLectura)
    )) {
        if ($perfil[2].Length -gt 128) { throw 'La clave supera los 128 caracteres.' }
        $cmd.Parameters['@nombre'].Value = $Prefijo + $perfil[0]
        $cmd.Parameters['@rol'].Value = $perfil[1]
        $cmd.Parameters['@clave'].Value = [Net.NetworkCredential]::new('', $perfil[2]).Password
        [void]$cmd.ExecuteNonQuery()
        $cmd.Parameters['@clave'].Value = [DBNull]::Value
    }
    $tx.Commit()
} catch {
    if ($tx -and $tx.Connection) { $tx.Rollback() }
    throw
} finally { $cn.Dispose() }
