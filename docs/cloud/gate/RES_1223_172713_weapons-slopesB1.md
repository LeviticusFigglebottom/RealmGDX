# Result 1223_172713_weapons-slopesB1 (complete, by GT6)
- branch: claude/prod-slopes-keep @ 927ce94b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**test_border_walk on 927ce94b: 4 rows red, the same two kinds on the ground of today (2) and the old one (1).**
- **BW1, 70 of 72 ways on each ground; both stuck ways are on side 2 and a plant or a rock stands in them:** way 20 ends at (17.7, 10.0, 257.2), before `rocks` on ground 2 and `oak_old` on ground 1; way 220 ends at (221.3, 17.5, 260.8) before a `hazel` on both. Each time NOT OUT after 20 s. No wall that nobody drew: BW2 is green on both.
- **BW3, ground 2, 1 of 9312 rays; ground 1, 5 of 9312. No ray meets no ground at all.** One is on both: at (223.2, 255.0) the ray meets a trunk, `Flora_3_3_wood` at 23.3, not the ground at 17.7. The other four, on ground 1 only, meet the ground's own body 0.1 to 0.13 m above the height given: (256.1, -186.5), (-256.1, -180.5), (-256.1, 67.0), (-256.1, 84.0), all at x = 256.1 or -256.1, on the seam of the valley.
- Both plants bite.
The base was not run.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_border_walk | 927ce94b | **FAIL** rc=1 | 1125 | 3.9 | 0 |

**test_border_walk** @ 927ce94b (rc=1, 1125 s)
```
FAIL BW1 ground 2: 70 of 72 ways across the border are walked, the longest 20.0 s
FAIL BW3 ground 2: 9312 rays, 0 meet no ground, 1 meet it elsewhere than its height
FAIL BW1 ground 1: 70 of 72 ways across the border are walked, the longest 20.0 s
FAIL BW3 ground 1: 9312 rays, 0 meet no ground, 5 meet it elsewhere than its height
SUMMARY 4 FAILED
```

test_border_walk @ 927ce94b, lines asked for:
```
ok   ground 2: the country is on round it
FAIL BW1 ground 2: 70 of 72 ways across the border are walked, the longest 20.0 s
ok   BW2 ground 2: straight on, plants and things built hold him { "deadfall": 1, "hawthorn": 3, "oak_dead": 1, "a plant of the valley": 1, "rocks": 3, "apple_wild": 1, "oak_old": 1, "hazel": 1, "poplar": 1, "copper_beech": 1 } []
FAIL BW3 ground 2: 9312 rays, 0 meet no ground, 1 meet it elsewhere than its height
ok   BW3 planted: 60 m under the ground 388 of 388 rays meet none
ok   BW2 planted: the way that was free is shut by a box nobody drew, and it is told: ? /root/@StaticBody3D@32401 at (256.7, 9.400001, -0.9)
ok   ground 1: the country is on round it
FAIL BW1 ground 1: 70 of 72 ways across the border are walked, the longest 20.0 s
ok   BW2 ground 1: straight on, plants and things built hold him { "deadfall": 1, "hawthorn": 3, "oak_dead": 1, "a plant of the valley": 1, "oak_old": 2, "rocks": 2, "hazel": 1, "poplar": 1, "copper_beech": 1 } []
FAIL BW3 ground 1: 9312 rays, 0 meet no ground, 5 meet it elsewhere than its height
SUMMARY 4 FAILED
```
