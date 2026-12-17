# Cloud I status: unowned failing suites

Cloud I is a cloud thread working from the user's main channel while the lead is paused. It never pushes integration, main or a lane branch.
It swept the 194 `test_*.gd` suites that are in no CI table, fixed the unowned failures that had a clear cause, and lists the rest.

## Now
Updated 2026-12-17, on integration `5c7e1292`.

All fixes are separate commits on one branch, `claude/project-thread-kqf40e` (based on `5c7e1292`). Each commit touches one file and can be cherry-picked alone.
No lane or cloud branch touches any of these files (checked every `prod-*` and cloud branch).

| Commit | File | What | Suite before -> after (headless Godot 4.8-beta5, cloud) |
|---|---|---|---|
| caff4421 | `tests/wave7_hamlet/test_wave7_hamlet_stations.gd` | test stands where the notice board, not a resident, is the nearer thing (a baker stood 1.03 m from the old spot, so E opened a talk) | 24/30 -> 30/30, digest b609954c.. same on two runs |
| bf7afe39 | `scenes/hamlet/hamlet_pause_menu.gd` | read `_dev_shortcuts` without `bool(null)`; a stub host without the field was a SCRIPT ERROR. No change in game | input_and_prefs_wiring 33/33 with 1 script error -> 0 |
| 6f400ffd | `surfaces/tests/test_swim_and_needs.gd` | after swim detach, expect `RigActor.FLOOR_SNAP_LEN` (0.35, from a66cc80c), not `5.0 * S` | 35/36 -> 36/36, digest same |
| 83cba809 | `scenes/valley/tests/test_living_valley_integrated.gd` | V5 walk tour steps round the new market fountain by two via-points (not counted), takes the portal within 2.0 m (its frame stops the walker at 1.5 m; the game uses it within 6 m), 3000 frames | 28/29 -> 29/29, digest b28d9706.. same on two runs |
| c5355e0a | `tests/grand_audit/test_grand_full_game_e2e.gd` | G35 expects 127 input actions (Ctrl+F1 chord, c2a39d6a); its label already said 127 | 43/44 -> 44/44 |

No fix changes how anything looks in game.

## Sweep of the 194 suites outside CI (on 5c7e1292, before the fixes)
168 clean. The rest:

**Need the lead's call (stale after a deliberate change, not fixed here)**
- `test_unified_m9_m14_playable` 29/32: the valley pause menu lost its Photo Mode button in 92365f30 (UI detox) while the hamlet and inn pause menus kept theirs; and the valley now spawns within 55 m of the green, so music starts `peaceful_settlement`, not `wilderness_travel`. Either bring the valley button back or update the test.
- `wave4/test_playable_wave4_wiring` (G02, G07, G26) and `wave5/test_playable_wave5_integrated` (W5-04..06, 32, 33, 36): Astronomy pill and CalendarSeasonHud layout and the pause Almanac button, after the HUD changes. UI owner to decide.
- `test_unified_playable_audit` 27/28: New Game wizard roundtrip check fails on one of the HUD parts it expects (likely the same HUD changes).

**Load or machine sensitive (rerun on the PC)**
- `world/streaming/test_terrain_streamer_integrated` 108/113: "settled" checks have a per-step time budget; results change run to run here (59 vs 75 of 81 chunks).
- `wave7_perf/test_wave7_perf_certification` P24 memory delta +283 MB, and `scenes/inn/test_settle_arson` timing limits (worst 50.6 ms): perf lane.
- `matter/tests/test_perf`: light p95 36 ms, heavy p95 62 ms against a 33.3 ms budget on this 4-core cloud machine.
- Slow suites that timed out at 300 s and pass at `--fixed-fps 60` with more time: inn test_m2_fixes, test_settle_drain, playable_wave2_wiring, slice_release, wave9_realm_travel, structures m5, m7, m8 town, m8 city, m12 craft civic, m12 grand sacred. `inn/test_fall` runs past 15 min (not finished here).

**Owned elsewhere**
- `test_overhaul_p4_valley_world` P4-06 unranged MultiMeshes: cloud C.

## Other open items found (not fixed)
- ground_confetti on the region (1,457 singles in RegionBuilder) and the flora.gd root-flare tips: both in files the overhaul spec calls read-only references. Drop the region from the gate, make it report-only, or allow the edit?
- Capture shot 08: the camera stands against a bunting pole.
- The pause screen names the town "Draidor" while the banner says "Belorgard Village".

## Suggested CI rows
Fixed suites that nothing runs today: wave7_hamlet_stations, swim_and_needs, input_and_prefs_wiring, living_valley_integrated, grand_full_game_e2e (slow, about 5 min).
