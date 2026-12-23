# Result 1223_045220_standstill (final)
- branch: claude/fix-barrow-stalemates @ 38659a56; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 20 pass, 3 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 8 runs, 244 objects in 2 runs, 366 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**A: green. The three stalemates do not come up again on 38659a56.** ST1: the goblin with 6 health in the corner strikes after 1.6 s and breaks no blow off. ST2: from none of the places in reach without clear floor between does it fail to begin a blow. ST2b: the skeleton on the brink strikes at once at him in the water. ST3: on his feet 0.9 s after the guard broke, and each of the five, step, dodge, shove, cut and heavy strike, is done before the next blow.

**B: red as expected on 96cc9818, in ST1, ST2 and ST2b; the repair is what mends them.** Two things to know:
- **ST3 is green before the repair too, word for word the same numbers.** Out of the broken guard he gets 0.9 s after it by any of the five actions. So the thirteen minutes of free_without_2 and the 114 guard breaks of linen_1 were the bot's doing, which guarded again each time, and no trap of the game for a player who does something else.
- ST1 before the repair says "nothing in 15 s; blows begun and broken off: 0". In wayfarer_1 (031154) the dying goblin went "windup"/"flee" every 1.3 s. If the test should catch that beginning and breaking off as well, it does not count it here.

**The rest of A brings no new red.** test_ws8_dungeon_occupants W3 is the known old one (red on a62d002e too). test_site_dungeon_play plays 8 plans of every kind and needs hours: in its 1500 s it had barrow, catacomb, cave and delve_hold green, 8 of 8 each, no red; the other kinds run with 2 plans each at the end of the queue.

A. test_barrow_no_standstill on 38659a56, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] [ST0] a goblin, and the corner
  [PASS] [ST1] a goblin with 6 health in a corner: it struck him after 1.6 s; blows begun and broken off: 0
  [PASS] [ST2] 3 places in reach of him with no clear floor between; it began no blow in 6 s from 0: 
  [PASS] [ST2b] he in the water at (8180.4, 0.8, -2.9), a skeleton on the brink: its first blow begun after 0.1 s (12: none), it at (8178.9, 1.5, -3.1), 1.7 m off
  [PASS] [ST3] winded, his guard broken (true), then step: on his feet after 0.90 s, done after 1.05 s, the next blow on him after -1.00 s (-1: none before), it began 1
  [PASS] [ST3] winded, his guard broken (true), then dodge: on his feet after 0.90 s, done after 0.90 s, the next blow on him after -1.00 s (-1: none before), it began 1
  [PASS] [ST3] winded, his guard broken (true), then shove: on his feet after 0.90 s, done after 0.90 s, the next blow on him after -1.00 s (-1: none before), it began 1
  [PASS] [ST3] winded, his guard broken (true), then cut: on his feet after 0.90 s, done after 0.90 s, the next blow on him after -1.00 s (-1: none before), it began 1
  [PASS] [ST3] winded, his guard broken (true), then strike hard: on his feet after 0.90 s, done after 0.90 s, the next blow on him after -1.00 s (-1: none before), it began 0
BARROW_NO_STANDSTILL_SUMMARY: passed=9 failed=0
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

B. the same on 96cc9818, the build before the repair, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] [ST0] a goblin, and the corner
  [FAIL] [ST1] a goblin with 6 health in a corner: nothing in 15 s; blows begun and broken off: 0
  [FAIL] [ST2] 3 places in reach of him with no clear floor between; it began no blow in 6 s from 3: 12 (1.4 m), 13 (1.4 m), 14 (1.4 m)
  [FAIL] [ST2b] he in the water at (8180.4, 0.8, -2.9), a skeleton on the brink: its first blow begun after 12.0 s (12: none), it at (8179.0, 1.5, -3.1), 1.6 m off
  [PASS] [ST3] winded, his guard broken (true), then step: on his feet after 0.90 s, done after 1.05 s, the next blow on him after -1.00 s (-1: none before), it began 1
  [PASS] [ST3] winded, his guard broken (true), then dodge: on his feet after 0.90 s, done after 0.90 s, the next blow on him after -1.00 s (-1: none before), it began 1
  [PASS] [ST3] winded, his guard broken (true), then shove: on his feet after 0.90 s, done after 0.90 s, the next blow on him after -1.00 s (-1: none before), it began 1
  [PASS] [ST3] winded, his guard broken (true), then cut: on his feet after 0.90 s, done after 0.90 s, the next blow on him after -1.00 s (-1: none before), it began 1
  [PASS] [ST3] winded, his guard broken (true), then strike hard: on his feet after 0.90 s, done after 0.90 s, the next blow on him after -1.00 s (-1: none before), it began 0
BARROW_NO_STANDSTILL_SUMMARY: passed=6 failed=3
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_bare_foes_aim | PASS | 82 | 2.4 |  |
| test_barrow_end | PASS | 122 | 2.6 |  |
| test_barrow_halls | PASS | 329 | 1.8 |  |
| test_barrow_keeps_him | PASS | 438 | 2.4 |  |
| test_barrow_mouth | PASS | 164 | 2.7 |  |
| test_barrow_no_standstill | PASS | 82 | 2.4 |  |
| test_barrow_no_standstill_BEFORE_96cc9818 | **FAIL** (exit 1) | 82 | 2.4 |  |
| test_barrow_nowhere_safe | PASS | 96 | 2.4 |  |
| test_barrow_ways_round | PASS | 223 | 1.7 |  |
| test_bestiary_integrated | PASS | 8 | 0.2 |  |
| test_combat_rules | PASS | 4 | 0.2 |  |
| test_defeat_order | PASS | 2 | 0.1 |  |
| test_every_foe_hurts | PASS | 76 | 2.4 |  |
| test_foes_come | PASS | 356 | 2.8 |  |
| test_rig | PASS | 28 | 0.3 |  |
| test_site_dungeon_play | **TIMEOUT** | 1502 | 4.1 |  |
| test_site_dungeon_play, the other kinds, 2 seeds, part 1 | PASS | 204 | 2.0 |  |
| test_site_dungeon_play, the other kinds, 2 seeds, part 2 | PASS | 150 | 2.0 |  |
| test_two_players | PASS | 4 | 0.3 |  |
| test_ws8_dungeon_occupants | **FAIL** (exit 1) | 86 | 1.8 |  |
| test_ws8_valley_dungeon_combat | PASS | 64 | 2.4 |  |
| test_ws8b_barrow_save | PASS | 102 | 2.0 |  |
| test_ws8b_valley_barrow | PASS | 110 | 2.7 |  |

```
test_barrow_no_standstill_BEFORE_96cc9818
  [FAIL] [ST1] a goblin with 6 health in a corner: nothing in 15 s; blows begun and broken off: 0
  [FAIL] [ST2] 3 places in reach of him with no clear floor between; it began no blow in 6 s from 3: 12 (1.4 m), 13 (1.4 m), 14 (1.4 m)
  [FAIL] [ST2b] he in the water at (8180.4, 0.8, -2.9), a skeleton on the brink: its first blow begun after 12.0 s (12: none), it at (8179.0, 1.5, -3.1), 1.6 m off
test_site_dungeon_play
  [PASS] [P:barrow] 8 plans solved in the voxels without secrets, every lock real, every room with secrets -- 17 locks opened (17 with their far room checked shut off until then), at most 11 rounds, 393.9 s
  [PASS] [P:catacomb] 8 plans solved in the voxels without secrets, every lock real, every room with secrets -- 22 locks opened (22 with their far room checked shut off until then), at most 10 rounds, 246.7 s
  [PASS] [P:cave] 8 plans solved in the voxels without secrets, every lock real, every room with secrets -- 20 locks opened (20 with their far room checked shut off until then), at most 10 rounds, 276.2 s
  [PASS] [P:delve_hold] 8 plans solved in the voxels without secrets, every lock real, every room with secrets -- 22 locks opened (22 with their far room checked shut off until then), at most 9 rounds, 461.2 s
test_ws8_dungeon_occupants
  [FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.14 ms over 40 frames
```
