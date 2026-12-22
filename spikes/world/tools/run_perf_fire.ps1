# M2 perf A/B: runs tools/perf_fire.gd variants interleaved, `-Reps` times each, then summarises.
#   powershell -File spikes\world\tools\run_perf_fire.ps1 -Tag m2 -Reps 3
# A variant is "<dll-dir>|<harness args>"; the DLL is copied into spikes/world/bin before each run. The default
# set compares the M1 DLL (saved copy) with the current game_bin build.
param(
	[string]$Tag = "ab",
	[int]$Reps = 3,
	[string]$OldDll = "",
	[string[]]$Variants = @()
)
$R = "$env:USERPROFILE\Documents\GitHub\RealmGDX"
$W = "$R\spikes\world"
$G = "$env:USERPROFILE\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"
$NEW = "$R\game_bin"
if ($Variants.Count -eq 0) {
	$Variants = @()
	if ($OldDll -ne "") { $Variants += "$OldDll|mode=legacy mover=body budget=2" }
	$Variants += @(
		"$NEW|mode=legacy mover=body budget=2",
		"$NEW|mode=batch mover=body budget=2",
		"$NEW|mode=batch mover=voxel budget=2",
		"$NEW|mode=batch mover=voxel budget=2 fbudget=6"
	)
}
$out = "$W\results\m2perf\$Tag"
New-Item -ItemType Directory -Force $out | Out-Null
$dllName = "realm_voxel.windows.template_debug.x86_64.dll"
for ($r = 1; $r -le $Reps; $r++) {
	for ($v = 0; $v -lt $Variants.Count; $v++) {
		$parts = $Variants[$v].Split("|")
		Copy-Item "$($parts[0])\$dllName" "$W\bin\$dllName" -Force
		$args2 = $parts[1].Split(" ")
		$json = "$out/v$($v)_r$($r).json"
		& $G --headless --fixed-fps 30 --path $W --script res://tools/perf_fire.gd -- "out=$json" @args2 *> "$out\v$($v)_r$($r).log"
		Write-Output ("v{0} r{1}: {2}" -f $v, $r, $Variants[$v])
	}
}
Copy-Item "$NEW\$dllName" "$W\bin\$dllName" -Force
python -I "$W\tools\perf_fire_summary.py" $out
