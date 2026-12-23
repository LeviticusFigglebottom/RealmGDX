# Result 1223_054554_dungeons (part, 8 to come, by GT6)
- branch: claude/prod-wide-bodies @ c9b28ceb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **2 pass, 2 red, 8 to come**; SCRIPT ERROR lines: 0; leaks at exit: none

In one piece on c9b28ceb `--seeds=2` was not done after 1500 s (it had reached dragon_roost/s2/L2; the same test took under 22 minutes on 5eed965a), and the two plants were stopped at 1100 s. Added up, the four parts take about 29 minutes here with three jobs beside, so it is some slower than on 5eed965a, not hung. So each of the three runs now goes in four parts, by kinds; together they cover all 25.
WB5 in the first part (barrow to cult_shrine) is (and in the third, insect_hive to ruin_hideout) red **only because of the split**: those six kinds field no wide body ("0 wide ones"), and the check wants at least one. Nobody stood too near a wall.

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| test_wide_bodies -- --seeds=2 --only=barrow,beast_nest,catacomb,cave,crypt,cult_shrine | **FAIL** rc=1 | 400 | 0 |
| test_wide_bodies -- --seeds=2 --only=delve_hold,dragon_roost,fey_hollow,flooded_depth,haunted_manor,ice_cavern | pass | 498 | 0 |
| test_wide_bodies -- --seeds=2 --only=insect_hive,lair,lava_depth,mine,oubliette,ruin_hideout | **FAIL** rc=1 | 378 | 0 |
| test_wide_bodies -- --seeds=2 --only=sewer,siege_tunnel,smugglers_cove,spire,sunken_temple,vault_library,warren | pass | 524 | 0 |

**test_wide_bodies -- --seeds=2 --only=barrow,beast_nest,catacomb,cave,crypt,cult_shrine** (rc=1, 400 s)
```
  [FAIL] WB5 292 bodies fielded, 0 wide ones, 0 stand too near a wall and are not named []
SUMMARY: 7 passed, 1 failed
```

**test_wide_bodies -- --seeds=2 --only=insect_hive,lair,lava_depth,mine,oubliette,ruin_hideout** (rc=1, 378 s)
```
  [FAIL] WB5 277 bodies fielded, 0 wide ones, 0 stand too near a wall and are not named []
SUMMARY: 7 passed, 1 failed
```

## whole output: test_wide_bodies -- --seeds=2 --only=barrow,beast_nest,catacomb,cave,crypt,cult_shrine
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  width 15 cells: ["bone_dragon", "canyon_wyvern"]
  width 9 cells: ["chalk_giant", "crow_murder", "roc"]
  width 6 cells: ["crystal_golem", "frost_giant", "green_man", "stone_giant"]
  width 12 cells: ["kraken_spawn", "prism_drake", "river_drake", "salamander_drake"]
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
levels 30, walks 12, longest graph 1568 ms, longest change of width 0.99 ms
  [PASS] WB2 12 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 96 pushes against the walls, 0 ended too near []
  [PASS] WB4 89 put in tight places, 0 stayed there []
  [FAIL] WB5 292 bodies fielded, 0 wide ones, 0 stand too near a wall and are not named []
  [PASS] WB6 a door narrower than he is opens: he went as 12 cells, now as 3, and comes to 0.2 m of the way out
  [PASS] WB6 39 doors opened before 238 wide bodies, 0 told apart anew, 0 kept in by their width []
SUMMARY: 7 passed, 1 failed
```

## whole output: test_wide_bodies -- --seeds=2 --only=delve_hold,dragon_roost,fey_hollow,flooded_depth,haunted_manor,ice_cavern
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  width 15 cells: ["bone_dragon", "canyon_wyvern"]
  width 9 cells: ["chalk_giant", "crow_murder", "roc"]
  width 6 cells: ["crystal_golem", "frost_giant", "green_man", "stone_giant"]
  width 12 cells: ["kraken_spawn", "prism_drake", "river_drake", "salamander_drake"]
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
  TOLD APART ANEW: dragon_roost/s2/L2 L2R03 0.70 m, 6 cells and then 3
  TOLD APART ANEW: dragon_roost/s2/L2 L2R03 1.13 m, 12 cells and then 3
levels 30, walks 55, longest graph 2693 ms, longest change of width 2.82 ms
  TOO TIGHT for its width, goes narrower: canyon_wyvern in ["dragon_roost/s1/L1 L1R03 (goes as one of 12 cells, wants 15)", "dragon_roost/s2/L1 L1R03 (goes as one of 12 cells, wants 15)"]
  SQUEEZED ice_cavern/s2/L2 L2R00 ["a boss of 1.13 m"]: 1 of 137 steps
  [PASS] WB2 55 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 440 pushes against the walls, 0 ended too near []
  [PASS] WB4 394 put in tight places, 0 stayed there []
  [PASS] WB5 283 bodies fielded, 19 wide ones, 0 stand too near a wall and are not named []
  [PASS] WB6 a door narrower than he is opens: he went as 12 cells, now as 3, and comes to 0.2 m of the way out
  [PASS] WB6 45 doors opened before 242 wide bodies, 2 told apart anew, 0 kept in by their width []
SUMMARY: 8 passed, 0 failed
```

## whole output: test_wide_bodies -- --seeds=2 --only=insect_hive,lair,lava_depth,mine,oubliette,ruin_hideout
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  width 15 cells: ["bone_dragon", "canyon_wyvern"]
  width 9 cells: ["chalk_giant", "crow_murder", "roc"]
  width 6 cells: ["crystal_golem", "frost_giant", "green_man", "stone_giant"]
  width 12 cells: ["kraken_spawn", "prism_drake", "river_drake", "salamander_drake"]
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
levels 30, walks 14, longest graph 1419 ms, longest change of width 0.99 ms
  SQUEEZED lava_depth/s1/L0 L0R04 ["salamander_drake"]: 1 of 122 steps
  [PASS] WB2 14 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 112 pushes against the walls, 0 ended too near []
  [PASS] WB4 100 put in tight places, 0 stayed there []
  [FAIL] WB5 277 bodies fielded, 0 wide ones, 0 stand too near a wall and are not named []
  [PASS] WB6 a door narrower than he is opens: he went as 12 cells, now as 3, and comes to 0.2 m of the way out
  [PASS] WB6 49 doors opened before 184 wide bodies, 0 told apart anew, 0 kept in by their width []
SUMMARY: 7 passed, 1 failed
```

## whole output: test_wide_bodies -- --seeds=2 --only=sewer,siege_tunnel,smugglers_cove,spire,sunken_temple,vault_library,warren
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  width 15 cells: ["bone_dragon", "canyon_wyvern"]
  width 9 cells: ["chalk_giant", "crow_murder", "roc"]
  width 6 cells: ["crystal_golem", "frost_giant", "green_man", "stone_giant"]
  width 12 cells: ["kraken_spawn", "prism_drake", "river_drake", "salamander_drake"]
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
  TOLD APART ANEW: sewer/s1/L1 L1R04 0.70 m, 6 cells and then 3
  TOLD APART ANEW: sewer/s1/L1 L1R04 1.13 m, 12 cells and then 3
levels 45, walks 51, longest graph 1577 ms, longest change of width 2.58 ms
  [PASS] WB2 51 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 408 pushes against the walls, 0 ended too near []
  [PASS] WB4 353 put in tight places, 0 stayed there []
  [PASS] WB5 356 bodies fielded, 22 wide ones, 0 stand too near a wall and are not named []
  [PASS] WB6 a door narrower than he is opens: he went as 12 cells, now as 3, and comes to 0.2 m of the way out
  [PASS] WB6 54 doors opened before 274 wide bodies, 2 told apart anew, 0 kept in by their width []
SUMMARY: 8 passed, 0 failed
```

---

## Carried on by the new GT6 session, 2026-12-23 10:00 UTC
- branch: claude/prod-wide-bodies @ c9b28ceb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 4 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**The plant `deaf` is caught: WB6 is red ("he went as 12 cells, now as 12, and comes to 6.9 m of the way out").** Red here is what was asked for. WB5 in the parts barrow..cult_shrine and insect_hive..ruin_hideout is red only because of the split (no wide body is fielded there). `stood` follows.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wide_bodies -- --seeds=2 --plant=deaf --only=barrow,beast_nest,catacomb,cave,crypt,cult_shrine | c9b28ceb | **FAIL** rc=1 | 688 | 2.3 | 0 |
| test_wide_bodies -- --seeds=2 --plant=deaf --only=delve_hold,dragon_roost,fey_hollow,flooded_depth,haunted_manor,ice_cavern | c9b28ceb | **FAIL** rc=1 | 961 | 2.3 | 0 |
| test_wide_bodies -- --seeds=2 --plant=deaf --only=insect_hive,lair,lava_depth,mine,oubliette,ruin_hideout | c9b28ceb | **FAIL** rc=1 | 756 | 2.3 | 0 |
| test_wide_bodies -- --seeds=2 --plant=deaf --only=sewer,siege_tunnel,smugglers_cove,spire,sunken_temple,vault_library,warren | c9b28ceb | **FAIL** rc=1 | 981 | 2.5 | 0 |

**test_wide_bodies -- --seeds=2 --plant=deaf --only=barrow,beast_nest,catacomb,cave,crypt,cult_shrine** @ c9b28ceb (rc=1, 688 s)
```
  [FAIL] WB5 292 bodies fielded, 0 wide ones, 0 stand too near a wall and are not named []
  [FAIL] WB6 a door narrower than he is opens: he went as 12 cells, now as 12, and comes to 6.9 m of the way out
SUMMARY: 6 passed, 2 failed
```

test_wide_bodies -- --seeds=2 --plant=deaf --only=barrow,beast_nest,catacomb,cave,crypt,cult_shrine @ c9b28ceb, lines asked for:
```
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
  [PASS] WB2 12 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 96 pushes against the walls, 0 ended too near []
  [PASS] WB4 89 put in tight places, 0 stayed there []
  [FAIL] WB5 292 bodies fielded, 0 wide ones, 0 stand too near a wall and are not named []
  [FAIL] WB6 a door narrower than he is opens: he went as 12 cells, now as 12, and comes to 6.9 m of the way out
  [PASS] WB6 39 doors opened before 238 wide bodies, 0 told apart anew, 0 kept in by their width []
```

**test_wide_bodies -- --seeds=2 --plant=deaf --only=delve_hold,dragon_roost,fey_hollow,flooded_depth,haunted_manor,ice_cavern** @ c9b28ceb (rc=1, 961 s)
```
  [FAIL] WB6 a door narrower than he is opens: he went as 12 cells, now as 12, and comes to 6.9 m of the way out
SUMMARY: 7 passed, 1 failed
```

test_wide_bodies -- --seeds=2 --plant=deaf --only=delve_hold,dragon_roost,fey_hollow,flooded_depth,haunted_manor,ice_cavern @ c9b28ceb, lines asked for:
```
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
  [PASS] WB2 55 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 440 pushes against the walls, 0 ended too near []
  [PASS] WB4 394 put in tight places, 0 stayed there []
  [PASS] WB5 283 bodies fielded, 19 wide ones, 0 stand too near a wall and are not named []
  [FAIL] WB6 a door narrower than he is opens: he went as 12 cells, now as 12, and comes to 6.9 m of the way out
  [PASS] WB6 45 doors opened before 242 wide bodies, 0 told apart anew, 0 kept in by their width []
```

**test_wide_bodies -- --seeds=2 --plant=deaf --only=insect_hive,lair,lava_depth,mine,oubliette,ruin_hideout** @ c9b28ceb (rc=1, 756 s)
```
  [FAIL] WB5 277 bodies fielded, 0 wide ones, 0 stand too near a wall and are not named []
  [FAIL] WB6 a door narrower than he is opens: he went as 12 cells, now as 12, and comes to 6.9 m of the way out
SUMMARY: 6 passed, 2 failed
```

test_wide_bodies -- --seeds=2 --plant=deaf --only=insect_hive,lair,lava_depth,mine,oubliette,ruin_hideout @ c9b28ceb, lines asked for:
```
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
  [PASS] WB2 14 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 112 pushes against the walls, 0 ended too near []
  [PASS] WB4 100 put in tight places, 0 stayed there []
  [FAIL] WB5 277 bodies fielded, 0 wide ones, 0 stand too near a wall and are not named []
  [FAIL] WB6 a door narrower than he is opens: he went as 12 cells, now as 12, and comes to 6.9 m of the way out
  [PASS] WB6 49 doors opened before 184 wide bodies, 0 told apart anew, 0 kept in by their width []
```

**test_wide_bodies -- --seeds=2 --plant=deaf --only=sewer,siege_tunnel,smugglers_cove,spire,sunken_temple,vault_library,warren** @ c9b28ceb (rc=1, 981 s)
```
  [FAIL] WB6 a door narrower than he is opens: he went as 12 cells, now as 12, and comes to 6.9 m of the way out
SUMMARY: 7 passed, 1 failed
```

test_wide_bodies -- --seeds=2 --plant=deaf --only=sewer,siege_tunnel,smugglers_cove,spire,sunken_temple,vault_library,warren @ c9b28ceb, lines asked for:
```
  [PASS] WB1 103 figures in 5 widths, [] without a radius
  [PASS] WB1 a boss of 1.13 m asks for 12 cells
  [PASS] WB2 51 walks: 0 species shut in, 0 no more to the door
  [PASS] WB3 408 pushes against the walls, 0 ended too near []
  [PASS] WB4 353 put in tight places, 0 stayed there []
  [PASS] WB5 356 bodies fielded, 22 wide ones, 0 stand too near a wall and are not named []
  [FAIL] WB6 a door narrower than he is opens: he went as 12 cells, now as 12, and comes to 6.9 m of the way out
  [PASS] WB6 54 doors opened before 274 wide bodies, 0 told apart anew, 0 kept in by their width []
```
