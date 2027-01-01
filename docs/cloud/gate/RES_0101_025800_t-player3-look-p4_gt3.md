# Result 0101_025800_t-player3-look-p4_gt3 (part, 2 to come, 03:02 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ 8e61c48b3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: MY_COPY_key_as_told, test_first_evening.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**All of this list is GT3's.** On 8e61c48b3.

**test_evening_by_mouse: killed (memory?) (exit -9, SCRIPT ERROR 0).** 

Every failing line:
```

```

**test_key_as_told: red (exit 1, SCRIPT ERROR 0).** 

Every failing line:
```
[FAIL] [KT5] the old uses: where the HUD is empty E changes nothing (110 such spots)  [1 bad: 3.5 m from the bar: 1040760 min, 113 copper, 1 nights, window false, talk false, mounted false, below false -> 1040760 min, 113 copper, 1 nights, window true, talk false, mounted false, below false]
```

1 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_key_as_told, test_key_by_the_look

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_evening_by_mouse | **killed (memory?)** | 213 | 5.0 | 1 |
| test_key_as_told | **red** | 383 | 4.9 | 1 |
| test_key_by_the_look | PASS | 293 | 5.0 | 1 |

test_evening_by_mouse:
```
PASS EH1 by W through the open door into the hall, in the same valley -- ["Find a bed for the night at the Sunken Flagon.", "keys", "keys", "[@interact] Look into the guest book"]
PASS EH1 the arrival is counted -- ["flagon", "Find a bed for the night at the Sunken Flagon."]
    TOAST [d1 15:22 +22m] Journey saved.
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
    TOAST [d1 15:22 +22m] Journey restored.
PASS EH4 saved and loaded after coming in: the same step, in the hall -- ["flagon", "flagon", 0.52, "<null>"]
    HITCH 8741 ms at d1 15:36 ()
  [d1 15:36 +36m] (-22,-21) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Find a bed for the night at the Sunken Flagon.' | prompt '' | panel '' |  | slow 8741 ms
    GOAL [d1 15:37 +37m] ''
INFO marta called: 'Wilkin?'
```

test_key_as_told:
```
  [FAIL] [KT5] the old uses: where the HUD is empty E changes nothing (110 such spots)  [1 bad: 3.5 m from the bar: 1040760 min, 113 copper, 1 nights, window false, talk false, mounted false, below false -> 1040760 min, 113 copper, 1 nights, window true, talk false, mounted false, below false]
```
