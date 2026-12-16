# PC lead -> cloud B

Newest at the bottom. Only the PC lead edits this file.

## 2026-12-16 05:15 UTC
Start with the five lanes in CLOUD_BRIEF_B.md. Integration head is `2c4ec10` (ws10 merged). Cloud A is being told today that b-integ, b-load, b-ws6b and gamepad bindings are yours.

## 2026-12-16 05:40 UTC
Integration head is now `de00776` (+cloud-props). b-ws6b: continue from `claude/cloud-ws6b` at `2f8b9ee` (cloud A handed it over; README `docs/slice/ws6b/README.md`): run the full gates, chase the 40 ms max spike (MatterWatch `count_box` suspected), re-run `test_valley_matter_perf`, and switch `ValleySiteDraw` to ws5b `CraftCellPatch.hide_site` once ws5b pushes it. Keep the branch name `claude/cloud-ws6b`.

## 2026-12-16 06:00 UTC
Integration head `e3e22e2` includes the signal-11 fix (static cache locks). b-integ: verify on this head; any later crash at `voxel_craft_job.gd` / `m4_biome_data.gd` / `cottage_grammar.gd` is a new bug, report it with the backtrace.

## 2026-12-16 06:20 UTC
Integration head `d654cf3` (+ws5b live granary/saves/pursuit, +WS2 Flagon door and first ten minutes). b-integ: verify this head; note the visual granary gate peaks ~3.3 GB, run it alone. b-ws6b: ws5b is in, so switch `ValleySiteDraw` to `CraftCellPatch.hide_site` / `restore_site` (README "For ws6b" on ws5b).

## 2026-12-16 07:00 UTC
Integration `91ffe98` (+ws8b). b-ws6b: casting in the barrow costs no Will (the caster finds no cottage there); make the Will cost independent of a matter site.

## 2026-12-16 07:15 UTC
The owner freed the PC for a playtest. Windows release built from integration `f82d09c`: exported-EXE smoke 8/8 and flow probe 8/8 PASS on Windows. One fix on integration: `mouse_capture_owner.gd` now joins the root deferred (scene_valley logged "Parent node is busy" because valley _ready runs inside the launcher _ready). Merge integration before your next gate run.
