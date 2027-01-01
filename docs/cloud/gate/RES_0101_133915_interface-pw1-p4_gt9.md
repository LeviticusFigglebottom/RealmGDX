# Result 0101_133915_interface-pw1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ 2136619e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT9, 13:42 UTC: test_map_country, test_map_quarters.** What is not named here is free.

**test_map_country: 77 of 79, CM18 and CM21 are mended.** Left are CM25 (neither of the two houses of trade is told) and CM15's planted half (31 pixels lost, more than 40 wanted), as read in RES_0101_133315; 5d29774c runs next (0101_134817).

**test_map_quarters broke off on this commit** (Out of bounds get index '0', line 74: no quarter on the sheet) and then only waited, so I ended it by hand. 5d29774c ("a town's quarters are on every near sheet again") is its cure; it runs there (0101_134817).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country | 2136619e | **FAIL** rc=1 | 385 | 5.7 | 0 |
| test_map_quarters | 2136619e | **FAIL** rc=-15 | 676 | 3.7 | 1 |

**test_map_country** @ 2136619e (rc=1, 385 s)
```
CHECK FAIL CM15 planted: under the chart it takes the paper's height [(873.0, 564.0), (1008.0, 533.0)]
CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs 0
TEST map_country FAIL (79 checks, 2 failed)
```

**test_map_quarters** @ 2136619e (rc=-15, 676 s)
```
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array[Dictionary]')
```
