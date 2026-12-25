# Result 1225_023109_weapons_gt3 (final, 02:36 UTC, by GT3)
- branch: claude/prod-weapons-near @ ba217282c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_near_miss on ba217282: 25 of 29. ND7 and the crossbow, sling, wall and herd rows are green. Four rows left, and three of them look like one thing: for a moment the beast does not count.**
- **ND4 (fp at 1.5 degrees, tp at 3.2): the whole rise in one step again,** 10.28 and 8.74 degrees, though the steps a trunk makes are left out now (8 and 7 of them). At 1.5 degrees the crosshair is still inside FULL_DEG (2.0), where the distance should not move at all: so it is not the fade, the mark itself is gone in that tick.
- **ND2 fp, new: running across at 12 m/s the arrow goes 2.44 m over, 0.09 m beside.** The direction is right and the height is that of the old rule: at the loose the deer gave no distance. It was green on 73fece245 with the same game code, so it depends on what stands where the deer runs by.
- What would do both: `sees` is one line to the beast's middle, and a trunk, a bough or a rise of the ground across it switches the mark off at once. A beast that was seen within the last few tenths of a second could keep its distance (KEPT_S is there already for its way).
- **ND1, javelin at 13 m: it came down before the deer,** last seen 12.6 m off. The range, not the aim: 13 m is past what this throw reaches when aimed a hand over its back.

By the numbers and the code, not traced.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_near_miss

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_near_miss | **red** | 165 | 3.9 | 2 |

test_near_miss:
```
  [FAIL] ND2 fp: it runs across at 12 m/s, the crosshair where it will be: hit (else 2.44 m over, 0.09 beside)
  [FAIL] ND4 fp: from its back out to the open the shot rises from 3.1 to 13.7 degrees over the look, by no more than 10.28 for a tenth of a degree (at 1.5; 8 steps are trunks')
  [FAIL] ND4 tp: from its back out to the open the shot rises from 3.8 to 13.7 degrees over the look, by no more than 8.74 for a tenth of a degree (at 3.2; 7 steps are trunks')
  [FAIL] ND1 wpn.thrown.javelin, a deer at 13 m: passes inf m over its back (sent (-23.93267, 1.602755, -0.811398), last seen 12.6 m off)
```
