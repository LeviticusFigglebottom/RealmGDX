# Result 1223_061924_netflask (final)
- branch: claude/prod-weapons-netflask @ 1202329f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 1 red; SCRIPT ERROR 1; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**50 checks, 2 red, and one SCRIPT ERROR that comes from the second red.** No parse error. test_item_loop and test_theme_data are green.
- NF2 "but he fights it": held 2.4 s, turned 3.34, but `jerks` 0.
- NF8 "the next comes to hand": after the first flask nothing is in his hand (2 flasks are counted in the pack), and so line 299 reads `g.in_hand().condition` of nothing: `SCRIPT ERROR: Invalid access to property or key 'condition' on a base object of type 'Nil'` at test_net_flask.gd:299. The rows of `_flasks` after that line did not run (NF9 to NF12, as far as their numbers show).

test_net_flask, whole output:
```
CHECK ok   a net is in his hand casting_net
CHECK ok   NF1 a tap throws it { "fired": "casting_net", "wide0": 0.15999999642372, "wide1": 1.81146442890167, "down": true }
CHECK ok   NF1 it leaves his hand gathered and opens on its way 0.16 m, then 1.81 m wide
CHECK ok   NF2 it is on the bandit 2.98333333333333
CHECK ok   NF2 drawn over his head and shoulders (0.0, 1.675002, 0.0)
CHECK ok   NF2 and nobody can take it off him 
CHECK ok   NF2 he neither steps nor strikes in it { "moved": 0.0, "struck": false, "turned": 3.33919365954793, "jerks": 0, "held": 2.4 }
CHECK FAIL NF2 but he fights it { "moved": 0.0, "struck": false, "turned": 3.33919365954793, "jerks": 0, "held": 2.4 }
CHECK ok   NF2 and is out of it after three seconds { "moved": 2.23187112808228, "struck": false, "turned": 1.22987316840802, "jerks": 0, "held": 0.58333333333333 }
CHECK ok   NF5 it lies where he shook it off [{ "settlement": "0300000000000001", "mm": [-41825, 20520, 162121], "turn": [0, 3017, 0], "stuck": false }]
CHECK ok   NF2 planted, with no net on him: he comes { "moved": 4.69436740875244, "struck": true, "turned": 2.13400663857582, "jerks": 0, "held": 0.0 }
CHECK ok   NF5 it lies spread on the ground 
CHECK ok   NF5 the key's prompt names it iron weighted net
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
CHECK FAIL NF8 the next comes to hand 
CHECK ok   NF8 the glass itself does little [3.7]
SCRIPT ERROR: Invalid access to property or key 'condition' on a base object of type 'Nil'.
          at: _flasks (res://combat/tests/test_net_flask.gd:299)
          GDScript backtrace (most recent call first):
              [0] _flasks (res://combat/tests/test_net_flask.gd:299)
              [1] _settle (res://combat/tests/test_net_flask.gd:29)
CHECK ok   NF13 he is in the barrow 
CHECK ok   NF13 a goblin is there 
CHECK ok   NF13 the net is thrown in the barrow and is on it [{ "fired": "casting_net", "wide0": 0.15999999642372, "wide1": 0.72199261188507, "down": true }, 2.98333333333333]
CHECK ok   NF13 it neither comes nor strikes [0.0, 0]
CHECK ok   NF13 and is out of it in time 0.0
CHECK ok   NF13 planted, out of the net it comes [2.19302177429199, 0]
CHECK ok   NF13 one just freed throws it off 
CHECK ok   NF13 the master of a hall is slowed, not held [1.0, 0.5]
CHECK ok   NF13 planted, the same one as nobody's master is held 
CHECK ok   NF13 burning oil hurts it, and does not hurry its blow [60.0, 45.0]
CHECK ok   NF13 the spider hangs over her web 
CHECK ok   NF13 a net fetches her down 
CHECK ok   NF13 a skeleton is there 
CHECK ok   NF13 its bones would stand again 28.1166666666666
CHECK ok   NF13 burnt, they will not 
CHECK ok   NF14 a net lies in the valley, flasks are in the pack [2, 2]
CHECK ok   NF14 after a load the net lies there still [2, 2]
CHECK ok   NF14 and the flasks are counted as before 2
CHECK ok   NF14 and nothing burns or flies on from the other world 
TEST net_flask FAIL (50 checks, 2 failed)
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_item_loop | PASS | 32 | 2.0 |  |
| test_net_flask | **FAIL** (exit 1) | 155 | 3.2 |  SCRIPT ERROR: 1 |
| test_theme_data | PASS | 28 | 1.9 |  |

```
test_net_flask
  CHECK ok   NF14 and nothing burns or flies on from the other world
  TEST net_flask FAIL (50 checks, 2 failed)
  WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
  at: cleanup (core/object/object.cpp:2609)
```
