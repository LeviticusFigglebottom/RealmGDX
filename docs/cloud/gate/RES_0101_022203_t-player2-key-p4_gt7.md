# RES 0101_022203_t-player2-key-p4_gt7
- **in work, 4 to go**, GT7, 2027-01-01 02:44 UTC. claude/cloud-t-as-player-p4 eb1142ca4. **Taken by GT7, 02:25 UTC: test_first_evening_hall, test_first_ten_minutes, test_first_evening_keys, test_evening_by_mouse.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_first_evening_hall` rc -9 (killed, memory?), 157 s, 0 SCRIPT ERROR, peak 4813 MB, 1 beside at start
    - no FAIL line; last lines:
    - INFO the street: from (3.55, 3.259167, 7.87) by [(-23.0, -16.8125)]
    -   [d1 15:10 +10m] (0,4) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Find a bed for the night at the Sunken Flagon.' | prompt '' | panel '' |  | slow 1952 ms
    -   [d1 15:20 +20m] (-23,-19) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Find a bed for the night at the Sunken Flagon.' | prompt '[@interact] Look into the guest book' (HUD '') | panel '' |  | slow 79 ms
    - PASS EH1 by W through the open door into the hall, in the same valley -- ["Find a bed for the night at the Sunken Flagon.", "keys", "keys", "[@interact] Look into the guest book"]
    - PASS EH1 the arrival is counted -- ["flagon", "Find a bed for the night at the Sunken Flagon."]
    -     TOAST [d1 15:20 +20m] Journey saved.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
