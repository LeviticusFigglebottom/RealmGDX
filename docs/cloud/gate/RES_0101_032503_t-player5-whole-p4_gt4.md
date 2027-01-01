# Result 0101_032503_t-player5-whole-p4_gt4 (part, 08:19 UTC, 3 to come)
- branch: claude/cloud-t-as-player-p4; run on 7250ded8, f20781d5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

On the newer f20781d5 from here: test_z_one_on_the_way, test_z_audit2, test_leaving_asks.

**test_z_one_on_the_way on f20781d5: 7 of 9, both red rows are the suite's.**
- **OW3:** the walk itself is right (`["stray hound", "companion comp_alden"]`, just what is wanted); red is the other half, `story != ""`: no story stands by the way, for since QUESTS' first evening every great line waits until Wilkin's matter is over (`OrientationLine.holds`). Let the line go before OW3 if the story is to be there, or ask that it is NOT there.
- **OW6b** is an old one (the enter verb at the step is missed when the walk waits 4 frames at each spot; a copy with 40 was green, another runner, z lists).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 265 | 3.5 | 0 | - | 7250ded8 |
| test_z_one_on_the_way | - | RED (exit 1) | 188 | 5.0 | 0 | - | f20781d5 |

test_z_one_on_the_way, the failing lines:
```
FAIL OW6b after it a bed can be asked for at the step again (this is what OW6 would see) -- { "rest": 10 }
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -10, "companions#comp_alden": -10, "pets": 18 }]
ONE ON THE WAY: 7/9 passed
```

To come: test_z_audit2, test_leaving_asks, test_z_one_on_the_way (as before)
