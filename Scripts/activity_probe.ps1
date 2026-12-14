param(
    [string]$DataDir = "C:\Users\dzikri\Rainmeter\Skins\PersonalWorkspace\Data",
    [switch]$ForceEvents
)

$ErrorActionPreference = 'SilentlyContinue'
if (-not (Test-Path $DataDir)) {
    New-Item -ItemType Directory -Path $DataDir -Force | Out-Null
}

$now = Get-Date
$nowEpoch = [int64][DateTimeOffset]::Now.ToUnixTimeSeconds()
$todayKey = $now.ToString('yyyy-MM-dd')
$todayMidnight = $now.Date

function Format-EventTime($dt) {
    if ($null -eq $dt) { return 'Not recorded' }
    $d = [DateTime]$dt
    if ($d.Date -eq $now.Date) {
        return 'Today, ' + $d.ToString('HH:mm')
    } elseif ($d.Date -eq $now.Date.AddDays(-1)) {
        return 'Yest, ' + $d.ToString('HH:mm')
    } else {
        return $d.ToString('MMM d, HH:mm')
    }
}

# ---------------------------------------------------------------------------
# 1. Power Events (Last Restart & Last Shutdown) - cached for 30 min
# ---------------------------------------------------------------------------
$powerCache = Join-Path $DataDir "power_events.dat"
$lastRestart = 'Not recorded'
$lastShutdown = 'Not recorded'
$needEventQuery = $ForceEvents.IsPresent -or (-not (Test-Path $powerCache))

if (-not $needEventQuery) {
    $ageMin = ($now - (Get-Item $powerCache).LastWriteTime).TotalMinutes
    if ($ageMin -ge 30) { $needEventQuery = $true }
}

if (-not $needEventQuery) {
    $lines = Get-Content $powerCache
    if ($lines.Count -ge 2) {
        $lastRestart = $lines[0]
        $lastShutdown = $lines[1]
    } else {
        $needEventQuery = $true
    }
}

if ($needEventQuery) {
    $restartDt = $null
    $shutdownDt = $null
    try {
        $evts = Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 1074 } -MaxEvents 50 -ErrorAction SilentlyContinue
        foreach ($ev in $evts) {
            $act = ''
            if ($ev.Properties -and $ev.Properties.Count -ge 5) {
                $act = [string]$ev.Properties[4].Value
            }
            if ((-not $restartDt) -and ($act -match 'restart')) {
                $restartDt = $ev.TimeCreated
            } elseif ((-not $shutdownDt) -and ($act -match 'power off|shutdown')) {
                $shutdownDt = $ev.TimeCreated
            }
            if ($restartDt -and $shutdownDt) { break }
        }
    } catch {}

    # Fallback: unexpected shutdown Event 6008 if no clean 1074 shutdown found
    if (-not $shutdownDt) {
        try {
            $ev6008 = Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 6008 } -MaxEvents 1 -ErrorAction SilentlyContinue
            if ($ev6008) { $shutdownDt = $ev6008.TimeCreated }
        } catch {}
    }

    $lastRestart = Format-EventTime $restartDt
    $lastShutdown = Format-EventTime $shutdownDt
    @($lastRestart, $lastShutdown) | Set-Content -Path $powerCache -Encoding UTF8
}

# ---------------------------------------------------------------------------
# 2. Daily App Usage Tracking (Top 5 Longest-Running GUI Apps Today)
# ---------------------------------------------------------------------------
$usageFile = Join-Path $DataDir "app_usage_$todayKey.tsv"
$usage = @{}
$lastTick = $nowEpoch

if (Test-Path $usageFile) {
    foreach ($line in (Get-Content $usageFile)) {
        if ($line -match '^#last_tick=(\d+)$') {
            $lastTick = [int64]$Matches[1]
        } elseif ($line -match '^([^\t]+)\t(\d+)$') {
            $usage[$Matches[1]] = [int64]$Matches[2]
        }
    }
}

$deltaSec = $nowEpoch - $lastTick
if ($deltaSec -lt 0) { $deltaSec = 0 }
if ($deltaSec -gt 120) { $deltaSec = 60 }

$excluded = @(
    'ApplicationFrameHost', 'TextInputHost', 'ShellExperienceHost',
    'StartMenuExperienceHost', 'SearchHost', 'LockApp', 'Widgets',
    'WidgetService', 'Rainmeter', 'SystemIdle', 'Idle'
)

$friendlyMap = @{
    'chrome'          = 'Google Chrome'
    'msedge'          = 'Microsoft Edge'
    'firefox'         = 'Mozilla Firefox'
    'brave'           = 'Brave Browser'
    'Code'            = 'VS Code'
    'Cursor'          = 'Cursor'
    'WindowsTerminal' = 'Windows Terminal'
    'Spotify'         = 'Spotify'
    'Discord'         = 'Discord'
    'explorer'        = 'File Explorer'
    'SystemSettings'  = 'Windows Settings'
    'notepad'         = 'Notepad'
    'WINWORD'         = 'Microsoft Word'
    'EXCEL'           = 'Microsoft Excel'
    'POWERPNT'        = 'PowerPoint'
    'Figma'           = 'Figma'
    'Postman'         = 'Postman'
    'WhatsApp'        = 'WhatsApp'
    'Telegram'        = 'Telegram'
}

$activeApps = @{}
$procs = Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne '' }
foreach ($p in $procs) {
    $pname = $p.ProcessName
    if ($excluded -contains $pname) { continue }
    if ($pname -eq 'explorer' -and $p.MainWindowTitle -eq 'Program Manager') { continue }

    $label = $null
    if ($friendlyMap.ContainsKey($pname)) {
        $label = $friendlyMap[$pname]
    } else {
        try {
            $desc = $p.MainModule.FileVersionInfo.FileDescription
            if ($desc -and $desc.Trim() -ne '') { $label = $desc.Trim() }
        } catch {}
        if (-not $label) { $label = $pname }
    }
    $label = ($label -replace '[\t\r\n]', ' ').Trim()
    if ($label.Length -gt 28) { $label = $label.Substring(0, 28).Trim() }

    $runTodaySec = 0
    try {
        $st = $p.StartTime
        if ($st) {
            $effectiveStart = if ($st -lt $todayMidnight) { $todayMidnight } else { $st }
            $runTodaySec = [int64][Math]::Max(0, ($now - $effectiveStart).TotalSeconds)
        }
    } catch {}

    if (-not $activeApps.ContainsKey($label) -or $runTodaySec -gt $activeApps[$label]) {
        $activeApps[$label] = $runTodaySec
    }
}

foreach ($kv in $activeApps.GetEnumerator()) {
    $app = $kv.Key
    $runTodaySec = $kv.Value
    if (-not $usage.ContainsKey($app)) {
        $usage[$app] = [Math]::Max(60, $runTodaySec)
    } else {
        $accum = $usage[$app] + $deltaSec
        $usage[$app] = [Math]::Max($accum, $runTodaySec)
    }
}

# Save daily usage file
$outUsage = New-Object System.Collections.Generic.List[string]
$outUsage.Add("#last_tick=$nowEpoch")
foreach ($kv in ($usage.GetEnumerator() | Sort-Object Value -Descending)) {
    $outUsage.Add("$($kv.Key)`t$($kv.Value)")
}
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines($usageFile, $outUsage, $utf8NoBom)

# Prune daily usage logs older than 7 days
Get-ChildItem -Path $DataDir -Filter "app_usage_*.tsv" | Where-Object {
    $_.LastWriteTime -lt $now.AddDays(-7)
} | Remove-Item -Force -ErrorAction SilentlyContinue

# ---------------------------------------------------------------------------
# 3. Write clean snapshot file for Rainmeter Lua (instant zero-overhead read)
# ---------------------------------------------------------------------------
$snapFile = Join-Path $DataDir "activity_snapshot.tsv"
$snap = New-Object System.Collections.Generic.List[string]
$snap.Add("RESTART`t$lastRestart")
$snap.Add("SHUTDOWN`t$lastShutdown")
$top5 = $usage.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
foreach ($item in $top5) {
    $isLive = if ($activeApps.ContainsKey($item.Key)) { '1' } else { '0' }
    $snap.Add("APP`t$($item.Key)`t$($item.Value)`t$isLive")
}
[System.IO.File]::WriteAllLines($snapFile, $snap, $utf8NoBom)
