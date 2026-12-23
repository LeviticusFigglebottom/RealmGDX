# Result 1223_025439_dungeons (part, 03:05 UTC, by GT3; 2 of 11)
- branch: claude/prod-hoard-wakes @ 453caf97; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_hoard_wakes+asleep | **red** | 94 | 3.2 |
| test_hoard_wakes | **red** | 98 | 2.9 |
| test_hoard_wakes, run 2 | **red** | 82 | 3.0 |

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

## Notes
- **test_hoard_wakes is red without a plant: HW1, HW2, HW3** (two runs of two; cured on c13528a6, see RES_1223_030032_dungeons.md). The leader is already awake in HW1's three seconds, before any hoard is opened, so `rouse_keeper` returns "" and HW2 and HW3 fail after it. HW4, HW5, HW6 pass.
- `plant=asleep`: HW1, HW2, HW6 red, HW3 to HW5 pass. HW6 does catch the plant (woke [] against bone_cult#0). HW2 proves nothing yet, being red without the plant too.
- Cause, as c13528a6 also has it; read from the code and not measured: `_knows_of` (dungeon_bestiary.gd:328) also notices a hero behind a wall when the way round to him is at most WAKE_M 9 x WAY_ROUND 1.6 = 14.4 m. The test's `_behind_wall` asks only for a wall and 5 to 9 m in a straight line (it took 6.7 m), not for the length of the way. If so, the fault is in where the test puts the hero, not in the new waking.
