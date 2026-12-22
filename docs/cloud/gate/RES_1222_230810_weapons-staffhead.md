# Result 1222_230810_weapons-staffhead (final)
- branch: claude/fix-yard-rows @ ee94b224; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 6 pass, 1 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 5 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- **P6B-08 is green on the clear spot. All YN6, YN7 and YN8 rows are green.** Red is EF1 only: hart and buck took no bolt. The trace says why for the hart: all four bolts meet `Flora_3_2` (stone) 2 m short of him. The buck: `met {}` four times, the bolt struck nothing.

All YN6, YN7, YN8, EF and P6B-08 lines:
```
test_yard_lessons_near
  [PASS] YN6 there is an open lane of 17 m by the yard ([(31.375, 2.75, 15.3125), (-0.707107, 0.0, 0.707107)])
  [PASS] YN6 tp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 0.00 m (lens beside the hand 11.2 deg); 5 m turned 20: 0.00 m (lens beside the hand 10.0 deg); 5 m turned -20: 0.00 m (lens beside the hand 8.8 deg); 15 m turned 0: 0.00 m (lens beside the hand 6.3 deg); 15 m turned 20: 0.00 m (lens beside the hand 2.9 deg); 15 m turned -20: 0.00 m (lens beside the hand 4.1 deg)
  [PASS] YN6 tp planted: measured to where the lens has slid by the release, the same bolt is 0.88 m off
  [PASS] YN8 tp: no scorch hangs on the straw man (0), one lies on the ground when that is struck (1)
  [PASS] YN8 tp: the cast is drawn from the staff's head, (0.290295, -0.268527, -0.148916) m from where the shot starts
  [PASS] YN7 tp: a javelin is in his hand
  [PASS] YN7 tp: flicked at him it strikes: { "1.0 m thrust": true, "2.0 m thrust": true, "4.0 m thrown": true }
  [PASS] YN7 tp: pressed looking past him and turned onto him it strikes: { "1.0 m thrust": true, "2.0 m thrust": true, "4.0 m thrown": true }
  [PASS] YN7 tp: turned away before it leaves, it spares him
  [PASS] YN6 fp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 0.00 m (lens beside the hand 2.2 deg); 5 m turned 20: 0.00 m (lens beside the hand 2.5 deg); 5 m turned -20: 0.00 m (lens beside the hand 2.4 deg); 15 m turned 0: 0.00 m (lens beside the hand 0.6 deg); 15 m turned 20: 0.00 m (lens beside the hand 0.7 deg); 15 m turned -20: 0.00 m (lens beside the hand 0.7 deg)
  [PASS] YN8 fp: no scorch hangs on the straw man (0), one lies on the ground when that is struck (1)
  [PASS] YN8 fp: the cast is drawn from the staff's head, (-0.020086, 0.165222, -0.424278) m from where the shot starts
  [PASS] YN7 fp: a javelin is in his hand
  [PASS] YN7 fp: flicked at him it strikes: { "1.0 m thrust": true, "2.0 m thrust": true, "4.0 m thrown": true }
  [PASS] YN7 fp: pressed looking past him and turned onto him it strikes: { "1.0 m thrust": true, "2.0 m thrust": true, "4.0 m thrown": true }
  [PASS] YN7 fp: turned away before it leaves, it spares him
test_every_foe_hurts
foes: ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "wolf_alpha", "wolf_stalker", "wolf_runner", "stag_hart", "stag_buck", "stag_yearling"]
    bandit_skirmisher bolt try 1: hp 85.0 -> 58.7, state chase, he (-41.7306, 20.5, 165.4235), me (-42.0, 20.5002, 169.0), met { "position": (-41.93485, 21.36721, 164.354), "normal": (0.180977, 0.0, 0.983487), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1013192856661>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0180168151855, "shooter_id": 1001, "element": "fire", "dir": (0.040634, -0.114912, -0.992544) }
    bandit_cleaver bolt try 1: hp 130.0 -> 106.0, state chase, he (-33.30369, 20.75, 173.8421), me (-34.0, 20.7502, 177.0), met { "position": (-33.81234, 21.63966, 173.0968), "normal": (-0.321759, 0.0, 0.946822), "collider": HitBody_bandit_cleaver:<StaticBody3D#1015709439188>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "metal", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0156745910645, "shooter_id": 1001, "element": "fire", "dir": (0.080832, -0.132358, -0.987901) }
    bandit_marksman bolt try 1: hp 60.0 -> 60.0, state chase, he (-48.0, 20.5, 177.8899), me (-47.99995, 20.75946, 183.1702), met {  }
    bandit_marksman bolt try 2: hp 60.0 -> 31.3, state chase, he (-48.0, 20.5, 175.1441), me (-48.0, 20.7502, 182.8899), met { "position": (-48.0005, 21.66442, 176.9688), "normal": (-0.001385, 0.0, 0.999999), "collider": HitBody_bandit_marksman:<StaticBody3D#1018460902753>, "damage": 30.9, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0153694152832, "shooter_id": 1001, "element": "fire", "dir": (0.015702, -0.079775, -0.996689) }
    wolf_alpha bolt try 1: hp 58.0 -> 20.2, state staggered, he (98.0, 5.5, 129.5799), me (98.0, 5.500195, 135.0), met { "position": (97.99084, 6.178336, 130.403), "normal": (-0.020813, 0.400763, 0.915945), "collider": HitBody_wolf_alpha:<StaticBody3D#1018544788838>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0256729125977, "shooter_id": 1001, "element": "fire", "dir": (0.022412, -0.162725, -0.986417) }
    wolf_stalker bolt try 1: hp 46.0 -> 8.1, state staggered, he (114.5567, 8.0, 142.0762), me (113.9853, 8.114719, 147.0), met { "position": (114.3125, 8.712672, 142.7954), "normal": (-0.55513, 0.4788, 0.680133), "collider": HitBody_wolf_stalker:<StaticBody3D#1018662229357>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0277214050293, "shooter_id": 1001, "element": "fire", "dir": (0.104365, -0.199981, -0.974226) }
    wolf_runner bolt try 1: hp 46.0 -> 8.4, state staggered, he (108.4889, 6.5, 151.6792), me (108.4889, 6.528906, 155.1748), met { "position": (108.464, 7.226232, 152.4769), "normal": (-0.056497, 0.509618, 0.858544), "collider": HitBody_wolf_runner:<StaticBody3D#1018779669876>, "damage": 28.9, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.023021697998, "shooter_id": 1001, "element": "fire", "dir": (0.06286, -0.288843, -0.95531) }
    stag_hart bolt try 1: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.3401, 8.603202, 100.1602), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#989100773908>, "damage": 28.9, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0077095031738, "shooter_id": 1001, "element": "fire", "dir": (0.195024, -0.097555, -0.975935) }
    stag_hart bolt try 2: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.3394, 8.602272, 100.1602), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#989100773908>, "damage": 28.8, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0077476501465, "shooter_id": 1001, "element": "fire", "dir": (0.194673, -0.097973, -0.975963) }
    stag_hart bolt try 3: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.343, 8.60377, 100.1601), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#989100773908>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0076904296875, "shooter_id": 1001, "element": "fire", "dir": (0.196412, -0.097272, -0.975685) }
    stag_hart bolt try 4: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.3421, 8.603366, 100.1601), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#989100773908>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0077056884766, "shooter_id": 1001, "element": "fire", "dir": (0.196026, -0.097458, -0.975744) }
    stag_buck bolt try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 2: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 3: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 4: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_yearling bolt try 1: hp 36.0 -> 6.8, state fleeing, he (148.0, 8.5, 122.0), me (149.9134, 9.000196, 126.6194), met { "position": (148.2222, 9.34079, 122.3676), "normal": (0.498877, 0.0, 0.866673), "collider": HitBody_stag_yearling:<StaticBody3D#1019048105348>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0386619567871, "shooter_id": 1001, "element": "fire", "dir": (-0.333416, -0.243887, -0.910688) }
  [FAIL] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 26.3, "bandit_cleaver": 24.0, "bandit_marksman": 28.7, "wolf_alpha": 37.8, "wolf_stalker": 37.9, "wolf_runner": 37.6, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.2 } UNHURT ["stag_hart", "stag_buck"]
    bandit_skirmisher cut try 1: hp 85.0 -> 73.0, state chase, he (-42.41985, 20.5, 164.2413), me (-42.10639, 20.50944, 165.9894), met {  }
    bandit_cleaver cut try 1: hp 130.0 -> 118.8, state chase, he (-35.37924, 20.5, 171.5899), me (-34.60031, 20.5104, 173.5599), met {  }
    bandit_marksman cut try 1: hp 60.0 -> 60.0, state chase, he (-48.0, 20.5, 176.2431), me (-48.0, 20.5002, 178.1777), met {  }
    bandit_marksman cut try 2: hp 60.0 -> 60.0, state chase, he (-48.0, 20.5, 173.141), me (-48.0, 20.50949, 177.0883), met {  }
    bandit_marksman cut try 3: hp 60.0 -> 46.8, state recover, he (-48.0, 20.5, 173.176), me (-48.0, 20.50934, 174.2984), met {  }
    wolf_alpha cut try 1: hp 58.0 -> 30.3, state circle, he (110.2722, 7.0, 138.0146), me (110.1522, 7.009405, 139.495), met {  }
    wolf_stalker cut try 1: hp 46.0 -> 28.2, state circle, he (105.392, 6.25, 136.7156), me (105.5738, 6.25944, 140.4212), met {  }
    wolf_runner cut try 1: hp 46.0 -> 27.2, state recover, he (101.8386, 6.0, 138.1234), me (101.8398, 5.835163, 137.0901), met {  }
    stag_hart cut try 1: hp 42.0 -> 20.4, state fleeing, he (150.0, 8.0, 61.22633), me (149.9962, 7.791676, 62.35807), met {  }
    stag_buck cut try 1: hp 36.0 -> 8.3, state fleeing, he (168.0, 8.75, 72.55234), me (168.0, 8.750196, 73.68385), met {  }
    stag_yearling cut try 1: hp 36.0 -> 6.7, state fleeing, he (132.0408, 6.0, 83.47521), me (132.0408, 6.008399, 84.60673), met {  }
  [PASS] EF2 the cut takes health from every foe: { "bandit_skirmisher": 12.0, "bandit_cleaver": 11.2, "bandit_marksman": 13.2, "wolf_alpha": 27.7, "wolf_stalker": 17.8, "wolf_runner": 18.8, "stag_hart": 21.6, "stag_buck": 27.7, "stag_yearling": 29.3 }
  no open side: []
    bandit_skirmisher bolt try 1: hp 85.0 -> 85.0, state chase, he (-41.80319, 20.5, 165.7366), me (-38.85021, 20.5002, 168.4164), met { "position": (-42.13705, 21.62165, 165.1411), "normal": (0.690816, 0.0, 0.72303), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1013192856661>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0079803466797, "shooter_id": 1001, "element": "fire", "dir": (-0.68987, -0.05221, -0.722048) }
    bandit_skirmisher bolt try 2: hp 85.0 -> 85.0, state windup, he (-39.34911, 20.5, 168.1906), me (-38.26766, 20.5002, 169.2721), met { "position": (-43.75248, 20.5, 162.8625), "normal": (0.0, 1.0, 0.0), "collider": ValleyTerrainCollision:<StaticBody3D#944154610612>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0466232299805, "shooter_id": 1001, "element": "fire", "dir": (-0.622109, -0.170527, -0.764134) }
    bandit_skirmisher bolt try 3: hp 85.0 -> 85.0, state staggered, he (-39.34823, 20.5, 168.0707), me (-39.33426, 20.50035, 173.1906), met { "position": (-39.35656, 21.62289, 168.8506), "normal": (-0.023144, 0.0, 0.999732), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1013192856661>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0074768066406, "shooter_id": 1001, "element": "fire", "dir": (0.023119, -0.055467, -0.998193) }
    bandit_skirmisher bolt try 4: hp 85.0 -> 85.0, state staggered, he (-39.27355, 20.5, 167.8146), me (-39.33426, 20.50034, 173.0707), met { "position": (-39.35854, 21.62959, 168.5844), "normal": (-0.236074, 0.0, 0.971735), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1013192856661>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0069427490234, "shooter_id": 1001, "element": "fire", "dir": (0.020024, -0.051655, -0.998464) }
  [PASS] EF3 planted: bandit_skirmisher, given his health back, is told apart
test_overhaul_p6b_live_combat
  [PASS] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->0.0 stag_state=fleeing
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_every_foe_hurts | **FAIL** (exit 1) | 118 | 2.4 |  |
| test_monster_forms | PASS | 10 | 0.6 |  |
| test_overhaul_p6b_live_combat | PASS | 106 | 4.6 |  |
| test_projectile_aim | PASS | 4 | 0.3 |  |
| test_throwing | PASS | 96 | 2.4 |  |
| test_valley_s10_spell_wiring | PASS | 73 | 2.4 |  |
| test_yard_lessons_near | PASS | 294 | 2.4 |  |

```
test_every_foe_hurts
  [FAIL] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 26.3, "bandit_cleaver": 24.0, "bandit_marksman": 28.7, "wolf_alpha": 37.8, "wolf_stalker": 37.9, "wolf_runner": 37.6, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.2 } UNHURT ["stag_hart", "stag_buck"]
```
