# In-game check of FEAT-CAMPAIGN-SITAC-ENEMY-AIRCRAFT tickets 01 and 02, and the CPU cost of a radar pass.
#
# Run it while DCS runs a VEAF mission that is NOT a campaign (single player, unpaused, no time acceleration). It talks to
# the fiddle hook DCS loads at launch (ports 12080 and 12081, password in %USERPROFILE%\dcs-fiddle-token.txt), loads this
# branch's veafCampaign.lua into the mission, spawns its own aircraft and plays four cases, each with a limit of 5 minutes of
# game time set before it starts. It reads every 30 s and prints the red CAP's position, to see it move between readings.
# It ends with one verdict line per case and the cost line: paste those lines back.
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$checkLua = Join-Path $here "in-game-check.lua"
$token = (Get-Content (Join-Path $env:USERPROFILE "dcs-fiddle-token.txt") -Raw).Trim()
$auth = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("veaf:$token"))
$limitSeconds = 300
$readEverySeconds = 30

function Invoke-Fiddle([string]$lua, [int]$port = 12080) {
    $code = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($lua))
    $answer = Invoke-WebRequest -UseBasicParsing -Uri "http://127.0.0.1:$port/$($code)?env=default" -Headers @{ Authorization = "Basic $auth" }
    return ($answer.Content | ConvertFrom-Json)
}

# `t=<game s>;<name>,<detected>,<x>,<z>,<alt>,<hdg>,<speed>;...` into { t, aircraft = @{ name = @{ detected, x, z } } }
function Read-State([string]$text) {
    $parts = $text.Split(";")
    $state = @{ t = [double]($parts[0] -replace "^t=", ""); aircraft = @{} }
    foreach ($part in $parts | Select-Object -Skip 1) {
        $f = $part.Split(",")
        $state.aircraft[$f[0]] = @{ detected = ($f[1] -eq "true"); x = [double]$f[2]; z = [double]$f[3] }
    }
    return $state
}

# CPU time of a radar pass, read in the GUI environment (`os.clock` is sanitised in the mission one), and how many groups it asked.
function Measure-Pass {
    $lua = 'local t = os.clock(); net.dostring_in("mission", "for i = 1, 20 do veafCampaign.radarDetection = nil; veafCampaign.radarDetectedNames() end"); local ms = (os.clock() - t) / 20 * 1000; local groups = net.dostring_in("mission", "return tostring(veafCampaign.radarDetection.groups)"); return string.format("%.3f ms CPU per radar pass, %s radar groups asked", ms, groups)'
    return (Invoke-Fiddle $lua 12081)
}

function Step([string]$name) {
    return Read-State (Invoke-Fiddle "dofile([[$checkLua]]); return enemyAircraftCheck.step(`"$name`")")
}

# Read until `$until` holds or the limit runs out; true when it held.
function Watch([string]$case, [string]$unit, [scriptblock]$until) {
    $start = (Step "read").t
    $previous = $null
    while ($true) {
        $state = Step "read"
        $entry = $state.aircraft[$unit]
        $moved = if ($previous -and $entry) { [math]::Round([math]::Sqrt(($entry.x - $previous.x) * ($entry.x - $previous.x) + ($entry.z - $previous.z) * ($entry.z - $previous.z))) } else { "-" }
        Write-Host ("  {0} t+{1}s {2}: {3}, moved {4} m since the last reading" -f $case, ($state.t - $start), $unit, $(if ($entry) { "listed, detected=$($entry.detected)" } else { "not listed" }), $moved)
        if (& $until $entry) { return $true }
        if ($state.t - $start -ge $limitSeconds) { return $false }
        $previous = $entry
        Start-Sleep -Seconds $readEverySeconds
    }
}

$verdicts = @()
$setup = Step "setup"
$late = $setup.aircraft.ContainsKey("Check red late-1")
$verdicts += "01 late-activated group left out: " + $(if ($late) { "FAIL" } else { "PASS" })
$ok = Watch "A" "Check red CAP-1" { param($e) $e -and $e.detected }
$verdicts += "A  AWACS sees the red CAP: " + $(if ($ok) { "PASS" } else { "FAIL (5 min, never detected)" })
$cost = @(Measure-Pass)
Step "kill_awacs" | Out-Null
$ok = Watch "B" "Check red CAP-1" { param($e) $e -and -not $e.detected }
$verdicts += "B  AWACS dead, CAP no longer detected: " + $(if ($ok) { "PASS" } else { "FAIL (5 min, still detected)" })
Step "ewr" | Out-Null
$ok = Watch "C" "Check red CAP-1" { param($e) $e -and $e.detected }
$verdicts += "C  EWR alone sees the red CAP: " + $(if ($ok) { "PASS" } else { "FAIL (5 min, never detected)" })
Step "sam" | Out-Null
$ok = Watch "E" "Check red CAP-1" { param($e) $e -and $e.detected }
$verdicts += "E  a blue SAM radar alone sees the red CAP: " + $(if ($ok) { "PASS" } else { "FAIL (5 min, never detected)" })
Step "many" | Out-Null
Start-Sleep -Seconds 5
$cost += Measure-Pass
Step "far" | Out-Null
$sawIt = Watch "D" "Check red far-1" { param($e) $e -and $e.detected }
$verdicts += "D  Su-27 at 2500 m, 300 km away (under the radar horizon) stays undetected: " + $(if ($sawIt) { "FAIL (detected)" } else { "PASS" })
Write-Host ""
Write-Host "==== paste these lines ===="
$verdicts | ForEach-Object { Write-Host $_ }
$cost | ForEach-Object { Write-Host "COST $_" }
