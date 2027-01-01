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
         staged DataRoot, Chronicle, realm_voxel, every InputMap action of the data,
         every ClientPrefs setting of the data, MainMenu, and all 4 playable worlds from the exported
         .exe + .pck.
      3. Runs headless scene smoke probes (`--headless -- --scene <id> --leave-after <N>`)
         across valley, inn, hamlet, and dungeon with strict timeout protection,
         verifying clean exit 0 and zero fatal GDScript/engine errors.
      4. Prints a structured PASS/FAIL summary table and exits 0 only on full PASS.
      5. Optional (-FlowProbe): runs `RealmGDX.exe -- --flow-probe`, which walks the player's path
         title -> New Journey -> Living Valley -> Save Journey -> Return to Title -> Continue ->
         Living Valley -> Return to Title inside the exported game (res://scenes/release_flow_probe.gd),
         then counts the log: 0 fatal lines (SCRIPT ERROR, Parse Error, FATAL, CRASH, Assertion failed,
         Failed to load resource, Cannot load) and at most -FlowProbeMaxErrors (default 0) ERROR lines,
         every line counted, repeats included. Adds an 8th check, `flow_probe`, to the summary.
         Headless by default; -FlowProbeWindowed runs it in a real Forward+ window instead.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1
    powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows
    powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows -FlowProbe
    powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows -FlowProbe -FlowProbeWindowed
#>
[CmdletBinding()]
param(
    [string]$StageDir = "",
    [int]$QuitAfterFrames = 120,
    [int]$BootTimeoutSeconds = 60,
    [int]$SceneTimeoutSeconds = 180,
    [string[]]$Scenes = @("valley", "inn", "hamlet", "dungeon"),
    [switch]$FlowProbe,
    [switch]$FlowProbeWindowed,
    [int]$FlowProbeTimeoutSeconds = 900,
    [int]$FlowProbeMaxErrors = 0,
    [double]$FlowProbeSettleSeconds = 5.0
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

        # Every line, repeats kept (the de-duplicated Lines above would hide error spam). The log file already
        # holds stdout and stderr, so it is used alone when present.
        $rawSource = if ($logText) { $logText } else { "$stdoutText`n$stderrText" }
        $rawLines = @(($rawSource -split "`r?`n") | Where-Object { $_.Trim() -ne "" } | ForEach-Object { $_.TrimEnd() })

        return [PSCustomObject]@{
            ExitCode   = $exitCode
            TimedOut   = $timedOut
            Seconds    = [math]::Round($sw.Elapsed.TotalSeconds, 2)
            Lines      = @($allLines)
            FatalLines = $fatalLines
            RawLines   = $rawLines
        }
    } finally {
        $proc.Dispose()
        if (Test-Path -LiteralPath $LogFile) {
            Remove-Item -LiteralPath $LogFile -Force -ErrorAction SilentlyContinue
        }
    }
}

function Measure-FlowProbeLog {
    param([string[]]$RawLines)
    # The probe's own lines are left out: it never prints a counted word, and this makes sure of it.
    $gameLines = @($RawLines | Where-Object { $_ -notmatch '^\s*REALM_FLOW_PROBE' })
    # Fatal: any GDScript runtime or parse error, an engine crash or failed assertion, a resource that will not load.
    $fatalPattern = '(?i)(SCRIPT ERROR|Parse Error|FATAL|CRASH|Assertion failed|Failed to load resource|Cannot load)'
    # Error: every engine or script error header line, as Godot prints them ("ERROR:", "SCRIPT ERROR:",
    # "USER ERROR:", "USER SCRIPT ERROR:"). The "   at: ..." lines under a header are not counted again.
    $errorPattern = '^\s*(USER )?(SCRIPT )?ERROR:'
    $warningPattern = '^\s*(USER )?(SCRIPT )?WARNING:'
    $fatal = @($gameLines | Where-Object { $_ -match $fatalPattern })
    $errors = @($gameLines | Where-Object { $_ -cmatch $errorPattern })
    $warnings = @($gameLines | Where-Object { $_ -cmatch $warningPattern })
    $distinct = @($errors | Group-Object | Sort-Object Count -Descending | Select-Object -First 10)
    return [PSCustomObject]@{
        FatalLines     = $fatal
        ErrorLines     = $errors
        WarningCount   = $warnings.Count
        DistinctErrors = $distinct
        StepLines      = @($RawLines | Where-Object { $_ -match '^\s*REALM_FLOW_PROBE step=' })
        ResultLine     = @($RawLines | Where-Object { $_ -match '^\s*REALM_FLOW_PROBE_RESULT ' } | Select-Object -Last 1)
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
Write-Host "FlowProbe       : $([bool]$FlowProbe) (windowed=$([bool]$FlowProbeWindowed), max_errors=$FlowProbeMaxErrors)"
Write-Host ""

$totalSteps = if ($FlowProbe) { 5 } else { 4 }

$scratchRoot = Join-Path $env:TEMP ("realm_exe_smoke_" + [guid]::NewGuid().ToString("N"))
$scratchSaves = Join-Path $scratchRoot "saves"
$scratchPrefs = Join-Path $scratchRoot "prefs"
New-Item -ItemType Directory -Force -Path $scratchSaves, $scratchPrefs | Out-Null

try {
    # -------------------------------------------------------------------------
    # 1. Staged Files & Native PE DLL Verification
    # -------------------------------------------------------------------------
    Write-Host "[1/$totalSteps] Verifying staged executables, native DLLs, docs, launcher, and data/..."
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
    Write-Host "[2/$totalSteps] Verifying MANIFEST.sha256 checksums..."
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
    Write-Host "[3/$totalSteps] Running exported RealmGDX.exe --headless -- --check-boot..."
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
            if ($bl -notmatch "input=([1-9]\d*)/\1\b") { $bootProblems.Add("input: not every action of the data has its key") }   # the launcher holds the count against actions.json
            $prefsWant = @((Get-Content -LiteralPath (Join-Path $stageRoot "data\config\client_prefs.json") -Raw -Encoding UTF8 | ConvertFrom-Json).prefs).Count   # the data's own number: a new setting is not a fault
            if ($prefsWant -lt 1 -or $bl -notmatch "prefs=$prefsWant\b") { $bootProblems.Add("prefs!=$prefsWant") }
            if ($bl -notmatch "menu=ok\b") { $bootProblems.Add("menu!=ok") }
            foreach ($w in @("valley", "hamlet", "inn", "dungeon")) {
                if ($bl -notmatch "`"$w`":\s*true") {
                    $bootProblems.Add("world_${w}!=true")
                }
            }
        }

        if ($bootProblems.Count -eq 0) {
            Add-SmokeResult -Check "exe_check_boot" -Ok $true -ExitCode $bootRes.ExitCode -Seconds $bootRes.Seconds `
                -Details "DataRoot=staged, Chronicle=ok, realm_voxel=ok, every action, $prefsWant prefs, MainMenu=ok, 4/4 worlds"
        } else {
            Add-SmokeResult -Check "exe_check_boot" -Ok $false -ExitCode $bootRes.ExitCode -Seconds $bootRes.Seconds `
                -Details ($bootProblems -join "; ")
        }
    }

    # -------------------------------------------------------------------------
    # 4. Exported-EXE 4-Scene Headless Smoke Probes (`--leave-after`: frames the scene itself has stood)
    # -------------------------------------------------------------------------
    Write-Host "[4/$totalSteps] Running exported-EXE headless scene smoke probes (--leave-after $QuitAfterFrames)..."
    foreach ($sceneId in $Scenes) {
        $checkName = "scene_$sceneId"
        if (-not (Test-Path -LiteralPath $exePath)) {
            Add-SmokeResult -Check $checkName -Ok $false -ExitCode 1 -Seconds 0.0 -Details "RealmGDX.exe missing"
            continue
        }
        Write-Host "  -> Probing --scene $sceneId (timeout=${SceneTimeoutSeconds}s)..."
        $sceneLog = Join-Path $scratchRoot "scene_${sceneId}.log"
        $sceneArgs = "--headless --log-file `"$sceneLog`" -- --scene $sceneId --leave-after $QuitAfterFrames --saves-root `"$scratchSaves`" --prefs-dir `"$scratchPrefs`""
        $scRes = Invoke-ExportedRealmProcess -ExePath $exePath -WorkingDir $stageRoot -Arguments $sceneArgs -LogFile $sceneLog -TimeoutSeconds $SceneTimeoutSeconds

        $scProblems = New-Object System.Collections.Generic.List[string]
        if ($scRes.TimedOut) {
            $scProblems.Add("timed out after ${SceneTimeoutSeconds}s")
        }
        if ($scRes.ExitCode -ne 0) {
            $scProblems.Add("exit_code=$($scRes.ExitCode)")
        }
        # The scene's own line, not a number of frames: the program's first page alone lived 120 frames (1 January 2027).
        if (-not ($scRes.Lines | Where-Object { $_ -match "REALM_SCENE_STANDS $sceneId frames=$QuitAfterFrames\b" })) {
            $scProblems.Add("scene never stood (no REALM_SCENE_STANDS $sceneId)")
        }
        if ($scRes.FatalLines.Count -gt 0) {
            $scProblems.Add("fatal_errors=$($scRes.FatalLines.Count): $($scRes.FatalLines[0])")
        }

        if ($scProblems.Count -eq 0) {
            Add-SmokeResult -Check $checkName -Ok $true -ExitCode $scRes.ExitCode -Seconds $scRes.Seconds `
                -Details "stood $QuitAfterFrames frames, fatal_errors=0, log_lines=$($scRes.Lines.Count)"
        } else {
            Add-SmokeResult -Check $checkName -Ok $false -ExitCode $scRes.ExitCode -Seconds $scRes.Seconds `
                -Details ($scProblems -join "; ")
            foreach ($fl in ($scRes.FatalLines | Select-Object -First 5)) {
                Write-Host "     [ERROR] $fl" -ForegroundColor Red
            }
        }
    }

    # -------------------------------------------------------------------------
    # 5. Optional Exported-EXE Flow Probe (-FlowProbe)
    #    title -> New Journey -> valley -> save -> title -> Continue -> valley -> title
    # -------------------------------------------------------------------------
    if ($FlowProbe) {
        $probeMode = if ($FlowProbeWindowed) { "windowed" } else { "headless" }
        Write-Host "[5/$totalSteps] Running exported-EXE flow probe ($probeMode, timeout=${FlowProbeTimeoutSeconds}s, max ERROR lines=$FlowProbeMaxErrors)..."
        if (-not (Test-Path -LiteralPath $exePath)) {
            Add-SmokeResult -Check "flow_probe" -Ok $false -ExitCode 1 -Seconds 0.0 -Details "RealmGDX.exe missing"
        } else {
            # Fresh saves and prefs folders, so Continue can only find the save this walk made.
            $flowSaves = Join-Path $scratchRoot "flow_saves"
            $flowPrefs = Join-Path $scratchRoot "flow_prefs"
            New-Item -ItemType Directory -Force -Path $flowSaves, $flowPrefs | Out-Null
            $flowLog = Join-Path $scratchRoot "flow_probe.log"
            $settleTxt = $FlowProbeSettleSeconds.ToString([System.Globalization.CultureInfo]::InvariantCulture)
            $engineArgs = if ($FlowProbeWindowed) { "--windowed --resolution 1600x900" } else { "--headless" }
            # Each step may wait up to a third of the whole budget (a cold valley load is the longest step).
            $stepTimeout = [int][math]::Max(30, [math]::Floor($FlowProbeTimeoutSeconds / 3))
            $flowArgs = "$engineArgs --log-file `"$flowLog`" -- --flow-probe --flow-probe-settle=$settleTxt --flow-probe-timeout=$stepTimeout --saves-root `"$flowSaves`" --prefs-dir `"$flowPrefs`""
            $flRes = Invoke-ExportedRealmProcess -ExePath $exePath -WorkingDir $stageRoot -Arguments $flowArgs -LogFile $flowLog -TimeoutSeconds $FlowProbeTimeoutSeconds
            $flMeasure = Measure-FlowProbeLog -RawLines $flRes.RawLines

            foreach ($stepLine in $flMeasure.StepLines) {
                Write-Host "  $stepLine"
            }

            $flProblems = New-Object System.Collections.Generic.List[string]
            if ($flRes.TimedOut) {
                $flProblems.Add("timed out after ${FlowProbeTimeoutSeconds}s")
            }
            if ($flRes.ExitCode -ne 0) {
                $flProblems.Add("exit_code=$($flRes.ExitCode)")
            }
            $stepsTxt = "?"
            if ($flMeasure.ResultLine.Count -eq 0) {
                $flProblems.Add("missing REALM_FLOW_PROBE_RESULT line")
            } else {
                $rl = $flMeasure.ResultLine[0]
                Write-Host "  $rl"
                if ($rl -match "steps=(\d+/\d+)") { $stepsTxt = $Matches[1] }
                if ($rl -notmatch "REALM_FLOW_PROBE_RESULT PASS\b") {
                    $failedStep = if ($rl -match "failed_step=(\S+)") { $Matches[1] } else { "?" }
                    $flProblems.Add("walk failed at step '$failedStep' ($stepsTxt)")
                }
            }
            $fatalN = $flMeasure.FatalLines.Count
            $errorN = $flMeasure.ErrorLines.Count
            if ($fatalN -gt 0) {
                $flProblems.Add("fatal=$fatalN (allowed 0): $($flMeasure.FatalLines[0])")
            }
            if ($errorN -gt $FlowProbeMaxErrors) {
                $flProblems.Add("errors=$errorN (allowed $FlowProbeMaxErrors)")
            }
            $flSummary = "steps=$stepsTxt, errors=$errorN (max $FlowProbeMaxErrors), fatal=$fatalN, warnings=$($flMeasure.WarningCount), log_lines=$($flRes.RawLines.Count), $probeMode"

            if ($flProblems.Count -eq 0) {
                Add-SmokeResult -Check "flow_probe" -Ok $true -ExitCode $flRes.ExitCode -Seconds $flRes.Seconds -Details $flSummary
            } else {
                Add-SmokeResult -Check "flow_probe" -Ok $false -ExitCode $flRes.ExitCode -Seconds $flRes.Seconds `
                    -Details (($flProblems -join "; ") + " | " + $flSummary)
            }
            if ($errorN -gt 0 -or $fatalN -gt 0) {
                Write-Host "  Distinct ERROR lines (count x line), most frequent first:" -ForegroundColor Yellow
                foreach ($g in $flMeasure.DistinctErrors) {
                    Write-Host ("     {0,6} x {1}" -f $g.Count, $g.Name) -ForegroundColor Yellow
                }
                foreach ($fl in ($flMeasure.FatalLines | Select-Object -First 5)) {
                    Write-Host "     [FATAL] $fl" -ForegroundColor Red
                }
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
