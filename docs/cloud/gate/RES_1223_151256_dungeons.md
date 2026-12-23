# Result 1223_151256_dungeons (final, 15:57 UTC, by GT8)
- branch: claude/prod-light@01cdee56; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| growth_by_kind | 0 | 90 | 0 | 0 |
| growth_by_kind_plant_same | 1 | 94 | 0 | 0 |
| op_lint | 0 | 78 | 0 | 0 |
| test_carried_light | 0 | 62 | 0 | 1 |
| test_site_dungeon_plan | 0 | 176 | 0 | 0 |
| test_site_presets | 0 | 245 | 0 | 0 |
| test_valley_site_dungeon_mount | 0 | 154 | 0 | 3 |

**growth_by_kind** (rc=0, 90 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] GK1 25 kinds; without a word: []
  [PASS] GK2 of 1000 cells of roof, by the way in / elsewhere: delve_hold 7/0  haunted_manor 8/0  vault_library 7/0  cave 32/25  sunken_temple 49/74  barrow 31/32  
  [PASS] GK3 lava_depth 0/0  ice_cavern 0/0  
SUMMARY: 3/3 PASS, 0 FAIL
```

**growth_by_kind_plant_same** (rc=1, 94 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] GK1 25 kinds; without a word: []
  [FAIL] GK2 of 1000 cells of roof, by the way in / elsewhere: delve_hold 41/43  haunted_manor 45/44  vault_library 43/39  cave 32/25  sunken_temple 49/74  barrow 42/44  
  [FAIL] GK3 lava_depth 36/26  ice_cavern 32/29  
SUMMARY: 1/3 PASS, 2 FAIL
```

**op_lint** (rc=0, 78 s)
```
```

**test_carried_light** (rc=0, 62 s)
```
SUMMARY test_carried_light: 7 passed, 0 failed
```

**test_site_dungeon_plan** (rc=0, 176 s)
```
SUMMARY: 109/109 PASS, 0 FAIL
```

**test_site_presets** (rc=0, 245 s)
```
SUMMARY: 65/65 PASS, 0 FAIL, 215.9 s
```

**test_valley_site_dungeon_mount** (rc=0, 154 s)
```
SUMMARY: 22/22 PASS, 0 FAIL
```

`test_growth_by_kind` 3 of 3; `--plant=same`: GK2 and GK3 red as asked.

All green: carried light 7, plan 109, presets 65, mount 22, op_lint 0 open operators.


