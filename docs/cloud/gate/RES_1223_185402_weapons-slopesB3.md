# Result 1223_185402_weapons-slopesB3 (complete, by GT6)
- branch: claude/prod-slopes-border @ 1b256b14; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**test_border_walk on 1b256b14: 2 rows red (927ce94b had 4). BW3 is mended on both grounds:** of 9312 rays each none meets no ground and none meets it elsewhere than its height.
**BW1, 70 of 72 on both grounds, the same two ways, and other ones than before:** on side 2 way 180 ends at (180.0, 15.9, 260.3) before `oak_old`, and way 200 at (200.0, 17.5, 255.3) before `rocks`, NOT OUT after 20 s. The two of 927ce94b (20 and 220) are free now, with detours of up to 4.5 m; 180 and 200 were walked then. So the way round that he takes now frees two and loses two. BW2 is green: nothing undrawn stands anywhere. Both plants bite.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_border_walk | 1b256b14 | **FAIL** rc=1 | 911 | 3.9 | 0 |

**test_border_walk** @ 1b256b14 (rc=1, 911 s)
```
FAIL BW1 ground 2: 70 of 72 ways across the border are walked, the longest 20.0 s, the greatest detour 4.5 m
FAIL BW1 ground 1: 70 of 72 ways across the border are walked, the longest 20.0 s, the greatest detour 4.4 m
SUMMARY 2 FAILED
```

test_border_walk @ 1b256b14, lines asked for:
```
ok   ground 2: the country is on round it
     side 2, 180: NOT OUT after 20.0 s, at (180.0, 15.9, 260.3); in the way oak_old
     side 2, 200: NOT OUT after 20.0 s, at (200.0, 17.5, 255.3); in the way rocks
FAIL BW1 ground 2: 70 of 72 ways across the border are walked, the longest 20.0 s, the greatest detour 4.5 m
ok   BW2 ground 2: straight on, plants and things built hold him { "deadfall": 1, "hawthorn": 3, "oak_dead": 1, "a plant of the valley": 1, "rocks": 3, "apple_wild": 1, "oak_old": 1, "hazel": 1, "poplar": 1, "copper_beech": 1 } []
ok   BW3 ground 2: 9312 rays, 0 meet no ground, 0 meet it elsewhere than its height
ok   BW3 planted: 60 m under the ground 388 of 388 rays meet none
ok   BW2 planted: the way that was free is shut by a box nobody drew, and it is told: ? /root/@StaticBody3D@31719 at (256.7, 9.5, 0.0)
ok   ground 1: the country is on round it
     side 2, 180: NOT OUT after 20.0 s, at (180.0, 15.8, 260.3); in the way oak_old
     side 2, 200: NOT OUT after 20.0 s, at (200.0, 17.5, 255.3); in the way rocks
FAIL BW1 ground 1: 70 of 72 ways across the border are walked, the longest 20.0 s, the greatest detour 4.4 m
ok   BW2 ground 1: straight on, plants and things built hold him { "deadfall": 1, "hawthorn": 3, "oak_dead": 1, "a plant of the valley": 1, "oak_old": 2, "rocks": 2, "hazel": 1, "poplar": 1, "copper_beech": 1 } []
ok   BW3 ground 1: 9312 rays, 0 meet no ground, 0 meet it elsewhere than its height
SUMMARY 2 FAILED
```
