# c-verify lane (cloud lead C): where it stands

Findings and numbers are in `REPORT_C.md` beside this file. This README says what the current session is doing, so a
new session can take over from the last push.

## Session 5 (from 17:35 UTC 2026-12-17)

Integration merged: `0df08346` (merge commit on this branch, clean, no conflicts).

| Item | State |
|---|---|
| 1. Baseline on 0df08346: data_tools, overhaul_checks, core list | data_tools + overhaul running; core waits for the shared toolchain build (lead's first build after the reboot) |
| 2. Cloud I's five suites in the CI tables | rows added to `tools/ci/run_godot_headless_ci.ps1` (4 core, grand_full_game_e2e full); timing and a second pass pending |
| 2b. Which of the other suites outside CI deserve a row | static coverage ranking done (script in the report); timing runs of a shortlist pending |
| 3. Script-error rule in both runners (F8) | code complete in .sh and .ps1 (one checker, `tools/script_error_check/`); allow-list list pending the baseline logs |
| 4. shipped_cache_check on Linux | pending: done on e5dcbf03 (F13); redo only if cache inputs changed |
| 5. PC tips + trial merge | pending |
| 6. test_ride_pose on Linux | pending |

Decisions (lane-local):
- Commit trailers follow this session's own instructions (Co-Authored-By Claude Opus 5.5), as earlier sessions did.
- Logs live outside git in the session's own folder; only numbers and findings go into the report.
