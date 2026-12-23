# Result 1223_172713_weapons-slopesB1 (complete, by GT6)
- branch: claude/prod-slopes-keep @ 927ce94b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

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
