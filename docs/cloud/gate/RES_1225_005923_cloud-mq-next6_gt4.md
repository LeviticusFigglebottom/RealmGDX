# Result 1225_005923_cloud-mq-next6_gt4 (part, 03:52 UTC, 10 to come)
- branch: claude/cloud-mq-next6; run on 093efc5f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_carters | - | RED (exit 1) | 190 | 4.4 | 0 | 1414 | 093efc5f |

test_carters, the failing lines:
```
FAIL CA1 only what can be done from here is posted, and its words name the way -- [["A Hungry Season"], false, true, [{ "settlement_id": 216172782113783818, "name": "Halidor", "measures": 13 }]]
CARTERS: 7/8 passed
```

To come: test_story_play_war_2, test_chroniclers_play, test_orientation_live, test_key_as_told, test_first_ten_minutes, test_z_one_on_the_way, test_war_brought, test_life_law, test_save_released_formats, test_m6_integrated
