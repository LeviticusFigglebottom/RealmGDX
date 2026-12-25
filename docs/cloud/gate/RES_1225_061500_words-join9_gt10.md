# Result 1225_061500_words-join9_gt10 (part, 3 to come, by GT10)
- branch: claude/cloud-t-join @ 1270ef55; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 4; leak or orphan lines: 2

GT9 named test_life_companions, test_w_manor_dues_live and test_w_lord_live first (06:16:38): theirs. Not on this commit under these names: test_ws7_road_encounters (the nearest: test_road_encounters_integrated), test_n_errands (the nearest: test_errands_walked).
**Taken by GT10, 06:17 UTC: test_errands, test_we_poaching_e2e, test_country_elders, test_w_country_run_live.** What is not named here is free.
Not on this commit under these names: test_n_errands.
**Also taken: test_errands_walked, for the name test_n_errands.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_errands | 1270ef55 | pass | 52 | 3.1 | 0 |
| test_we_poaching_e2e | 1270ef55 | **FAIL** rc=8 | 145 | 4.2 | 4 |

**test_we_poaching_e2e** @ 1270ef55 (rc=8, 145 s)
```
  [FAIL] KNOW :: the words on the key say whose deer -- [@interact] Read the tracks in Stag Hollow (Ser Aldric of Belorgard's deer)
  [FAIL] KNOW :: before the shot the card says it is poaching -- They lead to the beasts. The rest is up to you and your bow.
  [FAIL] SEEN :: a kill before his eyes is a Poach deed with a witness -- {  }
  [FAIL] SEEN :: it stands on the town's own sheet, by its name -- 0 
  [FAIL] HUSH :: planted: not for coin he has not
  [FAIL] HUSH :: for coin he took him for somebody else -- 200
  [FAIL] FOUND :: with nobody by, no charge -- The post says these deer are Ser Aldric of Belorgard's. Without a licence, one of them is a crime on your head.
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
SCRIPT ERROR: Invalid access to property or key 'seq' on a base object of type 'Nil'.
  [FAIL] HUNGER :: the forester sees it in a hungry month too
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
SCRIPT ERROR: Invalid access to property or key 'seq' on a base object of type 'Nil'.
SUMMARY 13/21
```
