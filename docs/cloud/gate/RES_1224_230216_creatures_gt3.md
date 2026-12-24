# Result 1224_230216_creatures_gt3 (part, 7 to come, 23:07 UTC, by GT3)
- branch: claude/prod-creatures-bodies @ 7f5e40d72; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_place_bodies_stand is two rows, one for each list of Y_BODIES asked (the first body names the row).

**test_beast_places, 53 of 54: red is the new BP10** (each side of the wolf's den in its own colour, green on the left, violet on the right). Counted beyond 3 m of the middle: 354 green points on the left and 168 violet on the right, as wanted; none violet on the left; but **79 pure green ones on the right, none allowed.** So the green gets over to the right and the violet never to the left: a lean to one side (an offset of `origin`, or a part placed by its own x and not by the place's) would do that, noise or a coarse grid would not. That is read from the numbers, not tried. Pure arithmetic, so no second run; BP1 to BP9 are green, the land's shades (BP9) among them.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_places | **red** | 74 | 2.5 | 1 |

test_beast_places:
```
  [FAIL] BP10 the ground's own colour where it is known, each side its own (planted: without it the form is another) -- [354, 168, 0, 79]
BEAST PLACES: FAIL (53 passed, 1 failed)
```
