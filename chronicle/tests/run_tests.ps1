# M1 Track S test driver: the Linux suite in WSL (hymn), then the MinGW .exe natively and the MinGW
# GDExtension DLL through Godot, both compared with the Linux hashes. Exit code 0 only if every part passes.
#   powershell -NoProfile -ExecutionPolicy Bypass -File chronicle\tests\run_tests.ps1 [-SkipLinux]
#   (-SkipLinux reuses tests/out/m1_t1.txt from an earlier run_m1.sh and runs only the Windows half)
param([switch]$SkipLinux)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$repo = Split-Path -Parent $root
$fail = 0
if (-not $SkipLinux) {
    wsl.exe -d hymn -- bash /mnt/c/Users/$env:USERNAME/Documents/GitHub/RealmGDX/chronicle/tests/run_m1.sh
    if ($LASTEXITCODE -ne 0) { $fail = 1; Write-Output 'FAILED: Linux suite (run_m1.sh)' }
}
$exe = Join-Path $root 'build\mingw\chronicle_cli.exe'
$preset = Join-Path $repo 'data\config\presets\old_empire.json'
$schema = Join-Path $repo 'data\config\schema.json'
$out = Join-Path $root 'tests\out'
Write-Output '== (7) MinGW .exe (Windows) vs Linux build'
foreach ($cfg in @(@('1', '64'), @('6', '1'))) {
    $t = $cfg[0]; $pm = $cfg[1]
    $lines = & cmd /c "`"$exe`" --preset `"$preset`" --schema `"$schema`" --seed 1 --years 100 --hash --quiet --threads $t --par-min $pm 2>&1"
    $win = @($lines | Where-Object { $_ -like 'year=*' })
    $lin = @(Get-Content (Join-Path $out 'm1_t1.txt') | Where-Object { $_ -like 'year=*' })
    $same = ($win.Count -eq 11) -and ($win.Count -eq $lin.Count) -and (@(Compare-Object $win $lin -SyncWindow 0).Count -eq 0)
    if (-not $same) { $fail = 1 }
    Write-Output ("mingw exe threads {0} par-min {1}: {2} ({3} hash lines vs linux threads 1)" -f $t, $pm, $(if ($same) { 'IDENTICAL' } else { 'MISMATCH' }), $win.Count)
}
Write-Output '== (8) MinGW GDExtension DLL through Godot vs Linux goldens'
wsl.exe -d hymn -- bash /mnt/c/Users/$env:USERNAME/Documents/GitHub/RealmGDX/chronicle/gdx/build.sh | Select-Object -Last 1
$godot = "$env:USERPROFILE\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"
$proj = Join-Path $repo 'spikes\chronicle_view'
$hashes = Join-Path $out 'godot_dll_hashes.txt'
if (Test-Path $hashes) { Remove-Item $hashes -Force }          # never compare a stale file
function Invoke-Godot([string[]]$GodotArgs, [int]$Seconds) {
    $p = Start-Process -FilePath $godot -ArgumentList $GodotArgs -NoNewWindow -PassThru
    $null = $p.Handle                                          # cache the handle, or ExitCode stays empty
    if (-not $p.WaitForExit($Seconds * 1000)) { $p.Kill(); Write-Host "godot timed out after $Seconds s"; return 124 }
    $p.WaitForExit()
    return [int]$p.ExitCode
}
# A fresh checkout must be imported once so the GDExtension is registered (.godot/extension_list.cfg).
$null = Invoke-Godot @('--headless', '--path', "`"$proj`"", '--import') 300
$code = Invoke-Godot @('--headless', '--path', "`"$proj`"", '-s', 'res://hash_check.gd', '--', "`"--out=$hashes`"") 600
if ($code -ne 0) { $fail = 1; Write-Output "FAILED: hash_check.gd exit code $code" }
wsl.exe -d hymn -- bash /mnt/c/Users/$env:USERNAME/Documents/GitHub/RealmGDX/chronicle/tests/compare_dll.sh
if ($LASTEXITCODE -ne 0) { $fail = 1; Write-Output 'FAILED: DLL comparison' }
Write-Output '== (9) M3 SiteDescriptor: MinGW DLL through Godot vs Linux CLI (chronicle/tests/godot_site)'
# A private Godot project under chronicle/: the DLL is copied from chronicle/build/gdx (never into game/).
$siteProj = Join-Path $root 'tests\godot_site'
Copy-Item -Force (Join-Path $root 'build\gdx\chronicle.windows.template_debug.x86_64.dll') (Join-Path $siteProj 'bin\')
$sites = Join-Path $out 'godot_sites.txt'
if (Test-Path $sites) { Remove-Item $sites -Force }
$null = Invoke-Godot @('--headless', '--path', "`"$siteProj`"", '--import') 300
$code = Invoke-Godot @('--headless', '--path', "`"$siteProj`"", '-s', 'res://site_check.gd', '--', "`"--out=$sites`"") 600
if ($code -ne 0) { $fail = 1; Write-Output "FAILED: site_check.gd exit code $code" }
wsl.exe -d hymn -- bash /mnt/c/Users/$env:USERNAME/Documents/GitHub/RealmGDX/chronicle/tests/compare_sites.sh
if ($LASTEXITCODE -ne 0) { $fail = 1; Write-Output 'FAILED: DLL SiteDescriptor comparison' }
if ($fail -eq 0) { Write-Output 'RUN_TESTS: ALL PASS' } else { Write-Output 'RUN_TESTS: FAILURES' }
exit $fail
