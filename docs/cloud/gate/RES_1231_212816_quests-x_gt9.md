# Result 1231_212816_quests-x_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-interface-trial4-p4 @ a02e8c49; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:29 UTC: test_evening_by_mouse, test_first_evening_hall, test_to_the_crag.** What is not named here is free.

**test_evening_by_mouse stops at its first click:** the arrival's card does not close when its button is pressed (test_first_evening_hall.gd:341), with the engine's `affine_invert: det == 0` twice before it. The row "GT9 probe" is the same test with one line more, `root.size = Vector2i(1280, 720)` (as PEOPLE's test_talk_scenes has it), in my own tree only: it says whether the headless window of 2 by 2 is the cause.

**Answer of the probe: no.** With a window of 1280 by 720 it stops at the same place, so the size of the window is not the cause. The pointer IS over the button (the suite's own MOUSE row did not complain), the press is not taken. The cause is open; test_first_evening_hall, which closes the same card by Enter, goes on past it.

**test_to_the_crag TC3:** the driver on foot sticks against rising ground 6 m, then 24 m short of the next points ((-18, 120), "ValleyTerrainCollision at 2.0 m"), and stands at (-32, 151) instead of the camp's edge at (-44, 178); nobody has seen him, so the last row is only about the way. Green on 7c55e52c without the interface (GT4). The same suite on QUESTS' newer fc8e7b9f runs here next (1231_214045_quests-aa): red there too, it is the way; green there, chance or the join.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_evening_by_mouse | a02e8c49 | **FAIL** rc=1 | 149 | 4.9 | 0 |
| test_first_evening_hall | a02e8c49 | pass | 321 | 5.3 | 0 |
| test_to_the_crag | a02e8c49 | **FAIL** rc=1 | 271 | 5.5 | 0 |
| test_evening_by_mouse_sized (GT9_probe) | a02e8c49 | **FAIL** rc=1 | 169 | 4.9 | 0 |

**test_evening_by_mouse** @ a02e8c49 (rc=1, 149 s)
```
FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
```

**test_to_the_crag** @ a02e8c49 (rc=1, 271 s)
```
FAIL TC3 he is at the edge of their camp, and nobody has seen him yet -- [(15.44854, 3.094221, 41.96805), (-32.20131, 18.73702, 150.5473), (-44.48744, 20.50531, 178.0052), true, "Find Wilkin\'s wagon at the Watchtower Crag.", { "keys": 20, "step": 4, "tp": 0, "code": 0 }]
```

**test_evening_by_mouse_sized (GT9_probe)** @ a02e8c49 (rc=1, 169 s)
```
FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
```
