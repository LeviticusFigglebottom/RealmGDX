# Result 1223_191357_dungeons (final, 19:36 UTC, by GT8)
- branch: claude/prod-ladders@b3aa7e76; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| ladder_in_play | 0 | 127 | 0 | 1 |
| ladder_in_play_plant_guard | 1 | 146 | 0 | 1 |
| ladders | 1 | 122 | 0 | 0 |
| ladders_plant_bare | 1 | 143 | 0 | 0 |
| lambda_lint | 0 | 4 | 0 | 0 |
| op_lint | 0 | 101 | 0 | 0 |
| test_barrow_keeps_him | 0 | 563 | 0 | 1 |
| test_valley_site_dungeon_mount | 0 | 204 | 0 | 3 |

**ladder_in_play** (rc=0, 127 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 11 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (640, -260): grain, street round green, 21 buildings, clanfolk, birch_hills
region settlement hamlet_3 "Belofell" at (100, -720): fish, cross round well_square, 21 buildings, clanfolk, mixed_forest
  [PASS] LP0 a level with a ladder down stands, 2.75 m of it
  [PASS] LP1 takes it true, at the foot true (2.41 m down), the key leads to level 1, put back 0 times
  [PASS] LP2 up and out again true, put back 0 times
WARNING: Actor1001 fell under the level at (8196.44, -0.25, 493.84); back on firm ground at (8196.03, 1.53, 493.84)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _keep_in_level (res://scenes/valley/valley_world.gd:1615)
         [1] _physics_process (res://scenes/valley/valley_world.gd:1637)
  [PASS] LP3 let go half way: caught 1 times, on firm ground true
SUMMARY: 4/4 PASS, 0 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**ladder_in_play_plant_guard** (rc=1, 146 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 11 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (640, -260): grain, street round green, 21 buildings, clanfolk, birch_hills
region settlement hamlet_3 "Belofell" at (100, -720): fish, cross round well_square, 21 buildings, clanfolk, mixed_forest
  [PASS] LP0 a level with a ladder down stands, 2.75 m of it
WARNING: Actor1001 fell under the level at (8196.44, -0.26, 493.84); back on firm ground at (8195.97, 1.50, 493.84)
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] _keep_in_level (res://scenes/valley/valley_world.gd:1615)
         [1] _physics_process (res://scenes/valley/valley_world.gd:1637)
  [FAIL] LP1 takes it true, at the foot false (-0.00 m down), the key leads to level 1, put back 1 times
  [FAIL] LP2 up and out again false, put back 1 times
  [FAIL] LP3 let go half way: caught 0 times, on firm ground true
SUMMARY: 1/4 PASS, 3 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**ladders** (rc=1, 122 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.000195, 0.0, 1.700012) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.009482, 0.128906, 0.792145), move_dir (-0.059244, 0.0, -0.998244); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA3 level 1: takes it true, reaches its end true, the key there leads to level 0
  [PASS] LA4 dropped a metre before it he stands at (0.000195, 0.0, 1.0) (up, aside, out), stays there true, takes it after true
   he stands at (2.750196, 0.0, -0.900024) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.750196, -0.00293, -0.434326), move_dir (0.000379, 0.0, 1.0); state 0, down false, yielded false, the ladder known true seen true
  [FAIL] LA5 level 1: takes it true, reaches its end true, the key there leads to level 0, and out again true
  [FAIL] LA6 no ladder in level 2 of the slot (laid_widows_light)
SUMMARY test_site_ladders: 4 passed, 2 failed
```

**ladders_plant_bare** (rc=1, 143 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (0.008228, -0.045929, 0.527344), move_dir (0.999574, 0.0, -0.0292); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA2 level 0: takes it false, reaches its end true, the key there leads to level 1, and out again false
   he stands at (0.000195, 0.0, 1.700012) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.000939, 0.163086, 0.286072), move_dir (-0.102285, 0.0, -0.994755); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
   he stands at (2.750196, 0.0, -0.900024) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (0.000934, -0.085938, 0.52771), move_dir (0.054577, 0.0, 0.99851); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA5 level 1: takes it false, reaches its end true, the key there leads to level 0, and out again false
  [FAIL] LA6 no ladder in level 2 of the slot (laid_widows_light)
SUMMARY test_site_ladders: 1 passed, 4 failed
```

**lambda_lint** (rc=0, 4 s)
```
```

**op_lint** (rc=0, 101 s)
```
```

**test_barrow_keeps_him** (rc=0, 563 s)
```
SUMMARY: 4/4 PASS, 0 FAIL
```

**test_valley_site_dungeon_mount** (rc=0, 204 s)
```
SUMMARY: 21/21 PASS, 0 FAIL
```

Run on claude/prod-ladders b3aa7e76, as the text asks; the header names another branch.

**test_ladder_in_play: 4 of 4 green on its first run** (whole output below); `--plant=guard`: LP1 red as asked, LP2 and LP3 with it. op_lint and lambda_lint clean.

**test_site_ladders: LA1 to LA4 green, LA5 and LA6 red,** both at the rigging of the Widow's Light. LA5: he takes it, reaches its foot and can climb out, but the key at the foot of level 1's ladder leads to **level 0**, not on to level 2. LA6: "no ladder in level 2 of the slot (laid_widows_light)". The place's data has the link once, `{"from": "rigging", "to": "rig_foot", "kind": "ladder"}`; so either rig_foot does not lie where the test looks for it (level 2), or the link is found at the wrong level. `--plant=bare`: LA2, LA3, LA5, LA6 red, though LA5 and LA6 are so without it too and prove nothing yet.

test_barrow_keeps_him 4 of 4, test_valley_site_dungeon_mount 21 of 21. Final.

**LA5 and LA6 are explained and green on 0b08a929** (RES_1223_192503): the tower counts its levels upward, the test had it the other way round. No fault of the game.


