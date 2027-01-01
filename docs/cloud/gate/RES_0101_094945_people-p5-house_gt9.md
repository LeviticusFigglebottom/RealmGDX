# Result 0101_094945_people-p5-house_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-people-p5 @ b55b5ee0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 1 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 3

1 name(s) not on the branch, not run.

**Taken by GT9, 09:51 UTC: test_n_family, test_n_family_e2e, test_talk_menu.** What is not named here is free.

**test_n_family is not on the branch under that name;** test_n_family_unit runs instead, the one that is there beside the e2e.

**test_n_family_e2e: CHILD "the spouse's talk has the family's row" is still red with this commit.** The topic itself answers (chosen by its id, she names the heir); it is not among the rows of her page. Why, I am asking with a copy of the test that prints her page (test_n_family_e2e_gt9); the answer comes here.

The eight DEATH rows and "the heir, the lineage, the children and the pet" are the known camp: he stands there and does not fall (GT6, RES_0101_022200). "The family's records come back the same" is new against ea4e952d, not against older runs in which he did not fall either (b4500646, 8d9df6db): before the save there are two children, after it one.

**test_talk_menu, two things:**
- **MU21 "whoever is married": the game's half is green** (her house on the first page, awake and asleep), **the planted half does not bite.** The rows `stake:x` and `stake:y`, meant to push "Our family" off, stand on none of the four pages: `_holds` drops a stake row unless `_at_stake` knows it, and these two are made up. So one matter, a horse and a bed are all that stands before it, and it fits though it is put behind. Two stakes that count, or two more matters or hearts, would make the plant bite.
- **Three SCRIPT ERRORs in the Flagon's room** (part MU11; `age_band`, `npc` and `role` on an empty Dictionary; dialogue_service.gd 250 and 557, dialogue_panel.gd 622): a talk was opened with somebody of whom `c.speaker` is empty. There were none in my runs on 471c8096 and 5c9bd12e, and from 5c9bd12e to here only talk_menu.gd, its table and its test changed, none of which fills `c.speaker`. So probably chance (who sat there), but it is the game's own path, not the test's. Not traced.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family | b55b5ee0 | **NOT RUN** | 0 |  | 0 |
| test_n_family_e2e | b55b5ee0 | **FAIL** rc=11 | 453 | 6.6 | 0 |
| test_talk_menu | b55b5ee0 | **FAIL** rc=1 | 473 | 6.5 | 3 |
| test_n_family_unit | b55b5ee0 | pass | 112 | 4.9 | 0 |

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

**test_talk_menu** @ b55b5ee0 (rc=1, 473 s)
```
SCRIPT ERROR: Invalid access to property or key 'age_band' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'npc' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'role' on a base object of type 'Dictionary'.
  [FAIL] MU21 :: whoever is married finds his own house on the first page; planted: behind another -- [["hook:turn_in", "horse:x", "flagon:room", "family:household", "menu:questions", "farewell"], ["hook:turn_in", "horse:x", "flagon:room", "family:household", "farewell"], ["hook:turn_in", "horse:x", "flagon:room", "family:household", "menu:questions", "farewell"], ["hook:turn_in", "horse:x", "flagon:room", "farewell"]]
TALK MENU: FAIL (51 checks, 1 failed; 116 talks, 1456 pages, 18 rows at most)
SUMMARY 0/0
```
