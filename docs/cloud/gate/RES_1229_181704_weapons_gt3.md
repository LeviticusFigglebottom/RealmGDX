# Result 1229_181704_weapons_gt3 (part, 3 to come, 18:43 UTC, by GT3)
- branch: claude/prod-weapons-r29 @ 0e6080646; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_bare_foes_aim, test_every_foe_hurts, test_yard_lessons_near.** Whoever takes one of these: name it in your RES file, and it leaves this list.

Run on 0e6080646, the newest commit of the branch.

0 pass, 1 not; SCRIPT ERROR lines 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_sk_finesse_keys | **red** | 49 | 3.2 | 0 |

test_sk_finesse_keys:
```
SCRIPT ERROR: Out of bounds get index '4' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '4' (on base: 'PackedFloat64Array')
FAIL FINK6 Long Stride / Easy on Her / Far Whistle: each moves only its own number; a ridden gallop costs her less wind with 1b  [1a { "speed": 1.12, "drain": 1.0, "call": 2.0 } 1b { "speed": 1.0, "drain": 0.8, "call": 1.0 }; a second's gallop costs 0.00 (1a) vs 0.00 (1b)]
```
