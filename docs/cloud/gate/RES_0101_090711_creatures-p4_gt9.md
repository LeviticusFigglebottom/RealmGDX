# Result 0101_090711_creatures-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/cloud-z-p4 @ ea4e952d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 09:07 UTC: test_n_family_e2e.** What is not named here is free.

**The answer: yes. CHILD "the spouse's talk has the family's row" is red on the tip ea4e952d without your change too.** The child itself, the heir and his name are green.

**The other nine rows are red only here, not on your join 6fee4b1f** (RES_0101_084523). They all come from one thing: he stands in the bandit camp and does not fall, so there is no heir, no death and nothing of it in the save. That is the old hole GT6 explained at 03:22 UTC (RES_0101_022200_t-player2-nights-p4_gt6): a thing 0.44 m high in the camp that the blades could not climb. One run each, so it speaks for your change but does not prove it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family_e2e | ea4e952d | **FAIL** rc=10 | 395 | 6.5 | 0 |

**test_n_family_e2e** @ ea4e952d (rc=10, 395 s)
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
  [FAIL] SAVE :: the heir, the lineage, the children and the pet
```
