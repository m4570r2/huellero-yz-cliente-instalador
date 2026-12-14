# Huellero YZ - descargador para firma local, version 1.1.0.
# No instala ni ejecuta paquetes de respaldo sin firma.
& {
    $ErrorActionPreference = 'Stop'
    $repo = 'm4570r2/huellero-yz-cliente'
    if ($env:OS -ne 'Windows_NT' -or $PSVersionTable.PSVersion -lt [version]'5.1') { throw 'Se requiere Windows y PowerShell 5.1 o posterior.' }
    Write-Host 'Huellero YZ | Descarga de paquetes para firma local 1.1.0' -ForegroundColor Cyan
    Write-Host 'Solo descarga: no instala, no firma y no publica en el hosting.'
    $vars = @('GH_TOKEN','GITHUB_TOKEN','GH_HOST','GH_PROMPT_DISABLED')
    $saved = @{}
    foreach ($n in $vars) { $saved[$n] = [Environment]::GetEnvironmentVariable($n,'Process') }
    $oldPath = $env:Path
    $oldTls = [Net.ServicePointManager]::SecurityProtocol
    $temp = Join-Path ([IO.Path]::GetTempPath()) ('HuelleroYZ_backup_'+[guid]::NewGuid().ToString('N'))
    $stage = $null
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
        $repoInfo = (Run-Gh $gh @('repo','view',$repo,'--json','nameWithOwner,isPrivate') | Out-String) | ConvertFrom-Json
        if ($repoInfo.nameWithOwner -ine $repo -or $repoInfo.isPrivate -ne $true) { throw 'El repositorio de respaldo debe ser privado y coincidir con el configurado.' }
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
        # Inspect only the manifest; never extract or execute the package.
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $archive = [IO.Compression.ZipFile]::OpenRead($zip)
        try {
            $entries = @($archive.Entries | Where-Object { $_.FullName -ceq 'public/setup/version.json' })
            if ($entries.Count -ne 1 -or $entries[0].Length -le 0 -or $entries[0].Length -gt 1048576) { throw 'Manifiesto HOSTING_SETUP ausente o invalido.' }
            $reader = New-Object IO.StreamReader($entries[0].Open())
            try { $manifest = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
            $build = [int]($tag -replace '^v07\.14\.0\.9\.15-r','')
            if ($manifest.schema -ne 1 -or $manifest.family -cne 'huellero-yz-terminal' -or $manifest.build -ne $build -or $manifest.version -cne "07.14.0.9.15 R$build") { throw 'La version del manifiesto no coincide con la Release.' }
            if ($manifest.PSObject.Properties.Name -contains 'firma_r14') { throw 'El paquete ya contiene una firma Ed25519. Se requiere el original sin firma.' }
            if ($manifest.manager -cne 'gestor_r4.py' -or $manifest.package -cne "Huellero_YZ_07.14.0.9.15_R${build}_CLIENTE_WINDOWS.zip") { throw 'Paquete o gestor no compatible.' }
            foreach ($item in @('public/setup/gestor_r4.py', ('public/setup/paquetes/'+$manifest.package))) {
                if (@($archive.Entries | Where-Object { $_.FullName -ceq $item }).Count -ne 1) { throw ('Falta un componente: '+$item) }
            }
        } finally { $archive.Dispose() }
        $base = Join-Path $env:USERPROFILE 'HuelleroYZ_Respaldos_GitHub'
        $parent = Join-Path $base $tag
        $folder = 'firma_'+[IO.Path]::GetFileNameWithoutExtension($zip)
        $dest = Join-Path $parent $folder
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
        if (Test-Path -LiteralPath $dest) { throw ('La carpeta ya existe y no se sobrescribira: '+$dest) }
        $stage = Join-Path $parent ('.descarga_'+[guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $stage | Out-Null
        Copy-Item -LiteralPath $zip,$hash -Destination $stage
        if ((Get-FileHash -LiteralPath (Join-Path $stage 'Huellero_YZ_HOSTING_SETUP.zip') -Algorithm SHA256).Hash -ne $expected -or (Get-Content -LiteralPath (Join-Path $stage 'SHA256.txt') -Raw).Trim() -ne $expected) { throw 'Error de integridad al copiar.' }
        [IO.Directory]::Move($stage,$dest)
        $stage = $null
        Write-Host ('[OK] Paquete listo para firmar: '+$dest) -ForegroundColor Green
        Write-Host ('Version: '+$manifest.version)
        Write-Host ('SHA256: '+$expected)
        Write-Host 'Abra Firmador Huellero YZ > Seleccionar ZIP y elija Huellero_YZ_HOSTING_SETUP.zip.'
        Write-Host 'Conserve SHA256.txt como referencia. Revise BASES y autorice la firma en el firmador.'
        Write-Host 'No se instalo, firmo ni publico ningun archivo.'
        explorer.exe $dest
    } finally {
        foreach ($n in $vars) { [Environment]::SetEnvironmentVariable($n,$saved[$n],'Process') }
        $env:Path = $oldPath
        [Net.ServicePointManager]::SecurityProtocol = $oldTls
        if ($stage -and (Test-Path -LiteralPath $stage)) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
