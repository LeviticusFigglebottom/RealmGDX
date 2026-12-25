# Rebuild the extension, rerun the behaviour dump on stock 4.8-beta5, compare with the reference.
$R = "$env:USERPROFILE\Documents\GitHub\RealmGDX"
wsl.exe -d hymn -- bash /mnt/c/Users/$env:USERNAME/Documents/GitHub/RealmGDX/gdx/build.sh 2>&1 | Select-String -Pattern " error|Error 1|done building" | Select-Object -First 8
Copy-Item "$R\game_bin\realm_voxel.windows.template_debug.x86_64.dll" "$R\analysis\probe_ours\bin\" -Force
Remove-Item -Recurse -Force "$R\dumps\ours" -ErrorAction SilentlyContinue
& "$env:USERPROFILE\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe" --headless --path "$R\analysis\probe_ours" --script res://dump_behaviour.gd -- "$R/dumps/ours" *> "$R\dumps_ours.log"
python -I "$R\harness\compare_dumps.py" "$R\dumps\ref" "$R\dumps\ours" | Select-String "EXACT|DIFF|exact" | Where-Object { $_ -notmatch "_s\d_a|chunk\d" }
