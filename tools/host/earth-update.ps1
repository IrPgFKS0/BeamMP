# Keeps BeamNG.Earth current on the host before BeamMP starts. Called by start-earth-server.bat; not part of the launcher.
#   1. starts the Earth app and waits until it is ready. You answer its update question; the app installs its mod in
#      mods/unpacked/beamng_earth. The updater stays on the track of the installed app (dev build or release).
#   2. puts the server plugin (Resources\Server\BeamNGEarth\main.lua) at the version of the app that runs. Earth has no
#      updater for it and the app does not contain it, so that one file comes from Earth's GitHub, tag v<version>;
#      it is the only thing this script downloads. Your G. settings are kept.
#   -AfterHost (once the host started): ServerConfig.toml gets its own Map back, for start-server.bat
#   -Patches (start-earth-server-patched.bat): with Earth's engine patches. Earth writes them into the game's memory, but
#      only when it finds the game running and was not started with --no-game. So step 1 closes the app again when the
#      mod is installed, and -AfterHost starts it without --no-game once the game runs.
# Exit code 0 = go on and start the host (also when the update did not work: the old plugin stays), 2 = do not start.
param(
    [string]$EarthDir,              # where the BeamNG.Earth-<version>.exe files are; default: this script's folder
    [string]$ServerDir,             # the BeamMP server folder; default: this script's folder
    [switch]$AfterHost,
    [switch]$Patches,
    [string]$Version   = ""         # testing: sync the plugin to this version, do not touch the app
)
$ErrorActionPreference = "Stop"
if (-not $ServerDir) { $ServerDir = $PSScriptRoot }
if (-not $EarthDir)  { $EarthDir = $PSScriptRoot }     # Earth's updater puts a new version next to the one that runs
$Port   = 47613                     # the Earth app listens here when it is ready
$Keep   = "LISTED", "TIME", "TIME_SPEED", "WEATHER", "SHARE_STORE_MB", "SHARE_OUT_KBPS"   # your settings in main.lua
$Repo   = "TecnaGamer/BeamNG.Earth"
$Plugin = Join-Path $ServerDir "Resources\Server\BeamNGEarth\main.lua"
$Backup = Join-Path $ServerDir "earth-plugin-backups"
$Config = Join-Path $ServerDir "ServerConfig.toml"
$MapNote = Join-Path $ServerDir "earth-map-before.txt"
$Utf8   = New-Object System.Text.UTF8Encoding($false)

function Say($text, $color = "Gray") { Write-Host "[Earth] $text" -ForegroundColor $color }
function Get-PortOwner { (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1).OwningProcess }
function Get-Setting($text, $name) { [regex]::Match($text, "(?m)^(G\.$name[ \t]*=[ \t]*)('[^'\r\n]*'|""[^""\r\n]*""|[^\s]+)") }
function Get-Plain($text) {         # the file without your settings and line ending differences, to compare versions
    foreach ($n in $Keep) { $m = Get-Setting $text $n; if ($m.Success) { $text = $text.Remove($m.Index, $m.Length).Insert($m.Index, "G.$n = ?") } }
    $text.Replace("`r`n", "`n")
}

function Start-Earth {
    if (Get-PortOwner) {
        Say "the app is already running"
    } else {
        $exe = Get-ChildItem $EarthDir -Filter "BeamNG.Earth-*.exe" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $exe) { Say "no BeamNG.Earth-*.exe in $EarthDir (EarthDir in earth-update.ps1)" Yellow; return "" }
        Say "starting $($exe.Name); if it offers an update, answer in its window. The host starts after that."
        Start-Process -FilePath $exe.FullName -ArgumentList "--no-game", "--no-beammp"
        # Waits as long as the app is open: for your answer, the download, and its restart as the new version.
        # Ready = the same process has held the port for 4 s.
        $owner = $null; $since = Get-Date; $gone = 0
        while ($true) {
            Start-Sleep -Milliseconds 500
            $now = Get-PortOwner
            if ($now -ne $owner) { $owner = $now; $since = Get-Date }
            if ($owner -and ((Get-Date) - $since).TotalSeconds -ge 4) { break }
            if (Get-Process -Name "BeamNG.Earth*" -ErrorAction SilentlyContinue) { $gone = 0 } else { $gone++ }
            if ($gone -ge 20) { Say "the app was closed or did not start" Yellow; return "" }     # gone for 10 s
        }
    }
    # The app unpacks itself into %TEMP%\_MEI..., with a VERSION file; the newest folder belongs to the newest start.
    $file = Get-ChildItem $env:TEMP -Directory -Filter "_MEI*" | Sort-Object CreationTime -Descending |
        ForEach-Object { Join-Path $_.FullName "VERSION" } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($file) { return (Get-Content -LiteralPath $file -TotalCount 1).Trim() }
    Say "could not read the app's version" Yellow
    return ""
}

# The app is closed as with the X of its window, and ended if that takes over 20 s.
function Stop-Earth {
    $all = @(Get-Process -Name "BeamNG.Earth*" -ErrorAction SilentlyContinue)
    foreach ($p in $all) { if ($p.MainWindowHandle -ne 0) { [void]$p.CloseMainWindow() } }
    $end = (Get-Date).AddSeconds(20)
    while ((Get-Date) -lt $end -and (Get-Process -Name "BeamNG.Earth*" -ErrorAction SilentlyContinue)) { Start-Sleep -Milliseconds 500 }
    Get-Process -Name "BeamNG.Earth*" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    while (Get-PortOwner) { Start-Sleep -Milliseconds 500 }
}

function Start-PatchedEarth {
    Say "waiting for the game (click Play in BeamNG's launcher); then Earth starts again and patches it"
    $gone = 0
    while (-not (Get-Process -Name "BeamNG.drive.x64" -ErrorAction SilentlyContinue)) {
        if (Get-Process -Name "BeamMP-Combined", "BeamNG.drive" -ErrorAction SilentlyContinue) { $gone = 0 } else { $gone++ }
        if ($gone -ge 20) { Say "the host was closed before the game started" Yellow; return }
        Start-Sleep -Milliseconds 500
    }
    $since = (Get-Date).ToUniversalTime()
    $exe = Get-ChildItem $EarthDir -Filter "BeamNG.Earth-*.exe" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    Say "the game runs: starting $($exe.Name) with its engine patches"
    Start-Process -FilePath $exe.FullName -ArgumentList "--no-beammp", "--no-update-check"
    # Earth writes one status file per patch.
    $left = @("dtsmooth", "terfast", "cloudctl"); $end = (Get-Date).AddSeconds(120)
    while ($left -and (Get-Date) -lt $end) {
        Start-Sleep -Seconds 1
        foreach ($n in @($left)) {
            $f = Join-Path $env:LOCALAPPDATA "BeamNG\BeamNG.drive\current\temp\beamngEarth_$n.txt"
            if (-not (Test-Path -LiteralPath $f) -or (Get-Item -LiteralPath $f).LastWriteTimeUtc -lt $since) { continue }
            $line = "$(Get-Content -LiteralPath $f -Tail 1)"
            Say "patch ${n}: $line" $(if ($line -match "not applied") { "Yellow" } else { "Green" })
            $left = @($left | Where-Object { $_ -ne $n })
        }
    }
    if ($left) { Say "no answer from: $($left -join ', ')" Yellow }
    Start-Sleep -Seconds 10         # to read it before the window closes
}

function Sync-Plugin($v) {
    if ($v -notmatch '^[0-9A-Za-z][0-9A-Za-z.\-]*$') { throw "unexpected version '$v'" }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $r = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/contents/beammp/Server/BeamNGEarth/main.lua?ref=v$v" -TimeoutSec 15 -UserAgent "earth-plugin-update"
    $bytes = [Convert]::FromBase64String($r.content)
    $sha = [Security.Cryptography.SHA1]::Create().ComputeHash($Utf8.GetBytes("blob $($bytes.Length)`0") + $bytes)
    if ((-join ($sha | ForEach-Object { $_.ToString("x2") })) -ne $r.sha) { throw "the download is damaged" }
    $new = $Utf8.GetString($bytes)
    if ($new -notmatch '(?m)^G\.PROTO') { throw "the download is not the plugin" }

    if (Test-Path -LiteralPath $Plugin) {
        $old = [IO.File]::ReadAllText($Plugin, $Utf8)
        if ((Get-Plain $old) -ceq (Get-Plain $new)) { Say "server plugin is current (app $v)" Green; return }
        foreach ($n in $Keep) {
            $o = Get-Setting $old $n; $m = Get-Setting $new $n
            if ($o.Success -and $m.Success -and $o.Groups[2].Value -cne $m.Groups[2].Value) {
                $new = $new.Remove($m.Groups[2].Index, $m.Groups[2].Length).Insert($m.Groups[2].Index, $o.Groups[2].Value)
                Say "kept your setting G.$n = $($o.Groups[2].Value)"
            }
        }
        New-Item -ItemType Directory -Force $Backup | Out-Null
        Copy-Item -LiteralPath $Plugin (Join-Path $Backup ("main-{0:yyyyMMdd-HHmmss}.lua" -f (Get-Date)))
        Get-ChildItem $Backup -Filter "main-*.lua" | Sort-Object Name -Descending | Select-Object -Skip 3 | Remove-Item
    } else {
        New-Item -ItemType Directory -Force (Split-Path $Plugin) | Out-Null
    }
    [IO.File]::WriteAllText("$Plugin.tmp", $new, $Utf8)
    Move-Item -LiteralPath "$Plugin.tmp" $Plugin -Force
    Say "server plugin updated to $v (old versions: $Backup)" Green
}

# The server writes the map it was started with (BEAMMP_MAP, start-earth-server.bat) into ServerConfig.toml when it starts.
# Its own map is noted before that and put back once the server is up, so start-server.bat keeps starting on that one.
function Get-MapLine { [regex]::Match([IO.File]::ReadAllText($Config, $Utf8), '(?m)^Map[ \t]*=[^\r\n]*') }
function Save-Map {
    $m = Get-MapLine
    if ($m.Success -and $m.Value -notmatch '/beamng_earth/') { [IO.File]::WriteAllText($MapNote, $m.Value, $Utf8) }
}
function Restore-Map {
    if (-not (Test-Path -LiteralPath $MapNote)) { return }
    $end = (Get-Date).AddSeconds(90)
    while ((Get-Date) -lt $end -and (Get-MapLine).Value -notmatch '/beamng_earth/') { Start-Sleep -Milliseconds 500 }
    $m = Get-MapLine
    if ($m.Value -match '/beamng_earth/') {
        $t = [IO.File]::ReadAllText($Config, $Utf8)
        [IO.File]::WriteAllText($Config, $t.Remove($m.Index, $m.Length).Insert($m.Index, [IO.File]::ReadAllText($MapNote, $Utf8)), $Utf8)
    }
    Remove-Item -LiteralPath $MapNote
}

if ($AfterHost) {
    try { Restore-Map } catch { Say "ServerConfig.toml keeps the Earth map: $($_.Exception.Message)" Yellow }
    if ($Patches) { Start-PatchedEarth }
    exit 0
}

try {
    if (-not $Version) {
        if (Get-Process -Name "BeamNG.drive*", "BeamMP-Combined", "BeamMP-Server*" -ErrorAction SilentlyContinue) {
            Say "BeamNG or the BeamMP host is already running. Close it first." Red
            exit 2
        }
        if ((Get-PortOwner) -and $Patches) {
            Say "the Earth app is already open. Close its window and start this again: the patches need a fresh start of it." Yellow
            exit 2
        }
        Save-Map
        $Version = Start-Earth
    }
    if ($Version) { Sync-Plugin $Version } else { Say "the server plugin was not checked" Yellow }
    if ($Patches) { Stop-Earth }
} catch {
    Say "update not done: $($_.Exception.Message). Starting with the plugin that is there." Yellow
}
exit 0
