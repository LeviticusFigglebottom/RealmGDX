# Result 1222_100423_lead-scrub
- branch: claude/scrub-local-paths @ ed42bcf324001ca56094192ac6062b56d6e60698 (parent claude/trial-stage3 295bef01); Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3-4 jobs on 4 cores

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_world_codex_integrated | PASS 22/22 | 35 | direct (not a row in run_godot_headless_ci.ps1) |
| test_heraldry_atlas_integrated | PASS 21/21 | 6 | direct |
| test_m6_integrated | PASS | 29 | digest d7649044765799b8... |
| data_tools | **FAIL 70/72** | 414 | save_audit tests + save_audit mapping; base has it |

```
UNMAPPED entry point: game/tools/combat_anim/pose_dump.gd::_run (line 18, write, unknown)
UNMAPPED entry point: game/tools/perf/title_save_notice.gd::_run (line 8, write, unknown)
--check FAILED: 2 problem(s) in docs/SAVES.md
FAILED tools/save_audit/tests/test_save_audit.py::test_real_repo_mapping_is_complete
```
Base: `save_audit.py --check docs/SAVES.md` at the parent claude/trial-stage3 295bef01 gives the same 2 problems; this branch does not touch those two files, docs/SAVES.md or tools/save_audit. Fix on trial-stage3: two rows in docs/SAVES.md for the tool scripts' writes.

- SCRIPT ERROR: 0; engine orphans: none reported
