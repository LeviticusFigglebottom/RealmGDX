# Result 1222_091432_worldgen
- branch: claude/prod-worldgen2 @ 21dca5783812925258145609acf778d3309d7fb6; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3-4 jobs on 4 cores (15 GB)
- `direct` = not a row in run_godot_headless_ci.ps1, run with `--script` (exit code is the verdict)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_culture_forms | PASS | 18 | direct |
| test_settlement_start | PASS 36/36 | 70 | |
| test_settlement_services | PASS 106/106 | 89 | direct |
| test_settlement_planner | PASS 20/20 | 59 | direct |
| test_settlement_build | PASS 8/8 | 183 | direct |
| test_settlement_tiers | PASS 21/21 | 175 | direct |
| test_settlement_doors | PASS 30/30 | 335 | direct |
| test_region_valley_build | **no verdict: killed for lack of memory (rc 137) twice** | 256 / 123 | direct; see below |
| test_settlement_people | PASS 19/19 | 47 | direct (added from REQ_1222_085056) |
| test_settlement_looks | PASS 10/10 | 62 | direct (added from REQ_1222_085056) |
| test_house_room | **FAIL** 1 of 6 kinds | 527 | the same 2 imperial w3 cottages as on prod-worldgen-rooms f3419da5 |
| data_tools | **FAIL 69/70** | 410 | mod_lint tests, see below |

Failing lines:
```
test_house_room  FAIL cottage: 2 of 20 without the room (least open floor 3.0 m) imperial w3: way to the bed_double under 0.9 m
data_tools  FAILED tools/mod_lint/tests/test_mod_lint.py::test_spec_covers_every_open_data_file
            AssertionError: assert ['themes/fantasy/structures/country_bridge.json'] == []
```
- mod_lint: the new theme data file (the bridge colours moved out of region_bridge.gd, good) is not yet covered by the mod spec; add it there. The theme_lint failure of c714ad28 is gone.
- test_region_valley_build: the last line before the kill was `round the crossroads: 36 blocks live in 54358 ms; 73 meshes (10178507 vertices), 1318 MultiMeshes (132341 instances)`: ~10 M vertices held at once. Killed at 256 s beside 3 other jobs and again at 123 s with ~7 GB free. On the owner's 32 GB PC this may pass, but it is a memory finding: GT will run it alone (nothing else on the box) and append the result and peak memory here.

- SCRIPT ERROR: 0; engine orphans: none reported

## test_region_valley_build run alone (11:20 UTC)
PASS (REGION VALLEY BUILD: PASS), 241 s, peak RSS 4786 MB (sampled every 2 s). It needs ~5 GB on its own, which is why it was killed beside three other jobs on this 15 GB box; on the 32 GB PC it is fine, but two of it at once plus a game window would be tight.
