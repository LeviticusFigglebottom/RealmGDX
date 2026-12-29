# Result 1229_181704_weapons_gt3 (part, 2 to come, 18:46 UTC, by GT3)
- branch: claude/prod-weapons-r29 @ 0e6080646; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_bare_foes_aim.on_fed5ee5c, test_yard_lessons_near.** Whoever takes one of these: name it in your RES file, and it leaves this list.

Run on 0e6080646, the newest commit of the branch.

2 pass, 3 not; SCRIPT ERROR lines 4; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_bare_foes_aim | **red** | 207 | 4.3 | 1 |
| test_every_foe_hurts | PASS | 203 | 4.4 | 2 |
| test_sk_finesse_keys | **red** | 49 | 3.2 | 0 |
| test_sk_finesse_keys.on_86ae5988 | PASS | 46 | 3.1 | 2 |
| test_sk_finesse_keys.on_fed5ee5c | **red** | 47 | 3.2 | 2 |

test_bare_foes_aim:
```
  [FAIL] BF2 tp, spell, assist on: behind the wall he is neither picked up nor hurt (hp 990)
  [FAIL] BF3 tp, spell, assist on: behind the hero's back he is neither picked up nor hurt (hp 993)
  [FAIL] BF2 tp, spell, assist off: behind the wall he is neither picked up nor hurt (hp 993)
  [FAIL] BF3 tp, spell, assist off: behind the hero's back he is neither picked up nor hurt (hp 995)
  [FAIL] BF4 tp, spell, assist off: a dead Skeleton in the way does not catch his shot (hp 1000)
  [FAIL] BF2 fp, spell, assist on: behind the wall he is neither picked up nor hurt (hp 993)
  [FAIL] BF3 fp, spell, assist on: behind the hero's back he is neither picked up nor hurt (hp 993)
  [FAIL] BF1 fp, spell, assist off: one step before a wall he is hurt: { "1 m": false, "2 m": false, "4 m": false }
  [FAIL] BF4 fp, spell, assist off: a dead Skeleton in the way does not catch his shot (hp 1000)
SUMMARY: 24/33 PASS, 9 FAIL
```

test_sk_finesse_keys:
```
SCRIPT ERROR: Out of bounds get index '4' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '4' (on base: 'PackedFloat64Array')
FAIL FINK6 Long Stride / Easy on Her / Far Whistle: each moves only its own number; a ridden gallop costs her less wind with 1b  [1a { "speed": 1.12, "drain": 1.0, "call": 2.0 } 1b { "speed": 1.0, "drain": 0.8, "call": 1.0 }; a second's gallop costs 0.00 (1a) vs 0.00 (1b)]
```

test_sk_finesse_keys.on_fed5ee5c:
```
SCRIPT ERROR: Out of bounds get index '4' (on base: 'PackedFloat64Array')
SCRIPT ERROR: Out of bounds get index '4' (on base: 'PackedFloat64Array')
FAIL FINK6 Long Stride / Easy on Her / Far Whistle: each moves only its own number; a ridden gallop costs her less wind with 1b  [1a { "speed": 1.12, "drain": 1.0, "call": 2.0 } 1b { "speed": 1.0, "drain": 0.8, "call": 1.0 }; a second's gallop costs 0.00 (1a) vs 0.00 (1b)]
```
