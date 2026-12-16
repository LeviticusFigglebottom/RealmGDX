# b-integ: integration verification (cloud B)

Lane branch `claude/cloud-b-integ-fix`. Verifies each `claude/overhaul-integration` head with the Linux headless
toolchain and fixes integration seams only (two merged lanes disagreeing). Failures inside one lane's own area are
reported to the lead, not fixed here.

How it runs: `GODOT_EXE=/home/user/.cache/realmgdx-cloud/godot-slot` (3-process cap), core list
`run_godot_headless_ci.sh --timeout 3600 -q` (the hang guard also counts time spent queued for a slot, so the
default 900 s timed tests out while another agent held all slots), `data_tools_ci.sh`, `overhaul_checks_ci.sh`,
then `test_playable_slice_release` and `test_grand_full_game_e2e` alone (they are not in the runner's table; run
directly through the slot wrapper, which runs them alone), then the full profile's 17 extra suites
(`--profile full --only <each extra>`; the core part is the core run above). `test_ws5b_granary_mesh` (~3.3 GB)
runs alone via a wrapper that sets `GODOT_SLOT_ALONE=1` for it.

## Per-head results

The head moved six times during the pass; each older pass was stopped when a newer head landed (lead: skip
intermediate heads). Partial passes are recorded as they stood.

| Head | Core (GODOT + py lints) | data_tools | overhaul_checks | slice_release / grand_e2e alone | Full-profile extras | Notes |
|---|---|---|---|---|---|---|
| `de00776` | 30/30 so far (stopped, 26 not run) | not run | not run | not run | not run | superseded by e3e22e2 |
| `e3e22e2` | 35/35 so far (stopped, 21 not run) | not run | not run | not run | not run | superseded |
| `91ffe98` | 6/6 so far (stopped) | 53/55 | OK (report-only) | not run | 3/3 so far | 1st core attempt: test_step0_core timeout 124 while queued behind another lane's alone-run (not a test failure) |
| `f82d09c` | 38/39 run (stopped at 40/72) | 52/55 | OK | not run | 12/15 run (stopped at 16/17) | failures below are SUSPECT (shared user://, see below) |
| `900cf90` | running | **55/55** | OK (report-only) | pending | running | |

### Failures on f82d09c / 91ffe98 (all SUSPECT until re-run on 900cf90)

Until INBOX_B 09:00 `user://` was shared by every checkout, and core + full extras ran concurrently.

- `data_tools` `save_audit tests` + `save_audit mapping`: stale `docs/SAVES.md` row 409
  `game/tools/visual_audit/ws2_flagon_frames.gd` (added by WS2 `2debd9b`; the tool writes PNGs only, no save
  entry point). Lane area (WS2). **Fixed on 900cf90 by docs-sync (`ba622b3`).**
- `data_tools` `release_pkg tests` (f82d09c only): `test_release_pkg.py` asked for `input=122/122` while f82d09c
  moved `test_exported_exe_smoke.ps1` to `124/124` (`data/input/actions.json` has 124). **Seam**: fixed here in
  `57e3382`; docs-sync made the identical change on 900cf90, so the branch now merges clean to 900cf90 (`e70026e`,
  no diff to integration).
- `test_step0_core` exit 1 (f82d09c, concurrent with another worktree's step0 run):
  `save.autosave_rotation_3`, `save.bridge_v2_load` (cannot open `.../app_userdata/Realm/step0_test_tmp/chron_bridge_v2.rlmsav`),
  `save.bridge_v2_hash_match`. Re-run alone: **508/0 PASS**, same digest `84736c47...`. Cleared: shared user:// collision.
- `test_live_play_fixes_b` exit 1: `[ARCH] Enriched Belorgard architecture stays <= 180 draw calls (dc=568, structures=36 ...)`, plus
  many `Lambda capture at index N was freed` errors. SUSPECT, re-run on 900cf90.
- `test_valley_life` exit 1, 15/17: `[LIFE-17]` (arrow_bolts=true cart_wary=true calm_after=true colliders=16) and
  `[LIFE-14]` (wagons=1 cart_wheels=2 wagon_wheels=4 ... goods=4). SUSPECT, re-run on 900cf90.
- `test_overhaul_p6b_live_combat` exit 1, 8/10: `P6B-08` (wolf1_hp 58->58, wolf2_hp 46->46; pre-existing per
  `docs/slice/ws6-magic/README.md`) and `P6B-09` (district banner_vis=false refreshes=18->19->19). SUSPECT.

### Crashes

Signal 11 / SIGSEGV / `voxel_craft_job.gd` / `m4_biome_data.gd` / `cottage_grammar.gd`: **0 occurrences** in every
log of every head so far (de00776, e3e22e2, 91ffe98, f82d09c). OOM / exit 137: 0.
`Parent node is busy`: 0 occurrences in f82d09c logs.

## Seam fixes (branch `claude/cloud-b-integ-fix`)

- `57e3382` release_pkg test: exported-EXE smoke token is `input=124/124` (superseded by docs-sync on 900cf90).

## Shared-file edits

None outside this README and `tools/release_pkg/tests/test_release_pkg.py` (token tuple in
`test_exported_exe_smoke_script_exists_and_clean`).

## Frames owed

None (verification lane).
