# check.sh without bash: same runs, same expectations, 9 at a time. The network pair is run separately afterwards.
param([switch]$LoopOnly)
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$exe = if ($env:GODOT) { $env:GODOT } else { 'D:\GodotProjects\Godot48\Godot_v4.8-stable_win64_console.exe' }
$p = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$logs = Join-Path $env:TEMP 'samarkand-check'; New-Item -ItemType Directory -Force $logs | Out-Null
$out = Join-Path $logs ('check_' + (Get-Date -Format 'HHmmss'))
New-Item -ItemType Directory -Force $out | Out-Null
$sh = [IO.File]::ReadAllLines("$p\check.sh", [Text.Encoding]::UTF8)
$jobs = New-Object Collections.ArrayList
function Add-Run($name, $argline, $want) { [void]$jobs.Add(@{ name = $name; args = $argline; want = $want }) }
$base = "--headless --fixed-fps 60 --path $p"
Add-Run 'scn' "$base -- --scn" ''
Add-Run 'bot' "$base -- --autotest" 'AUTOTEST_RESULT mode=win .*district=registan'
Add-Run 'keys' "$base -s res://tools/keys_test.gd" '^KEYS_RESULT true'
Add-Run 'menu' "$base -s res://tools/menu_test.gd" '^MENU_RESULT true'
Add-Run 'qa' "$base -s res://tools/qa_test.gd" '^QA_RESULT true'
foreach ($pl in 'places clock tricks friend lost fuzz home truce'.Split(' ')) { Add-Run "n_$pl" "$base -- --scn --only=night_test --place=$pl" "ONLY night $pl ok=true" }
foreach ($pl in 'gur bibi observatory craft rich slums village oldgrave bazaar'.Split(' ')) { Add-Run "p_$pl" "$base -- --scn --only=places_test --place=$pl" "ONLY place $pl ok=true" }
foreach ($pl in 'doors', 'life') { Add-Run "h_$pl" "$base -- --scn --only=houses_test --part=$pl" "ONLY houses $pl ok=true" }
# the rest of the names come from check.sh itself, so nothing is forgotten
$loop = @($sh | Where-Object { $_ -match '^for one in [a-z]' })[0]
foreach ($n in ([regex]::Match($loop, 'in (.*); do').Groups[1].Value.Split(' '))) { Add-Run $n "$base -- --scn --district=city --only=${n}_test" "ONLY $n ok=true" }
foreach ($l in $sh) {
	$m = [regex]::Match($l, '-- --scn( --district=city)? --only=([a-z0-9_]+)_test >')
	if ($m.Success) { $n = $m.Groups[2].Value; Add-Run $n "$base -- --scn$($m.Groups[1].Value) --only=${n}_test" "ONLY $n ok=true" }
}
if ($LoopOnly) { $names = [regex]::Match($loop, 'in (.*); do').Groups[1].Value.Split(' '); $jobs = @($jobs | Where-Object { $names -contains $_.name }) }
$t0 = Get-Date
& $exe --headless --path $p --import *> "$out\import.log"
"runs: $($jobs.Count), logs: $out"
$oldA = $env:APPDATA; $oldX = $env:XDG_DATA_HOME
$live = @(); $next = 0
while ($next -lt $jobs.Count -or $live.Count -gt 0) {
	while ($live.Count -lt 9 -and $next -lt $jobs.Count) {
		$j = $jobs[$next]; $next++
		$d = "$out\$($j.name)"; New-Item -ItemType Directory -Force $d | Out-Null
		$env:APPDATA = $d; $env:XDG_DATA_HOME = $d
		$j.proc = Start-Process $exe -ArgumentList $j.args -PassThru -WindowStyle Hidden -RedirectStandardOutput "$d.log" -RedirectStandardError "$d.err"
		$null = $j.proc.Handle
		$j.at = Get-Date
		$live += $j
	}
	Start-Sleep -Milliseconds 300
	foreach ($j in $live) {
		if (-not $j.proc.HasExited -and ((Get-Date) - $j.at).TotalSeconds -gt 420) { $j.late = $true; & taskkill /T /F /PID $j.proc.Id | Out-Null }
	}
	$live = @($live | Where-Object { -not $_.proc.HasExited })
}
$env:APPDATA = $oldA; $env:XDG_DATA_HOME = $oldX
$bad = 0
foreach ($j in $jobs) {
	$txt = @([IO.File]::ReadAllLines("$out\$($j.name).log", [Text.Encoding]::UTF8)) + @([IO.File]::ReadAllLines("$out\$($j.name).err", [Text.Encoding]::UTF8))
	$why = @()
	if ($j.late) { $why += 'TIMEOUT' }
	if ($j.want -and -not ($txt -cmatch $j.want)) { $why += "no '$($j.want)'" }
	if ($j.name -notin 'qa', 'menu') { $why += @($txt -cmatch 'SCRIPT ERROR|Parse Error' | Select-Object -First 2) }
	if ($j.name -eq 'scn') {
		foreach ($l in $sh) {
			$m = [regex]::Match($l, 'grep -q "(SCN [^"]+)" <<< "\$out" \|\| \{ echo "([^"]+)"')
			if ($m.Success -and -not ($txt -cmatch $m.Groups[1].Value)) { $why += $m.Groups[2].Value }
		}
	}
	if ($why.Count) { $bad++; "BAD $($j.name): $($why -join ' | ')"; $txt | Where-Object { $_ -cmatch 'ok=false|=false|FAIL' } | Select-Object -First 4 | ForEach-Object { '    ' + $_.Substring(0, [Math]::Min(260, $_.Length)) } }
}
"done in $([int]((Get-Date) - $t0).TotalSeconds) s, bad: $bad of $($jobs.Count)"
