<#
.SYNOPSIS
    Standalone exported-EXE post-export smoke verifier for RealmGDX (Windows x86_64).

.DESCRIPTION
    Runs real headless verification directly against a staged standalone Windows
    distribution directory (default: <repo>\dist\windows):
      1. Verifies RealmGDX.exe, RealmGDX.pck, chronicle*.dll, realm_voxel*.dll,
         HOW_TO_PLAY.txt, PLAY_REALMGDX.bat, MANIFEST.sha256, and sibling data/
         exist, are non-empty, and pass full SHA-256 manifest verification.
      2. Runs `RealmGDX.exe --headless -- --check-boot` and verifies exit 0 plus
         staged DataRoot, Chronicle, realm_voxel, 122/122 InputMap actions,
         35 ClientPrefs, MainMenu, and all 4 playable worlds from the exported
         .exe + .pck.
      3. Runs headless scene smoke probes (`--headless --quit-after <N> -- --scene <id>`)
         across valley, inn, hamlet, and dungeon with strict timeout protection,
         verifying clean exit 0 and zero fatal GDScript/engine errors.
      4. Prints a structured PASS/FAIL summary table and exits 0 only on full PASS.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1
    powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows
#>
[CmdletBinding()]
param(
    [string]$StageDir = "",
    [int]$QuitAfterFrames = 120,
    [int]$BootTimeoutSeconds = 60,
    [int]$SceneTimeoutSeconds = 180,
    [string[]]$Scenes = @("valley", "inn", "hamlet", "dungeon")
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Resolve-StageDir {
    param([string]$Requested)
    if ($Requested -and $Requested.Trim() -ne "") {
        if (-not (Test-Path -LiteralPath $Requested)) {
            throw "StageDir does not exist: $Requested"
        }
        return (Resolve-Path -LiteralPath $Requested).Path
    }
    $repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..\..")).Path
    $defaultDir = Join-Path $repoRoot "dist\windows"
    if (-not (Test-Path -LiteralPath $defaultDir)) {
        throw "Default StageDir does not exist: $defaultDir. Run tools/release_pkg/build_windows_release.ps1 first or pass -StageDir <path>."
    }
    return (Resolve-Path -LiteralPath $defaultDir).Path
}

function Test-WindowsPeHeader {
    param([string]$FilePath)
    if (-not (Test-Path -LiteralPath $FilePath)) {
        return $false
    }
    $fs = [System.IO.File]::OpenRead($FilePath)
    try {
        $buf = New-Object byte[] 2
        $read = $fs.Read($buf, 0, 2)
        return ($read -eq 2 -and $buf[0] -eq 0x4D -and $buf[1] -eq 0x5A)
    } finally {
        $fs.Dispose()
    }
}

function Invoke-ExportedRealmProcess {
    param(
        [string]$ExePath,
        [string]$WorkingDir,
        [string]$Arguments,
        [string]$LogFile,
        [int]$TimeoutSeconds
    )

    if (Test-Path -LiteralPath $LogFile) {
        Remove-Item -LiteralPath $LogFile -Force -ErrorAction SilentlyContinue
    }

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $ExePath
    $psi.Arguments = $Arguments
    $psi.WorkingDirectory = $WorkingDir
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $proc = [System.Diagnostics.Process]::Start($psi)
    try {
        $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
        $stderrTask = $proc.StandardError.ReadToEndAsync()
        $finished = $proc.WaitForExit($TimeoutSeconds * 1000)
        $sw.Stop()

        $timedOut = $false
        $exitCode = -1
        if (-not $finished) {
            $timedOut = $true
            try { $proc.Kill() } catch {}
            try { [void]$proc.WaitForExit(5000) } catch {}
        } else {
            # Parameterless WaitForExit ensures async stream flush & reliable ExitCode in PS 5.1.
            $proc.WaitForExit()
            $exitCode = $proc.ExitCode
        }

        $stdoutText = ""
        $stderrText = ""
        try {
            if ($stdoutTask.Wait(3000)) { $stdoutText = $stdoutTask.Result }
        } catch {}
        try {
            if ($stderrTask.Wait(3000)) { $stderrText = $stderrTask.Result }
        } catch {}

        $logText = ""
        if (Test-Path -LiteralPath $LogFile) {
            $logText = Get-Content -LiteralPath $LogFile -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
            if ($null -eq $logText) { $logText = "" }
        }

        $allLines = New-Object System.Collections.Generic.List[string]
        $seen = New-Object System.Collections.Generic.HashSet[string]
        foreach ($blob in @($stdoutText, $stderrText, $logText)) {
            if (-not $blob) { continue }
            foreach ($line in ($blob -split "`r?`n")) {
                $trimmed = $line.TrimEnd()
                if ($trimmed -eq "") { continue }
                if ($seen.Add($trimmed)) {
                    $allLines.Add($trimmed)
                }
            }
        }

        $fatalPattern = '(?i)(SCRIPT ERROR:|Parse Error|FATAL|CRASH|Assertion failed|Failed to load resource|Cannot load|USER ERROR:)|^\s*ERROR:'
        $fatalLines = @($allLines | Where-Object { $_ -match $fatalPattern })

        return [PSCustomObject]@{
            ExitCode   = $exitCode
            TimedOut   = $timedOut
            Seconds    = [math]::Round($sw.Elapsed.TotalSeconds, 2)
            Lines      = @($allLines)
            FatalLines = $fatalLines
        }
    } finally {
        $proc.Dispose()
        if (Test-Path -LiteralPath $LogFile) {
            Remove-Item -LiteralPath $LogFile -Force -ErrorAction SilentlyContinue
        }
    }
}

$results = New-Object System.Collections.Generic.List[object]

function Add-SmokeResult {
    param(
        [string]$Check,
        [bool]$Ok,
        [int]$ExitCode,
        [double]$Seconds,
        [string]$Details
    )
    $status = if ($Ok) { "PASS" } else { "FAIL" }
    $results.Add([PSCustomObject]@{
        Check    = $Check
        Status   = $status
        ExitCode = $ExitCode
        Seconds  = $Seconds
        Details  = $Details
    })
}

# -----------------------------------------------------------------------------
# Main Verification Flow
# -----------------------------------------------------------------------------
$stageRoot = Resolve-StageDir -Requested $StageDir
$exePath = Join-Path $stageRoot "RealmGDX.exe"
$manifestPath = Join-Path $stageRoot "MANIFEST.sha256"

Write-Host "=== RealmGDX Exported-EXE Smoke Verifier ==="
Write-Host "StageDir        : $stageRoot"
Write-Host "QuitAfterFrames : $QuitAfterFrames"
Write-Host "Scenes          : $($Scenes -join ', ')"
Write-Host ""

$scratchRoot = Join-Path $env:TEMP ("realm_exe_smoke_" + [guid]::NewGuid().ToString("N"))
$scratchSaves = Join-Path $scratchRoot "saves"
$scratchPrefs = Join-Path $scratchRoot "prefs"
New-Item -ItemType Directory -Force -Path $scratchSaves, $scratchPrefs | Out-Null

try {
    # -------------------------------------------------------------------------
    # 1. Staged Files & Native PE DLL Verification
    # -------------------------------------------------------------------------
    Write-Host "[1/4] Verifying staged executables, native DLLs, docs, launcher, and data/..."
    $sw1 = [System.Diagnostics.Stopwatch]::StartNew()
    $missingItems = New-Object System.Collections.Generic.List[string]
    $requiredRelPaths = @(
        "RealmGDX.exe",
        "RealmGDX.pck",
        "HOW_TO_PLAY.txt",
        "PLAY_REALMGDX.bat",
        "MANIFEST.sha256",
        "data\config\schema.json",
        "data\config\client_prefs.json",
        "data\input\actions.json",
        "data\surfacing\channels.json",
        "data\themes\fantasy\ui\neutral.json",
        "data\l10n\ui_en.json"
    )
    foreach ($rel in $requiredRelPaths) {
        $full = Join-Path $stageRoot $rel
        if (-not (Test-Path -LiteralPath $full)) {
            $missingItems.Add("missing:$rel")
        } elseif ((Get-Item -LiteralPath $full).Length -le 0) {
            $missingItems.Add("empty:$rel")
        }
    }

    if ((Test-Path -LiteralPath $exePath) -and -not (Test-WindowsPeHeader -FilePath $exePath)) {
        $missingItems.Add("invalid_pe:RealmGDX.exe")
    }

    $chronicleDlls = @(Get-ChildItem -LiteralPath $stageRoot -Filter "chronicle*.dll" -File -ErrorAction SilentlyContinue)
    if ($chronicleDlls.Count -eq 0) {
        $missingItems.Add("missing:chronicle*.dll")
    } else {
        foreach ($d in $chronicleDlls) {
            if (-not (Test-WindowsPeHeader -FilePath $d.FullName)) {
                $missingItems.Add("invalid_pe:$($d.Name)")
            }
        }
    }

    $voxelDlls = @(Get-ChildItem -LiteralPath $stageRoot -Filter "realm_voxel*.dll" -File -ErrorAction SilentlyContinue)
    if ($voxelDlls.Count -eq 0) {
        $missingItems.Add("missing:realm_voxel*.dll")
    } else {
        foreach ($d in $voxelDlls) {
            if (-not (Test-WindowsPeHeader -FilePath $d.FullName)) {
                $missingItems.Add("invalid_pe:$($d.Name)")
            }
        }
    }

    $sw1.Stop()
    if ($missingItems.Count -eq 0) {
        $exeMb = [math]::Round(((Get-Item -LiteralPath $exePath).Length / 1MB), 1)
        $pckMb = [math]::Round(((Get-Item -LiteralPath (Join-Path $stageRoot "RealmGDX.pck")).Length / 1MB), 1)
        Add-SmokeResult -Check "staged_files" -Ok $true -ExitCode 0 -Seconds ([math]::Round($sw1.Elapsed.TotalSeconds, 2)) `
            -Details "exe=${exeMb}MB, pck=${pckMb}MB, chronicle=$($chronicleDlls.Count), realm_voxel=$($voxelDlls.Count), docs+bat+data OK"
    } else {
        Add-SmokeResult -Check "staged_files" -Ok $false -ExitCode 1 -Seconds ([math]::Round($sw1.Elapsed.TotalSeconds, 2)) `
            -Details ($missingItems -join "; ")
    }

    # -------------------------------------------------------------------------
    # 2. Full SHA-256 MANIFEST.sha256 Verification
    # -------------------------------------------------------------------------
    Write-Host "[2/4] Verifying MANIFEST.sha256 checksums..."
    $sw2 = [System.Diagnostics.Stopwatch]::StartNew()
    $manifestErrors = New-Object System.Collections.Generic.List[string]
    $manifestVerified = 0
    $manifestRelSet = New-Object System.Collections.Generic.HashSet[string]

    if (-not (Test-Path -LiteralPath $manifestPath)) {
        $manifestErrors.Add("MANIFEST.sha256 not found")
    } else {
        $lines = Get-Content -LiteralPath $manifestPath -Encoding UTF8
        foreach ($line in $lines) {
            if (-not $line -or $line.Trim() -eq "") { continue }
            if ($line -notmatch "^([0-9a-f]{64})  (.+)$") {
                $manifestErrors.Add("malformed line: $line")
                continue
            }
            $expectedHash = $Matches[1]
            $rel = $Matches[2]
            [void]$manifestRelSet.Add($rel)
            $diskPath = Join-Path $stageRoot ($rel.Replace("/", "\"))
            if (-not (Test-Path -LiteralPath $diskPath)) {
                $manifestErrors.Add("missing:$rel")
                continue
            }
            $actualHash = (Get-FileHash -LiteralPath $diskPath -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($actualHash -ne $expectedHash) {
                $manifestErrors.Add("hash_mismatch:$rel")
                continue
            }
            $manifestVerified++
        }

        foreach ($mustEntry in @("RealmGDX.exe", "RealmGDX.pck", "HOW_TO_PLAY.txt", "PLAY_REALMGDX.bat", "data/l10n/ui_en.json")) {
            if (-not $manifestRelSet.Contains($mustEntry)) {
                $manifestErrors.Add("not_in_manifest:$mustEntry")
            }
        }
        if (-not (@($manifestRelSet | Where-Object { $_ -like "chronicle*.dll" }).Count -gt 0)) {
            $manifestErrors.Add("not_in_manifest:chronicle*.dll")
        }
        if (-not (@($manifestRelSet | Where-Object { $_ -like "realm_voxel*.dll" }).Count -gt 0)) {
            $manifestErrors.Add("not_in_manifest:realm_voxel*.dll")
        }
    }

    $sw2.Stop()
    if ($manifestErrors.Count -eq 0 -and $manifestVerified -gt 0) {
        Add-SmokeResult -Check "manifest_sha256" -Ok $true -ExitCode 0 -Seconds ([math]::Round($sw2.Elapsed.TotalSeconds, 2)) `
            -Details "$manifestVerified/$manifestVerified SHA-256 entries verified (incl. HOW_TO_PLAY.txt & PLAY_REALMGDX.bat)"
    } else {
        Add-SmokeResult -Check "manifest_sha256" -Ok $false -ExitCode 1 -Seconds ([math]::Round($sw2.Elapsed.TotalSeconds, 2)) `
            -Details (($manifestErrors | Select-Object -First 5) -join "; ")
    }

    # -------------------------------------------------------------------------
    # 3. Exported-EXE Headless `--check-boot` Verification
    # -------------------------------------------------------------------------
    Write-Host "[3/4] Running exported RealmGDX.exe --headless -- --check-boot..."
    if (-not (Test-Path -LiteralPath $exePath)) {
        Add-SmokeResult -Check "exe_check_boot" -Ok $false -ExitCode 1 -Seconds 0.0 -Details "RealmGDX.exe missing"
    } else {
        $bootLog = Join-Path $scratchRoot "check_boot.log"
        $bootArgs = "--headless --log-file `"$bootLog`" -- --check-boot --saves-root `"$scratchSaves`" --prefs-dir `"$scratchPrefs`""
        $bootRes = Invoke-ExportedRealmProcess -ExePath $exePath -WorkingDir $stageRoot -Arguments $bootArgs -LogFile $bootLog -TimeoutSeconds $BootTimeoutSeconds

        $bootProblems = New-Object System.Collections.Generic.List[string]
        if ($bootRes.TimedOut) {
            $bootProblems.Add("timed out after ${BootTimeoutSeconds}s")
        }
        if ($bootRes.ExitCode -ne 0) {
            $bootProblems.Add("exit_code=$($bootRes.ExitCode)")
        }
        if ($bootRes.FatalLines.Count -gt 0) {
            $bootProblems.Add("fatal_errors=$($bootRes.FatalLines.Count): $($bootRes.FatalLines[0])")
        }

        $bootLine = @($bootRes.Lines | Where-Object { $_ -match "REALM_LAUNCHER_BOOT_CHECK" } | Select-Object -First 1)
        if ($bootLine.Count -eq 0) {
            $bootProblems.Add("missing REALM_LAUNCHER_BOOT_CHECK line")
        } else {
            $bl = $bootLine[0]
            Write-Host "  $bl"
            $expectedDataNorm = (Join-Path $stageRoot "data").Replace("\", "/").TrimEnd("/").ToLowerInvariant()

            if ($bl -notmatch "REALM_LAUNCHER_BOOT_CHECK PASS\b") {
                $bootProblems.Add("boot status not PASS")
            }
            if ($bl -match "data=(.+?)\s+chronicle=") {
                $actualDataNorm = $Matches[1].Replace("\", "/").TrimEnd("/").ToLowerInvariant()
                if ($actualDataNorm -ne $expectedDataNorm) {
                    $bootProblems.Add("DataRoot mismatch (expected $expectedDataNorm, got $actualDataNorm)")
                }
            } else {
                $bootProblems.Add("missing data= field")
            }
            if ($bl -notmatch "chronicle=ok\b") { $bootProblems.Add("chronicle!=ok") }
            if ($bl -notmatch "realm_voxel=ok\b") { $bootProblems.Add("realm_voxel!=ok") }
            if ($bl -notmatch "input=122/122\b") { $bootProblems.Add("input!=122/122") }
            if ($bl -notmatch "prefs=35\b") { $bootProblems.Add("prefs!=35") }
            if ($bl -notmatch "menu=ok\b") { $bootProblems.Add("menu!=ok") }
            foreach ($w in @("valley", "hamlet", "inn", "dungeon")) {
                if ($bl -notmatch "`"$w`":\s*true") {
                    $bootProblems.Add("world_${w}!=true")
                }
            }
        }

        if ($bootProblems.Count -eq 0) {
            Add-SmokeResult -Check "exe_check_boot" -Ok $true -ExitCode $bootRes.ExitCode -Seconds $bootRes.Seconds `
                -Details "DataRoot=staged, Chronicle=ok, realm_voxel=ok, 122/122 actions, 35 prefs, MainMenu=ok, 4/4 worlds"
        } else {
            Add-SmokeResult -Check "exe_check_boot" -Ok $false -ExitCode $bootRes.ExitCode -Seconds $bootRes.Seconds `
                -Details ($bootProblems -join "; ")
        }
    }

    # -------------------------------------------------------------------------
    # 4. Exported-EXE 4-Scene Headless Smoke Probes (`--quit-after`)
    # -------------------------------------------------------------------------
    Write-Host "[4/4] Running exported-EXE headless scene smoke probes (--quit-after $QuitAfterFrames)..."
    foreach ($sceneId in $Scenes) {
        $checkName = "scene_$sceneId"
        if (-not (Test-Path -LiteralPath $exePath)) {
            Add-SmokeResult -Check $checkName -Ok $false -ExitCode 1 -Seconds 0.0 -Details "RealmGDX.exe missing"
            continue
        }
        Write-Host "  -> Probing --scene $sceneId (timeout=${SceneTimeoutSeconds}s)..."
        $sceneLog = Join-Path $scratchRoot "scene_${sceneId}.log"
        $sceneArgs = "--headless --quit-after $QuitAfterFrames --log-file `"$sceneLog`" -- --scene $sceneId --saves-root `"$scratchSaves`" --prefs-dir `"$scratchPrefs`""
        $scRes = Invoke-ExportedRealmProcess -ExePath $exePath -WorkingDir $stageRoot -Arguments $sceneArgs -LogFile $sceneLog -TimeoutSeconds $SceneTimeoutSeconds

        $scProblems = New-Object System.Collections.Generic.List[string]
        if ($scRes.TimedOut) {
            $scProblems.Add("timed out after ${SceneTimeoutSeconds}s")
        }
        if ($scRes.ExitCode -ne 0) {
            $scProblems.Add("exit_code=$($scRes.ExitCode)")
        }
        if ($scRes.FatalLines.Count -gt 0) {
            $scProblems.Add("fatal_errors=$($scRes.FatalLines.Count): $($scRes.FatalLines[0])")
        }

        if ($scProblems.Count -eq 0) {
            Add-SmokeResult -Check $checkName -Ok $true -ExitCode $scRes.ExitCode -Seconds $scRes.Seconds `
                -Details "quit-after=$QuitAfterFrames, fatal_errors=0, log_lines=$($scRes.Lines.Count)"
        } else {
            Add-SmokeResult -Check $checkName -Ok $false -ExitCode $scRes.ExitCode -Seconds $scRes.Seconds `
                -Details ($scProblems -join "; ")
            foreach ($fl in ($scRes.FatalLines | Select-Object -First 5)) {
                Write-Host "     [ERROR] $fl" -ForegroundColor Red
            }
        }
    }
} finally {
    if (Test-Path -LiteralPath $scratchRoot) {
        Remove-Item -LiteralPath $scratchRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# -----------------------------------------------------------------------------
# Structured PASS/FAIL Summary Table
# -----------------------------------------------------------------------------
$passedCount = @($results | Where-Object { $_.Status -eq "PASS" }).Count
$failedCount = @($results | Where-Object { $_.Status -ne "PASS" }).Count
$totalCount = $results.Count

Write-Host ""
Write-Host ("=" * 100)
Write-Host "RealmGDX Exported-EXE Smoke Summary"
Write-Host ("=" * 100)
Write-Host ("{0,-18}  {1,-6}  {2,4}  {3,7}  {4}" -f "CHECK", "STATUS", "EXIT", "TIME(s)", "DETAILS")
Write-Host ("{0,-18}  {1,-6}  {2,4}  {3,7}  {4}" -f ("-" * 18), ("-" * 6), ("-" * 4), ("-" * 7), ("-" * 55))
foreach ($r in $results) {
    $line = "{0,-18}  {1,-6}  {2,4}  {3,7:N2}  {4}" -f $r.Check, $r.Status, $r.ExitCode, $r.Seconds, $r.Details
    if ($r.Status -eq "PASS") {
        Write-Host $line -ForegroundColor Green
    } else {
        Write-Host $line -ForegroundColor Red
    }
}
Write-Host ("=" * 100)
if ($failedCount -eq 0) {
    Write-Host "EXPORTED_EXE_SMOKE_RESULT: PASS ($passedCount/$totalCount checks passed, 0 failed)" -ForegroundColor Green
    exit 0
} else {
    Write-Host "EXPORTED_EXE_SMOKE_RESULT: FAIL ($passedCount/$totalCount checks passed, $failedCount failed)" -ForegroundColor Red
    exit 1
}
