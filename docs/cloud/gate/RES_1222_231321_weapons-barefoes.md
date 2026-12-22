# Result 1222_231321_weapons-barefoes (part, 23:19 UTC)
- branch: claude/fix-bare-foes @ d2b392cd, its parent 1c3be55e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 3 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- `test_ws8b_projectiles` does not exist; the nearest, `test_ws8b_ranged_spells`, was run.

every_foe_REPAIRED, every line from "foes:" on:
```
foes: ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "wolf_alpha", "wolf_stalker", "wolf_runner", "stag_hart", "stag_buck", "stag_yearling"]
    bandit_skirmisher bolt try 1: hp 85.0 -> 58.8, state chase, he (-41.81471, 20.5, 166.3778), me (-42.0, 20.5002, 169.0), met { "position": (-41.93444, 21.36693, 164.354), "normal": (0.182096, 0.0, 0.983281), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1012890866774>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0180244445801, "shooter_id": 1001, "element": "fire", "dir": (0.040638, -0.114981, -0.992536) }
    bandit_cleaver bolt try 1: hp 130.0 -> 105.9, state chase, he (-34.96667, 20.5, 173.9927), me (-34.19786, 20.7502, 176.8034), met { "position": (-34.42113, 21.42463, 173.1703), "normal": (0.562994, 0.0, 0.826461), "collider": HitBody_bandit_cleaver:<StaticBody3D#1015407449301>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "metal", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.025203704834, "shooter_id": 1001, "element": "fire", "dir": (-0.016156, -0.211734, -0.977194) }
    bandit_marksman bolt try 1: hp 60.0 -> 32.8, state chase, he (-48.0, 20.5, 177.0748), me (-48.0, 20.7502, 183.0), met { "position": (-48.00821, 21.69641, 178.3599), "normal": (-0.022815, 0.0, 0.99974), "collider": HitBody_bandit_marksman:<StaticBody3D#1018158912866>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0149307250977, "shooter_id": 1001, "element": "fire", "dir": (0.022727, -0.095664, -0.995154) }
    wolf_alpha bolt try 1: hp 58.0 -> 20.1, state staggered, he (98.0, 5.5, 129.58), me (98.0, 5.500195, 135.0), met { "position": (97.99083, 6.178336, 130.403), "normal": (-0.020843, 0.400764, 0.915944), "collider": HitBody_wolf_alpha:<StaticBody3D#1018242798951>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0256729125977, "shooter_id": 1001, "element": "fire", "dir": (0.022455, -0.162724, -0.986416) }
    wolf_stalker bolt try 1: hp 46.0 -> 8.1, state staggered, he (114.4094, 8.0, 142.3109), me (113.9853, 8.114719, 147.0), met { "position": (114.4439, 8.73764, 143.1009), "normal": (0.078421, 0.535547, 0.840856), "collider": HitBody_wolf_stalker:<StaticBody3D#1018360239470>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0248985290527, "shooter_id": 1001, "element": "fire", "dir": (0.146062, -0.209174, -0.966909) }
    wolf_runner bolt try 1: hp 46.0 -> 8.4, state staggered, he (109.1167, 7.0, 151.3069), me (109.1167, 6.842968, 154.8182), met { "position": (109.0914, 7.700182, 152.119), "normal": (-0.057474, 0.450414, 0.890968), "collider": HitBody_wolf_runner:<StaticBody3D#1018477679989>, "damage": 28.9, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0174331665039, "shooter_id": 1001, "element": "fire", "dir": (0.062807, -0.219041, -0.973692) }
    stag_hart bolt try 1: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.344, 8.604103, 100.16), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#988798784021>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0076713562012, "shooter_id": 1001, "element": "fire", "dir": (0.196854, -0.097114, -0.975611) }
    stag_hart bolt try 2: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.3439, 8.604623, 100.1601), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#988798784021>, "damage": 29.3, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0076599121094, "shooter_id": 1001, "element": "fire", "dir": (0.196933, -0.096883, -0.975618) }
    stag_hart bolt try 3: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.3415, 8.602421, 100.1601), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#988798784021>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0077362060547, "shooter_id": 1001, "element": "fire", "dir": (0.195588, -0.097886, -0.975789) }
    stag_hart bolt try 4: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.341, 8.602882, 100.1601), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#988798784021>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0077171325684, "shooter_id": 1001, "element": "fire", "dir": (0.195435, -0.097685, -0.97584) }
    stag_buck bolt try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 2: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 3: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 4: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_yearling bolt try 1: hp 36.0 -> 6.9, state fleeing, he (148.0, 8.5, 122.0), me (149.9134, 9.000196, 126.6194), met { "position": (148.2149, 9.33257, 122.333), "normal": (0.510198, 0.0, 0.860057), "collider": HitBody_stag_yearling:<StaticBody3D#1018746115461>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.038646697998, "shooter_id": 1001, "element": "fire", "dir": (-0.33235, -0.243753, -0.911114) }
  [FAIL] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 26.2, "bandit_cleaver": 24.1, "bandit_marksman": 27.2, "wolf_alpha": 37.9, "wolf_stalker": 37.9, "wolf_runner": 37.6, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.1 } UNHURT ["stag_hart", "stag_buck"]
    bandit_skirmisher cut try 1: hp 85.0 -> 73.0, state chase, he (-42.38086, 20.5, 164.2614), me (-42.07368, 20.50941, 165.9911), met {  }
    bandit_cleaver cut try 1: hp 130.0 -> 118.8, state chase, he (-33.57346, 20.5, 171.6841), me (-34.68715, 20.50896, 173.48), met {  }
    bandit_marksman cut try 1: hp 60.0 -> 40.5, state chase, he (-48.0, 20.5, 176.6391), me (-48.0, 20.5002, 178.2266), met {  }
    wolf_alpha cut try 1: hp 58.0 -> 40.2, state circle, he (110.6246, 7.0, 138.4152), me (110.5091, 7.048126, 139.8719), met {  }
    wolf_stalker cut try 1: hp 46.0 -> 27.2, state circle, he (105.9106, 6.5, 136.332), me (105.5476, 6.258847, 140.0784), met {  }
    wolf_runner cut try 1: hp 46.0 -> 18.3, state recover, he (101.9095, 6.0, 138.1984), me (101.9196, 5.831693, 137.1634), met {  }
    stag_hart cut try 1: hp 42.0 -> 14.3, state fleeing, he (150.0, 8.0, 61.39121), me (149.9966, 7.790959, 62.52288), met {  }
    stag_buck cut try 1: hp 36.0 -> 6.7, state fleeing, he (168.0, 8.75, 72.56312), me (168.0, 8.750196, 73.69463), met {  }
    stag_yearling cut try 1: hp 36.0 -> 0.0, state defeated, he (132.0381, 6.0, 83.4697), me (132.0381, 6.007031, 84.60122), met {  }
  [PASS] EF2 the cut takes health from every foe: { "bandit_skirmisher": 12.0, "bandit_cleaver": 11.2, "bandit_marksman": 19.5, "wolf_alpha": 17.8, "wolf_stalker": 18.8, "wolf_runner": 27.7, "stag_hart": 27.7, "stag_buck": 29.3, "stag_yearling": 36.0 }
  no open side: []
    bandit_skirmisher bolt try 1: hp 85.0 -> 85.0, state chase, he (-40.8961, 20.5, 165.4188), me (-38.4091, 20.5002, 168.5218), met { "position": (-41.69594, 21.62165, 165.2465), "normal": (0.690814, 0.0, 0.723033), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1012890866774>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0079765319824, "shooter_id": 1001, "element": "fire", "dir": (-0.689898, -0.05221, -0.722021) }
    bandit_skirmisher bolt try 2: hp 85.0 -> 85.0, state windup, he (-39.57481, 20.5, 168.6087), me (-38.98269, 20.5002, 170.0382), met { "position": (-41.60141, 20.5, 161.9428), "normal": (0.0, 1.0, 0.0), "collider": ValleyTerrainCollision:<StaticBody3D#943936506797>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0495834350586, "shooter_id": 1001, "element": "fire", "dir": (-0.280276, -0.169564, -0.944824) }
    bandit_skirmisher bolt try 3: hp 85.0 -> 85.0, state staggered, he (-39.56038, 20.5, 168.4883), me (-39.33428, 20.5013, 173.6066), met { "position": (-39.55249, 21.62296, 169.2683), "normal": (0.021902, 0.0, 0.99976), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1012890866774>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0075073242188, "shooter_id": 1001, "element": "fire", "dir": (-0.021868, -0.055649, -0.998211) }
    bandit_skirmisher bolt try 4: hp 85.0 -> 85.0, state staggered, he (-39.60466, 20.5, 168.179), me (-39.33429, 20.50031, 173.4875), met { "position": (-39.5499, 21.62714, 168.9548), "normal": (0.152118, 0.0, 0.988362), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1012890866774>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0069389343262, "shooter_id": 1001, "element": "fire", "dir": (-0.022423, -0.051599, -0.998416) }
  [PASS] EF3 planted: bandit_skirmisher, given his health back, is told apart
  [PASS] EF4 down in the barrow, 8 foes
    barrow_skeleton_1 bolt try 1: hp 64.0 -> 26.0, he (8175.1, 1.5, -2.192873) lurk false, me (8176.621, 1.5, -3.545166), wall 0.6 m behind
    barrow_skeleton_2 bolt try 1: hp 64.0 -> 26.3, he (8181.635, 1.5, -14.56617) lurk false, me (8180.128, 1.5, -13.75258), wall 2.5 m behind
    barrow_skeleton_3 bolt try 1: hp 64.0 -> 26.3, he (8177.221, 1.5, -12.35985) lurk false, me (8175.217, 1.5, -11.96934), wall 1.1 m behind
```

every_foe_PARENT, every line from "foes:" on:
```
foes: ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman", "wolf_alpha", "wolf_stalker", "wolf_runner", "stag_hart", "stag_buck", "stag_yearling"]
    bandit_skirmisher bolt try 1: hp 85.0 -> 58.9, state chase, he (-41.72073, 20.5, 165.2873), me (-42.0, 20.5002, 169.0), met { "position": (-41.9333, 21.36704, 164.3538), "normal": (0.185269, 0.0, 0.982688), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1012890866774>, "damage": 28.9, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0180206298828, "shooter_id": 1001, "element": "fire", "dir": (0.040965, -0.114945, -0.992527) }
    bandit_cleaver bolt try 1: hp 130.0 -> 106.2, state chase, he (-33.32044, 20.75, 173.7601), me (-34.0, 20.7502, 177.0), met { "position": (-33.83856, 21.63827, 173.0136), "normal": (-0.312872, 0.0, 0.949795), "collider": HitBody_bandit_cleaver:<StaticBody3D#1015407449301>, "damage": 28.8, "armor_pierce": 0.3, "impact_material": "metal", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0153427124023, "shooter_id": 1001, "element": "fire", "dir": (0.071843, -0.129609, -0.988959) }
    bandit_marksman bolt try 1: hp 60.0 -> 60.0, state chase, he (-48.0, 20.5, 177.9735), me (-47.99995, 20.75946, 183.1702), met {  }
    bandit_marksman bolt try 2: hp 60.0 -> 31.3, state chase, he (-48.0, 20.5, 175.2359), me (-48.0, 20.7502, 182.9735), met { "position": (-48.00049, 21.66439, 177.0548), "normal": (-0.001359, 0.0, 0.999999), "collider": HitBody_bandit_marksman:<StaticBody3D#1018158912866>, "damage": 30.9, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.015380859375, "shooter_id": 1001, "element": "fire", "dir": (0.01571, -0.079816, -0.996686) }
    wolf_alpha bolt try 1: hp 58.0 -> 20.0, state staggered, he (98.0, 5.5, 129.5809), me (98.0, 5.500195, 135.0), met { "position": (97.99081, 6.178336, 130.403), "normal": (-0.020874, 0.400764, 0.915944), "collider": HitBody_wolf_alpha:<StaticBody3D#1018242798951>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0256652832031, "shooter_id": 1001, "element": "fire", "dir": (0.022484, -0.162723, -0.986416) }
    wolf_stalker bolt try 1: hp 46.0 -> 8.1, state staggered, he (114.5276, 8.0, 142.0822), me (113.9853, 8.114719, 147.0), met { "position": (114.3205, 8.71708, 142.8255), "normal": (-0.470702, 0.488819, 0.734504), "collider": HitBody_wolf_stalker:<StaticBody3D#1018360239470>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0277824401855, "shooter_id": 1001, "element": "fire", "dir": (0.107123, -0.200393, -0.973842) }
    wolf_runner bolt try 1: hp 46.0 -> 8.1, state staggered, he (108.5182, 6.5, 151.6467), me (108.5182, 6.543262, 155.1556), met { "position": (108.4936, 7.22759, 152.4436), "normal": (-0.05594, 0.512703, 0.856742), "collider": HitBody_wolf_runner:<StaticBody3D#1018477679989>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0233192443848, "shooter_id": 1001, "element": "fire", "dir": (0.062307, -0.292536, -0.954223) }
    stag_hart bolt try 1: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.3418, 8.604037, 100.1601), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#988798784021>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0076751708984, "shooter_id": 1001, "element": "fire", "dir": (0.195921, -0.097165, -0.975794) }
    stag_hart bolt try 2: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.3413, 8.602322, 100.1601), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#988798784021>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.007740020752, "shooter_id": 1001, "element": "fire", "dir": (0.195529, -0.097931, -0.975796) }
    stag_hart bolt try 3: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.3421, 8.603494, 100.1601), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#988798784021>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.007698059082, "shooter_id": 1001, "element": "fire", "dir": (0.196034, -0.097402, -0.975748) }
    stag_hart bolt try 4: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 98.0), me (150.0, 7.500195, 103.0), met { "position": (150.341, 8.602685, 100.1601), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#988798784021>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0077323913574, "shooter_id": 1001, "element": "fire", "dir": (0.19544, -0.097772, -0.97583) }
    stag_buck bolt try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 2: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
```

measure_flora_shots:
```
plant | tree | nothing | early middle | early worst tenth | rays | near yard crag wolves
thicket                false 100 %  inf m  inf m    188  [8, 2, 7]
deadfall               false 100 %  inf m  inf m    430  [4, 1, 7]
briar                  false  84 %  1.18 m  2.11 m   2016  [1, 0, 1]
oak_young              true   72 %  0.33 m  0.54 m    632  [0, 2, 25]
hazel                  false  62 %  0.83 m  1.58 m   1744  [13, 0, 13]
hawthorn               false  58 %  0.69 m  1.20 m   1332  [2, 0, 8]
holly                  false  51 %  0.54 m  1.06 m   1256  [3, 1, 5]
apple_wild             true   50 %  0.05 m  0.24 m    328  [0, 0, 2]
rowan                  true   32 %  0.06 m  0.12 m    232  [0, 2, 0]
oak_dead               true   26 %  0.09 m  0.23 m    536  [0, 0, 11]
willow                 true   25 %  0.07 m  0.28 m    568  [0, 0, 0]
birch_a                true   20 %  0.03 m  0.09 m    296  [7, 0, 3]
maple                  true   18 %  0.03 m  0.10 m    320  [0, 0, 0]
oak_b                  true   16 %  0.06 m  0.17 m    632  [5, 0, 30]
oak_a                  true   16 %  0.02 m  0.12 m    560  [13, 0, 47]
poplar                 true   14 %  0.02 m  0.11 m    440  [0, 0, 0]
pine_dead              true   14 %  0.05 m  0.18 m    552  [0, 3, 15]
beech_young            true   14 %  0.01 m  0.05 m    176  [2, 0, 4]
ash_tree               true   13 %  0.01 m  0.09 m    448  [1, 0, 23]
beech                  true   13 %  0.01 m  0.10 m    464  [0, 0, 62]
birch_young            true   13 %  0.02 m  0.07 m    224  [0, 0, 0]
amber_maple            true   13 %  0.01 m  0.07 m    304  [0, 0, 0]
pine_old               true   13 %  0.03 m  0.14 m    560  [0, 0, 31]
lime_tree              true   13 %  0.01 m  0.10 m    496  [0, 0, 66]
pine_a                 true   12 %  0.00 m  0.08 m    408  [0, 20, 27]
birch_white            true   12 %  0.02 m  0.08 m    280  [0, 0, 0]
pine_young             true   12 %  0.01 m  0.06 m    216  [0, 13, 23]
elm                    true   12 %  0.00 m  0.09 m    472  [0, 3, 44]
pine_b                 true   11 %  -0.01 m  0.06 m    328  [0, 33, 98]
larch                  true   11 %  -0.01 m  0.06 m    376  [0, 0, 0]
ash_young              true   11 %  0.01 m  0.05 m    152  [0, 0, 6]
bog_alder              true   10 %  -0.00 m  0.11 m    408  [0, 0, 0]
scots_pine             true   10 %  -0.00 m  0.09 m    416  [0, 17, 0]
beech_old              true    8 %  -0.03 m  0.15 m    824  [0, 0, 16]
oak_old                true    5 %  -0.16 m  0.15 m    960  [0, 0, 35]
unnamed shapes near: []
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| measure_flora_shots | PASS | 60 | 2.3 |  |
| test_projectile_aim | PASS | 4 | 0.3 |  |
| test_ws8b_ranged_spells | PASS | 24 | 0.7 |  |

To come: every_foe_PARENT, every_foe_REPAIRED, test_overhaul_p6b_live_combat, test_yard_lessons_near
