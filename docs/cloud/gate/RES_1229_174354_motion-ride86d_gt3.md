# Result 1229_174354_motion-ride86d_gt3 (final, 18:14 UTC, by GT3)
- branch: claude/prod-motion-ride86d @ 9fe02f184; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_ride_to_barrow on the last build: the ride is the same as on e0b35b2e0 (the same way, at the mark after 16 s, up and down by the key). So the last build lets a player ride there by keys. RB0 (which way the key means her) is the one red row on both; the places it names are in the rows below and in RES_1229_174339_motion-r29l_gt3 (there: one of twelve).
test_vault_crypt_walk: red VK3 alone; as another runner found on the same code, VK3 is an old red and VK2 differs from run to run (its RES of 1229_174339_motion-r29l).

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_ride_to_barrow

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ride_to_barrow | **red** | 236 | 4.6 | 1 |
| test_vault_crypt_walk | **red** | 119 | 5.0 | 1 |

test_ride_to_barrow:
```
FAIL RB0 looking at her from either side, the key means her at 7 of 12 places ["60 at 1.1 m", "60 at 1.6 m", "90 at 1.1 m", "90 at 1.6 m", "300 at 1.6 m"]
RIDE TO BARROW: 1 FAILED
```

test_vault_crypt_walk:
```
  [FAIL] VK3 and out again into the hall, 0 jumps on the whole way; health 6
```
