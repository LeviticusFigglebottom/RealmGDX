# Result 0101_100432_quests-after5_gt4 (part, 10:13 UTC, 2 to come)
- branch: claude/prod-quests-after; run on 44d5866a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_z_one_on_the_way on 44d5866a: 8 of 10.**
- **OW7** reads [false, true, true, true], wanted [false, true, false, false]. By the code it is the new row itself: `_fh().met = kept` hands over the same dictionary, `pick()` writes the door he has just met into it, and from then on it answers as one already met, looking past it and with the planted fault too. `kept.duplicate()` in both places should do; that runs here now, until then it is a reading.
- **OW3** is older and the suite's: the walk is right, but no great story stands by the way any more in the first evening (GT4, 0101_032503).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_z_one_on_the_way | - | RED (exit 1) | 185 | 5.2 | 0 | - | 44d5866a |
| test_valley_interact_pick | - | PASS | 133 | 4.8 | 0 | - | 44d5866a |

test_z_one_on_the_way, the failing lines:
```
FAIL OW7 a door answers who stops and looks at it -- [false, true, true, true]
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -10, "companions#comp_alden": -10, "factions": -3, "pets": 16 }]
ONE ON THE WAY: 8/10 passed
```

To come: test_bed_at_the_bar, test_z_one_on_the_way (trial: what he has met handed over as a copy)
