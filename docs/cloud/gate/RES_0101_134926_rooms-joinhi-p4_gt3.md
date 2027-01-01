# Result 0101_134926_rooms-joinhi-p4_gt3 (FINAL, 14:30 UTC, by GT3)
- branch: claude/prod-rooms-pieces @ 7d6f0de03; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL. test_life_house_inside GREEN, every row: HI0, red on 7aae638735, is cured by the join** (each of the 6 houses for sale has a bed, a chest and a hearth).

**test_z_belorgard_fit RED in FIT8 alone, and not by the rooms:** "E does what the HUD's words say: 60 contradictions, 0 silent spots". All six that the row prints are spots where the HUD shows `[@sit] Sit down`, alone or beside `[@interact] Talk to ...`. Sitting down has a key of its own (7e6f5e0545, its words beside another system's since c940f21d11), and the row still takes every word for E's. So as GT3 reads it the row is older than the sit key, and the game does what it says; the other 54 are not printed. Not run on the base (28 minutes); for Z or whoever keeps this suite: let FIT8 leave out the words of `@sit`.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_life_house_inside

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_life_house_inside | PASS | 251 | 5.3 | 1 |
| test_z_belorgard_fit | **red** | 1667 | 4.7 | 1 |

test_z_belorgard_fit:
```
FAIL FIT8 E does what the HUD's words say: 60 contradictions, 0 silent spots (planted: '[@interact] Look over the millpond' vs the barrow caught=true, the old reach caught=true)  [(-28.0,-20.5) says [@sit] Sit down, does nothing; (-26.5,-25.0) says [@interact] Talk to Pip Larkspur   [@sit] Sit down, does pick:talk; (-26.5,-23.5) says [@interact] Talk to Tobble Brask   [@sit] Sit down, does pick:ta
```
