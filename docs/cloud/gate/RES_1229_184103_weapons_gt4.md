# Result 1229_184103_weapons_gt4 (part, 18:57 UTC, 3 to come)
- branch: claude/prod-weapons-r29; run on 0e608064; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_orientation_live | - | RED (exit 1) | 595 | 5.4 | 0 | - | 0e608064 |

test_orientation_live, the failing lines:
```
  [FAIL] [OQ11] saddled, Bramble to the archway of the Hollowbone Barrow: the line ends; every step closed in the journal and pinned; 75 cp and three gifts -- [true, true, false, 98.1034469604492, "active", 50, ["orient.flagon_token", "orient.yard_whetstone"]]
```

To come: test_bow_in_play, test_overhaul_p6b_live_combat, test_sk_finesse
