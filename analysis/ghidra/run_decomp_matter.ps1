$env:JAVA_HOME = "C:\Users\Aaron\Tools\jdk-25"; $env:PATH = "$env:JAVA_HOME\bin;$env:PATH"; $env:GHIDRA_MAXMEM = "6G"
$G = "C:\Users\Aaron\Tools\ghidra_12.2"; $R = "C:\Users\Aaron\Documents\GitHub\RealmGDX\analysis\ghidra"
& "$G\support\analyzeHeadless.bat" "C:\Users\Aaron\Tools\ghidra_projects" realm_light -import "C:\Users\Aaron\Documents\GitHub\RealmGDX\reference\engine\godot.windows.editor.x86_64.exe" -overwrite -noanalysis `
  -scriptPath $R -postScript DecompileList.java "$R\matter_funcs.txt" "$R\decomp_matter" *> "$R\decomp_matter.log"
Select-String -Path "$R\decomp_matter.log" -Pattern "DECOMPILED|Exception|Error" | Select-Object -Last 4
