# Result 1223_194855_weapons-slopesB4 (complete, by GT6)
- branch: claude/prod-slopes-border2 @ 79c0bfc0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_border_walk | 79c0bfc0 | pass | 837 | 3.9 | 0 |

test_border_walk @ 79c0bfc0, lines asked for:
```
ok   ground 2: the country is on round it
ok   BW1 ground 2: 72 of 72 ways across the border are walked, the longest 6.2 s, the greatest detour 4.7 m
ok   BW2 ground 2: straight on, plants and things built hold him { "deadfall": 1, "hawthorn": 3, "oak_dead": 1, "a plant of the valley": 1, "rocks": 3, "apple_wild": 1, "oak_old": 1, "hazel": 1, "poplar": 1, "copper_beech": 1 } []
ok   BW3 ground 2: 9312 rays, 0 meet no ground, 0 meet it elsewhere than its height
ok   BW3 planted: 60 m under the ground 388 of 388 rays meet none
ok   BW2 planted: the way that was free is shut by a box nobody drew, and it is told: ? /root/@StaticBody3D@32517 at (256.7, 9.5, 0.0)
ok   ground 1: the country is on round it
ok   BW1 ground 1: 72 of 72 ways across the border are walked, the longest 6.2 s, the greatest detour 4.7 m
ok   BW2 ground 1: straight on, plants and things built hold him { "deadfall": 1, "hawthorn": 3, "oak_dead": 1, "a plant of the valley": 1, "oak_old": 2, "rocks": 2, "hazel": 1, "poplar": 1, "copper_beech": 1 } []
ok   BW3 ground 1: 9312 rays, 0 meet no ground, 0 meet it elsewhere than its height
SUMMARY PASS
```
