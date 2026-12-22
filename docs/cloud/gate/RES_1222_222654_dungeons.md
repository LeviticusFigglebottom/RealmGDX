# Result 1222_222654_dungeons (part, 22:38 UTC, by GT3)
- branch: claude/prod-dungeon-ends @ 924cbb6b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

**test_barrow_mouth: PASS, 5 of 5.**
```
[PASS] BM2 from the road to the foot of the stair (0.35 m short, 1.93 m below the sill) and out again (0.31 m short)
[PASS] BM3 rode there true, down true; up 0.10 m from the sill, looking out 1.00, the horse moved 0.00 m; beside her the key is 'mount', in the arch ''
[PASS] BM4 saved below twice true, loaded below true, up 0.10 m from the sill, the horse 0.00 m from where he left her
```
- BM2 has little room: 1.93 m where more than 1.85 is asked.
- What changed is the test (it saddles and rides the horse, walks 0.4 m further in, measures from another sill); the game's code for horse and stair is that of 073d6f85. A horse that was granted but never ridden still goes 92.94 m away over a save there; whether that matters is yours to say.
- running: test_barrow_end; then the plants, test_dungeon_puzzles_integrated, test_orientation_live, test_living_valley_integrated.
- From 220425, on the base trial-s4b 950e90a4: test_live_play_fixes_b is red there too (ONBOARD 280 of 220 px; ARCH 162 mesh surfaces of 120, here 165). test_home_land's base run is going.
