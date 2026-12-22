<#
.SYNOPSIS
    Stages the standalone M3 Playable Hamlet Windows release (REALM_M3_Hamlet_win64.zip).

.DESCRIPTION
    1. Copies spikes/hamlet/ (excluding .godot/ and results/) into a clean scratch project folder.
    2. Writes a BOM-free export_presets.cfg for Windows Desktop (x86_64, non-embedded PCK).
    3. Runs Godot --import and --export-debug "Windows Desktop" to produce REALM_M3_Hamlet.exe + .pck + DLLs.
    4. Bundles data/ and docs/M3_PLAYTEST.md beside REALM_M3_Hamlet.exe (verifying GDExtension DLL paths).
    5. Runs REALM_M3_Hamlet.exe --headless -- --check-boot to prove BOTH Chronicle & RealmVoxel/VoxelNav DLLs
       and portable data/ load cleanly in the exported binary.
    6. Creates <OutDir>\REALM_M3_Hamlet_win64.zip (wrapping top-level REALM_M3_Hamlet/).

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File spikes\hamlet\tools\stage_m3.ps1
#>
param(
    [string]$OutDir = "$env:USERPROFILE\AppData\Local\Temp\realm_ag\m3_release_out",
    [string]$Godot = "$env:USERPROFILE\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe"
)

$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
$HamletSrc = Join-Path $RepoRoot "spikes\hamlet"
$DataSrc = Join-Path $RepoRoot "data"
$PlaytestSrc = Join-Path $RepoRoot "docs\M3_PLAYTEST.md"

if (-not (Test-Path $Godot)) {
    throw "Godot console executable not found at: $Godot"
}
if (-not (Test-Path $HamletSrc)) {
    throw "Hamlet project directory not found at: $HamletSrc"
}
if (-not (Test-Path $DataSrc)) {
    throw "Repository data/ directory not found at: $DataSrc"
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutDirAbs = (Resolve-Path $OutDir).Path

$StageProj = Join-Path $OutDirAbs "_stage_project"
$BundleDir = Join-Path $OutDirAbs "REALM_M3_Hamlet"
$ZipPath = Join-Path $OutDirAbs "REALM_M3_Hamlet_win64.zip"
$ImportLog = Join-Path $OutDirAbs "import.log"
$ExportLog = Join-Path $OutDirAbs "export.log"
$BootLog = Join-Path $OutDirAbs "boot_check.log"

Write-Output "=== REALM M3 HAMLET STAGE ==="
Write-Output "RepoRoot  : $RepoRoot"
Write-Output "OutDir    : $OutDirAbs"

foreach ($p in @($StageProj, $BundleDir)) {
    if (Test-Path $p) {
        Remove-Item -Recurse -Force $p
    }
}
if (Test-Path $ZipPath) {
    Remove-Item -Force $ZipPath
}

# 1. Copy spikes/hamlet excluding .godot/ and results/
New-Item -ItemType Directory -Force -Path $StageProj | Out-Null
& robocopy $HamletSrc $StageProj /E /XD ".godot" "results" /NFL /NDL /NJH /NJS /NC /NS | Out-Null
if ($LASTEXITCODE -ge 8) {
    throw "robocopy spikes/hamlet failed with exit code $LASTEXITCODE"
}

# 2. Write BOM-free export_presets.cfg (LF line endings)
$PresetText = "[preset.0]`n`nname=`"Windows Desktop`"`nplatform=`"Windows Desktop`"`nrunnable=true`nexport_filter=`"all_resources`"`ninclude_filter=`"`"`nexclude_filter=`"`"`nexport_path=`"`"`n`n[preset.0.options]`n`nbinary_format/embed_pck=false`nbinary_format/architecture=`"x86_64`"`n"
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText((Join-Path $StageProj "export_presets.cfg"), $PresetText, $Utf8NoBom)

# 3. Import & Export Windows Desktop debug build
New-Item -ItemType Directory -Force -Path $BundleDir | Out-Null
$ExePath = Join-Path $BundleDir "REALM_M3_Hamlet.exe"

function Invoke-NativeLogged {
    param(
        [string]$Exe,
        [string[]]$ArgList,
        [string]$LogPath,
        [string]$WorkDir = ""
    )
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $quoted = foreach ($a in $ArgList) {
        if ($a -match '[\s"]') { '"' + ($a -replace '"', '\"') + '"' } else { $a }
    }
    $psi.Arguments = ($quoted -join " ")
    if ($WorkDir -ne "") {
        $psi.WorkingDirectory = $WorkDir
    }
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    $errTask = $proc.StandardError.ReadToEndAsync()
    $outTxt = $proc.StandardOutput.ReadToEnd()
    $proc.WaitForExit()
    $errTxt = $errTask.GetAwaiter().GetResult()
    $combined = $outTxt
    if ($errTxt -and $errTxt.Length -gt 0) {
        if ($combined.Length -gt 0 -and -not $combined.EndsWith("`n")) { $combined += "`n" }
        $combined += $errTxt
    }
    [System.IO.File]::WriteAllText($LogPath, $combined, (New-Object System.Text.UTF8Encoding($false)))
    return $proc.ExitCode
}

Write-Output "[1/5] Importing staged project..."
$ImportExit = Invoke-NativeLogged -Exe $Godot -ArgList @("--headless", "--path", $StageProj, "--import") -LogPath $ImportLog
if ($ImportExit -ne 0) {
    Write-Output "WARNING: --import exited $ImportExit (see $ImportLog)"
}

Write-Output "[2/5] Exporting Windows Desktop debug build..."
$ExportExit = Invoke-NativeLogged -Exe $Godot -ArgList @("--headless", "--path", $StageProj, "--export-debug", "Windows Desktop", $ExePath) -LogPath $ExportLog
if ($ExportExit -ne 0) {
    Get-Content $ExportLog -Tail 40
    throw "Godot --export-debug failed with exit code $ExportExit (see $ExportLog)"
}

# Verify core outputs & GDExtension DLLs (Godot 4.8 places exported GDExtension DLLs beside .exe or under bin/)
foreach ($req in @("REALM_M3_Hamlet.exe", "REALM_M3_Hamlet.pck")) {
    $rp = Join-Path $BundleDir $req
    if (-not (Test-Path $rp)) {
        throw "Export missing required file: $rp (see $ExportLog)"
    }
}

$RequiredDlls = @(
    "realm_voxel.windows.template_debug.x86_64.dll",
    "chronicle.windows.template_debug.x86_64.dll"
)
foreach ($dll in $RequiredDlls) {
    $flatPath = Join-Path $BundleDir $dll
    $binPath = Join-Path (Join-Path $BundleDir "bin") $dll
    if (-not (Test-Path $flatPath) -and -not (Test-Path $binPath)) {
        # Fallback copy into bin/ if export did not place it automatically
        $srcDll = Join-Path (Join-Path $HamletSrc "bin") $dll
        New-Item -ItemType Directory -Force -Path (Join-Path $BundleDir "bin") | Out-Null
        Copy-Item -Force $srcDll $binPath
    }
}

# Also ship .gdextension manifests beside the exe for reference transparency if absent
foreach ($gde in @("realm_voxel.gdextension", "chronicle.gdextension")) {
    $srcGde = Join-Path $HamletSrc $gde
    $dstGde = Join-Path $BundleDir $gde
    if ((Test-Path $srcGde) -and -not (Test-Path $dstGde)) {
        Copy-Item -Force $srcGde $dstGde
    }
}

# 4. Copy data/ and docs/M3_PLAYTEST.md into bundle
Write-Output "[3/5] Bundling data/ and M3_PLAYTEST.md..."
$BundleData = Join-Path $BundleDir "data"
New-Item -ItemType Directory -Force -Path $BundleData | Out-Null
& robocopy $DataSrc $BundleData /E /NFL /NDL /NJH /NJS /NC /NS | Out-Null
if ($LASTEXITCODE -ge 8) {
    throw "robocopy data/ failed with exit code $LASTEXITCODE"
}
if (Test-Path $PlaytestSrc) {
    Copy-Item -Force $PlaytestSrc (Join-Path $BundleDir "M3_PLAYTEST.md")
} else {
    throw "Missing playtest notes: $PlaytestSrc"
}

# 5. Verify exported binary loads BOTH GDExtensions (Chronicle + RealmVoxel/VoxelNav) and portable data/
Write-Output "[4/5] Verifying exported executable GDExtensions & data root..."
$BootExit = Invoke-NativeLogged -Exe $ExePath -ArgList @("--headless", "--", "--check-boot") -LogPath $BootLog -WorkDir $BundleDir
$BootOut = if (Test-Path $BootLog) { [System.IO.File]::ReadAllText($BootLog) } else { "" }
Write-Output $BootOut.Trim()
if ($BootExit -ne 0 -or ($BootOut -notmatch "HAMLET_BOOT_CHECK PASS")) {
    throw "Exported executable boot check FAILED (exit=$BootExit; see $BootLog)"
}

# 6. Create REALM_M3_Hamlet_win64.zip
Write-Output "[5/5] Creating $ZipPath..."
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory(
    $BundleDir,
    $ZipPath,
    [System.IO.Compression.CompressionLevel]::Optimal,
    $true
)

$ZipSize = (Get-Item $ZipPath).Length
$BundleFiles = (Get-ChildItem $BundleDir | Select-Object -ExpandProperty Name) -join ", "
Write-Output "STAGED OK : $ZipPath ($ZipSize bytes)"
Write-Output "CONTENTS  : $BundleFiles"
