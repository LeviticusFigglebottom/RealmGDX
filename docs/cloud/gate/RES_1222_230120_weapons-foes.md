# Result 1222_230120_weapons-foes (part 2, 23:04 UTC: dbg_p6b; test_every_foe_hurts is running)
**Corrected at 23:20 UTC: this holds for the valley above ground only. In the barrow a spider and a goblin did take five aimed bolts each unhurt; claude/fix-bare-foes d2b392cd repairs it (RES_1222_231321_weapons-barefoes.md).**

**In the valley no foe was found whom blows do not hurt.** With the test's own faults repaired in a scratch copy (seed unset): the cut hurts all nine, the staff's bolt hurts all six who fight and one stag. Two stags (hart, buck) took no bolt in four tries each. In the copy a fleeing stag is held on his spot, so the shot may be led past him: that is a guess, not looked into. The sword hurts the same two (42 and 29 health).
- branch: claude/wip-foe-hurts @ 3fcde7e3; Godot 4.8-beta5 Linux headless, own XDG_DATA_HOME
- **The merge that turned P6B-08 red is claude/prod-home-land bf8dbfa4 (f40ab503).** 2d56f5a5 before it is green, that branch alone and everything after it is red (table in RES_1222_225055_weapons-p6b.md). It changed the ground: Belorgard now always stands on `HOME_LAND` seed 1, no longer on the journey's seed, so the wolves of the test stand on other land.
- **P6B-08 is no foe who cannot be hurt.** The bolt never gets to the wolf: `DBG hit` is `Flora_2_3` (a plant's or rock's collider, `impact_material` stone) at (114.0, 9.38, 147.86), 0.14 m in front of the muzzle (114.0, 9.4, 148.0). The wolf stands 6 m away at z 142. The test teleports the hero to `wolf + (0, 0.2, 6)`, and on the new home land something solid stands right there. Repair in the test: pick a free place with a clear line; a player who stood behind a rock would see the same.

## dbg_p6b: the DBG lines
```
DBG shot (114.0, 9.4, 148.0) aim (114.0, 8.655855, 142.4122) wolf2 (114.0, 8.0, 142.0) him (114.0, 8.2, 148.0) fsm 0 quick false press -1 swing 0 ray { "origin": (114.0, 11.05521, 151.7556), "forward": (0.000001, -0.248727, -0.968574), "from_camera": true }
DBG hit { "position": (114.0, 9.381543, 147.8586), "normal": (0.075498, 0.0, 0.997146), "collider": Flora_2_3:<StaticBody3D#1393280688840>, "damage": 37.6, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0024833679199, "shooter_id": 1001, "element": "fire", "dir": (0.000003, -0.129689, -0.991555) } solve { "muzzle": (114.0, 9.4, 148.0), "velocity": (0.000092, -4.390545, -33.71532), "aim_point": (114.0, 8.655855, 142.4122), "aim_hit": true, "soft_locked": false, "on_body": true }
DBG rows { "id": "wolf_stalker", "display_name": "Deepwood Stalker", "kind": "wolf", "armor_type": "hide", "armor_dr": 0.05, "hp": 46.0, "max_hp": 46.0, "alive": true, "state": "howl", "pos": (114.0, 8.0, 142.0), "hits_taken": 0, "last_damage": 0.0, "spar_active": false, "height": 0.9, "target_slot": -1, "present": true }
  [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
PHASE6B_LIVE_COMBAT_SUMMARY: passed=9 failed=1 total=10
```

## test_every_foe_hurts as it is: red, but by its own faults; it shows no foe who cannot be hurt
- **EF1 (bolt) says nothing yet.** Line 119, `lv.last_projectile_fired.get("projectile") as RangedArrowProjectile`: the bolt is already freed when it is asked for, "Trying to cast a freed object" ends `_strike`, and that foe is written down with 0.0.
- **EF2 (cut): all six who fight are hurt.** The three stags are not, because they run: they stand 9 to 35 m away when the blow falls.
- GT4 ran a repaired scratch copy (the freed bolt is skipped, the hero stands by his foe again before every try, a stag is held on his spot).

### EF_TRACE=1, EF_SEED unset: from "foes:" on (exit 1)
```
foes: ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "wolf_alpha", "wolf_stalker", "wolf_runner", "stag_hart", "stag_buck", "stag_yearling"]
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
    stag_buck bolt try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.25, 105.3469), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 2: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.0, 96.60859), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 3: hp 36.0 -> 36.0, state fleeing, he (168.0, 8.75, 88.32087), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 4: hp 36.0 -> 36.0, state fleeing, he (168.0, 8.75, 79.97145), me (168.0, 9.500196, 119.0), met {  }
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
  [FAIL] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 0.0, "bandit_cleaver": 0.0, "bandit_marksman": 0.0, "wolf_alpha": 0.0, "wolf_stalker": 0.0, "wolf_runner": 0.0, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "wolf_alpha", "wolf_stalker", "wolf_runner", "stag_hart", "stag_buck", "stag_yearling"]
    bandit_skirmisher cut try 1: hp 85.0 -> 73.0, state chase, he (-42.38946, 20.5, 164.1904), me (-42.06762, 20.50946, 165.9894), met {  }
    bandit_cleaver cut try 1: hp 130.0 -> 114.9, state chase, he (-33.4263, 20.75, 171.8639), me (-34.5415, 20.53405, 173.6457), met {  }
    bandit_marksman cut try 1: hp 60.0 -> 40.5, state chase, he (-48.0, 20.5, 176.6239), me (-48.0, 20.50934, 178.1746), met {  }
    wolf_alpha cut try 1: hp 58.0 -> 40.2, state circle, he (108.3805, 6.75, 137.1514), me (108.2651, 6.736714, 138.6267), met {  }
    wolf_stalker cut try 1: hp 46.0 -> 27.2, state circle, he (103.8093, 6.0, 150.2666), me (106.555, 6.508947, 151.2652), met {  }
    wolf_runner cut try 1: hp 46.0 -> 18.3, state recover, he (103.9847, 6.0, 148.0226), me (103.9845, 6.009152, 147.0127), met {  }
    stag_hart cut try 1: hp 42.0 -> 42.0, state fleeing, he (150.0, 8.0, 48.42761), me (150.0, 8.009446, 58.23045), met {  }
    stag_hart cut try 2: hp 42.0 -> 42.0, state fleeing, he (150.0, 8.0, 39.4902), me (150.0, 8.009446, 57.77564), met {  }
    stag_hart cut try 3: hp 42.0 -> 42.0, state fleeing, he (150.0, 8.0, 30.83799), me (150.0, 8.009446, 57.32083), met {  }
    stag_hart cut try 4: hp 42.0 -> 42.0, state fleeing, he (150.0, 8.0, 22.3008), me (150.0, 8.009446, 56.86602), met {  }
    stag_buck cut try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.0, 69.91403), me (168.0, 8.759462, 79.61459), met {  }
    stag_buck cut try 2: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.25, 61.39493), me (168.0, 8.759462, 79.15977), met {  }
    stag_buck cut try 3: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.25, 52.8326), me (168.0, 8.759462, 78.70494), met {  }
    stag_buck cut try 4: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.25, 44.31292), me (168.0, 8.759462, 78.25011), met {  }
    stag_yearling cut try 1: hp 36.0 -> 36.0, state fleeing, he (124.0854, 6.25, 71.17347), me (124.0783, 5.913008, 80.84803), met {  }
    stag_yearling cut try 2: hp 36.0 -> 36.0, state fleeing, he (124.0914, 6.0, 62.60887), me (124.0786, 5.913008, 80.3932), met {  }
    stag_yearling cut try 3: hp 36.0 -> 36.0, state fleeing, he (124.0974, 6.0, 54.08879), me (124.0732, 5.958381, 79.94389), met {  }
    stag_yearling cut try 4: hp 36.0 -> 36.0, state fleeing, he (124.1034, 6.25, 45.53923), me (124.0736, 6.009397, 79.49538), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "bandit_skirmisher": 12.0, "bandit_cleaver": 15.1, "bandit_marksman": 19.5, "wolf_alpha": 17.8, "wolf_stalker": 18.8, "wolf_runner": 27.7, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
  no open side: []
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
  [PASS] EF3 planted: bandit_skirmisher, given his health back, is told apart
SUMMARY: 1/3 PASS, 2 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### EF_TRACE=1, EF_SEED=1: from "foes:" on (exit 1)
```
foes: ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "wolf_alpha", "wolf_stalker", "wolf_runner", "stag_hart", "stag_buck", "stag_yearling"]
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
    stag_buck bolt try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.25, 105.3306), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 2: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.0, 97.03172), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 3: hp 36.0 -> 36.0, state fleeing, he (168.0, 8.75, 88.70835), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 4: hp 36.0 -> 36.0, state fleeing, he (168.0, 8.75, 80.39475), me (168.0, 9.500196, 119.0), met {  }
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
  [FAIL] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 0.0, "bandit_cleaver": 0.0, "bandit_marksman": 0.0, "wolf_alpha": 0.0, "wolf_stalker": 0.0, "wolf_runner": 0.0, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "wolf_alpha", "wolf_stalker", "wolf_runner", "stag_hart", "stag_buck", "stag_yearling"]
    bandit_skirmisher cut try 1: hp 85.0 -> 74.1, state windup, he (-42.28442, 20.5, 164.479), me (-42.01101, 20.50924, 165.9983), met {  }
    bandit_cleaver cut try 1: hp 130.0 -> 119.9, state chase, he (-34.1327, 20.5, 172.1576), me (-34.56051, 20.54683, 173.8121), met {  }
    bandit_marksman cut try 1: hp 60.0 -> 42.3, state chase, he (-48.00029, 20.5, 175.6415), me (-47.99982, 20.50937, 178.0078), met {  }
    wolf_alpha cut try 1: hp 58.0 -> 41.8, state circle, he (108.2813, 6.75, 137.0748), me (108.1673, 6.753616, 138.5578), met {  }
    wolf_stalker cut try 1: hp 46.0 -> 28.9, state circle, he (103.7972, 6.0, 150.4487), me (106.5633, 6.509483, 151.4196), met {  }
    wolf_runner cut try 1: hp 46.0 -> 20.8, state recover, he (104.2206, 6.0, 148.6346), me (104.2206, 6.00881, 147.6253), met {  }
    stag_hart cut try 1: hp 42.0 -> 42.0, state fleeing, he (150.0, 8.0, 48.34405), me (150.0, 8.009493, 58.12727), met {  }
    stag_hart cut try 2: hp 42.0 -> 42.0, state fleeing, he (150.0, 8.0, 39.58458), me (150.0, 8.009493, 57.67245), met {  }
    stag_hart cut try 3: hp 42.0 -> 42.0, state fleeing, he (150.0, 8.0, 30.73942), me (150.0, 8.009493, 57.21764), met {  }
    stag_hart cut try 4: hp 42.0 -> 42.0, state fleeing, he (150.0, 8.0, 22.11855), me (150.0, 8.009493, 56.76283), met {  }
    stag_buck cut try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.0, 69.72095), me (168.0, 8.759344, 79.54501), met {  }
    stag_buck cut try 2: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.25, 60.96181), me (168.0, 8.759344, 79.09019), met {  }
    stag_buck cut try 3: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.25, 52.35202), me (168.0, 8.759344, 78.63536), met {  }
    stag_buck cut try 4: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.25, 43.71112), me (168.0, 8.759344, 78.18053), met {  }
    stag_yearling cut try 1: hp 36.0 -> 36.0, state fleeing, he (124.2078, 6.25, 71.15676), me (124.2012, 5.943146, 80.96328), met {  }
    stag_yearling cut try 2: hp 36.0 -> 36.0, state fleeing, he (124.2139, 6.0, 62.5082), me (124.2015, 5.943146, 80.50851), met {  }
    stag_yearling cut try 3: hp 36.0 -> 36.0, state fleeing, he (124.2198, 6.0, 53.95869), me (124.1986, 5.969125, 80.05695), met {  }
    stag_yearling cut try 4: hp 36.0 -> 36.0, state fleeing, he (124.226, 6.25, 44.81039), me (124.1984, 5.998527, 79.60521), met {  }
  [FAIL] EF2 the cut takes health from every foe: { "bandit_skirmisher": 10.9, "bandit_cleaver": 10.1, "bandit_marksman": 17.7, "wolf_alpha": 16.2, "wolf_stalker": 17.1, "wolf_runner": 25.2, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
  no open side: []
SCRIPT ERROR: Trying to cast a freed object.
          at: _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
          GDScript backtrace (most recent call first):
              [0] _strike (res://scenes/valley/tests/test_every_foe_hurts.gd:119)
              [1] _both (res://scenes/valley/tests/test_every_foe_hurts.gd:39)
  [PASS] EF3 planted: bandit_skirmisher, given his health back, is told apart
SUMMARY: 1/3 PASS, 2 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### The repaired scratch copy, seed unset
```
foes: ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "wolf_alpha", "wolf_stalker", "wolf_runner", "stag_hart", "stag_buck", "stag_yearling"]
    bandit_skirmisher bolt try 1: hp 85.0 -> 58.8, state chase, he (-41.73534, 20.5, 165.4919), me (-42.0, 20.5002, 169.0), met {  }
    bandit_cleaver bolt try 1: hp 130.0 -> 105.9, state chase, he (-33.29419, 20.75, 173.8764), me (-34.0, 20.7502, 177.0), met {  }
    bandit_marksman bolt try 1: hp 60.0 -> 60.0, state chase, he (-48.0, 20.5, 177.841), me (-47.99995, 20.75946, 183.1702), met {  }
    bandit_marksman bolt try 2: hp 60.0 -> 31.3, state chase, he (-48.0, 20.5, 175.1761), me (-48.0, 20.7502, 182.841), met {  }
    wolf_alpha bolt try 1: hp 58.0 -> 20.2, state staggered, he (98.0, 5.5, 129.5802), me (98.0, 5.500195, 135.0), met {  }
    wolf_stalker bolt try 1: hp 46.0 -> 8.1, state staggered, he (114.5494, 8.0, 142.0747), me (113.9853, 8.114719, 147.0), met {  }
    wolf_runner bolt try 1: hp 46.0 -> 8.1, state staggered, he (108.5248, 6.5, 151.6562), me (108.5248, 6.547363, 155.1482), met {  }
    stag_hart bolt try 1: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 97.68891), me (150.0, 7.500195, 103.0), met {  }
    stag_hart bolt try 2: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 97.68891), me (150.0, 7.500195, 102.6889), met {  }
    stag_hart bolt try 3: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 97.68891), me (150.0, 7.500195, 102.6889), met {  }
    stag_hart bolt try 4: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 97.68891), me (150.0, 7.500195, 102.6889), met {  }
    stag_buck bolt try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 113.6772), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 2: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 113.6772), me (168.0, 9.500196, 118.6772), met {  }
    stag_buck bolt try 3: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 113.6772), me (168.0, 9.500196, 118.6772), met {  }
    stag_buck bolt try 4: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 113.6772), me (168.0, 9.500196, 118.6772), met {  }
    stag_yearling bolt try 1: hp 36.0 -> 7.0, state fleeing, he (147.8817, 8.5, 121.7144), me (149.9134, 9.000196, 126.6194), met {  }
  [FAIL] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 26.2, "bandit_cleaver": 24.1, "bandit_marksman": 28.7, "wolf_alpha": 37.8, "wolf_stalker": 37.9, "wolf_runner": 37.9, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.0 } UNHURT ["stag_hart", "stag_buck"]
    bandit_skirmisher cut try 1: hp 85.0 -> 73.0, state chase, he (-42.58335, 20.5, 164.1614), me (-42.2635, 20.50946, 165.9625), met {  }
    bandit_cleaver cut try 1: hp 130.0 -> 118.8, state chase, he (-35.70671, 20.5, 171.8259), me (-34.61176, 20.51588, 173.6243), met {  }
    bandit_marksman cut try 1: hp 60.0 -> 40.5, state chase, he (-48.00001, 20.5, 176.6518), me (-47.99995, 20.50935, 178.1702), met {  }
    wolf_alpha cut try 1: hp 58.0 -> 40.2, state circle, he (110.6597, 7.0, 138.3809), me (110.5222, 7.053037, 139.8892), met {  }
    wolf_stalker cut try 1: hp 46.0 -> 46.0, state circle, he (105.2325, 6.25, 137.4739), me (105.6352, 6.25929, 141.1607), met {  }
    wolf_stalker cut try 2: hp 46.0 -> 46.0, state circle, he (107.6297, 6.75, 136.1487), me (105.5934, 6.259395, 138.4657), met {  }
    wolf_stalker cut try 3: hp 46.0 -> 28.2, state circle, he (110.2113, 7.0, 137.2659), me (107.6986, 6.728265, 137.2665), met {  }
    wolf_runner cut try 1: hp 46.0 -> 27.2, state circle, he (103.2283, 6.0, 142.4953), me (104.5083, 6.011133, 141.4449), met {  }
    stag_hart cut try 1: hp 42.0 -> 0.0, state defeated, he (150.0, 7.5, 63.54086), me (149.9753, 7.604834, 64.67259), met {  }
    stag_buck cut try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 8.75, 74.91331), me (168.0, 8.759462, 76.03726), met {  }
    stag_buck cut try 2: hp 36.0 -> 6.7, state fleeing, he (168.0, 8.75, 74.91331), me (168.0001, 8.759356, 76.04494), met {  }
    stag_yearling cut try 1: hp 36.0 -> 0.0, state defeated, he (133.6692, 6.25, 87.09993), me (133.6692, 6.259164, 88.22434), met {  }
  [PASS] EF2 the cut takes health from every foe: { "bandit_skirmisher": 12.0, "bandit_cleaver": 11.2, "bandit_marksman": 19.5, "wolf_alpha": 17.8, "wolf_stalker": 17.8, "wolf_runner": 18.8, "stag_hart": 42.0, "stag_buck": 29.3, "stag_yearling": 36.0 }
  no open side: []
    bandit_skirmisher bolt try 1: hp 85.0 -> 85.0, state chase, he (-40.98196, 20.5, 165.4323), me (-38.49895, 20.5002, 168.5252), met {  }
    bandit_skirmisher bolt try 2: hp 85.0 -> 85.0, state staggered, he (-40.33475, 20.5, 166.5751), me (-39.06855, 20.5002, 170.0517), met {  }
    bandit_skirmisher bolt try 3: hp 85.0 -> 85.0, state staggered, he (-40.33546, 20.5, 166.1742), me (-38.42133, 20.5002, 171.1945), met {  }
    bandit_skirmisher bolt try 4: hp 85.0 -> 85.0, state chase, he (-40.28238, 20.5, 167.7548), me (-38.83821, 20.50931, 170.8656), met {  }
  [PASS] EF3 planted: bandit_skirmisher, given his health back, is told apart
SUMMARY: 2/3 PASS, 1 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### The repaired scratch copy, EF_SEED=1
```
foes: ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "wolf_alpha", "wolf_stalker", "wolf_runner", "stag_hart", "stag_buck", "stag_yearling"]
    bandit_skirmisher bolt try 1: hp 85.0 -> 58.9, state chase, he (-41.8083, 20.5, 166.3308), me (-42.0, 20.5002, 169.0), met {  }
    bandit_cleaver bolt try 1: hp 130.0 -> 106.0, state chase, he (-33.3394, 20.75, 173.6799), me (-34.0, 20.7502, 177.0), met {  }
    bandit_marksman bolt try 1: hp 60.0 -> 33.0, state chase, he (-48.0, 20.5, 176.8078), me (-48.0, 20.7502, 183.0), met {  }
    wolf_alpha bolt try 1: hp 58.0 -> 20.0, state staggered, he (98.0, 5.5, 129.5799), me (98.0, 5.500195, 135.0), met {  }
    wolf_stalker bolt try 1: hp 46.0 -> 8.0, state staggered, he (114.5068, 8.0, 142.0907), me (113.9853, 8.114719, 147.0), met {  }
    wolf_runner bolt try 1: hp 46.0 -> 8.2, state staggered, he (108.8959, 6.5, 151.3935), me (108.8535, 6.719234, 154.908), met {  }
    stag_hart bolt try 1: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 97.68968), me (150.0, 7.500195, 103.0), met {  }
    stag_hart bolt try 2: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 97.68968), me (150.0, 7.500195, 102.6897), met {  }
    stag_hart bolt try 3: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 97.68968), me (150.0, 7.500195, 102.6897), met {  }
    stag_hart bolt try 4: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 97.68968), me (150.0, 7.500195, 102.6897), met {  }
    stag_buck bolt try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 113.7014), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 2: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 113.7014), me (168.0, 9.500196, 118.7014), met {  }
    stag_buck bolt try 3: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 113.7014), me (168.0, 9.500196, 118.7014), met {  }
    stag_buck bolt try 4: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 113.7014), me (168.0, 9.500196, 118.7014), met {  }
    stag_yearling bolt try 1: hp 36.0 -> 6.9, state fleeing, he (147.8775, 8.5, 121.7044), me (149.9134, 9.000196, 126.6194), met {  }
  [FAIL] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 26.1, "bandit_cleaver": 24.0, "bandit_marksman": 27.0, "wolf_alpha": 38.0, "wolf_stalker": 38.0, "wolf_runner": 37.8, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.1 } UNHURT ["stag_hart", "stag_buck"]
    bandit_skirmisher cut try 1: hp 85.0 -> 74.1, state windup, he (-42.16162, 20.5, 164.4674), me (-41.8889, 20.50943, 165.9787), met {  }
    bandit_cleaver cut try 1: hp 130.0 -> 116.3, state chase, he (-34.87889, 20.5, 172.1654), me (-34.42618, 20.60638, 173.8764), met {  }
    bandit_marksman cut try 1: hp 60.0 -> 42.3, state chase, he (-48.00007, 20.5, 175.4706), me (-47.99984, 20.50936, 178.0012), met {  }
    wolf_alpha cut try 1: hp 58.0 -> 41.8, state circle, he (110.718, 7.0, 138.4759), me (110.6027, 7.055859, 139.9688), met {  }
    wolf_stalker cut try 1: hp 46.0 -> 28.9, state circle, he (105.2609, 6.25, 137.4428), me (105.6415, 6.259089, 141.1575), met {  }
    wolf_runner cut try 1: hp 46.0 -> 20.8, state recover, he (102.4452, 6.0, 139.4652), me (102.4452, 6.008383, 138.4552), met {  }
    stag_hart cut try 1: hp 42.0 -> 16.8, state fleeing, he (150.0, 8.0, 60.4129), me (149.9964, 7.791263, 61.53735), met {  }
    stag_buck cut try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 8.75, 71.91083), me (168.0, 8.759449, 73.0348), met {  }
    stag_buck cut try 2: hp 36.0 -> 0.0, state defeated, he (168.0, 8.75, 71.91083), me (168.0001, 8.759359, 73.04249), met {  }
    stag_yearling cut try 1: hp 36.0 -> 36.0, state fleeing, he (132.446, 6.0, 84.09725), me (132.4441, 6.157193, 85.20466), met {  }
    stag_yearling cut try 2: hp 36.0 -> 0.1, state fleeing, he (132.446, 6.0, 84.09725), me (132.4277, 6.15458, 85.21641), met {  }
  [PASS] EF2 the cut takes health from every foe: { "bandit_skirmisher": 10.9, "bandit_cleaver": 13.7, "bandit_marksman": 17.7, "wolf_alpha": 16.2, "wolf_stalker": 17.1, "wolf_runner": 25.2, "stag_hart": 25.2, "stag_buck": 36.0, "stag_yearling": 35.9 }
  no open side: []
    bandit_skirmisher bolt try 1: hp 85.0 -> 85.0, state chase, he (-42.06794, 20.5, 166.4109), me (-40.64041, 20.50356, 169.1468), met {  }
    bandit_skirmisher bolt try 2: hp 85.0 -> 85.0, state staggered, he (-40.87479, 20.5, 167.1841), me (-38.5324, 20.5002, 169.9464), met {  }
    bandit_skirmisher bolt try 3: hp 85.0 -> 85.0, state chase, he (-40.01414, 20.5, 168.077), me (-37.49385, 20.50881, 170.532), met {  }
    bandit_skirmisher bolt try 4: hp 85.0 -> 85.0, state windup, he (-38.75819, 20.5, 171.1555), me (-38.16618, 20.50868, 172.5515), met {  }
  [PASS] EF3 planted: bandit_skirmisher, given his health back, is told apart
SUMMARY: 2/3 PASS, 1 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
