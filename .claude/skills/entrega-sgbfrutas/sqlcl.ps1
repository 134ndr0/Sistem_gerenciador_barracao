<#
  Roda SQL no SGBFRUTAS (conexão salva 'sgbfrutas', usuário CAFRUTAS) pelo SQLcl.

  -Script  arquivo .sql/.pks/.pkb a executar (lido como Windows-1252 por padrão)
  -Sql     texto SQL avulso (alternativa a -Script)
  -Encoding  codificação usada para LER o arquivo (padrão windows-1252)

  Exemplos:
    .\sqlcl.ps1 -Script "PACKAGES\VENDA\pk_venda.pkb"
    .\sqlcl.ps1 -Sql "select object_name, status from user_objects where status <> 'VALID';"

  TNS_ADMIN é definido só para o processo do SQLcl.
#>
param(
    [string]$Script,
    [string]$Sql,
    [string]$Encoding = 'windows-1252'
)

$ErrorActionPreference = 'Stop'
if (-not $Script -and -not $Sql) { throw 'Informe -Script ou -Sql.' }

$sqlcl     = 'C:\sqlcl-latest\sqlcl\bin\sql.exe'
$tnsAdmin  = 'C:\Oracle\instantclient-basic-windows.x64-23.26.3.0.0\instantclient_23_26\network\admin'
$wrapper   = Join-Path ([IO.Path]::GetTempPath()) ("sgbfrutas_" + [guid]::NewGuid().ToString('N') + '.sql')

$linhas = @("set encoding $Encoding", 'set pagesize 200', 'set linesize 300', 'set serveroutput on size unlimited', 'set define off')
if ($Script) { $linhas += '@"' + (Resolve-Path $Script).Path + '"' }
$linhas += 'exit'
[IO.File]::WriteAllLines($wrapper, $linhas, [Text.Encoding]::ASCII)

if ($Sql) {
    $tmpSql = Join-Path ([IO.Path]::GetTempPath()) ("sgbfrutas_q_" + [guid]::NewGuid().ToString('N') + '.sql')
    $cp = [Text.Encoding]::GetEncoding($Encoding)
    [IO.File]::WriteAllText($tmpSql, $Sql + "`r`n", $cp)
    $conteudo = [IO.File]::ReadAllLines($wrapper)
    [IO.File]::WriteAllLines($wrapper, @($conteudo[0..4] + ('@"' + $tmpSql + '"') + 'exit'), [Text.Encoding]::ASCII)
}

try {
    $psi = New-Object System.Diagnostics.ProcessStartInfo $sqlcl, ("-thin -S -name sgbfrutas `"@$wrapper`"")
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.RedirectStandardInput = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $psi.EnvironmentVariables['TNS_ADMIN'] = $tnsAdmin
    $p = [Diagnostics.Process]::Start($psi)
    $p.StandardInput.Close()
    $out = $p.StandardOutput.ReadToEndAsync()
    $null = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit(300000)) { $p.Kill(); throw 'SQLcl não terminou em 5 minutos.' }
    $out.Result -replace '\x1b\[[0-9;]*m', ''
}
finally {
    Remove-Item $wrapper -ErrorAction SilentlyContinue
    if ($Sql) { Remove-Item $tmpSql -ErrorAction SilentlyContinue }
}
