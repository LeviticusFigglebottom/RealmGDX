# Result 1229_181704_weapons_gt3 (final, 21:03 UTC, by GT3)
- branch: claude/prod-weapons-r29 @ 0e6080646; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Run on 0e6080646, the newest commit of the branch.

**test_sk_finesse_keys: red FINK6, and NOT yours: it came with the ten audited commits.** 9 of 9 on 86ae59887, 8 of 9 with two SCRIPT ERRORs on fed5ee5cd and on your 0e6080646. horse_body.gd:796 (`_stamina`) reads the table `MountData._drain[_gait_i]` directly, where 86ae59887 asked MountData for the gait and so had it load its file. The table is empty until something loads mounts data; the test makes a bare HorseBody and calls `_stamina`. In a journey the data is loaded long before she runs, so I have seen no fault in play; the guard that was there is gone all the same.
The commit: 8126f7c5a2 (perf: fast-path terrain, water, mounts ...). Cure: `MountData.gait_drain(gait)`, which looks whether the data is fresh, or `MountData.fresh()` where a HorseBody is made.

**test_bare_foes_aim: nine red rows of the staff's spell, and they are the TEST's own, not the game's. (This replaces my earlier words here, that a spell hurts through a wall.)** The same nine on 0e6080646, fed5ee5cd and 86ae59887; green on 23 December (382f325d). Two rules came in since then that the test does not reckon with:
- a body hit by the spell burns on: the 5 to 10 health lost "behind the wall" and "behind his back" are the burn of the shot before (BF2, BF3);
- a caster whose Will is spent casts nothing (2edd97c38): after enough casts "he is not hurt" and "the dead one catches it" mean that no spell flew at all (BF1, BF4 in first person and without assist).
Proved on 86ae59887: a copy that waits ten seconds before each spell, puts the foe's health back and fills his Will is green, 33 of 33. Cure: these three lines in `_shoot` when `spell`.
4 pass, 5 not; SCRIPT ERROR lines 4; leaks at exit: test_bare_foes_aim.on_86ae5988, zz_gt3_bfa.burnt_out_and_full_Will_on_86ae5988

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_bare_foes_aim | **red** | 207 | 4.3 | 1 |
| test_bare_foes_aim.on_86ae5988 | **red** | 117 | 4.1 | 1 |
| test_bare_foes_aim.on_fed5ee5c | **red** | 119 | 4.2 | 1 |
| test_every_foe_hurts | PASS | 203 | 4.4 | 2 |
| test_sk_finesse_keys | **red** | 49 | 3.2 | 0 |
| test_sk_finesse_keys.on_86ae5988 | PASS | 46 | 3.1 | 2 |
| test_sk_finesse_keys.on_fed5ee5c | **red** | 47 | 3.2 | 2 |
| test_yard_lessons_near | PASS | 322 | 4.3 | 2 |
| zz_gt3_bfa.burnt_out_and_full_Will_on_86ae5988 | PASS | 173 | 4.1 | 1 |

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

test_bare_foes_aim.on_86ae5988:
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

test_bare_foes_aim.on_fed5ee5c:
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
