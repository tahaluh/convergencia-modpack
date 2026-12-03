$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Agent = 'Mozilla/5.0 Convergencia/2.1'

function Get-CheckedFile($Url, $Path, $Hash, $Algorithm) {
    if ((Test-Path -LiteralPath $Path) -and ((Get-FileHash -LiteralPath $Path -Algorithm $Algorithm).Hash.ToLowerInvariant() -eq $Hash)) { return }
    $Parent = Split-Path -Parent $Path
    New-Item $Parent -ItemType Directory -Force | Out-Null
    $Temp = $Path + '.part'
    for ($Attempt = 1; $Attempt -le 3; $Attempt++) {
        try {
            Invoke-WebRequest -UseBasicParsing -UserAgent $Agent -Uri $Url -OutFile $Temp
            if ((Get-FileHash -LiteralPath $Temp -Algorithm $Algorithm).Hash.ToLowerInvariant() -ne $Hash) { throw "Hash incorreto: $Path" }
            Move-Item -LiteralPath $Temp -Destination $Path -Force
            return
        } catch {
            if (Test-Path -LiteralPath $Temp) { Remove-Item -LiteralPath $Temp }
            if ($Attempt -eq 3) { throw }
        }
    }
}

function Write-NbtString($Writer, $Text) {
    $Bytes = [Text.Encoding]::UTF8.GetBytes($Text)
    $Writer.Write([byte](($Bytes.Length -shr 8) -band 255))
    $Writer.Write([byte]($Bytes.Length -band 255))
    $Writer.Write([byte[]]$Bytes)
}

try {
    Start-Transcript -Path (Join-Path $PSScriptRoot 'instalacao.log') -Append | Out-Null
    Write-Host ''
    Write-Host 'CONVERGENCIA - INSTALAR E JOGAR'
    Write-Host 'Na primeira vez, aguarde os downloads. Nas proximas, use o mesmo JOGAR.bat.'
    Write-Host ''
    $Meta = Get-Content (Join-Path $PSScriptRoot 'downloads.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $Mods = @(Get-Content (Join-Path $PSScriptRoot 'mods.lock.json') -Raw -Encoding UTF8 | ConvertFrom-Json)
    $Index = 0
    foreach ($Mod in $Mods) {
        $Index++
        Write-Progress -Activity 'Preparando os mods da turma' -Status "$Index de $($Mods.Count): $($Mod.name)" -PercentComplete (($Index / $Mods.Count) * 100)
        Get-CheckedFile $Mod.url (Join-Path (Join-Path $Root 'mods') $Mod.filename) $Mod.sha512 'SHA512'
    }
    Write-Progress -Activity 'Preparando os mods da turma' -Completed
    Write-Host 'Mods conferidos. Preparando o Minecraft e o launcher...'
    Get-CheckedFile $Meta.loader.url (Join-Path $PSScriptRoot 'neoforge-installer.jar') $Meta.loader.sha256 'SHA256'
    $Launcher = Join-Path $PSScriptRoot 'SKlauncher-3.2.18.jar'
    Get-CheckedFile $Meta.launcher.url $Launcher $Meta.launcher.sha256 'SHA256'
    $ProfilesFile = Join-Path $Root 'launcher_profiles.json'
    $NeedsInstall = -not (Test-Path (Join-Path $Root 'versions\neoforge-21.1.268\neoforge-21.1.268.json'))
    if (-not $NeedsInstall) {
        try {
            $Profiles = Get-Content $ProfilesFile -Raw -Encoding UTF8 | ConvertFrom-Json
            $Pack = $Profiles.profiles.'convergencia-2-0'
            $NeedsInstall = ($Pack.gameDir -ne $Root) -or (-not $Pack.javaDir) -or (-not (Test-Path -LiteralPath $Pack.javaDir))
        } catch { $NeedsInstall = $true }
    }
    if ($NeedsInstall) { & (Join-Path $PSScriptRoot 'instalar-windows.ps1') }
    $Profiles = Get-Content $ProfilesFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $Pack = $Profiles.profiles.'convergencia-2-0'
    $Pack.name = 'Convergencia 2.1'
    $Ram = '4G'
    try { if ((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory -ge 14GB) { $Ram = '5G' } } catch {}
    $Pack.javaArgs = "-Xms1G -Xmx$Ram -XX:+UseG1GC"
    $Profiles | Add-Member -NotePropertyName selectedProfile -NotePropertyValue 'convergencia-2-0' -Force
    [IO.File]::WriteAllText($ProfilesFile, ($Profiles | ConvertTo-Json -Depth 100), (New-Object Text.UTF8Encoding($false)))
    $OptionsFile = Join-Path $Root 'options.txt'
    if (-not (Test-Path $OptionsFile)) {
        [IO.File]::WriteAllText($OptionsFile, "lang:pt_br`nrenderDistance:6`nsimulationDistance:4`n", (New-Object Text.UTF8Encoding($false)))
    }
    try {
        $Server = Invoke-RestMethod -Uri $Meta.server_manifest -UserAgent $Agent
        if ($Server.endereco) {
            Write-Host "Servidor: $($Server.endereco)"
            $ServersFile = Join-Path $Root 'servers.dat'
            if (-not (Test-Path $ServersFile)) {
                $Memory = New-Object IO.MemoryStream
                $Writer = New-Object IO.BinaryWriter($Memory)
                $Writer.Write([byte]10); Write-NbtString $Writer ''
                $Writer.Write([byte]9); Write-NbtString $Writer 'servers'
                $Writer.Write([byte[]]@(10,0,0,0,1))
                $Writer.Write([byte]8); Write-NbtString $Writer 'name'; Write-NbtString $Writer 'Convergencia 2.1'
                $Writer.Write([byte]8); Write-NbtString $Writer 'ip'; Write-NbtString $Writer $Server.endereco
                $Writer.Write([byte[]]@(0,0))
                [IO.File]::WriteAllBytes($ServersFile, $Memory.ToArray())
                $Writer.Dispose(); $Memory.Dispose()
            }
        } else { Write-Host 'O dono ainda esta preparando o endereco publico. O jogo ja pode abrir.' }
    } catch { Write-Host 'Nao consegui consultar o endereco do servidor. O jogo ja pode abrir.' }
    try {
        $Desktop = [Environment]::GetFolderPath('Desktop')
        $Shell = New-Object -ComObject WScript.Shell
        $Shortcut = $Shell.CreateShortcut((Join-Path $Desktop 'Convergencia.lnk'))
        $Shortcut.TargetPath = Join-Path (Split-Path -Parent $Root) 'JOGAR.bat'
        $Shortcut.WorkingDirectory = Split-Path -Parent $Root
        $Shortcut.Description = 'Abrir Convergencia 2.1'
        $Shortcut.Save()
    } catch { Write-Host 'Use JOGAR.bat para abrir novamente.' }
    Write-Host ''
    Write-Host 'PRONTO! Abrindo SKlauncher.'
    Write-Host 'Entre na sua conta Microsoft, selecione Convergencia 2.1 e clique Jogar.'
    $Info = New-Object Diagnostics.ProcessStartInfo
    $Info.FileName = $Pack.javaDir
    $Info.Arguments = '-jar "' + $Launcher + '" --workDir "' + $Root + '"'
    $Info.WorkingDirectory = $Root
    $Info.UseShellExecute = $false
    [Diagnostics.Process]::Start($Info) | Out-Null
} catch {
    Write-Host "Falha: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
} finally {
    try { Stop-Transcript | Out-Null } catch {}
}
