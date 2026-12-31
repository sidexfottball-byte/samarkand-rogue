param([string[]]$Tests,[string]$Shot='',[int]$Wait=55)
[Console]::OutputEncoding=[Text.Encoding]::UTF8; $p = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path; $logs = Join-Path $env:TEMP 'samarkand-check'; New-Item -ItemType Directory -Force $logs | Out-Null; $s=$logs; $exe = if ($env:GODOT) { $env:GODOT } else { 'D:\GodotProjects\Godot48\Godot_v4.8-stable_win64_console.exe' }
$run={ param($d,$exe,$x,$shot) [Console]::OutputEncoding=[Text.Encoding]::UTF8; New-Item -ItemType Directory -Force $d | Out-Null; $env:APPDATA=$d; $env:XDG_DATA_HOME=$d; $env:SHOT=$shot; & $exe @x 2>&1 | % {"$_"} }
# сперва одна быстрая проверка сборки
$c=& $exe --headless --path $p --check-only --script res://game.gd 2>&1 | % {"$_"} | Select-String 'Parse Error|Compile Error|   at: GDScript' | select -First 6
if($c){ 'COMPILE'; $c | % Line; exit 0 }
$jobs=@(); foreach($q in $Tests){ $a=@('--headless','--fixed-fps','60','--path',$p,'--','--scn'); if($q -notin 'fx','fool','leaps','brand','walls','parkour','museum','dress','torch','props'){$a+='--district=city'}; $a+="--only=${q}_test"; $jobs+=Start-Job -Name $q -ScriptBlock $run -ArgumentList "$s\q_$q$(Get-Random)",$exe,$a,'' }
if($Shot){ $jobs+=Start-Job -Name shot -ScriptBlock $run -ArgumentList "$s\j_perf",$exe,@('--path',$p,'-s',(Resolve-Path $Shot).Path,'--windowed','--resolution','1280x720','--fixed-fps','60','--audio-driver','Dummy','--quit-after','1200'),"$s\" }
$jobs | Wait-Job -Timeout $Wait | Out-Null
foreach($j in $jobs){ "== $($j.Name) $($j.State)"; Receive-Job $j | Select-String '^ONLY|SCRIPT ERROR|Parse Error|SHOT|   at: (?!cleanup|clear)' | select -First 8 | % {$_.Line.Substring(0,[Math]::Min(1100,$_.Line.Length))} }; $jobs|Stop-Job;$jobs|Remove-Job
