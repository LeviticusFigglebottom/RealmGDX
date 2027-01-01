# Result 0101_101855_people-p5-e_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p5 @ 9a647eef; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 10:24 UTC: test_n_family_e2e, test_every_script_loads.** What is not named here is free.

**test_n_family_e2e: CHILD "the spouse's talk has the family's row" is green on this commit, so your cure holds.** The ten rows left are the known camp and what follows from it: he stands there and does not fall (GT6, RES_0101_022200), so there is no heir, and the save has one child where the valley has two (the same in b4500646, 8d9df6db and b55b5ee0).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family_e2e | 9a647eef | **FAIL** rc=10 | 504 | 6.6 | 0 |
| test_every_script_loads | 9a647eef | pass | 155 | 3.7 | 0 |

**test_n_family_e2e** @ 9a647eef (rc=10, 504 s)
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
