# Result 0101_033302_quests-zg_gt3 (part, 5 to come, 04:24 UTC, by GT3)
- branch: claude/prod-quests-p4 @ 5c5c8a382; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: MY_COPY_compass_goal, test_bout_and_guard, test_overhaul_p6b_live_combat, test_own_past.again, test_valley_life.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3 has the whole of this list, on 5c5c8a3822.**

**test_compass_goal: CG12 is red, two checks of 44;** the goal's words are right, the line itself is not shown. Once more follows, with the HUD's own reasons printed.
```
CHECK FAIL CG12: the goal line, and no card ["Ask Marta what is wrong.", {  }]
CHECK FAIL CG12: another quest followed: the line tells that one 
```

**test_own_past: OP4 and OP5 are red for drive.vow (the errand of Odile Vane) alone;** the other drives had them green up to here. After "saved and read again" the errand stays at step 1 and no coppers change hands. GT10 had the suite green on 6c633770. Once more follows.
```
[FAIL] OP4 it is over, and 15 coppers changed hands -- [{ "caller": "Odile Vane", "day": 916, "key": "odile_vane", "kind": "mentor", "op": 35, "own": true, "pid": "0", "quiet": 1319970, "role": "", "sid": "216172782113783809", "start": 916, "state": "taken", "step": 1, "sum": 0, "v": 1, "world": "vast" }, 140, 140]
[FAIL] OP4 the row is gone -- ["scene:keep:past", "topic:rumours", "matters:claim", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:reasons", "topic:town", "hook:accept", "family:court", "friends:ask", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
[FAIL] OP5 an errand is a kindness -- []
```

1 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_to_the_crag

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_compass_goal | **red** | 128 | 4.6 | 1 |
| test_own_past | **red** | 608 | 5.1 | 1 |
| test_to_the_crag | PASS | 248 | 5.4 | 1 |

test_compass_goal:
```
CHECK FAIL CG12: the goal line, and no card ["Ask Marta what is wrong.", {  }]
CHECK FAIL CG12: another quest followed: the line tells that one 
TEST compass_goal FAIL (44 checks, 2 failed)
```

test_own_past:
```
  [FAIL] OP4 it is over, and 15 coppers changed hands -- [{ "caller": "Odile Vane", "day": 916, "key": "odile_vane", "kind": "mentor", "op": 35, "own": true, "pid": "0", "quiet": 1319970, "role": "", "sid": "216172782113783809", "start": 916, "state": "taken", "step": 1, "sum": 0, "v": 1, "world": "vast" }, 140, 140]
  [FAIL] OP4 the row is gone -- ["scene:keep:past", "topic:rumours", "matters:claim", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:reasons", "topic:town", "hook:accept", "family:court", "friends:ask", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
  [FAIL] OP5 an errand is a kindness -- []
== own past: 3 FAILED ==
```
