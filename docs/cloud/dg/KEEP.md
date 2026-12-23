# DG keep: what is done, what is in work (branch claude/cloud-dg-keep)

| Item | State |
|---|---|
| 1. Building and the hamlet in the open country | in work: `test_dg_country_build_e2e.gd` is written, not yet run on the mended base |
| 2. A second player | `ValleyEarth.capture_slot` lost the clods of a slot without hands here: mended; `test_dg_two_slots_e2e.gd` written, not yet run |
| 3. A fire burning at the save | code in: `alight` in the works' save row, `ValleyWorksFire.alight`, `relight`; gate EMBERS in `test_dg_alive_fire_e2e`, not yet run |
| 4. Carts and a road dug through | code in: `game/ai/road_breaks.gd`, hooks in `road_traffic.gd`, news in `valley_caravan_parties.gd`; `game/ai/tests/test_road_breaks.gd` 13 of 13 on the mended base, since then made stricter (a cart in sight is not flung), to be run again; gate CART in `test_dg_alive_walls_e2e` not yet run |
| 5. A man walled in with no door | code in: `HandBars.shut_in`, calls in `valley_residents.gd`, a line in `valley_talk.gd`; gate SHUT in `test_dg_alive_walls_e2e`, not yet run |

## Next, in order
1. Run `test_road_breaks` and `test_dg_country_build_e2e`; repair what fails.
2. The second slot's suite; the fire at the save; a test for item 5 (beside `test_dg_alive_walls_e2e`), and a cart before a real ditch.
3. Register the new suites in `tools/ci/run_godot_headless_ci.ps1`; done, but some rows of the new suites still have `false` for the planted fault and need a real one.
4. BUILD.md, HAMLET.md, WAYS.md; lints; the regression suites.

## Traps
- A bark is at most 48 letters with the speaker's name: lines of 24 at most.
- Only carts need `RoadBreaks`: people and beasts on the roads (RoadTraffic, RoadLife) go by `GroupWalk`, which asks HandBars.
- Hands cannot dig a road; only the ways (`dig(-1, ...)`) and what is dug beside it.
- The import makes `.uid` files: stage by name.
