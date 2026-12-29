# Result 1229_204310_weapons_gt3 (part, 2 to come, 20:53 UTC, by GT3)
- branch: claude/prod-weapons-r29 @ a95d29531; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_bow_draw, test_rig.** Whoever takes one of these: name it in your RES file, and it leaves this list.

test_wind_mercy_lock: 52 of 53; red MD1 (blade, third person, he lies 1.1 m off): of five cuts meant for him only the first lands (hit leg 14), the other four are swung 0.2 m and 0 degrees off and touch nothing, so he is not dead. The repeat is the same to the number, so it is steady.

4 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_blood | PASS | 41 | 3.2 | 2 |
| test_bow_in_play | PASS | 208 | 4.4 | 1 |
| test_fight_by_keys | PASS | 69 | 4.8 | 1 |
| test_swing_contact | PASS | 54 | 3.2 | 2 |
| test_wind_mercy_lock | **red** | 61 | 3.3 | 1 |
| test_wind_mercy_lock.again | **red** | 57 | 3.2 | 2 |

test_wind_mercy_lock:
```
  FAIL MD1: blade, tp, he lies 1.1 m off: dead false after 5 cuts, landed ["hit leg 14"], swings ["overhead 0.2 m -0 deg off, meant true", "overhead 0.2 m -0 deg off, meant true", "overhead 0.2 m -0 deg off, meant true", "overhead 0.2 m -0 deg off, meant true", "overhead 0.2 m -0 deg off, meant true"]
```

test_wind_mercy_lock.again:
```
  FAIL MD1: blade, tp, he lies 1.1 m off: dead false after 5 cuts, landed ["hit leg 14"], swings ["overhead 0.2 m -0 deg off, meant true", "overhead 0.2 m -0 deg off, meant true", "overhead 0.2 m -0 deg off, meant true", "overhead 0.2 m -0 deg off, meant true", "overhead 0.2 m -0 deg off, meant true"]
```
