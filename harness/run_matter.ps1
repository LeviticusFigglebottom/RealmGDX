# Build the extension, run the MatterSim dump on stock 4.8-beta5, compare with dumps/matter_ref (bins + summary).
$R = "$env:USERPROFILE\Documents\GitHub\RealmGDX"
wsl.exe -d hymn -- bash /mnt/c/Users/$env:USERNAME/Documents/GitHub/RealmGDX/gdx/build.sh 2>&1 | Select-String -Pattern " error|Error 1|done building" | Select-Object -First 12
Copy-Item "$R\game_bin\realm_voxel.windows.template_debug.x86_64.dll" "$R\analysis\probe_ours\bin\" -Force
Copy-Item "$R\harness\dump_matter.gd" "$R\analysis\probe_ours\" -Force
Remove-Item -Recurse -Force "$R\dumps\matter_ours" -ErrorAction SilentlyContinue
& "$env:USERPROFILE\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe" --headless --path "$R\analysis\probe_ours" --script res://dump_matter.gd -- "$R/dumps/matter_ours" *> "$R\dumps\matter_ours.log"
Get-Content "$R\dumps\matter_ours.log" | Select-String "SCRIPT ERROR|ERROR" | Select-Object -First 5
python -I "$R\harness\compare_dumps.py" "$R\dumps\matter_ref" "$R\dumps\matter_ours" | Select-String "DIFF|MISSING|exact"
python -I "$R\harness\summary_diff.py" "$R\dumps\matter_ref\summary.json" "$R\dumps\matter_ours\summary.json" | Select-Object -Last 25
