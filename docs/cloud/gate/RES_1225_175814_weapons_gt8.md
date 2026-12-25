# Result 1225_175814_weapons_gt8 (final, 18:50 UTC, by GT8)
- branch: claude/prod-weapons-probe@0ec3d151; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_trunk_film | PASS | 0 | 148 | 0 | 1 |

**test_trunk_film** (rc=0, 148 s)
```
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8389 owed 0.0000, now leap 1 +0: the mark by 13.0, the arrow by 0.0, off 13.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8597 owed 0.0000, now leap 1 +1: the mark by 0.2, the arrow by 1.5, off 11.7
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8787 owed 0.0000, now leap 1 +2: the mark by 0.1, the arrow by 1.5, off 10.5
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0488 owed 0.0000, now leap 2 +0: the mark by 13.1, the arrow by 0.2, off 12.9
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0278 owed 0.0000, now leap 2 +1: the mark by 0.0, the arrow by 1.6, off 11.4
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0090 owed 0.0000, now leap 2 +2: the mark by 0.0, the arrow by 1.5, off 10.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8389 owed 0.0000, owes leap 1 +0: the mark by 13.0, the arrow by 0.0, off 13.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8597 owed 0.0000, owes leap 1 +1: the mark by 0.2, the arrow by 1.5, off 11.7
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8787 owed 0.0000, owes leap 1 +2: the mark by 0.1, the arrow by 1.5, off 10.5
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0488 owed 0.0000, owes leap 2 +0: the mark by 13.0, the arrow by 0.2, off 12.8
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0279 owed 0.0000, owes leap 2 +1: the mark by 0.0, the arrow by 1.6, off 11.3
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0090 owed 0.0000, owes leap 2 +2: the mark by 0.0, the arrow by 1.5, off 10.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8389 owed 0.0000, was leap 1 +0: the mark by 13.0, the arrow by 0.0, off 13.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0464 owed 0.0000, was leap 1 +1: the mark by 0.2, the arrow by 12.8, off 0.5
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0501 owed 0.0000, was leap 1 +2: the mark by 0.1, the arrow by 0.2, off 0.4
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0488 owed 0.0000, was leap 2 +0: the mark by 13.0, the arrow by 0.2, off 12.8
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8390 owed 0.0000, was leap 2 +1: the mark by 0.0, the arrow by 12.8, off 0.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8390 owed 0.0000, was leap 2 +2: the mark by 0.0, the arrow by 0.0, off 0.0
```

**Taken by GT8, 18:03 UTC: test_trunk_film.** What is not named here is not mine.

**The lines it prints, all of them "numbers only", so FAIL is no verdict here:**
```
  a lane: the mark leaps by 0.1 degrees at most along it
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8389 owed 0.0000, now leap 1 +0: the mark by 13.0, the arrow by 0.0, off 13.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8597 owed 0.0000, now leap 1 +1: the mark by 0.2, the arrow by 1.5, off 11.7
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8787 owed 0.0000, now leap 1 +2: the mark by 0.1, the arrow by 1.5, off 10.5
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0488 owed 0.0000, now leap 2 +0: the mark by 13.1, the arrow by 0.2, off 12.9
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0278 owed 0.0000, now leap 2 +1: the mark by 0.0, the arrow by 1.6, off 11.4
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0090 owed 0.0000, now leap 2 +2: the mark by 0.0, the arrow by 1.5, off 10.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8389 owed 0.0000, owes leap 1 +0: the mark by 13.0, the arrow by 0.0, off 13.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8597 owed 0.0000, owes leap 1 +1: the mark by 0.2, the arrow by 1.5, off 11.7
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8787 owed 0.0000, owes leap 1 +2: the mark by 0.1, the arrow by 1.5, off 10.5
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0488 owed 0.0000, owes leap 2 +0: the mark by 13.0, the arrow by 0.2, off 12.8
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0279 owed 0.0000, owes leap 2 +1: the mark by 0.0, the arrow by 1.6, off 11.3
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0090 owed 0.0000, owes leap 2 +2: the mark by 0.0, the arrow by 1.5, off 10.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8389 owed 0.0000, was leap 1 +0: the mark by 13.0, the arrow by 0.0, off 13.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0464 owed 0.0000, was leap 1 +1: the mark by 0.2, the arrow by 12.8, off 0.5
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0501 owed 0.0000, was leap 1 +2: the mark by 0.1, the arrow by 0.2, off 0.4
  [FAIL] numbers only: lens 1.3090 aim_yaw -2.0488 owed 0.0000, was leap 2 +0: the mark by 13.0, the arrow by 0.2, off 12.8
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8390 owed 0.0000, was leap 2 +1: the mark by 0.0, the arrow by 12.8, off 0.0
  [FAIL] numbers only: lens 1.3090 aim_yaw -1.8390 owed 0.0000, was leap 2 +2: the mark by 0.0, the arrow by 0.0, off 0.0
```

