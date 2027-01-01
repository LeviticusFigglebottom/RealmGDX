<#
.SYNOPSIS
    One-click Windows x86_64 standalone release packager for RealmGDX.

.DESCRIPTION
    1. Runs tools/release_pkg/verify_release_readiness.py --root <repo> --strict.
    2. Locates Godot 4.8+ and verifies Windows export templates are installed
       (printing exact install instructions if templates are absent).
       Which release template is used is written down in tools/engine/template.json. When it says "patched", the
       template of tools/engine/build_template.sh is taken from -ReleaseTemplate or REALM_RELEASE_TEMPLATE, and the
       build stops if that file is missing or its SHA-256 is not the one in template.json: nobody ships the official
       template by accident.
    3. Runs Godot headless import + export (--export-release when all release
       GDExtension DLLs are present, or --export-debug fallback when only
       template_debug DLLs are checked in unless -StrictReleaseDll is set).
    4. Copies sibling runtime data/ directory, native C++ GDExtension DLLs
       (chronicle*.dll and realm_voxel*.dll), player quick-start guide
       (HOW_TO_PLAY.txt), one-click launcher (PLAY_REALMGDX.bat), and optional
       CREDITS.md alongside RealmGDX.exe.
    5. Writes deterministic SHA-256 MANIFEST.sha256 and verifies every staged
       artifact and checksum.
    6. Optionally runs tools/release_pkg/test_exported_exe_smoke.ps1 when
       -SmokeTest is supplied (add -FlowProbe to also walk title -> New Journey ->
       valley -> save -> Continue inside the exported game and gate on its log).
    7. Optionally creates a distributable ZIP archive when -Zip is supplied.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1
    powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -SmokeTest -Zip
    powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -Mode debug -Zip
    powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -Mode release -StrictReleaseDll -SmokeTest -FlowProbe -Zip
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = "",
    [string]$GodotExe = "",
    [string]$PythonExe = "python",
    [string]$OutDir = "",
    [string]$PresetName = "Windows Desktop",
    [ValidateSet("release", "debug")]
    [string]$Mode = "release",
    [string]$ReleaseTemplate = "",
    [switch]$StrictReleaseDll,
    [switch]$SkipVerify,
    [switch]$SmokeTest,
    [switch]$FlowProbe,
    [switch]$Zip
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Resolve-RepoRoot {
    param([string]$Requested)
    if ($Requested -and $Requested.Trim() -ne "") {
        return (Resolve-Path -LiteralPath $Requested).Path
    }
    return (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..\..")).Path
}

function Resolve-GodotExecutable {
    param([string]$Requested)
    if ($Requested -and $Requested.Trim() -ne "") {
        if (-not (Test-Path -LiteralPath $Requested)) {
            throw "Godot executable not found at: $Requested"
        }
        return (Resolve-Path -LiteralPath $Requested).Path
    }
    if ($env:GODOT_EXE -and (Test-Path -LiteralPath $env:GODOT_EXE)) {
        return (Resolve-Path -LiteralPath $env:GODOT_EXE).Path
    }
    foreach ($cmdName in @("godot4", "godot", "Godot_v4.8-beta5_win64_console.exe")) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd) {
            return $cmd.Source
        }
    }
    $toolsGlob = Join-Path $env:USERPROFILE "Tools\godot-*\Godot*_win64_console.exe"
    $found = @(Get-ChildItem -Path $toolsGlob -ErrorAction SilentlyContinue | Sort-Object FullName -Descending)
    if ($found.Count -gt 0) {
        return $found[0].FullName
    }
    throw "Could not locate Godot 4.8 executable. Pass -GodotExe <path> or set `$env:GODOT_EXE."
}

function Get-TemplateDirName {
    param([string]$VersionString)
    # Example: "4.8.beta5.official.a661dfdbc" -> "4.8.beta5"
    # Example: "4.8.1.stable.official.abc123" -> "4.8.1.stable"
    $trimmed = $VersionString.Trim()
    if ($trimmed -match "^([0-9]+\.[0-9]+(?:\.[0-9]+)?\.[a-zA-Z0-9_-]+)\.(?:official|custom|mono)") {
        return $Matches[1]
    }
    $parts = $trimmed.Split(".")
    if ($parts.Count -ge 3) {
        return ($parts[0..2] -join ".")
    }
    return $trimmed
}

function Get-MissingReleaseDlls {
    param([string]$GameDir)
    $missing = @()
    $extFiles = @(Get-ChildItem -LiteralPath $GameDir -Filter "*.gdextension" -File -ErrorAction SilentlyContinue)
    foreach ($ef in $extFiles) {
        $lines = Get-Content -LiteralPath $ef.FullName -Encoding UTF8
        foreach ($line in $lines) {
            if ($line -match '^\s*windows\.release\.x86_64\s*=\s*"res://([^"]+)"') {
                $rel = $Matches[1].Replace("/", "\")
                $disk = Join-Path $GameDir $rel
                if (-not (Test-Path -LiteralPath $disk)) {
                    $missing += [PSCustomObject]@{
                        Extension = $ef.Name
                        ResPath   = "res://$($Matches[1])"
                        DiskPath  = $disk
                    }
                }
            }
        }
    }
    return $missing
}

function Write-Sha256Manifest {
    param(
        [string]$StageDir,
        [string]$ManifestPath
    )
    $stageRoot = (Resolve-Path -LiteralPath $StageDir).Path
    $files = @(Get-ChildItem -LiteralPath $stageRoot -Recurse -File |
        Where-Object { $_.FullName -ne $ManifestPath } |
        Sort-Object { $_.FullName.Substring($stageRoot.Length + 1).Replace("\", "/") })

    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($f in $files) {
        $rel = $f.FullName.Substring($stageRoot.Length + 1).Replace("\", "/")
        $hash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        $lines.Add("$hash  $rel")
    }
    [System.IO.File]::WriteAllLines($ManifestPath, $lines, (New-Object System.Text.UTF8Encoding($false)))
    return $lines.Count
}

# One word for a data folder: the hash of its files' names and hashes. It goes into the pack and beside the data, and the game's first page
# compares the two (game/scenes/first_page.gd): a new build unpacked over an old one says so instead of falling.
function Get-DataStamp {
    param([string]$DataDir)
    $dataRoot = (Resolve-Path -LiteralPath $DataDir).Path
    $sum = (@(Get-ChildItem -LiteralPath $dataRoot -Recurse -File -Force |
        Where-Object { $_.Name -ne "data_stamp.txt" -and $_.FullName -notmatch "__pycache__" -and $_.Extension -notin @(".pyc", ".tmp") } |
        ForEach-Object { $_.FullName.Substring($dataRoot.Length + 1).Replace("\", "/") + " " + (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }) |
        Sort-Object) -join "`n"
    $sha = [System.Security.Cryptography.SHA256]::Create()
    return ([System.BitConverter]::ToString($sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($sum))) -replace "-", "").ToLowerInvariant()
}

function Test-Sha256Manifest {
    param(
        [string]$StageDir,
        [string]$ManifestPath
    )
    $stageRoot = (Resolve-Path -LiteralPath $StageDir).Path
    $entries = Get-Content -LiteralPath $ManifestPath -Encoding UTF8
    $checked = 0
    foreach ($line in $entries) {
        if (-not $line -or $line.Trim() -eq "") { continue }
        if ($line -notmatch "^([0-9a-f]{64})  (.+)$") {
            throw "Malformed MANIFEST.sha256 line: $line"
        }
        $expectedHash = $Matches[1]
        $rel = $Matches[2]
        $target = Join-Path $stageRoot ($rel.Replace("/", "\"))
        if (-not (Test-Path -LiteralPath $target)) {
            throw "Manifest entry missing on disk: $rel"
        }
        $actualHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actualHash -ne $expectedHash) {
            throw "SHA-256 mismatch for ${rel}: expected $expectedHash, got $actualHash"
        }
        $checked++
    }
    return $checked
}

# -----------------------------------------------------------------------------
# 1. Resolve paths and run packaging readiness verification
# -----------------------------------------------------------------------------
$root = Resolve-RepoRoot -Requested $RepoRoot
$gameDir = Join-Path $root "game"
$dataDir = Join-Path $root "data"
$verifier = Join-Path $root "tools\release_pkg\verify_release_readiness.py"

if (-not $OutDir -or $OutDir.Trim() -eq "") {
    $OutDir = Join-Path $root "dist\windows"
}

$totalSteps = if ($SmokeTest) { 7 } else { 6 }
if ($FlowProbe -and -not $SmokeTest) {
    Write-Warning "-FlowProbe runs inside the exported-EXE smoke step; add -SmokeTest to run it."
}

Write-Host "=== RealmGDX Windows Release Packager ==="
Write-Host "RepoRoot   : $root"
Write-Host "OutDir     : $OutDir"
Write-Host "PresetName : $PresetName"
Write-Host "Mode       : $Mode"
Write-Host "SmokeTest  : $([bool]$SmokeTest)"
Write-Host "FlowProbe  : $([bool]$FlowProbe)"

if (-not $SkipVerify) {
    Write-Host ""
    Write-Host "[1/$totalSteps] Verifying release packaging readiness..."
    & $PythonExe -B $verifier --root $root --strict
    if ($LASTEXITCODE -ne 0) {
        throw "verify_release_readiness.py failed with exit code $LASTEXITCODE. Fix reported errors before packaging."
    }
} else {
    Write-Host "[1/$totalSteps] Skipping verify_release_readiness.py (-SkipVerify supplied)."
}

# -----------------------------------------------------------------------------
# 2. Locate Godot binary & verify Windows export templates
# -----------------------------------------------------------------------------
Write-Host ""
Write-Host "[2/$totalSteps] Checking Godot executable and Windows export templates..."
$godot = Resolve-GodotExecutable -Requested $GodotExe
$godotVerRaw = (& $godot --version 2>&1 | Select-Object -First 1)
$godotVer = "$godotVerRaw".Trim()
$tmplDirName = Get-TemplateDirName -VersionString $godotVer
$tmplBase = Join-Path $env:APPDATA "Godot\export_templates\$tmplDirName"

Write-Host "Godot      : $godot"
Write-Host "Version    : $godotVer (template folder: $tmplDirName)"

$effectiveMode = $Mode
$missingReleaseDlls = @(Get-MissingReleaseDlls -GameDir $gameDir)
if ($effectiveMode -eq "release" -and $missingReleaseDlls.Count -gt 0) {
    foreach ($m in $missingReleaseDlls) {
        Write-Warning "Release GDExtension DLL missing for $($m.Extension): $($m.ResPath)"
    }
    if ($StrictReleaseDll) {
        throw "StrictReleaseDll set and one or more windows.release.x86_64 GDExtension DLLs are missing. Build release GDExtension DLLs first (e.g., scons target=template_release arch=x86_64)."
    }
    Write-Warning "Falling back to --export-debug template so the staged binary loads the checked-in template_debug DLLs cleanly."
    Write-Warning "To build a pure release GDExtension DLL for realm_voxel, compile gdx/ with target=template_release and re-run with -Mode release -StrictReleaseDll."
    $effectiveMode = "debug"
}

$neededTemplateExe = if ($effectiveMode -eq "release") { "windows_release_x86_64.exe" } else { "windows_debug_x86_64.exe" }
$templatePath = Join-Path $tmplBase $neededTemplateExe

if (-not (Test-Path -LiteralPath $templatePath)) {
    Write-Host ""
    Write-Host "ERROR: Godot Windows export template not found:" -ForegroundColor Red
    Write-Host "  Expected: $templatePath" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Install matching Godot $tmplDirName export templates via EITHER:" -ForegroundColor Cyan
    Write-Host "  Option A (Godot Editor UI): Editor -> Manage Export Templates -> Download and Install ($tmplDirName)"
    Write-Host "  Option B (PowerShell CLI):"
    $tpzName = "Godot_v$($tmplDirName -replace '\.(?=[a-z])', '-')_export_templates.tpz"
    Write-Host "    New-Item -ItemType Directory -Force -Path `"$tmplBase`""
    Write-Host "    # Download the official .tpz for Godot $tmplDirName from https://godotengine.org/download/archive/ or GitHub Releases:"
    Write-Host "    #   Expand-Archive -Path $tpzName -DestinationPath `"$env:TEMP\godot_tpz`" -Force"
    Write-Host "    #   Copy-Item `"$env:TEMP\godot_tpz\templates\*`" `"$tmplBase`" -Force"
    exit 2
}

# The engine this repository says it ships with (tools/engine/template.json).
$enginePlan = Get-Content -LiteralPath (Join-Path $root "tools\engine\template.json") -Raw | ConvertFrom-Json
if ($enginePlan.release_template -notin @("official", "patched")) {
    throw "tools/engine/template.json: release_template must be 'official' or 'patched', not '$($enginePlan.release_template)'"
}
$exportAppData = $env:APPDATA
if ($effectiveMode -eq "release" -and $enginePlan.release_template -eq "patched") {
    $patched = if ($ReleaseTemplate) { $ReleaseTemplate } else { "$env:REALM_RELEASE_TEMPLATE" }
    if (-not $patched -or -not (Test-Path -LiteralPath $patched)) {
        throw "This game ships with the patched release template (tools/engine), and it is not at '$patched'. Build it with tools/engine/build_template.sh, then pass -ReleaseTemplate <file> or set REALM_RELEASE_TEMPLATE. No release is built with another."
    }
    $have = (Get-FileHash -LiteralPath $patched -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($have -ne "$($enginePlan.patched_sha256)".ToLowerInvariant()) {
        throw "The template at '$patched' is not the one this game ships with: SHA-256 $have, tools/engine/template.json says $($enginePlan.patched_sha256). No release is built with it."
    }
    # Only the export below sees this folder of templates, and it holds nothing but the patched one.
    $exportAppData = Join-Path ([System.IO.Path]::GetTempPath()) ("realm_template_" + [System.Guid]::NewGuid().ToString("N"))
    $only = Join-Path $exportAppData "Godot\export_templates\$tmplDirName"
    New-Item -ItemType Directory -Force -Path $only | Out-Null
    Copy-Item -LiteralPath $patched -Destination (Join-Path $only "windows_release_x86_64.exe")
    $templatePath = $patched
    Write-Host "Engine     : patched template, SHA-256 $have"
}

Write-Host "Template   : $templatePath (OK)"

# -----------------------------------------------------------------------------
# 3. Clean staging directory, import project, and run Godot export
# -----------------------------------------------------------------------------
Write-Host ""
Write-Host "[3/$totalSteps] Importing project resources and exporting Windows package ($effectiveMode)..."
if (Test-Path -LiteralPath $OutDir) {
    Remove-Item -LiteralPath $OutDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

& $godot --headless --import --path $gameDir
if ($LASTEXITCODE -ne 0) {
    throw "Godot --headless --import failed with exit code $LASTEXITCODE"
}

# A creature that is not baked from its present data is built while the game is played, for seconds: no package with one.
& $godot --headless --path $gameDir --script "res://tools/creatures/check_bakes.gd"
if ($LASTEXITCODE -ne 0) {
    throw "check_bakes.gd: creatures are not baked from their present data (named above). Bake them, commit the bakes, then package."
}

$exePath = Join-Path $OutDir "RealmGDX.exe"
$usualAppData = $env:APPDATA
$dataStamp = Get-DataStamp -DataDir $dataDir
$packStamp = Join-Path $gameDir "data_stamp.txt"
try {
    [System.IO.File]::WriteAllText($packStamp, $dataStamp)
    $env:APPDATA = $exportAppData
    if ($effectiveMode -eq "release") {
        & $godot --headless --path $gameDir --export-release $PresetName $exePath
    } else {
        & $godot --headless --path $gameDir --export-debug $PresetName $exePath
    }
} finally {
    Remove-Item -LiteralPath $packStamp -Force -ErrorAction SilentlyContinue
    $env:APPDATA = $usualAppData
    if ($exportAppData -ne $usualAppData) {
        Remove-Item -LiteralPath $exportAppData -Recurse -Force -ErrorAction SilentlyContinue
    }
}
if ($LASTEXITCODE -ne 0) {
    throw "Godot --export-$effectiveMode failed with exit code $LASTEXITCODE"
}

# -----------------------------------------------------------------------------
# 4. Stage sibling data/, native C++ GDExtension DLLs, guide, launcher & CREDITS
# -----------------------------------------------------------------------------
Write-Host ""
Write-Host "[4/$totalSteps] Staging sibling data/, native GDExtension DLLs, HOW_TO_PLAY.txt, PLAY_REALMGDX.bat, and CREDITS.md..."
$stagedData = Join-Path $OutDir "data"
Copy-Item -LiteralPath $dataDir -Destination $stagedData -Recurse -Force

# Remove any transient cache/temp files from staged data/
Get-ChildItem -LiteralPath $stagedData -Recurse -Force -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -eq "__pycache__" -or $_.Extension -in @(".pyc", ".tmp") } |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

if ((Get-DataStamp -DataDir $stagedData) -ne $dataStamp) {
    throw "The data folder changed while the package was built; build it again."
}
[System.IO.File]::WriteAllText((Join-Path $stagedData "data_stamp.txt"), $dataStamp)

# Ensure native C++ Chronicle and realm_voxel DLLs are present beside RealmGDX.exe
$binDir = Join-Path $gameDir "bin"
$dllFiles = @(Get-ChildItem -LiteralPath $binDir -Filter "*.dll" -File -ErrorAction SilentlyContinue)
foreach ($dll in $dllFiles) {
    $destDll = Join-Path $OutDir $dll.Name
    if (-not (Test-Path -LiteralPath $destDll)) {
        Copy-Item -LiteralPath $dll.FullName -Destination $destDll -Force
    }
}

# Stage player quick-start guide and one-click launcher BEFORE writing MANIFEST.sha256
$howToPlaySrc = Join-Path $PSScriptRoot "HOW_TO_PLAY.txt"
if (-not (Test-Path -LiteralPath $howToPlaySrc)) {
    throw "Missing player quick-start guide: $howToPlaySrc"
}
Copy-Item -LiteralPath $howToPlaySrc -Destination (Join-Path $OutDir "HOW_TO_PLAY.txt") -Force

$playBatSrc = Join-Path $PSScriptRoot "PLAY_REALMGDX.bat"
if (-not (Test-Path -LiteralPath $playBatSrc)) {
    throw "Missing convenience launcher: $playBatSrc"
}
Copy-Item -LiteralPath $playBatSrc -Destination (Join-Path $OutDir "PLAY_REALMGDX.bat") -Force

$creditsSrc = Join-Path $root "CREDITS.md"
if (Test-Path -LiteralPath $creditsSrc) {
    Copy-Item -LiteralPath $creditsSrc -Destination (Join-Path $OutDir "CREDITS.md") -Force
}

# -----------------------------------------------------------------------------
# 5. Generate SHA-256 MANIFEST.sha256
# -----------------------------------------------------------------------------
Write-Host ""
Write-Host "[5/$totalSteps] Writing deterministic SHA-256 MANIFEST.sha256..."
$manifestPath = Join-Path $OutDir "MANIFEST.sha256"
$manifestCount = Write-Sha256Manifest -StageDir $OutDir -ManifestPath $manifestPath
Write-Host "Manifest entries written: $manifestCount"

# -----------------------------------------------------------------------------
# 6. Verify staged directory, checksums, optional smoke test & ZIP archive
# -----------------------------------------------------------------------------
Write-Host ""
Write-Host "[6/$totalSteps] Verifying staged release directory and checksums..."
$requiredStaged = @(
    "RealmGDX.exe",
    "RealmGDX.pck",
    "HOW_TO_PLAY.txt",
    "PLAY_REALMGDX.bat",
    "MANIFEST.sha256",
    "data\data_stamp.txt",
    "data\config\schema.json",
    "data\config\client_prefs.json",
    "data\input\actions.json",
    "data\l10n\ui_en.json",
    "data\surfacing\channels.json",
    "data\themes\fantasy\ui\neutral.json",
    "data\ai\belorgard_residents.json",
    "data\ai\combat_enemies.json",
    "data\combat\profiles.json",
    "data\combat\voxel_gear_volumes.json",
    "data\world\roadside_vignettes.json"
)
foreach ($rel in $requiredStaged) {
    $full = Join-Path $OutDir $rel
    if (-not (Test-Path -LiteralPath $full)) {
        throw "Staged release verification failed: missing $rel"
    }
    if ((Get-Item -LiteralPath $full).Length -le 0) {
        throw "Staged release verification failed: empty file $rel"
    }
}

$stagedChronicle = @(Get-ChildItem -LiteralPath $OutDir -Filter "chronicle*.dll" -File)
if ($stagedChronicle.Count -eq 0) {
    throw "Staged release verification failed: missing chronicle*.dll alongside RealmGDX.exe"
}

$stagedVoxel = @(Get-ChildItem -LiteralPath $OutDir -Filter "realm_voxel*.dll" -File)
if ($stagedVoxel.Count -eq 0) {
    throw "Staged release verification failed: missing realm_voxel*.dll alongside RealmGDX.exe"
}

$verifiedCount = Test-Sha256Manifest -StageDir $OutDir -ManifestPath $manifestPath
Write-Host "Verified $verifiedCount/$manifestCount SHA-256 manifest entries cleanly."

if ($SmokeTest) {
    Write-Host ""
    Write-Host "[7/$totalSteps] Running standalone exported-EXE headless smoke verification..."
    $smokeScript = Join-Path $PSScriptRoot "test_exported_exe_smoke.ps1"
    if (-not (Test-Path -LiteralPath $smokeScript)) {
        throw "Smoke test script not found: $smokeScript"
    }
    if ($FlowProbe) {
        & $smokeScript -StageDir $OutDir -FlowProbe
    } else {
        & $smokeScript -StageDir $OutDir
    }
    if ($LASTEXITCODE -ne 0) {
        throw "Exported-EXE smoke verification failed with exit code $LASTEXITCODE"
    }
}

if ($Zip) {
    $zipDir = Split-Path -Parent $OutDir
    $zipPath = Join-Path $zipDir "RealmGDX-windows-x86_64.zip"
    if (Test-Path -LiteralPath $zipPath) {
        Remove-Item -LiteralPath $zipPath -Force
    }
    Compress-Archive -Path (Join-Path $OutDir "*") -DestinationPath $zipPath -CompressionLevel Optimal
    $zipSizeMb = [math]::Round(((Get-Item -LiteralPath $zipPath).Length / 1MB), 2)
    Write-Host "Archive    : $zipPath ($zipSizeMb MB)"
}

Write-Host ""
Write-Host "WINDOWS RELEASE PACKAGE READY: $OutDir (mode=$effectiveMode, files=$verifiedCount)"
exit 0
