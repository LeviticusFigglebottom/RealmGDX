# Older failing suites on integration 38811281: cloud triage

Run on 2026-12-17 in a Linux cloud container: Godot 4.8-beta5 headless (official build, SHA512 checked),
realm_voxel and chronicle built for linux.x86_64 with `tools/ci/cloud_linux_toolchain.sh`, project imported,
native smoke OK. Every test ran on its own fresh `XDG_DATA_HOME`, with
`godot --headless --path game --script res://...`. Each was run once.

Branch: `claude/project-thread-qke5fc`, off `38811281`. It holds four fix commits (one per cause) and this
file. Nothing was merged, and no other branch was touched.

## Results

| Suite | On 38811281 | Cause | Fix commit | With the fix | Owner |
|---|---|---|---|---|---|
| `tests/test_live_play_fixes_b.gd` | 9/10, ARCH fails (dc=570, beam_verts=0, ashlar_verts=0, pbr_windows=false) | Stale gate. The world track (`6eb8c239`, Dec 15) replaced the batched half-timber kit (`ValleyArch_dark_beam`, `ValleyArch_dressed_ashlar`, `ValleyEmissive_window_glow`) with voxel craft. The test still looks for those meshes and still holds the old 180-surface total. `test_overhaul_p4_valley_world` P4-06 was moved to a voxel budget in the same commit; this test was not. | `0cbbdf8e` (test only) | 10/10 (mesh_surfaces=99, multimeshes=469, 36 structures, 0 floating) | Lead or perf (the world track has no lane now) |
| `scenes/inn/tests/test_followups.gd` | 8/9, F3 fails ('Talk to Harl') | Test placement. Harl stands at the bar about 0.4 m from the spot the test uses for Marta, so the first frame's prompt names him. The pause behaviour works: the prompt hid while paused and came back ('Talk to Marta' after). | `d8a1195f` (test only: wait up to 60 frames for Marta's prompt) | 9/9 | ui/first-look (inn) |
| `tests/wave7_valley/test_wave7_valley_stations.gd` | W7-05 and W7-06 fail, then a SCRIPT ERROR at line 250 (`get_action_button(0)` is null). The run never ends: Godot keeps running until killed. | Game bug from WS7 economy. `action_context_interact` calls `ValleyEconomyBinding.try_interact` before the legacy kiosk branch, and it takes any caravan within its 6 m meet radius. With seed 4242 a caravan on the West Bridge Mill road is within 6 m of the Grand Guild Post, so `interact` opened the caravan card ("A Caravan on the Road"). That card then blocked every later interact (`hud_orchestrator.is_any_modal_open()`, reason `interaction_card`). | `d7f8ebc2` (game: a cart or re-hosted prop is taken only when it is nearer than the nearest legacy kiosk; with kiosks off, the default game, nothing changes) | 36/36 | Scenes (valley) or lead. WS7 came from the cloud WS7 economy branch, which no lane owns now |
| `tests/wave8_encounters/test_wave8_valley_encounters.gd` | 34/36: W8-06 (same interact block) and W8-36 (the "0 failures" digest gate) | Same as wave 7 | `d7f8ebc2` | 36/36 | Same as wave 7 |
| `scenes/inn/tests/test_m2_fixes.gd` | 1 fail: M3 "a player dropped 4 times on seated Brannoc's head" (4 of 4 drops stay 1.6 m over Brannoc) | Game bug in `inn_bubble._slide_off_heads`. The player comes to rest on the seated body with velocity 0, held there by floor snap. Floor snap reports no slide collision, and the under-the-feet check only ran when some slide collision was reported. Probe: not held by the collision stream (`ready_at` true), velocity 0, 0 slide collisions, `is_on_floor` true. `_keep_players_off_seated` also skips it, because it only acts within 1.0 m of height. The same failure is on record on 190c29a (`docs/slice/ws9b`). | `77a33e83` (game: ask what is under the feet whenever the body is on the floor with no floor contact reported) | PASS (0 failed), stair 37/37, two-shot 121/121, doors 12/12 | Lead, or whichever lane owns the inn |

## Neighbouring suites run with the two game fixes

All of these exited 0 with no SCRIPT ERROR: `test_ws7_economy` 54/54, `test_waystone_stones` 37/37,
`test_grounded_props` 54/54, `test_core_init_counts` (TM09) 4/4, `slice_ws2/test_first_ten_minutes` 9/9 and
`scenes/inn/tests/smoke.gd` OK.

## What this run doesn't cover

- **Draw calls per frame.** `get_draw_call_estimate()` counts mesh surfaces in the scene tree, so it is valid
  headless. What a frame really draws (the 350 limit in `route_perf.gd`) needs a GPU and was not measured.
- **Repeats.** Each suite ran once, so timing flakiness was not checked. `test_first_ten_minutes_stress` and the
  full core CI profile were not run.
- **Performance cost.** `77a33e83` adds one `test_move` per idle actor per inn physics frame when no floor
  contact is reported. The inn has about 20 actors, and its cost was not measured.
- **Wave 7's hang.** A SCRIPT ERROR stops the script without quitting Godot, so the unpatched wave 7 run hung
  until the 1200 s guard and had to be killed. The headless CI runner's timeout covers this.
