param([switch]$Servidor)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Write-Utf8($Path, $Content) {
    [IO.File]::WriteAllText($Path, $Content, (New-Object Text.UTF8Encoding($false)))
}

function Get-Java21 {
    $Candidates = @()
    if ($env:CONVERGENCIA_JAVA) { $Candidates += $env:CONVERGENCIA_JAVA }
    $OnPath = Get-Command java -ErrorAction SilentlyContinue
    if ($OnPath) { $Candidates += $OnPath.Source }
    $Runtime = Join-Path $PSScriptRoot 'runtime'
    if (Test-Path $Runtime) {
        $Candidates += @(Get-ChildItem $Runtime -Recurse -Filter java.exe | ForEach-Object { $_.FullName })
    }
    foreach ($Candidate in $Candidates) {
        if (Test-Path $Candidate) {
            $Info = New-Object Diagnostics.ProcessStartInfo
            $Info.FileName = $Candidate
            $Info.Arguments = '-version'
            $Info.UseShellExecute = $false
            $Info.RedirectStandardError = $true
            $Info.RedirectStandardOutput = $true
            $Info.CreateNoWindow = $true
            $Process = New-Object Diagnostics.Process
            $Process.StartInfo = $Info
            $Process.Start() | Out-Null
            $Output = $Process.StandardError.ReadToEnd() + $Process.StandardOutput.ReadToEnd()
            $Process.WaitForExit()
            if ($Output -match 'version "21[.\"]') { return $Candidate }
        }
    }
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'Este pacote requer Windows 64 bits.' }
    Write-Host 'Baixando Java 21 oficial do Eclipse Adoptium...'
    $Meta = (Get-Content (Join-Path $PSScriptRoot 'java-runtime.json') -Raw | ConvertFrom-Json).windows
    $Target = Join-Path $Runtime 'windows'
    New-Item $Target -ItemType Directory -Force | Out-Null
    $Archive = Join-Path $Runtime 'java21-windows.zip'
    Invoke-WebRequest -UseBasicParsing -Uri $Meta.url -OutFile $Archive
    if ((Get-FileHash $Archive -Algorithm SHA256).Hash.ToLowerInvariant() -ne $Meta.sha256) {
        Remove-Item $Archive
        throw 'Checksum do Java nao confere. Tente novamente.'
    }
    Expand-Archive -LiteralPath $Archive -DestinationPath $Target -Force
    Remove-Item $Archive
    return (Get-ChildItem $Target -Recurse -Filter java.exe | Select-Object -First 1).FullName
}

function Move-OldMods($Directory, $Allowed) {
    $Foreign = @(Get-ChildItem $Directory -Filter '*.jar' | Where-Object { $_.Name -notin $Allowed })
    if ($Foreign.Count -gt 0) {
        $Backup = Join-Path $PSScriptRoot ('backups\mods-anteriores-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
        New-Item $Backup -ItemType Directory -Force | Out-Null
        foreach ($File in $Foreign) { Move-Item -LiteralPath $File.FullName -Destination $Backup }
        Write-Host "$($Foreign.Count) mods de outros packs guardados em $Backup"
    }
}

try {
    $Lock = @(Get-Content (Join-Path $PSScriptRoot 'mods.lock.json') -Raw | ConvertFrom-Json)
    Write-Host 'Verificando os mods do pacote...'
    foreach ($Mod in $Lock) {
        $File = Join-Path (Join-Path $Root 'mods') $Mod.filename
        if (-not (Test-Path $File)) { throw "Falta $($Mod.filename). Extraia o ZIP novamente." }
        if ((Get-FileHash -LiteralPath $File -Algorithm SHA512).Hash.ToLowerInvariant() -ne $Mod.sha512) {
            throw "Arquivo alterado: $($Mod.filename). Extraia o ZIP novamente."
        }
    }
    $Java = Get-Java21
    $Version = (Get-Content (Join-Path $PSScriptRoot 'loader-version.txt') -Raw).Trim()
    $Installer = Join-Path $PSScriptRoot 'neoforge-installer.jar'
    $Expected = ((Get-Content (Join-Path $PSScriptRoot 'neoforge-installer.sha256') -Raw).Trim() -split '\s+')[0]
    if ((Get-FileHash $Installer -Algorithm SHA256).Hash.ToLowerInvariant() -ne $Expected) {
        throw 'Instalador do NeoForge alterado. Extraia o ZIP novamente.'
    }
    $Allowed = @($Lock | ForEach-Object { $_.filename })

    if ($Servidor) {
        $Target = Join-Path $PSScriptRoot 'servidor'
        $ServerMods = Join-Path $Target 'mods'
        New-Item $ServerMods -ItemType Directory -Force | Out-Null
        Move-OldMods $ServerMods $Allowed
        foreach ($Mod in $Lock) {
            Copy-Item -LiteralPath (Join-Path (Join-Path $Root 'mods') $Mod.filename) -Destination $ServerMods -Force
        }
        $ServerKube = Join-Path $Target 'kubejs'
        New-Item $ServerKube -ItemType Directory -Force | Out-Null
        Copy-Item -Path (Join-Path $Root 'kubejs\*') -Destination $ServerKube -Recurse -Force
        foreach ($Folder in @('config', 'defaultconfigs')) {
            $Destination = Join-Path $Target $Folder
            New-Item $Destination -ItemType Directory -Force | Out-Null
            Copy-Item -Path (Join-Path $Root ($Folder + '\*')) -Destination $Destination -Recurse -Force
        }
        Push-Location $Target
        try {
            & $Java '-jar' $Installer '--installServer' $Target
            if ($LASTEXITCODE -ne 0) { throw 'Falha ao instalar o servidor NeoForge.' }
        } finally { Pop-Location }
        Write-Utf8 (Join-Path $Target 'user_jvm_args.txt') "-Xms1G`n-Xmx4G`n"
        if (-not (Test-Path (Join-Path $Target 'eula.txt'))) {
            Write-Utf8 (Join-Path $Target 'eula.txt') "eula=false`n"
        }
        if (-not (Test-Path (Join-Path $Target 'server.properties'))) {
            Write-Utf8 (Join-Path $Target 'server.properties') "motd=Convergencia - Industria, magia e aventura`nmax-players=6`nonline-mode=true`npvp=true`nview-distance=6`nsimulation-distance=4`nlevel-name=convergencia`n"
        }
        $Start = "@echo off`r`ncd /d `"%~dp0`"`r`n`"$Java`" @user_jvm_args.txt @libraries\net\neoforged\neoforge\$Version\win_args.txt nogui`r`npause`r`n"
        Write-Utf8 (Join-Path $Target 'INICIAR.bat') $Start
        Write-Host "Servidor preparado em $Target"
        Write-Host 'Leia https://aka.ms/MinecraftEULA; se concordar, mude eula=false para eula=true.'
        Write-Host 'Depois execute INICIAR.bat.'
        exit 0
    }

    Move-OldMods (Join-Path $Root 'mods') $Allowed
    $ProfilesPath = Join-Path $Root 'launcher_profiles.json'
    $Original = '{"profiles":{}}'
    if (Test-Path $ProfilesPath) { $Original = Get-Content $ProfilesPath -Raw -Encoding UTF8 }
    $Profiles = $Original | ConvertFrom-Json
    if (-not $Profiles.profiles) { $Profiles | Add-Member -MemberType NoteProperty -Name profiles -Value ([PSCustomObject]@{}) -Force }
    $Backup = Join-Path $PSScriptRoot 'backups'
    New-Item $Backup -ItemType Directory -Force | Out-Null
    Write-Utf8 (Join-Path $Backup ('launcher_profiles-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.json')) $Original
    Write-Utf8 $ProfilesPath $Original
    Push-Location $Root
    try {
        & $Java '-jar' $Installer '--installClient' $Root
        if ($LASTEXITCODE -ne 0) { throw 'Falha ao instalar o cliente NeoForge.' }
    } finally {
        Write-Utf8 $ProfilesPath $Original
        Pop-Location
    }
    $JavaGui = Join-Path (Split-Path -Parent $Java) 'javaw.exe'
    if (-not (Test-Path $JavaGui)) { $JavaGui = $Java }
    $Stamp = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ss.fffZ')
    $PackProfile = [PSCustomObject]@{
        name='Convergencia 2.0'; type='custom'; created=$Stamp; lastUsed=$Stamp;
        lastVersionId="neoforge-$Version"; gameDir=$Root; javaDir=$JavaGui;
        javaArgs='-Xms1G -Xmx4G -XX:+UseG1GC'; icon='Crafting_Table'
    }
    $Profiles.profiles | Add-Member -MemberType NoteProperty -Name 'convergencia-2-0' -Value $PackProfile -Force
    Write-Utf8 $ProfilesPath ($Profiles | ConvertTo-Json -Depth 100)
    Write-Host ''
    Write-Host 'Pronto! Abra o Minecraft Launcher e selecione Convergencia 2.0.'
    Write-Host 'Objetivos: tecla L > Convergencia. RAM inicial: 4 GB.'
} catch {
    Write-Host "Falha: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
