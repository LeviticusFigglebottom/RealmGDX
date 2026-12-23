# Result 1223_132354_weapons-slopes2 (part, 13:33 UTC)
- branch: claude/prod-slopes-keep @ 5f029402; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 1 red; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_grounded_props | - | PASS | 93 | 3.2 | 0 | 122 | 5f029402 |
| test_another_ground | - | RED (exit 1) | 349 | 3.7 | 0 | 610 | 5f029402 |

test_another_ground, the failing lines:
```
FAIL and the same when it is opened inside another journey: 369 differ
SUMMARY 1 FAILED
```

To come: test_out_of_the_water, test_review_props_travel, test_waystone_stones, test_z_belorgard_fit, test_every_place_stands, test_kept_ground
