# Result 0101_022200_t-player2-nights-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/cloud-t-as-player-p4 @ eb1142ca; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_n_evening_e2e, test_n_family_e2e, 02:23 UTC. **What is not named here is free.**

test_n_evening_e2e: green on eb1142ca.

**test_n_family_e2e: 54 of 64 on eb1142ca; the ten reds are one: "standing in the bandit camp the player falls".** He stands by `_bandit_home` for 7200 frames and nobody kills him, so no heir, tax, notice or save of them follows. Everything before (courting, vows, dice, songs, the child) is green. Green before on fa7c85d3 and e7710a3f. Running now: the same with REALM_TEST_AS_BEFORE=1, and on fab4e31a (base).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_evening_e2e | eb1142ca | pass | 492 | 5.7 | 0 |
| test_n_family_e2e | eb1142ca | **FAIL** rc=10 | 437 | 6.6 | 0 |
| test_n_family_e2e (base) | fab4e31a | pass | 446 | 6.3 | 0 |

**test_n_family_e2e** @ eb1142ca (rc=10, 437 s)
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
