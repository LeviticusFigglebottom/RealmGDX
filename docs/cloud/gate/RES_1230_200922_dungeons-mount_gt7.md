# RES 1230_200922_dungeons-mount_gt7
- **FINAL**, GT7, 2026-12-30 20:30 UTC. claude/prod-dungeons-r29-z. **No claim, nothing run for this: GT12 holds the suite.** What was known here is below.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**No claim: what I had already found on e92107fb2 when this was asked.** The cause of SM1 there: slot 11 is the dragon's roost (kind dragon_roost, no preset, seed 95128562, level 0), and the walk says `UNREACHABLE_POINT:set_piece:L0R04@(908, 24, 396)`: the set piece of room L0R04 cannot be reached; all six rooms are. Three runs, the same each time. On bbe864cbe7 not run here; on 6655e0bec7 slot 11 held made_pumps_1 with another fault (GT11b, RES_1230_180509). All slot lines of e92107fb2:

```
     slot 1 entrance_site_1: site site_1 level 0 of 1, 1178 chunks, reach 210867, walk_ok true, 11 occupants, 82 lights
     slot 2 entrance_site_2: site site_2 level 0 of 2, 529 chunks, reach 138313, walk_ok true, 3 occupants, 45 lights
     slot 3 entrance_site_3: site site_3 level 0 of 1, 851 chunks, reach 209768, walk_ok true, 7 occupants, 62 lights
     slot 4 entrance_site_4: site site_4 level 0 of 1, 874 chunks, reach 257401, walk_ok true, 11 occupants, 96 lights
     slot 5 entrance_site_5: site site_5 level 0 of 3, 1178 chunks, reach 238751, walk_ok true, 14 occupants, 92 lights
     slot 6 entrance_site_6: site site_6 level 0 of 3, 368 chunks, reach 161841, walk_ok true, 3 occupants, 58 lights
     slot 7 entrance_site_7: site site_7 level 0 of 2, 594 chunks, reach 199288, walk_ok true, 4 occupants, 88 lights
     slot 8 entrance_site_8: site site_8 level 0 of 2, 529 chunks, reach 147974, walk_ok true, 9 occupants, 33 lights
     slot 9 entrance_site_9: site site_9 level 0 of 3, 368 chunks, reach 125348, walk_ok true, 8 occupants, 37 lights
     slot 10 entrance_site_10: site site_10 level 0 of 2, 644 chunks, reach 188737, walk_ok true, 5 occupants, 72 lights
     slot 11 entrance_site_11: site site_11 level 0 of 3, 561 chunks, reach 155198, walk_ok false, 4 occupants, 50 lights
     slot 12 entrance_site_12: site site_12 level 0 of 6, 496 chunks, reach 144139, walk_ok true, 3 occupants, 30 lights
  [FAIL] SM1 every mouth's slot stands as its site's own level (11 of 12)
     slot state on entry: { "keys_taken": [], "secrets_found": [], "rewards_taken": [], "packs_slain": [], "levels_visited": [0], "stage": "", "delve_marks": ["supply:L00"] }
PROBE walk: kind dragon_roost preset <null> seed 95128562 level 0: ["UNREACHABLE_POINT:set_piece:L0R04@(908, 24, 396)"] rooms { "L0R00": 22517, "L0R01": 17143, "L0R02": 36255, "L0R03": 15441, "L0R04": 16493, "L0R05": 21143 }
```

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
