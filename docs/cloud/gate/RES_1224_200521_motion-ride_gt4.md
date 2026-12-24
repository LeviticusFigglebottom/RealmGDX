# Result 1224_200521_motion-ride_gt4 (part, 20:14 UTC, 1 to come)
- branch: claude/prod-motion-ride; run on 59508262, da4f449c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 2 not green; SCRIPT ERROR 0

**test_creatures: not this branch. `shard_wraith` is stale on claude/pc-country-ground da4f449c too, the same row alone (894 of 895): it wants `tools/creatures/bake_creatures.gd` once, by whoever changed its data.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_creatures | - | RED (exit 1) | 51 | 0.3 | 0 | - | 59508262 |
| test_every_script_loads | - | PASS | 142 | 2.5 | 0 | - | 59508262 |
| creatures_on_pc-country-ground | - | RED (exit 1) | 97 | 2.4 | 0 | - | da4f449c |
| test_we_horse_e2e | - | PASS | 231 | 3.7 | 0 | 300 | 59508262 |

test_creatures, the failing lines:
```
  [FAIL] BAKED :: every creature is baked from its present data - 127 baked, stale ["shard_wraith"] (run tools/creatures/bake_creatures.gd)
SUMMARY 894/895
```

creatures_on_pc-country-ground, the failing lines:
```
  [FAIL] BAKED :: every creature is baked from its present data - 127 baked, stale ["shard_wraith"] (run tools/creatures/bake_creatures.gd)
SUMMARY 894/895
```

To come: test_n_water_e2e
