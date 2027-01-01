# Result 0101_025800_t-player3-look-p4_gt3 (FINAL, 03:10 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ 8e61c48b3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL, all four by GT3 on 8e61c48b3c.** test_key_by_the_look, test_first_evening and test_evening_by_mouse are green. **test_key_as_told swings: red in one row (KT5) the first time, green 15 of 15 the second.**

- The second run was a copy of the same test that prints the open window where KT5 finds one (MY_COPY_key_as_told). KT5 found none at its 109 silent spots, so which window opened in the first run, 3.5 m from the bar with the HUD empty, is not known. One of two runs; whether it is a card that came up by itself or the key's own act stays open.
- test_evening_by_mouse is the second start: the first was killed for memory by GT3's own doing (a compile check beside two suites), not by the suite.

**test_key_as_told: red (exit 1, SCRIPT ERROR 0).** 

Every failing line:
```
[FAIL] [KT5] the old uses: where the HUD is empty E changes nothing (110 such spots)  [1 bad: 3.5 m from the bar: 1040760 min, 113 copper, 1 nights, window false, talk false, mounted false, below false -> 1040760 min, 113 copper, 1 nights, window true, talk false, mounted false, below false]
```

4 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: MY_COPY_key_as_told, test_evening_by_mouse, test_key_as_told, test_key_by_the_look

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_key_as_told | PASS | 386 | 4.9 | 1 |
| test_evening_by_mouse | PASS | 343 | 5.4 | 1 |
| test_first_evening | PASS | 243 | 5.1 | 1 |
| test_key_as_told | **red** | 383 | 4.9 | 1 |
| test_key_by_the_look | PASS | 293 | 5.0 | 1 |

test_key_as_told:
```
  [FAIL] [KT5] the old uses: where the HUD is empty E changes nothing (110 such spots)  [1 bad: 3.5 m from the bar: 1040760 min, 113 copper, 1 nights, window false, talk false, mounted false, below false -> 1040760 min, 113 copper, 1 nights, window true, talk false, mounted false, below false]
```
