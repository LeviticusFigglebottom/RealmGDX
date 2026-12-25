# Result 1225_061500_words-join9_gt6 (complete, by GT6)
- branch: claude/cloud-t-join @ 1270ef55; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_every_card, test_z_first_hour, 06:19 UTC (test_errands and test_country_elders are GT10's, named before me). **What is not named in any file is free.**

**test_every_card green. test_z_first_hour, 4 of 5: FH2, known to Z before ("PR cures it"), and green since on d49463a6 and d7810a80.** 1270ef55 does not hold 7952693a ("The first hour's walker finds his way out of the Flagon again"). Here the walker comes out only in the last ten minutes, and eleven new names fall into them at once (8 allowed). Three of the eleven are no names: "Column", "Stall", "You Left Behind".

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_card | 1270ef55 | pass | 375 | 4.4 | 0 |
| test_z_first_hour | 1270ef55 | **FAIL** rc=1 | 299 | 4.6 | 0 |

**test_z_first_hour** @ 1270ef55 (rc=1, 299 s)
```
  [FAIL] [FH2] at most 8 new names in any ten minutes of the first hour -- worst 11
```
