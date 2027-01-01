# Result 0101_094945_people-p5-house_gt9 (part, 2 to come, by GT9)
- branch: claude/prod-people-p5 @ b55b5ee0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

1 name(s) not on the branch, not run.

**Taken by GT9, 09:51 UTC: test_n_family, test_n_family_e2e, test_talk_menu.** What is not named here is free.

**test_n_family is not on the branch under that name;** test_n_family_unit runs instead, the one that is there beside the e2e.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family | b55b5ee0 | **NOT RUN** | 0 |  | 0 |
| test_n_family_e2e | b55b5ee0 | **FAIL** rc=11 | 453 | 6.6 | 0 |

**test_n_family** @ b55b5ee0 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_n_family_e2e** @ b55b5ee0 (rc=11, 453 s)
```
  [FAIL] CHILD :: the spouse's talk has the family's row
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
