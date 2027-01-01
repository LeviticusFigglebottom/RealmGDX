# Result 0101_013318_interface-build9-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-build @ 5ee154bc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

By the lead's order of 02:39 UTC, taken over because they had not begun: test_mouse_every_page from GT4, test_map_country from GT3. Please begin with your others.

**Taken by GT9, 02:39 UTC: test_mouse_every_page, test_map_country.** What is not named here is free.

**test_mouse_every_page is green.** **test_map_country: 71 of 73; both reds are the CM16 I had on cf3875d6 already** (1231_233713_interface-build4-p4_gt9: older than b19345b2): Belorgard without its name at (450, 370), 1.5, and 16 names move on the smallest frame. Nothing of the trade window. The row "base fab4e31a" says whether batch 11 has it too.

**Answer: batch 11 has CM16 already.** fab4e31a is red in the same rows with the same town and the same 16 names. It holds nothing of this build back that the base does not have; 9d6bd438 (30 December) was green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_mouse_every_page | 5ee154bc | pass | 648 | 5.1 | 0 |
| test_map_country | 5ee154bc | **FAIL** rc=1 | 289 | 5.3 | 0 |
| test_map_country (base_fab4e31a) | fab4e31a | **FAIL** rc=1 | 335 | 5.4 | 0 |

**test_map_country** @ 5ee154bc (rc=1, 289 s)
```
CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]
CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 22 times 
TEST map_country FAIL (73 checks, 2 failed)
```

**test_map_country (base_fab4e31a)** @ fab4e31a (rc=1, 335 s)
```
CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]
CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 22 times 
TEST map_country FAIL (73 checks, 2 failed)
```
