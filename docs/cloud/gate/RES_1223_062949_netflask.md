# Result 1223_062949_netflask (closed: the last two suites are in 1223_095739_netflask)
- branch: claude/prod-weapons-netflask @ 7ad38912; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 14 pass, 3 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 8 runs, 244 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**test_net_flask 65 of 66, no script error, every row runs now.** Red: NF10 "rain has it out sooner": 6.02 s in rain against 6.03 s in the clear, one frame, so rain does nothing to speak of. The other suites follow.

**test_ws8_dungeon_occupants W3 is red without this branch:** the same line (web 0 -> 0, 40 frames) on trial-s4b 731db32f, and in 030604 (ways), 045220 (standstill) and 062308 (brace). It was last green here in 1222_201004_homeland (web 0 -> 81, 35 frames). GT3 is running it on the parent 6578bc11 itself (1223_070225).

test_net_flask, whole output:
```
CHECK ok   a net is in his hand casting_net
CHECK ok   NF1 a tap throws it { "fired": "casting_net", "wide0": 0.15999999642372, "wide1": 1.81146442890167, "down": true }
CHECK ok   NF1 it leaves his hand gathered and opens on its way 0.16 m, then 1.81 m wide
CHECK ok   NF2 it is on the bandit 2.98333333333333
CHECK ok   NF2 drawn over his head and shoulders (0.0, 1.675002, 0.0)
CHECK ok   NF2 and nobody can take it off him 
CHECK ok   NF2 he neither steps nor strikes in it { "moved": 0.0, "struck": false, "turned": 3.33919365954793, "jerks": 5, "held": 2.4 }
CHECK ok   NF2 but he fights it { "moved": 0.0, "struck": false, "turned": 3.33919365954793, "jerks": 5, "held": 2.4 }
CHECK ok   NF2 and is out of it after three seconds { "moved": 2.23187112808228, "struck": false, "turned": 1.22987316840802, "jerks": 1, "held": 0.58333333333333 }
CHECK ok   NF5 it lies where he shook it off [{ "settlement": "0300000000000001", "mm": [-41825, 20520, 162121], "turn": [0, 3017, 0], "stuck": false }]
CHECK ok   NF2 planted, with no net on him: he comes { "moved": 4.69436740875244, "struck": true, "turned": 2.13400663857582, "jerks": 0, "held": 0.0 }
CHECK ok   NF5 it lies spread on the ground 
CHECK ok   NF5 the key's prompt names it weighted net
CHECK ok   NF5 and it is his again 
CHECK ok   NF4 netted 
CHECK ok   NF3 he is open to a telling blow in it staggered
CHECK ok   NF3 the blow cuts cords: he is held on, but for less 1.8
CHECK ok   NF3 a stagger does not get him out of it 
CHECK ok   NF3 enough blows and he is out 
CHECK ok   NF4 one just freed throws the next one off 
CHECK ok   NF4 planted, without that memory he is held without end 
CHECK ok   NF7 a chief is slowed and not held { "said": &"strong", "left": 0.0 }
CHECK ok   NF7 and the hero is told Too strong for a net: it only slows this one.
CHECK ok   NF7 planted, the same man with no band under him is held 
CHECK ok   NF6 a miss lies where it came down [{ "settlement": "0300000000000001", "mm": [31383, 2707, 31319], "turn": [0, 5, 0], "stuck": false }]
CHECK ok   NF6 and must be fetched 
CHECK ok   a flask is in his hand oil_flask
CHECK ok   NF8 it breaks and burns 1
CHECK ok   NF8 it is used up [2, 0]
CHECK ok   NF8 the next comes to hand 
CHECK ok   NF8 the glass itself does little [3.7]
CHECK ok   NF8 the pool burns him twice a second [4.9, 4.9, 4.9, 4.9, 4.9]
CHECK ok   NF8 and that wears nothing in the hero's hand 
CHECK ok   NF8 and is out after some seconds 4676
CHECK ok   NF8 planted, no pool: nothing burns him 
CHECK ok   NF11 his own side burns by the journey's share [1.8, 5.0, 0.35]
CHECK ok   NF9 broken at his own feet 1
CHECK ok   NF9 it burns the thrower too 15.0
CHECK ok   NF9 never his last breath 1.0
CHECK ok   NF9 planted, a step out of it: nothing 50.0
CHECK FAIL NF10 rain has it out sooner { "clear": 6.03333333333333, "rain": 6.01666666666667 }
CHECK ok   NF10 there is water in the valley (-120.0, -2.5, 92.0)
CHECK ok   NF10 on water it does not burn 
CHECK ok   both are sold on market stalls [true, true]
CHECK ok   NF12 the valley has cottages of matter 141
CHECK ok   NF12 the oil and its heat are in the cottage's matter, under his name { &"actor": 1001, &"spell": "wpn.thrown.flask", &"point": (0.90625, 0.0, 2.03125), &"hit": 0, &"slot": 1, &"cells": 1427, &"tick": 0 }
CHECK ok   NF12 and it is hot there 3
CHECK ok   NF13 he is in the barrow 
CHECK ok   NF13 a goblin is there 
CHECK ok   NF13 the net is thrown in the barrow and is on it [{ "fired": "casting_net", "wide0": 0.15999999642372, "wide1": 0.72377717494965, "down": true }, 2.98333333333333]
CHECK ok   NF13 it neither comes nor strikes [0.0, 0]
CHECK ok   NF13 and is out of it in time 0.0
CHECK ok   NF13 planted, out of the net it comes [2.19356107711792, 0]
CHECK ok   NF13 one just freed throws it off 
CHECK ok   NF13 the master of a hall is slowed, not held [1.0, 0.5]
CHECK ok   NF13 planted, the same one as nobody's master is held 
CHECK ok   NF13 burning oil hurts it, and does not hurry its blow [60.0, 45.0]
CHECK ok   NF13 the spider hangs over her web 
CHECK ok   NF13 a net fetches her down 
CHECK ok   NF13 a skeleton is there 
CHECK ok   NF13 its bones would stand again 28.1166666666666
CHECK ok   NF13 burnt, they will not 
CHECK ok   NF14 a net lies in the valley, flasks are in the pack [2, 1]
CHECK ok   NF14 after a load the net lies there still [2, 2]
CHECK ok   NF14 and the flasks are counted as before 1
CHECK ok   NF14 and nothing burns or flies on from the other world 
TEST net_flask FAIL (66 checks, 1 failed)
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_bare_foes_aim | PASS | 182 | 2.9 |  |
| test_bout_and_guard | PASS | 257 | 3.0 |  |
| test_db_bosses_unit | PASS | 42 | 1.9 |  |
| test_every_foe_hurts | PASS | 213 | 3.2 |  |
| test_foes_come | PASS | 406 | 3.5 |  |
| test_item_loop | PASS | 40 | 2.0 |  |
| test_net_flask | **FAIL** (exit 1) | 225 | 3.2 |  |
| test_throwing | PASS | 161 | 3.0 |  |
| test_thrown_each | PASS | 167 | 3.2 |  |
| test_valley_spell_barrow | PASS | 60 | 2.3 |  |
| test_valley_spell_matter | PASS | 66 | 2.0 |  |
| test_viewmodel_coverage | PASS | 11 | 0.3 |  |
| test_ws8_dungeon_occupants | **FAIL** (exit 1) | 110 | 2.5 |  |
| test_ws8_valley_dungeon_combat | PASS | 139 | 2.9 |  |
| test_ws8b_barrow_save | PASS | 125 | 2.4 |  |
| test_ws8b_ranged_spells | PASS | 62 | 2.3 |  |
| test_ws8b_valley_barrow | **FAIL** (exit 1) | 165 | 3.1 |  |

```
test_net_flask
  CHECK ok   NF14 and nothing burns or flies on from the other world
  TEST net_flask FAIL (66 checks, 1 failed)
  WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
  at: cleanup (core/object/object.cpp:2609)
test_ws8_dungeon_occupants
  [FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.21 ms over 40 frames
test_ws8b_valley_barrow
  [FAIL] [L0] A prompt from above ground does not follow him into the barrow: at its foot the word is the way out -- prompt '[E] Climb back up'
```

To come: test_db_boss_duels, test_overhaul_p6b_live_combat
