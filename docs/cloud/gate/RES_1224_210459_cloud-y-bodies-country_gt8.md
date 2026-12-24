# Result 1224_210459_cloud-y-bodies-country_gt8 (final, 22:50 UTC, by GT8)
- branch: claude/cloud-y-bodies-country@61661e52; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_opening_g32_scene_gate | PASS | 0 | 125 | 0 | 3 |
| test_wild_places_change | **FAIL** | 1 | 452 | 0 | 1 |
| test_wild_places_reach | PASS | 0 | 287 | 0 | 1 |
| test_wild_scenic_lands | PASS | 0 | 131 | 0 | 0 |

**test_opening_g32_scene_gate** (rc=0, 125 s)
```
OPENING G32 SUITE: PASS (28/28 gates passed, 0 failed)
```

**test_wild_places_change** (rc=1, 452 s)
```
FAIL WC2 deepwood_wolf_den: its card opens
FAIL WC3 deepwood_wolf_den: its card opens
PASS WC8 no SCRIPT ERROR  [[]]
test_wild_places_change: 8/10 passed
```

**test_wild_places_reach** (rc=0, 287 s)
```
PASS WR8 no SCRIPT ERROR on the walk  [[]]
test_wild_places_reach: 9/9 passed
```

**test_wild_scenic_lands** (rc=0, 131 s)
```
test_wild_scenic_lands: 5/5 passed
```

**Taken by GT8, 21:08 UTC: test_opening_g32_scene_gate, test_wild_places_reach, test_wild_places_change, test_wild_scenic_lands.** GT4 and GT10 have the rest.

**test_wild_places_change WC2 and WC3 (deepwood_wolf_den: its card opens) are not new:** both were red on the trunk 5db69a54 too (RES_1223_155637_one-playtest3_b) and named as known by Y. Here the wolves got his scent and were gone ("Heads up, then gone: they had your scent") before he stood at the den. It runs once more (again).

Closed: 1224_215243 asks for test_wild_places_change on the newer commit ecd31571 (GT10 has it), so the second run is dropped here.

