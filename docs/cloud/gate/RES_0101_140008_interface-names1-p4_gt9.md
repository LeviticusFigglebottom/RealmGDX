# Result 0101_140008_interface-names1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ 018f0e28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 14:00 UTC: test_every_script_loads, test_first_look, test_heard_and_read, test_map_old_save, test_ui_strings.** What is not named here is free.

**test_first_look FL11: older than this commit, and by a few pixels.** One word and 9 choices make a talk panel 273 high (at most 270 of 900 wanted), 12 choices one of 302 (297); every other size fits but these. SK names the same row red on its join and on cloud-z-p4, and the suite was green on the last builds of December. So it came with the work on the talk box ("as high as its rows", dd858046, or 0a1cf634), not with the names. By the picture's word it is 3 and 5 pixels: a closer row, or the limit at 0.31 and 0.34, whichever you want to answer for.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 018f0e28 | pass | 177 | 3.7 | 0 |
| test_first_look | 018f0e28 | **FAIL** rc=1 | 197 | 5.3 | 0 |
| test_heard_and_read | 018f0e28 | pass | 143 | 4.9 | 0 |
| test_map_old_save | 018f0e28 | pass | 233 | 5.2 | 0 |
| test_ui_strings | 018f0e28 | pass | 62 | 3.7 | 0 |

**test_first_look** @ 018f0e28 (rc=1, 197 s)
```
  [FAIL] [FL11] the talk panel fits its words -- ["1600x900 1 words 3 choices: 606x190", "BAD 1600x900 1 words 9 choices: 948x273", "BAD 1600x900 1 words 12 choices: 948x302", "1600x900 82 words 4 choices: 766x257", "1600x900 82 words 9 choices: 1100x273", "2133x900 1 words 3 choices: 606x190", "BAD 2133x900 1 words 9 choices: 948x273", "BAD 2133x900 1 words 12 choices: 948x302", "2133x900 82 words 4 choices: 766x257", "2133x900 82 words 9 choices: 1100x273", "900x900 1 words 3 choices: 606x190", "BAD 900x900 1 words 9 choices: 836x273", "BAD 900x900 1 words 12 choices: 836x302", "900x900 82 w
```
