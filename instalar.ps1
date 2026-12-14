# Huellero YZ - instalador oficial y recuperacion de respaldos privados.
# No instala ni ejecuta paquetes de respaldo sin firma.
& {
    $ErrorActionPreference = 'Stop'
    $repo = 'm4570r2/huellero-yz-cliente'
    $official = 'https://huellero.carnesdiaz.cl/setup/instalar.ps1'
    if ($env:OS -ne 'Windows_NT' -or $PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere Windows y PowerShell 5.1 o posterior.' }
    Write-Host 'Huellero YZ | Instalacion oficial y respaldo GitHub' -ForegroundColor Cyan
    Write-Host '1. Instalar / actualizar / reparar desde el hosting oficial'
    Write-Host '2. Recuperar Release privada sin firma para el firmador'
    Write-Host '0. Salir'
    $choice = Read-Host 'Seleccione'
    if ($choice -eq '0') { return }
    if ($choice -eq '1') {
        $response = Invoke-WebRequest -UseBasicParsing -Uri $official -MaximumRedirection 0 -TimeoutSec 60
        & ([scriptblock]::Create($response.Content))
        return
    }
    if ($choice -ne '2') { throw 'Opcion no valida.' }
    $vars = @('GH_TOKEN','GITHUB_TOKEN','GH_HOST','GH_PROMPT_DISABLED')
    $saved = @{}
    foreach ($n in $vars) { $saved[$n] = [Environment]::GetEnvironmentVariable($n,'Process') }
    $oldPath = $env:Path
    $oldTls = [Net.ServicePointManager]::SecurityProtocol
    $temp = Join-Path ([IO.Path]::GetTempPath()) ('HuelleroYZ_backup_'+[guid]::NewGuid().ToString('N'))
    function Run-Gh([string]$Exe,[string[]]$Arguments) {
        $ErrorActionPreference = 'Continue'
        $PSNativeCommandUseErrorActionPreference = $false
        & $Exe @Arguments
        if ($LASTEXITCODE -ne 0) { throw 'GitHub CLI: operacion no completada.' }
    }
    function Find-Gh {
        foreach ($p in @("$env:ProgramFiles\GitHub CLI\gh.exe", "$env:LOCALAPPDATA\Microsoft\WinGet\Links\gh.exe")) {
            if (Test-Path -LiteralPath $p -PathType Leaf) { return $p }
        }
        $c = Get-Command gh.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($c) { return $c.Source }
    }
    function Test-Auth([string]$Exe) {
        $ErrorActionPreference = 'Continue'
        $PSNativeCommandUseErrorActionPreference = $false
        & $Exe auth status --hostname github.com 2>$null | Out-Null
        return ($LASTEXITCODE -eq 0)
    }
    try {
        foreach ($n in $vars) { [Environment]::SetEnvironmentVariable($n,$null,'Process') }
        [Net.ServicePointManager]::SecurityProtocol = $oldTls -bor [Net.SecurityProtocolType]::Tls12
        $gh = Find-Gh
        if (!$gh) {
            if ((Read-Host 'Falta GitHub CLI. Instalar mediante WinGet? Escriba SI') -cne 'SI') { throw 'Recuperacion cancelada.' }
            $w = Get-Command winget.exe -CommandType Application -ErrorAction Stop
            Run-Gh $w.Source @('install','--id','GitHub.cli','--exact','--accept-package-agreements','--accept-source-agreements')
            $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine')+';'+[Environment]::GetEnvironmentVariable('Path','User')+';'+$oldPath
            $gh = Find-Gh
            if (!$gh) { throw 'GitHub CLI no localizado; abra PowerShell nuevamente.' }
        }
        if (!(Test-Auth $gh)) { Run-Gh $gh @('auth','login','--hostname','github.com','--git-protocol','https','--web') }
        if (!(Test-Auth $gh)) { throw 'Autenticacion no disponible.' }
        $tag = (Read-Host 'Tag de Release (Enter = ultima Release estable)').Trim()
        if (!$tag) { $tag = (Run-Gh $gh @('api',"repos/$repo/releases/latest",'--jq','.tag_name') | Out-String).Trim() }
        if ($tag -notmatch '^v07\.14\.0\.9\.15-r[1-9][0-9]{0,4}$') { throw 'Tag de Release no valido.' }
        $meta = (Run-Gh $gh @('release','view',$tag,'--repo',$repo,'--json','tagName,isDraft,isPrerelease,assets') | Out-String) | ConvertFrom-Json
        if ($meta.tagName -cne $tag -or $meta.isDraft -ne $false -or $meta.isPrerelease -ne $false) { throw 'Release no estable.' }
        foreach ($name in @('Huellero_YZ_HOSTING_SETUP.zip','SHA256.txt')) {
            $a = @($meta.assets | Where-Object { $_.name -ceq $name })
            $limit = if ($name -eq 'SHA256.txt') { 1024 } else { 157286400 }
            if ($a.Count -ne 1 -or $a[0].size -le 0 -or $a[0].size -gt $limit) { throw ('Adjunto faltante o invalido: '+$name) }
        }
        New-Item -ItemType Directory -Path $temp | Out-Null
        Run-Gh $gh @('release','download',$tag,'--repo',$repo,'--pattern','Huellero_YZ_HOSTING_SETUP.zip','--pattern','SHA256.txt','--dir',$temp)
        $zip = Join-Path $temp 'Huellero_YZ_HOSTING_SETUP.zip'
        $hash = Join-Path $temp 'SHA256.txt'
        foreach ($name in @('Huellero_YZ_HOSTING_SETUP.zip','SHA256.txt')) {
            $a = @($meta.assets | Where-Object { $_.name -ceq $name })[0]
            if ((Get-Item -LiteralPath (Join-Path $temp $name)).Length -ne $a.size) { throw 'Descarga incompleta.' }
        }
        $expected = (Get-Content -LiteralPath $hash -Raw).Trim()
        if ($expected -notmatch '^[A-Fa-f0-9]{64}$' -or (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $expected) { throw 'SHA256 incorrecto. No se guardara el respaldo.' }
        $base = Join-Path $env:USERPROFILE 'HuelleroYZ_Respaldos_GitHub'
        $dest = Join-Path $base ($tag+'_'+(Get-Date -Format yyyyMMdd_HHmmss_fff)+'_'+[guid]::NewGuid().ToString('N').Substring(0,8))
        New-Item -ItemType Directory -Path $dest -Force | Out-Null
        Copy-Item -LiteralPath $zip,$hash -Destination $dest
        Write-Host ('[OK] Respaldo recuperado: '+$dest) -ForegroundColor Green
        Write-Host 'Sin firma Ed25519. No se ha instalado ni ejecutado el contenido. Utilice el firmador autorizado para preparar una publicacion.'
        explorer.exe $dest
    } finally {
        foreach ($n in $vars) { [Environment]::SetEnvironmentVariable($n,$saved[$n],'Process') }
        $env:Path = $oldPath
        [Net.ServicePointManager]::SecurityProtocol = $oldTls
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
