# Runs one headless perf tool, logging CPU load (3 x 2 s samples) before and after.
#   powershell -File run_spike.ps1 <tool: perf_a|perf_a2|perf_b|perf_c|...> <tag> [extra user args...]
# $env:PERF_AFFINITY = hex mask (e.g. FFFF = the 8 P-cores / 16 threads of the i9-12900K) pins the process
# AT CREATION via `start /affinity`. (Setting ProcessorAffinity afterwards does not work: the _console.exe
# is a wrapper that spawns the real Godot exe as a child.)
param([string]$Tool, [string]$Tag, [Parameter(ValueFromRemainingArguments = $true)] $Rest)
$P = "$env:USERPROFILE\Documents\GitHub\RealmGDX\spikes\perf"
$G = "$env:USERPROFILE\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"
New-Item -ItemType Directory -Force "$P\results" | Out-Null
function Get-Load {
	$avg = ((Get-Counter '\Processor(_Total)\% Processor Time' -SampleInterval 2 -MaxSamples 3).CounterSamples.CookedValue | Measure-Object -Average).Average
	[math]::Round($avg, 1)
}
$before = Get-Load
$t0 = Get-Date
$extra = (@($Rest | Where-Object { $_ -ne $null }) -join " ")
$aff = if ($env:PERF_AFFINITY) { "/affinity $($env:PERF_AFFINITY)" } else { "" }
cmd /c "start /b /wait $aff `"`" `"$G`" --headless --path $P --script res://tools/$Tool.gd -- $P/results/${Tool}_$Tag.json $extra > $P\results\${Tool}_$Tag.log 2>&1"
$wall = ((Get-Date) - $t0).TotalSeconds
$after = Get-Load
"$Tool $Tag affinity=$($env:PERF_AFFINITY) cpu_before=$before% cpu_after=$after% wall=$([math]::Round($wall,1))s" | Out-File -Append -Encoding utf8 "$P\results\load.log"
"$Tool $Tag affinity=$($env:PERF_AFFINITY) cpu_before=$before% cpu_after=$after% wall=$([math]::Round($wall,1))s"
Get-Content "$P\results\${Tool}_$Tag.log" | Select-String "SCRIPT ERROR|ERROR|done" | Select-Object -First 8
