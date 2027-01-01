# Result 0101_010502_t-chance-c-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/cloud-t-chance-p4 @ 1da52b0d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 suites green, 3 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 05:13 UTC: test_country_parties, test_another_ground, test_world_key_receivers, test_world_key_receivers_below, test_world_key_receivers_saddle, test_first_evening_keys, test_road_life_journey, test_pages_after_load.** What is not named here is free.
test_world_key_receivers, _below and _saddle are red in one row, KR1: the key of sprint (Shift) also does "do dodge", which the action does not (the tap of the run key rolls since INTERFACE's roll key). Rows marked (base) are on a171c94e63.
On the base a171c94e63 test_world_key_receivers is red in the same row KR1: not this branch's.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_parties | 1da52b0d | pass | 187 | 5.0 | 0 |
| test_another_ground | 1da52b0d | pass | 311 | 5.5 | 0 |
| test_world_key_receivers | 1da52b0d | **FAIL** rc=1 | 307 | 5.8 | 0 |
| test_world_key_receivers_below | 1da52b0d | **FAIL** rc=1 | 331 | 4.8 | 0 |
| test_world_key_receivers_saddle | 1da52b0d | **FAIL** rc=1 | 325 | 5.7 | 0 |
| test_first_evening_keys | 1da52b0d | pass | 283 | 6.9 | 0 |
| test_road_life_journey | 1da52b0d | pass | 488 | 5.4 | 0 |
| test_pages_after_load | 1da52b0d | pass | 231 | 5.8 | 0 |
| test_world_key_receivers (base) | a171c94e | **FAIL** rc=1 | 307 | 5.6 | 0 |
| test_world_key_receivers_saddle (base) | a171c94e | **FAIL** rc=2 | 333 | 5.6 | 0 |

**test_world_key_receivers** @ 1da52b0d (rc=1, 307 s)
```
  FAIL: KR1 each of 70 default keys does what its own action does (sprint (KEY_SHIFT) does [do dodge, do move, do move sprint], the action does [do move, do move sprint])
```

**test_world_key_receivers_below** @ 1da52b0d (rc=1, 331 s)
```
  FAIL: KR1 each of 70 default keys does what its own action does (sprint (KEY_SHIFT) does [do dodge, do move, do move sprint], the action does [do move, do move sprint])
```

**test_world_key_receivers_saddle** @ 1da52b0d (rc=1, 325 s)
```
  FAIL: KR1 each of 70 default keys does what its own action does (sprint (KEY_SHIFT) does [camera distance, do dodge, do move, do move sprint, horse, horse goes, line], the action does [camera distance, do move, do move sprint, horse goes])
```

**test_world_key_receivers (base)** @ a171c94e (rc=1, 307 s)
```
  FAIL: KR1 each of 70 default keys does what its own action does (sprint (KEY_SHIFT) does [do dodge, do move, do move sprint], the action does [do move, do move sprint])
```

**test_world_key_receivers_saddle (base)** @ a171c94e (rc=2, 333 s)
```
  FAIL: KR1 each of 70 default keys does what its own action does (sprint (KEY_SHIFT) does [camera distance, do dodge, do move, do move sprint, horse, horse goes, line], the action does [camera distance, do move, do move sprint, horse goes])
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_right, steal, companion_order (call_horse is answered now: take it off the list)
```
