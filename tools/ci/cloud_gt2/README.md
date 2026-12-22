# GT2 cloud runner helpers (Linux headless, not used by CI)

Build the toolchain once per checkout first: `bash tools/ci/cloud_linux_toolchain.sh` (extensions cached by source hash).

- `prun.sh REPO OUT JOBS [core|full] [NAMES_FILE]`: runs the rows of `run_godot_headless_ci.ps1` (via `run_godot_headless_ci.sh --list`) in parallel with `xargs -P JOBS`, each with its own XDG_DATA_HOME and a 900 s `timeout`. NAMES_FILE (one row name per line) limits it to those rows, for reruns alone (`JOBS=1`). Writes `OUT/results.tsv` (name, kind, exit, seconds, SCRIPT ERROR lines, lines that mention orphans/leaks: read those, most are "0 orphans" passes), `OUT/logs/<name>.log`, and `OUT/DONE` at the end.
- `named.sh REPO OUT JOBS name...`: named suites; uses the CI row (full profile) when there is one, else finds `<name>.gd` under `game/` and runs it directly. Same outputs; `MISSING` when no file.
- `probes.sh REPO OUT`: the three headless overhaul probes (gear clearance, terrain dumps, world layout) and `tools/overhaul_checks/run_checks.py` in report mode; summary in `OUT/report/summary.md`. perf_budget and the runtime UI probe need a window (the PC).
