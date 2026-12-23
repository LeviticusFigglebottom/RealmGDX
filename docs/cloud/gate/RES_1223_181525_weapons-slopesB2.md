# RES 1223_181525_weapons-slopesB2
- **FINAL**, GT7, 2026-12-23 19:56 UTC. claude/prod-slopes-keep ff485b58d, one suite.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- **`test_border_walk`, its first run (1174 s): red in three rows, the plants all caught.**
    - **BW1, both grounds: 67 of 72 ways out are walked; the same five are not, on either ground:** east side at z 220 (hawthorn), and side 2 (z about 256 to 260) at x 180 (old oak), x 200 (rocks), x 220 (hazel), side 3 (z about -259) at x 20 (hawthorn). He is 0 to 4 m past or short of the line at 256 when the 20 s end. The three neighbours at x 180 to 220 make a stretch of about 40 m of one side where he does not get through. The greatest detour of those that do: 6.8 m (10 allowed).
    - Not settled: whether a player is stopped there or only the test's walker, who walks round "what he sees". A film or a walk by hand at those five would say.
    - **BW3, ground 1 only: one ray of 9312** meets the ground off its height: at (-256.1, 67.0) `Ground_-1_0_3_2` lies at 21.34, the height says 21.00 to 21.23, so 0.11 m above the highest allowed, just at the seam of the home land. No ray falls through anywhere.

The whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 8 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (640, -260): grain, street round green, 20 buildings, clanfolk, birch_hills
region settlement hamlet_3 "Belofell" at (100, -720): fish, cross round well_square, 20 buildings, clanfolk, mixed_forest
ok   ground 2: the country is on round it
     side 0, 220: NOT OUT after 20.0 s, at (259.9, 19.8, 220.0); in the way hawthorn
     side 2, 180: NOT OUT after 20.0 s, at (180.0, 15.9, 260.3); in the way oak_old
     side 2, 200: NOT OUT after 20.0 s, at (200.0, 17.5, 255.3); in the way rocks
     side 2, 220: NOT OUT after 20.0 s, at (220.0, 17.5, 259.4); in the way hazel
     side 3, 20: NOT OUT after 20.0 s, at (20.0, 22.3, -259.2); in the way hawthorn
FAIL BW1 ground 2: 67 of 72 ways across the border are walked, the longest 20.0 s, the greatest detour 6.8 m
ok   BW2 ground 2: straight on, plants and things built hold him { "deadfall": 1, "hawthorn": 3, "oak_dead": 1, "a plant of the valley": 1, "rocks": 3, "apple_wild": 1, "oak_old": 1, "hazel": 1, "poplar": 1, "copper_beech": 1 } []
ok   BW3 ground 2: 9312 rays, 0 meet no ground, 0 meet it elsewhere than its height
ok   BW3 planted: 60 m under the ground 388 of 388 rays meet none
ok   BW2 planted: the way that was free is shut by a box nobody drew, and it is told: ? /root/@StaticBody3D@31723 at (256.7, 9.5, 0.0)
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 8 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (640, -260): grain, street round green, 20 buildings, clanfolk, birch_hills
region settlement hamlet_3 "Belofell" at (100, -720): fish, cross round well_square, 20 buildings, clanfolk, mixed_forest
ok   ground 1: the country is on round it
     side 0, 220: NOT OUT after 20.0 s, at (259.9, 19.8, 220.0); in the way hawthorn
     at (-256.1, 67.0) Ground_-1_0_3_2 lies at 21.34, the ground's height 21.00 to 21.23
     side 2, 180: NOT OUT after 20.0 s, at (180.0, 15.8, 260.3); in the way oak_old
     side 2, 200: NOT OUT after 20.0 s, at (200.0, 17.5, 255.3); in the way rocks
     side 2, 220: NOT OUT after 20.0 s, at (220.0, 17.5, 259.4); in the way hazel
     side 3, 20: NOT OUT after 20.0 s, at (20.0, 22.3, -259.2); in the way hawthorn
FAIL BW1 ground 1: 67 of 72 ways across the border are walked, the longest 20.0 s, the greatest detour 6.7 m
ok   BW2 ground 1: straight on, plants and things built hold him { "deadfall": 1, "hawthorn": 3, "oak_dead": 1, "a plant of the valley": 1, "oak_old": 2, "rocks": 2, "hazel": 1, "poplar": 1, "copper_beech": 1 } []
FAIL BW3 ground 1: 9312 rays, 0 meet no ground, 1 meet it elsewhere than its height
SUMMARY 3 FAILED
WARNING: 244 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

## Red
- `test_border_walk` rc 1, 1174 s, 0 SCRIPT ERROR, peak 3914 MB, 2 beside at start
    - FAIL BW1 ground 2: 67 of 72 ways across the border are walked, the longest 20.0 s, the greatest detour 6.8 m
    - FAIL BW1 ground 1: 67 of 72 ways across the border are walked, the longest 20.0 s, the greatest detour 6.7 m
    - FAIL BW3 ground 1: 9312 rays, 0 meet no ground, 1 meet it elsewhere than its height
    - SUMMARY 3 FAILED

## Green (seconds)
none yet
