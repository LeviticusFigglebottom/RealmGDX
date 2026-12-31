# Result 1231_232732_creatures-p4_gt4 (part, 23:30 UTC, 1 to come)
- branch: claude/prod-creatures-b13; run on 8dee2cd0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wild_arts | - | PASS | 76 | 3.1 | 0 | - | 8dee2cd0 |

test_wild_arts, the lines asked for:
```
ok   WA15 whoever tells of him tells of the fire, and truly (40 of 40; planted, without it: 0)
ok   WA15 burnt grass and burnt-out torches lie about his grave (88 pieces)
ok   WA14 the dog and the knock are read at each door, thirty metres off, five seconds after a bird [true, true, true, false, true, true]
ok   WA14 planted, one caption like another: five seconds after a bird nobody reads of the dog or the knock [true, false, false, false, true, false]
```

To come: test_light_temper
