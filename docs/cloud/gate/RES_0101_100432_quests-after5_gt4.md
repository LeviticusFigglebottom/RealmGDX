# Result 0101_100432_quests-after5_gt4 (FINAL)
- branch: claude/prod-quests-after; run on 44d5866a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 2 not green; SCRIPT ERROR 0

**The door that answers works. test_z_one_on_the_way on 44d5866a has two red rows, both the suite's own.**
- **OW7, proven: green in my copy with one word more** ([false, true, false, false], as wanted). `_fh().met = kept` hands over the same dictionary, `pick()` writes the door he has just met into it, and from then on it answers as one already met. **Cure:** in `says`, `_fh().met = kept.duplicate()`, and the same line once before the first reading.
- **OW3** is older: the walk is right (["stray hound", "companion comp_alden"]), but no great story stands by the way any more in the first evening (GT4, 0101_032503).
- **With that cure OW6b will show again**, in the same words as on f20781d5 ({ "rest": 10 }, GT4 0101_032503): it is green on 44d5866a only because the leaked dictionary counted the door as met ("enter": 3). So it is no new fault of your change, and its cause is the one written there.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_z_one_on_the_way | - | RED (exit 1) | 185 | 5.2 | 0 | - | 44d5866a |
| test_valley_interact_pick | - | PASS | 133 | 4.8 | 0 | - | 44d5866a |
| test_z_one_on_the_way (trial: what he has met handed over as a copy) | - | RED (exit 1) | 185 | 5.3 | 0 | - | 44d5866a |
| test_bed_at_the_bar | - | PASS | 154 | 4.6 | 0 | - | 44d5866a |

test_z_one_on_the_way, the failing lines:
```
FAIL OW7 a door answers who stops and looks at it -- [false, true, true, true]
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -10, "companions#comp_alden": -10, "factions": -3, "pets": 16 }]
ONE ON THE WAY: 8/10 passed
```

test_z_one_on_the_way (trial: what he has met handed over as a copy), the failing lines:
```
FAIL OW6b after it a bed can be asked for at the step again (this is what OW6 would see) -- { "rest": 10 }
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -10, "companions#comp_alden": -10, "factions": -2, "pets": 16 }]
ONE ON THE WAY: 8/10 passed
```
