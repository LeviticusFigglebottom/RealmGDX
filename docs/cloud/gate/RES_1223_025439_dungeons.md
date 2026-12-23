# Result 1223_025439_dungeons (final, 03:40 UTC, by GT3; 11 of 11)
- branch: claude/prod-hoard-wakes @ 453caf97 (the last nine suites on c13528a6: only the test file of hoard_wakes differs); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 2

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_hoard_wakes+asleep | **red** | 94 | 3.2 |
| test_hoard_wakes | **red** | 98 | 2.9 |
| test_hoard_wakes, run 2 | **red** | 82 | 3.0 |
| test_ws8_dungeon_occupants | **red** | 54 | 0.9 |
| test_ws8b_species_hooks | PASS | 26 | 0.7 |
| test_ws8_dungeon_occupants, run 2 | **red** | 54 | 0.9 |
| test_ws8b_barrow_save | PASS | 83 | 2.3 |
| test_ws8b_species_hooks, run 2 | PASS | 27 | 0.7 |
| test_ws8b_barrow_save, run 2 | PASS | 80 | 2.3 |
| test_creature_voices | PASS | 65 | 2.9 |
| test_ws8c_barrow_fire_save | PASS | 152 | 2.4 |
| test_vault_fight | PASS | 48 | 3.8 |
| test_valley_site_dungeon_mount | **exit 0, but 7 of 21 checks missing** | 219 | 4.3 |
| test_db_bosses_e2e | PASS | 197 | 3.9 |
| test_data_packs | PASS | 80 | 1.9 |
| test_valley_site_dungeon_mount, run 2 | **exit 0, but 7 of 21 checks missing** | 225 | 4.2 |

test_hoard_wakes+asleep:
```
[FAIL] HW1 barrow_skeleton_1 sleeps, the hero 6.7 m off behind a wall (3 s)
[FAIL] HW2 opened: heard [] at once, he turned after 0.03 s, was up after 1.03 s, a blow before that: false
[FAIL] HW6 reward:0 in slot 1 (L0R03): opened true, woke []; opened again false, 0 more
```

test_hoard_wakes:
```
[FAIL] HW1 barrow_skeleton_1 sleeps, the hero 6.7 m off behind a wall (3 s)
[FAIL] HW2 opened: heard [] at once, he turned after 0.03 s, was up after 1.03 s, a blow before that: false
[FAIL] HW3 not twice (, ), not the dead (), not from too far ()
```

test_hoard_wakes~2:
```
[FAIL] HW1 barrow_skeleton_1 sleeps, the hero 6.7 m off behind a wall (3 s)
[FAIL] HW2 opened: heard [] at once, he turned after 0.03 s, was up after 1.03 s, a blow before that: false
[FAIL] HW3 not twice (, ), not the dead (), not from too far ()
```

test_ws8_dungeon_occupants:
```
[FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.12 ms over 40 frames
SUMMARY: 10/11 PASS, 1 FAIL (49763 ms)
```

test_ws8_dungeon_occupants~2:
```
[FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.12 ms over 40 frames
SUMMARY: 10/11 PASS, 1 FAIL (50684 ms)
```

## Notes
- **test_hoard_wakes is red without a plant: HW1, HW2, HW3** (two runs of two; cured on c13528a6, see RES_1223_030032_dungeons.md). The leader is already awake in HW1's three seconds, before any hoard is opened, so `rouse_keeper` returns "" and HW2 and HW3 fail after it. HW4, HW5, HW6 pass.
- `plant=asleep`: HW1, HW2, HW6 red, HW3 to HW5 pass. HW6 does catch the plant (woke [] against bone_cult#0). HW2 proves nothing yet, being red without the plant too.
- Cause, as c13528a6 also has it; read from the code and not measured: `_knows_of` (dungeon_bestiary.gd:328) also notices a hero behind a wall when the way round to him is at most WAKE_M 9 x WAY_ROUND 1.6 = 14.4 m. The test's `_behind_wall` asks only for a wall and 5 to 9 m in a straight line (it took 6.7 m), not for the length of the way. If so, the fault is in where the test puts the hero, not in the new waking.
- **test_valley_site_dungeon_mount: exit 0 and "14/14 PASS", but NOT green: a SCRIPT ERROR stopped it halfway and 7 of its usual 21 checks never ran** (SM7, SM8, SM11, SM13, SM14 are missing among them). `Invalid access to property or key 'built'` at test_valley_site_dungeon_mount.gd:367: the made-up basin reads `sd.state(slot).built` while that level is still being built (line 359, for the other slots, asks with `.get("built", {})`). The second run gives the same error and the same 14 of 21, so it is repeatable; my earlier logs of other commits do not have it. **On the base 53349156 it is green with all 21 checks and no script error (one run), so it comes with this branch**; perhaps only by timing, since the level is then not built yet when the test asks. The suite should also go red when rows are missing.
- test_ws8_dungeon_occupants W3 is red twice, as it is on trial-s4b a62d002e.
