# Native-Windows Ghidra run (WSL is capped at 10 GB by .wslconfig). Owner approved 2026-12-10.
# Analyses the reference fork, then DecompileVoxel.java writes the voxel module's functions as C.
$env:JAVA_HOME = "C:\Users\Aaron\Tools\jdk-25"
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
$env:GHIDRA_MAXMEM = "11G"          # PC has ~15 GB free; keep ~4 GB headroom
$G    = "C:\Users\Aaron\Tools\ghidra_12.2"
$R    = "C:\Users\Aaron\Documents\GitHub\RealmGDX"
$Proj = "C:\Users\Aaron\Tools\ghidra_projects"
New-Item -ItemType Directory -Force $Proj, "$R\analysis\ghidra\decomp" | Out-Null
& "$G\support\analyzeHeadless.bat" $Proj realm -import "$R\reference\engine\godot.windows.editor.x86_64.exe" -overwrite `
    -scriptPath "$R\analysis\ghidra" -postScript DecompileVoxel.java "$R\analysis\ghidra\decomp" `
    -analysisTimeoutPerFile 21600 -max-cpu 16 *> "$R\analysis\ghidra\analyze_win.log"
"exit $LASTEXITCODE"
Select-String -Path "$R\analysis\ghidra\analyze_win.log" -Pattern "DECOMPILED|ERROR" | Select-Object -Last 5
