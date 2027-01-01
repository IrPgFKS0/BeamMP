# Keeps BeamNG.Earth current on the host before BeamMP starts. Called by start-earth-server.bat; not part of the launcher.
#   1. downloads the newest Earth app of your channel, checks it, and starts it (it installs its mod in mods/unpacked/beamng_earth)
#   2. puts the server plugin (Resources\Server\BeamNGEarth\main.lua) at the version of the app that runs
# Exit code 0 = go on and start the host (also when the update did not work: the old plugin stays), 2 = do not start.
param(
    [string]$EarthDir  = "C:\Users\modde\Downloads",   # where the BeamNG.Earth-<version>.exe files are
    [ValidateSet("dev", "stable")]
    [string]$Channel   = "dev",     # dev = the newest build of any kind, stable = no development builds
    [string]$ServerDir = "D:\BeamMP Server",
    [int]$WaitSeconds  = 180,       # for the Earth app to be ready
    [string]$Version   = ""         # testing: sync the plugin to this version, do not touch the app
)
$ErrorActionPreference = "Stop"
$Port   = 47613                     # the Earth app listens here when it is ready
$Repo   = "TecnaGamer/BeamNG.Earth"
$Keep   = "LISTED", "TIME", "TIME_SPEED", "WEATHER", "SHARE_STORE_MB", "SHARE_OUT_KBPS"   # your settings in main.lua
$Plugin = Join-Path $ServerDir "Resources\Server\BeamNGEarth\main.lua"
$Backup = Join-Path $ServerDir "earth-plugin-backups"
$Utf8   = New-Object System.Text.UTF8Encoding($false)

function Say($text, $color = "Gray") { Write-Host "[Earth] $text" -ForegroundColor $color }
function Get-PortOwner { (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1).OwningProcess }
function Get-Setting($text, $name) { [regex]::Match($text, "(?m)^(G\.$name[ \t]*=[ \t]*)('[^'\r\n]*'|""[^""\r\n]*""|[^\s]+)") }
function Get-Plain($text) {         # the file without your settings and line ending differences, to compare versions
    foreach ($n in $Keep) { $m = Get-Setting $text $n; if ($m.Success) { $text = $text.Remove($m.Index, $m.Length).Insert($m.Index, "G.$n = ?") } }
    $text.Replace("`r`n", "`n")
}

function Get-Sha256($path) { (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }

# The newest release of the channel, downloaded beside the others. Checked with the SHA-256 GitHub publishes.
function Update-App {
    $all = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases?per_page=30" -TimeoutSec 15 -UserAgent "earth-plugin-update"
    foreach ($rel in $all) {
        if ($rel.draft -or ($Channel -eq "stable" -and $rel.prerelease)) { continue }
        $name = "BeamNG.Earth-$($rel.tag_name -replace '^v').exe"
        $a = $rel.assets | Where-Object { $_.name -ceq $name -and $_.digest -match '^sha256:[0-9a-f]{64}$' } | Select-Object -First 1
        if ($a) { break }
    }
    if (-not $a) { throw "no Earth app found in the releases" }
    if ($name -notmatch '^BeamNG\.Earth-[0-9A-Za-z.\-]+\.exe$' -or -not $a.browser_download_url.StartsWith("https://github.com/$Repo/releases/download/")) { throw "unexpected release file '$name'" }
    $exe = Join-Path $EarthDir $name
    if ((Test-Path -LiteralPath $exe) -and (Get-Item -LiteralPath $exe).Length -eq $a.size) { Say "the app is current ($name)" Green; return $exe }
    Say "downloading $name ($([Math]::Round($a.size / 1MB)) MB)..."
    & curl.exe --silent --show-error --fail --location --connect-timeout 15 --max-time 1800 --output "$exe.part" $a.browser_download_url
    if ($LASTEXITCODE -ne 0) { Remove-Item -LiteralPath "$exe.part" -ErrorAction SilentlyContinue; throw "the download failed (curl $LASTEXITCODE)" }
    if ((Get-Sha256 "$exe.part") -ne $a.digest.Substring(7)) { Remove-Item -LiteralPath "$exe.part"; throw "the download does not match GitHub's SHA-256; deleted" }
    Move-Item -LiteralPath "$exe.part" $exe -Force
    Say "the app is updated to $name" Green
    return $exe
}

function Start-Earth {
    if (Get-PortOwner) {
        Say "the app is already running"
    } else {
        # the current version first, then what is there, newest first (no internet, or Windows blocks the new one)
        $exes = @()
        try { $exes += Update-App } catch { Say "app update not done: $($_.Exception.Message)" Yellow }
        $exes += @(Get-ChildItem $EarthDir -Filter "BeamNG.Earth-*.exe" | Sort-Object LastWriteTime -Descending | ForEach-Object FullName)
        $started = $false
        foreach ($exe in ($exes | Select-Object -Unique)) {
            try { Start-Process -FilePath $exe -ArgumentList "--no-game", "--no-beammp", "--no-update-check"; $started = $true; Say "starting $(Split-Path $exe -Leaf)"; break }
            catch { Say "could not start $(Split-Path $exe -Leaf): $($_.Exception.Message)" Yellow }
        }
        if (-not $started) { Say "no Earth app could be started from $EarthDir (EarthDir in earth-update.ps1)" Yellow; return "" }
        # The app can hand over to another copy of itself: ready = the same process has held the port for 4 s.
        $owner = $null; $since = Get-Date; $end = (Get-Date).AddSeconds($WaitSeconds); $seen = $false; $ready = $false; $gone = 0
        while ((Get-Date) -lt $end) {
            Start-Sleep -Milliseconds 500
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

try {
    if (-not $Version) {
        if (Get-Process -Name "BeamNG.drive*", "BeamMP-Combined", "BeamMP-Server*" -ErrorAction SilentlyContinue) {
            Say "BeamNG or the BeamMP host is already running. Close it first." Red
            exit 2
        }
        $Version = Start-Earth
    }
    if ($Version) { Sync-Plugin $Version } else { Say "the server plugin was not checked" Yellow }
} catch {
    Say "update not done: $($_.Exception.Message). Starting with the plugin that is there." Yellow
}
exit 0
