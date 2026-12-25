# Result 1225_103915_weapons_gt4 (final)
- branch: claude/prod-weapons-watch; run on 029049c5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_shot_as_drawn | - | RED (exit 2) | 347 | 4.4 | 0 | 1415 | 029049c5 |

test_shot_as_drawn, the failing lines:
```
  [FAIL] AS1 standing, as low as the lens goes: the arrow is at most 6.5 degrees off its way in 61 ticks of the draw (10 after a leap of the mark let off), 0.0 at the loose
  [FAIL] AS1 why: worst at tick 9, draw 0.18, hand (-0.00, 1.32, -0.55) mark (0.02, -0.01, -1.50) (1.50 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.36, 4.28, 1.63) body false; leaps | tick 12 by 9.1: hand (-0.00, 1.32, -0.55) mark (0.02, -0.01, -1.50) (1.50 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.36, 4.28, 1.63) body false -> hand (-0.00, 1.32, -0.55) mark (0.02, -0.01, -1.50) (1.50 m off, on /root/LivingValley/@Node3D@2/ValleyCollision/ValleyTerrainCollision) lens (0.56, 3.98, 1.43) body false | tick 16 
  [FAIL] AS8 a knife, walking to his left: it leaves from 26 degrees beside the shot, 4 over it, his eyes 19 off
```
