# Result 0101_052211_creatures-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-creatures-cragz-p4 @ 8d9df6db; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 05:23 UTC: test_n_family_e2e.** What is not named here is free.

**The answer: NO. "Standing in the bandit camp the player falls" stays red with the cure on Z's tip,** and with it the nine rows that follow from it. So the cure does not reach the thing in the crag's own camp; GT6 found the same by a probe on 08bfe3f5 (RES_0101_034229_creatures-p4_gt6, 05:30 UTC) and is looking for the reason. This branch holds 08bfe3f5's three game files as the request says; everything before the camp is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family_e2e | 8d9df6db | **FAIL** rc=10 | 431 | 6.6 | 0 |

**test_n_family_e2e** @ 8d9df6db (rc=10, 431 s)
```
  [FAIL] DEATH :: standing in the bandit camp the player falls
  [FAIL] DEATH :: the heir takes up the road (generation 2) -- Maren Tanner
  [FAIL] DEATH :: the parent is in the lineage, dead
  [FAIL] DEATH :: the purse passes on less the tax -- tax=-1 purse 90 -> 90
  [FAIL] DEATH :: the heir stands at home on their feet
  [FAIL] DEATH :: a notice remembers the parent
  [FAIL] DEATH :: the last card names parent and heir
  [FAIL] DEATH :: a resident remarks on the parent -- Marta Quillfeather: "Not bad at all."
  [FAIL] SAVE :: the family's records come back the same
  [FAIL] SAVE :: the heir, the lineage, the children and the pet
```
