# Result 1223_045220_standstill (part, 04:58 UTC)
- branch: claude/fix-barrow-stalemates @ 38659a56; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**A: green. The three stalemates do not come up again on 38659a56.** ST1: the goblin with 6 health in the corner strikes after 1.6 s and breaks no blow off. ST2: from none of the places in reach without clear floor between does it fail to begin a blow. ST2b: the skeleton on the brink strikes at once at him in the water. ST3: on his feet 0.9 s after the guard broke, and each of the five, step, dodge, shove, cut and heavy strike, is done before the next blow.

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

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_no_standstill | PASS | 82 | 2.4 |  |

To come: test_bare_foes_aim, test_barrow_end, test_barrow_halls, test_barrow_keeps_him, test_barrow_mouth, test_barrow_no_standstill_BEFORE_96cc9818, test_barrow_nowhere_safe, test_barrow_ways_round, test_bestiary_integrated, test_combat_rules, test_defeat_order, test_every_foe_hurts, test_foes_come, test_rig, test_site_dungeon_play, test_two_players, test_ws8_dungeon_occupants, test_ws8_valley_dungeon_combat, test_ws8b_barrow_save, test_ws8b_valley_barrow
