# Result 1225_103915_weapons_gt4 (final)
- branch: claude/prod-weapons-watch; run on 029049c5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

**test_shot_as_drawn, first run: two rows red.** AS2, walking to his right, for which this commit was made, is green (0.0 off at the loose).
- **AS1, standing, as low as the lens goes:** 6.5 degrees off its way at tick 9 of the draw (draw 0.18), 0.0 at the loose. The mark is the ground 1.50 m before him, and it leaps by 9.1 degrees at tick 12: a mark so near his feet swings far for a small move of the lens.
- **AS8, a knife thrown walking to his left:** it leaves 26 degrees beside the shot, his eyes 19 off; the same throw standing, up, down, walking back and crouched is 5 to 8 beside.
On 1a44d5f3 a row of this suite was red once and green the next time (GT6), so it runs a second time here: the lane asked for it twice anyway (1225_104013).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_shot_as_drawn | - | RED (exit 2) | 347 | 4.4 | 0 | 1415 | 029049c5 |
| test_shot_as_drawn, a second time | - | RED (exit -15) | 151 | 4.2 | 0 | - | 029049c5 |

test_shot_as_drawn, the failing lines:
```
  [FAIL] AS1 standing, as low as the lens goes: the arrow is at most 6.5 degrees off its way in 61 ticks of the draw (10 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS1 why: worst at tick 9, draw 0.18, hand (-0.00, 1.32, -0.55) mark (0.02, -0.01, -1.50) (1.50 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.36, 4.28, 1.63) body false; leaps | tick 12 by 9.1: hand (-0.00, 1.32, -0.55) mark (0.02, -0.01, -1.50) (1.50 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.36, 4.28, 1.63) body false -> hand (-0.00, 1.32, -0.55) mark (0.02, -0.01, -1.50) (1.50 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.56, 3.98, 1.43) body false | tick 16 
  [FAIL] AS8 a knife, walking to his left: it leaves from 26 degrees beside the shot, 4 over it, his eyes 19 off
```

test_shot_as_drawn, a second time, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (460, 500): stone, green round shrine_close, 20 buildings, hearthfolk, karst
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
```
