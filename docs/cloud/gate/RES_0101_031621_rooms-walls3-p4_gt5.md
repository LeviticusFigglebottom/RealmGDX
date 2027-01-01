# Result 0101_031621_rooms-walls3-p4_gt5 (FINAL, 03:34 UTC, by GT5; 2 of 4)
- taken by GT5, 2027-01-01 03:18 UTC
- branch: claude/prod-rooms-inside-p4 @ c5b633b6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_life_house_inside | **red** (exit -15) | 221 | 5.2 | 0 | 0 |
| test_life_home_country | **red** (exit -15) | 118 | 4.2 | 0 | 0 |

Nothing to come here.

### test_life_house_inside: failing lines
```
PASS HI0p planted fault: a house without its room is caught
PASS HI1 planted fault: a house that is for sale is not walked into  [[@interact] For sale: Eastgate Cottage, 200 coppers]
PASS HI2 bought: E at the door takes him in, on the floor, and he walks on  [[@interact] Your home: Eastgate Cottage | 0.00 m over the sill, 0.55 m further]
PASS HI3 three pieces bought and set down by him  [3; purse 300 -> 266; [{ "k": "table", "x": -38, "y": 0, "z": 206, "t": 0 }, { "k": "bench", "x": -225, "y": 0, "z": 81, "t": 3 }, { "k": "barrel", "x": 156, "y": 0, "z": 81, "t": 1 }]]
PASS HI4 planted fault: not into the way to the door, not on the table; it stays in his arms  [[@interact] No room for the stool here | ["held_store", "home_leave"] | { "at": (-38, 0, 175), "turn": 0, "fits": false, "why": "room" }]
PASS HI5 the pieces are solid; one moved, one put by and set out again, unpaid  [solid true moved true took true store { "stool": 1, "table": 1 } back true]
PASS HI6 money in the chest; the deed beside the door lets the furnished house  [["home_furnish", "home_let", "home_leave"]]
PASS HI7 his own bed to first light, and he wakes in the room  [+780 min, You sleep in your own bed, among your own things, until first light. You wake rested.]
region settlement hamlet_1 "Halafell" at (160, -680): fish, strand round well_square, 29 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS HI8 F5 / F9 in the room: he, the three pieces and the chest are as they were  [(34.1875, 5.687695, -11.75) -> (34.188, 5.688, -11.75), 3 pieces]
PASS HI9 out by the doorway, in again; the money back from the chest  [purse 251 -> 261]
PASS HI10 planted fault: a save without the pieces is a bare room (and an older save loads)
PASS HI12 the civic page offers only houses with a door; planted: the roll names 28 without one  [1 offered]
```

### test_life_home_country: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```

## Notes
- **Void by the lead's word (c5b633b6 is replaced by 0110c22a): no verdict here.** Two runs were ended by hand, that is the exit -15; the suites run in 0101_033235_rooms-walls5-p4 (GT5).
