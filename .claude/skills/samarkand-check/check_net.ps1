# tools/net_check.sh without bash. Real-time pairs, so few at once: check_net.ps1 [-Parts a,b] [-Pairs n]
param([string]$Parts = 'meet show fight peace coins things men den cart yard again deep halt boss hall under ways back rope ferma trees bad cut gone', [int]$Pairs = 4)
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$exe = if ($env:GODOT) { $env:GODOT } else { 'D:\GodotProjects\Godot48\Godot_v4.8-stable_win64_console.exe' }
$p = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$logs = Join-Path $env:TEMP 'samarkand-check'; New-Item -ItemType Directory -Force $logs | Out-Null
$out = Join-Path $logs ('net_' + (Get-Date -Format 'HHmmss'))
New-Item -ItemType Directory -Force $out | Out-Null
$one = {
	param($part, $port, $out, $exe, $p)
	$d = "$out\$part"
	function Start-Role($role, $box, $extra) {
		New-Item -ItemType Directory -Force "$d\$box" | Out-Null
		$env:APPDATA = "$d\$box"; $env:XDG_DATA_HOME = "$d\$box"
		$q = Start-Process $exe -ArgumentList "--headless --path $p -s res://tools/net_test.gd -- --role=$role $extra --port=$port" -PassThru -WindowStyle Hidden -RedirectStandardOutput "$d\$role.log" -RedirectStandardError "$d\$role.err"
		$null = $q.Handle; $q
	}
	$all = @()
	$all += Start-Role 'host' 'a' "--part=$part"
	$all += Start-Role 'guest' 'b' "--part=$part"
	if ($part -eq 'bad') { $all += Start-Role 'wire' 'w' '' }
	$t0 = Get-Date
	if ($part -eq 'meet') {
		while (((Get-Date) - $t0).TotalSeconds -lt 190) {
			if (Select-String -Path "$d\host.log" -Pattern 'NET_ALONE|NET_RESULT' -Quiet) { break }
			Start-Sleep -Milliseconds 500
		}
		$all += Start-Role 'junk' 'c' ''
	}
	foreach ($q in $all) {
		$left = [Math]::Max(1, 260 - ((Get-Date) - $t0).TotalSeconds)
		if (-not $q.WaitForExit([int]($left * 1000))) { & taskkill /T /F /PID $q.Id | Out-Null }
	}
}
$t0 = Get-Date
$list = $Parts -split '[ ,]+'
$port = 27460; $run = @()
foreach ($part in $list) {
	while (@($run | Where-Object { $_.State -eq 'Running' }).Count -ge $Pairs) { Start-Sleep -Milliseconds 300 }
	$port += 10
	$run += Start-Job -ScriptBlock $one -ArgumentList $part, $port, $out, $exe, $p
}
$run | Wait-Job | Out-Null
$run | Receive-Job
function Read-Log($f) { if (Test-Path $f) { [IO.File]::ReadAllLines($f, [Text.Encoding]::UTF8) } }
$ok = $true
foreach ($part in $list) {
	$d = "$out\$part"
	$h = @(Read-Log "$d\host.log"); $g = @(Read-Log "$d\guest.log")
	$all = @(Get-ChildItem "$d\*.log", "$d\*.err" | ForEach-Object { Read-Log $_.FullName })
	$why = @()
	if (-not ($h -cmatch 'NET_RESULT host true')) { $why += 'host' }
	if (-not ($g -cmatch 'NET_RESULT guest true')) { $why += 'guest' }
	$why += @($all -cmatch 'SCRIPT ERROR|Parse Error' | Select-Object -First 2)
	$sh = @($h -cmatch '^NET_SET' | ForEach-Object { ($_ -split ' ', 3)[2] }) -join '|'
	$sg = @($g -cmatch '^NET_SET' | ForEach-Object { ($_ -split ' ', 3)[2] }) -join '|'
	if ($sh -cne $sg) { $why += 'cities differ' }
	if ($part -eq 'meet') {
		$a = @($h -cmatch '^NET_AT')[-1] -split ' +'; $b = @($g -cmatch '^NET_AT')[-1] -split ' +'
		if ($a.Count -lt 9 -or $b.Count -lt 9) { $why += 'no NET_AT' }
		else { foreach ($k in @(@($a[4], $b[7]), @($a[5], $b[8]), @($b[4], $a[7]), @($b[5], $a[8]))) { if ([Math]::Abs([double]$k[0] - [double]$k[1]) -gt 2) { $why += "places $k" } } }
	}
	if ($why.Count) { $ok = $false; "NET BAD ${part}: $($why -join ' | ')"; $all -cmatch 'ПЛОХО' | Select-Object -First 5 } else { "NET ok $part" }
}
"NET_CHECK ok=$ok in $([int]((Get-Date) - $t0).TotalSeconds) s, logs $out"
