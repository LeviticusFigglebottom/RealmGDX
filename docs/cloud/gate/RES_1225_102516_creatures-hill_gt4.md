# Result 1225_102516_creatures-hill_gt4 (part, 10:42 UTC, 4 to come)
- branch: claude/prod-creatures-hill; run on 0ce26e18; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

GT4 has the whole request: both runs of test_place_bodies and the fossil bed as well.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_beast_places | - | RED (exit 1) | 78 | 2.7 | 0 | - | 0ce26e18 |

test_beast_places, the failing lines:
```
  [FAIL] BP12 the fossil hill has its back in the rising ground, and earth lies against it behind (planted: a place that does not ask lies otherwise) -- [] [] ["5: earth before the bones", "21: earth before the bones"]; 8 of 8
```

To come: test_place_bodies, test_place_bodies_walk, test_place_bodies lane=cr from=901, test_place_bodies_stand fossil_bed
