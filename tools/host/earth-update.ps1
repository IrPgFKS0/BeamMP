# Keeps BeamNG.Earth current on the host before BeamMP starts. Called by start-earth-server.bat; not part of the launcher.
#   1. starts the Earth app and answers Yes when its own updater asks to install a new version; the app installs its
#      mod in mods/unpacked/beamng_earth. The updater stays on the track of the installed app: a dev build is offered
#      the newest build, a release only releases. To change the track, put an exe of the other one in EarthDir.
#   2. puts the server plugin (Resources\Server\BeamNGEarth\main.lua) at the version of the app that runs. Earth has no
#      updater for it and the app does not contain it, so that one file comes from Earth's GitHub, tag v<version>;
#      it is the only thing this script downloads. Your G. settings are kept.
#   -PutMapBack (after the host started): ServerConfig.toml gets its own Map back, for start-server.bat
# Exit code 0 = go on and start the host (also when the update did not work: the old plugin stays), 2 = do not start.
param(
    [string]$EarthDir  = "C:\Users\modde\Downloads",   # where the BeamNG.Earth-<version>.exe files are
    [string]$ServerDir = "D:\BeamMP Server",
    [int]$WaitSeconds  = 900,       # for the Earth app to be ready, its update question and download included
    [switch]$PutMapBack,
    [string]$Version   = ""         # testing: sync the plugin to this version, do not touch the app
)
$ErrorActionPreference = "Stop"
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

# The updater asks in a system message box. Only that one is answered: a Yes/No box of the Earth app naming two versions.
Add-Type -Namespace Earth -Name Box -MemberDefinition @"
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string title);
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
[DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr h, int id);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr w, System.Text.StringBuilder l);
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
"@
function Confirm-Update {
    $h = [IntPtr]::Zero
    while (($h = [Earth.Box]::FindWindowEx([IntPtr]::Zero, $h, "#32770", [NullString]::Value)) -ne [IntPtr]::Zero) {
        $id = [uint32]0; [void][Earth.Box]::GetWindowThreadProcessId($h, [ref]$id)
        if ((Get-Process -Id $id -ErrorAction SilentlyContinue).ProcessName -notlike "BeamNG.Earth*") { continue }
        if ([Earth.Box]::GetDlgItem($h, 6) -eq [IntPtr]::Zero) { continue }        # no Yes button
        $sb = New-Object Text.StringBuilder 2000
        [void][Earth.Box]::SendMessage([Earth.Box]::GetDlgItem($h, 0xFFFF), 0x000D, [IntPtr]2000, $sb)   # WM_GETTEXT
        if ([regex]::Matches($sb.ToString(), '\d+\.\d+\.\d+').Count -lt 2) { continue }
        Say ("the app asks: " + ($sb.ToString() -replace '\s+', ' ') + "  -> Yes") Green
        [void][Earth.Box]::PostMessage($h, 0x0111, [IntPtr]6, [IntPtr]::Zero)      # WM_COMMAND, IDYES
        Start-Sleep -Seconds 1
    }
}

function Start-Earth {
    if (Get-PortOwner) {
        Say "the app is already running"
    } else {
        $exe = Get-ChildItem $EarthDir -Filter "BeamNG.Earth-*.exe" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $exe) { Say "no BeamNG.Earth-*.exe in $EarthDir (EarthDir in earth-update.ps1)" Yellow; return "" }
        Say "starting $($exe.Name)"
        Start-Process -FilePath $exe.FullName -ArgumentList "--no-game", "--no-beammp"
        # After an update the app starts again as the new version: ready = the same process has held the port for 4 s.
        $owner = $null; $since = Get-Date; $end = (Get-Date).AddSeconds($WaitSeconds); $seen = $false; $ready = $false; $gone = 0
        while ((Get-Date) -lt $end) {
            Start-Sleep -Milliseconds 500
            Confirm-Update
            $now = Get-PortOwner
            if ($now -ne $owner) { $owner = $now; $since = Get-Date }
            if ($owner -and ((Get-Date) - $since).TotalSeconds -ge 4) { $ready = $true; break }
            if (Get-Process -Name "BeamNG.Earth*" -ErrorAction SilentlyContinue) { $seen = $true; $gone = 0 } elseif ($seen) { $gone++ }
            if ($gone -ge 20) { break }     # closed for 10 s
        }
        if (-not $ready) { Say "the app is not ready (closed, blocked, or no answer after $WaitSeconds s)" Yellow; return "" }
    }
    # The app unpacks itself into %TEMP%\_MEI..., with a VERSION file; the newest folder belongs to the newest start.
    $file = Get-ChildItem $env:TEMP -Directory -Filter "_MEI*" | Sort-Object CreationTime -Descending |
        ForEach-Object { Join-Path $_.FullName "VERSION" } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($file) { return (Get-Content -LiteralPath $file -TotalCount 1).Trim() }
    Say "could not read the app's version" Yellow
    return ""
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

if ($PutMapBack) {
    try { Restore-Map } catch { Say "ServerConfig.toml keeps the Earth map: $($_.Exception.Message)" Yellow }
    exit 0
}

try {
    if (-not $Version) {
        if (Get-Process -Name "BeamNG.drive*", "BeamMP-Combined", "BeamMP-Server*" -ErrorAction SilentlyContinue) {
            Say "BeamNG or the BeamMP host is already running. Close it first." Red
            exit 2
        }
        Save-Map
        $Version = Start-Earth
    }
    if ($Version) { Sync-Plugin $Version } else { Say "the server plugin was not checked" Yellow }
} catch {
    Say "update not done: $($_.Exception.Message). Starting with the plugin that is there." Yellow
}
exit 0
