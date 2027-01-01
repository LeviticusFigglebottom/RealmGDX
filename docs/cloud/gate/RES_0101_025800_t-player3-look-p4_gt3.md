# Result 0101_025800_t-player3-look-p4_gt3 (part, 2 to come, 03:00 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ 8e61c48b3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_evening_by_mouse, test_first_evening.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**All of this list is GT3's.** On 8e61c48b3.

**test_key_as_told: red (exit 1, SCRIPT ERROR 0).** 

Every failing line:
```
[FAIL] [KT5] the old uses: where the HUD is empty E changes nothing (110 such spots)  [1 bad: 3.5 m from the bar: 1040760 min, 113 copper, 1 nights, window false, talk false, mounted false, below false -> 1040760 min, 113 copper, 1 nights, window true, talk false, mounted false, below false]
```

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_key_as_told, test_key_by_the_look

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_key_as_told | **red** | 383 | 4.9 | 1 |
| test_key_by_the_look | PASS | 293 | 5.0 | 1 |

test_key_as_told:
```
  [FAIL] [KT5] the old uses: where the HUD is empty E changes nothing (110 such spots)  [1 bad: 3.5 m from the bar: 1040760 min, 113 copper, 1 nights, window false, talk false, mounted false, below false -> 1040760 min, 113 copper, 1 nights, window true, talk false, mounted false, below false]
```
