# Result 1222_231321_weapons-barefoes (final)
- branch: claude/fix-bare-foes @ d2b392cd, its parent 1c3be55e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 2 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 5 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**The repair holds: with it every foe of the barrow is hurt by the bolt and by the cut (EF4, EF5 green, 8 of 8 each). Its parent fails both.**

| line | parent 1c3be55e | with the repair d2b392cd |
|---|---|---|
| EF1 bolt, valley | red: hart, buck | red: hart, buck |
| EF2 cut, valley | green | green |
| EF3 planted | green | green |
| EF4 bolt, barrow | **red: giant_spider_5 and goblin_tribe_8 unhurt after 5 bolts each** | **green, 8 of 8** |
| EF5 cut, barrow | red: skeleton_1 unhurt after 5 cuts | green, 8 of 8 |

- One run a tree; the foes move, so the numbers differ from run to run. EF4 red on the parent is the planted fault you expected.
- EF1 is the two stags again, see RES_1222_230810_weapons-staffhead.md: the hart stands behind a plant, the bolts at the buck strike nothing.
- measure_flora_shots, in short: `thicket` and `deadfall` stop shots where nothing is drawn on every ray (100 %), `briar` on 84 %, `oak_young` 72 %, `hazel` 62 %, `hawthorn` 58 %, `holly` 51 %, `apple_wild` 50 %.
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
    barrow_giant_spider_4 bolt try 1: hp 90.0 -> 37.4, he (8192.439, 2.5, 12.75507) lurk false, me (8194.183, 2.5, 13.37592), wall 5.3 m behind
    barrow_giant_spider_5 bolt try 1: hp 90.0 -> 90.0, he (8192.723, 2.5, 15.20152) lurk false, me (8192.861, 2.5, 13.2548), wall 4.0 m behind
    barrow_giant_spider_5 bolt try 2: hp 90.0 -> 90.0, he (8192.723, 2.5, 15.20152) lurk false, me (8192.75, 2.5, 13.33055), wall 3.6 m behind
    barrow_giant_spider_5 bolt try 3: hp 90.0 -> 34.4, he (8192.581, 2.5, 15.37045) lurk false, me (8192.763, 2.5, 13.33564), wall 3.6 m behind
    barrow_goblin_tribe_6 bolt try 1: hp 60.0 -> 60.0, he (8172.67, 2.5, 10.02507) lurk false, me (8174.321, 2.50943, 10.13135), wall 0.8 m behind
    barrow_goblin_tribe_6 bolt try 2: hp 60.0 -> 30.8, he (8172.649, 2.5, 9.921213) lurk false, me (8174.331, 2.5, 10.4387), wall 1.0 m behind
    barrow_goblin_tribe_7 bolt try 1: hp 60.0 -> 30.9, he (8181.666, 2.5, 19.31804) lurk false, me (8181.875, 2.5, 17.8125), wall 0.8 m behind
    barrow_goblin_tribe_8 bolt try 1: hp 60.0 -> 31.0, he (8182.719, 2.5, 14.05408) lurk false, me (8181.688, 2.5, 12.9375), wall 1.4 m behind
  no open side: []
  [PASS] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 38.0, "barrow_skeleton_2": 37.7, "barrow_skeleton_3": 37.7, "barrow_giant_spider_4": 52.6, "barrow_giant_spider_5": 55.6, "barrow_goblin_tribe_6": 29.2, "barrow_goblin_tribe_7": 29.1, "barrow_goblin_tribe_8": 29.0 }, 5 of them before a wall
    barrow_skeleton_1 cut try 1: hp 64.0 -> 54.3, he (8179.62, 1.75, 5.997095) lurk false, me (8178.712, 1.5, 4.850595), wall 0.5 m behind
    barrow_skeleton_2 cut try 1: hp 64.0 -> 64.0, he (8179.629, 2.0, 6.237015) lurk false, me (8178.663, 2.509477, 7.31408), wall 0.8 m behind
    barrow_skeleton_2 cut try 2: hp 64.0 -> 64.0, he (8179.57, 1.5, 5.424067) lurk false, me (8178.471, 2.00964, 6.274655), wall 0.5 m behind
    barrow_skeleton_2 cut try 3: hp 64.0 -> 64.0, he (8179.551, 1.5, 4.96464) lurk false, me (8178.33, 1.5, 5.439627), wall 0.6 m behind
    barrow_skeleton_2 cut try 4: hp 64.0 -> 48.9, he (8180.063, 1.5, 4.026148) lurk false, me (8178.614, 1.508498, 4.699694), wall 0.6 m behind
    barrow_skeleton_3 cut try 1: hp 64.0 -> 64.0, he (8177.008, 1.5, 3.885067) lurk false, me (8177.25, 1.50927, 2.56243), wall 1.3 m behind
    barrow_skeleton_3 cut try 2: hp 64.0 -> 53.8, he (8177.301, 1.5, 4.349878) lurk false, me (8177.25, 1.508269, 2.893269), wall 0.6 m behind
    barrow_giant_spider_4 cut try 1: hp 90.0 -> 90.0, he (8177.286, 2.0, 6.309431) lurk false, me (8178.471, 1.508607, 5.175422), wall 0.6 m behind
    barrow_giant_spider_4 cut try 2: hp 90.0 -> 68.4, he (8177.285, 2.5, 7.316061) lurk false, me (8178.447, 2.009182, 6.160353), wall 0.4 m behind
    barrow_giant_spider_5 cut try 1: hp 90.0 -> 90.0, he (8179.899, 2.5, 8.562431) lurk false, me (8178.17, 2.5, 8.158282), wall 1.3 m behind
    barrow_giant_spider_5 cut try 2: hp 90.0 -> 75.4, he (8179.904, 2.5, 8.531443) lurk false, me (8179.109, 2.5, 9.30884), wall 0.4 m behind
    barrow_goblin_tribe_6 cut try 1: hp 60.0 -> 60.0, he (8179.46, 1.5, 4.343168) lurk false, me (8178.461, 2.245826, 6.476795), wall 0.5 m behind
    barrow_goblin_tribe_6 cut try 2: hp 60.0 -> 38.4, he (8179.337, 1.5, 5.759388) lurk false, me (8178.937, 1.509113, 4.13986), wall 0.7 m behind
    barrow_goblin_tribe_7 cut try 1: hp 60.0 -> 46.1, he (8179.646, 1.5, 5.285324) lurk false, me (8178.796, 2.507936, 6.908817), wall 0.6 m behind
    barrow_goblin_tribe_8 cut try 1: hp 60.0 -> 60.0, he (8177.953, 2.0, 6.528429) lurk false, me (8178.703, 1.509411, 4.265049), wall 1.4 m behind
    barrow_goblin_tribe_8 cut try 2: hp 60.0 -> 60.0, he (8177.314, 2.25, 6.636511) lurk false, me (8178.677, 2.009654, 6.274659), wall 1.1 m behind
    barrow_goblin_tribe_8 cut try 3: hp 60.0 -> 60.0, he (8177.35, 2.25, 6.754034) lurk false, me (8178.597, 2.258528, 6.568733), wall 0.4 m behind
    barrow_goblin_tribe_8 cut try 4: hp 60.0 -> 60.0, he (8177.319, 2.5, 7.266016) lurk false, me (8178.315, 2.008284, 6.26708), wall 0.5 m behind
    barrow_goblin_tribe_8 cut try 5: hp 60.0 -> 46.1, he (8177.285, 2.5, 7.408857) lurk false, me (8178.186, 2.500089, 6.864503), wall 0.4 m behind
  no open side: []
  [PASS] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 9.7, "barrow_skeleton_2": 15.1, "barrow_skeleton_3": 10.2, "barrow_giant_spider_4": 21.6, "barrow_giant_spider_5": 14.6, "barrow_goblin_tribe_6": 21.6, "barrow_goblin_tribe_7": 13.9, "barrow_goblin_tribe_8": 13.9 }, 8 of them before a wall
SUMMARY: 5/6 PASS, 1 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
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
    stag_buck bolt try 3: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_buck bolt try 4: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.5, 114.0), me (168.0, 9.500196, 119.0), met {  }
    stag_yearling bolt try 1: hp 36.0 -> 6.8, state fleeing, he (148.0, 8.5, 122.0), me (149.9134, 9.000196, 126.6194), met { "position": (148.2026, 9.324933, 122.3088), "normal": (0.506635, 0.0, 0.862161), "collider": HitBody_stag_yearling:<StaticBody3D#1018746115461>, "damage": 29.2, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0386810302734, "shooter_id": 1001, "element": "fire", "dir": (-0.333063, -0.243954, -0.910799) }
  [FAIL] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 26.1, "bandit_cleaver": 23.8, "bandit_marksman": 28.7, "wolf_alpha": 38.0, "wolf_stalker": 37.9, "wolf_runner": 37.9, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.2 } UNHURT ["stag_hart", "stag_buck"]
    bandit_skirmisher cut try 1: hp 85.0 -> 73.0, state chase, he (-42.58075, 20.5, 164.1733), me (-42.26496, 20.50879, 165.9494), met {  }
    bandit_cleaver cut try 1: hp 130.0 -> 118.8, state chase, he (-35.76076, 20.5, 171.8546), me (-34.60836, 20.51495, 173.6129), met {  }
    bandit_marksman cut try 1: hp 60.0 -> 60.0, state chase, he (-48.0, 20.5, 176.4723), me (-48.0, 20.5002, 178.1835), met {  }
    bandit_marksman cut try 2: hp 60.0 -> 60.0, state chase, he (-48.00001, 20.5, 173.5949), me (-47.99983, 20.5094, 177.3181), met {  }
    bandit_marksman cut try 3: hp 60.0 -> 46.8, state recover, he (-48.01639, 20.5, 173.6394), me (-48.00001, 20.5002, 174.766), met {  }
    wolf_alpha cut try 1: hp 58.0 -> 30.3, state circle, he (110.3591, 7.0, 138.0169), me (110.2119, 7.008707, 139.5523), met {  }
    wolf_stalker cut try 1: hp 46.0 -> 46.0, state circle, he (105.4428, 6.25, 136.7131), me (105.5728, 6.25923, 140.5254), met {  }
    wolf_stalker cut try 2: hp 46.0 -> 46.0, state circle, he (108.1747, 6.75, 135.5103), me (105.8379, 6.351196, 137.6329), met {  }
    wolf_stalker cut try 3: hp 46.0 -> 18.3, state return, he (110.9003, 7.0, 138.1499), me (108.2485, 6.759237, 136.6725), met {  }
    wolf_runner cut try 1: hp 46.0 -> 28.2, state circle, he (107.3716, 6.25, 140.6497), me (105.1832, 6.188637, 141.9091), met {  }
    stag_hart cut try 1: hp 42.0 -> 42.0, state fleeing, he (150.0, 7.5, 64.41945), me (149.9805, 7.533916, 65.80742), met {  }
    stag_hart cut try 2: hp 42.0 -> 12.7, state fleeing, he (150.0, 7.5, 64.41945), me (149.9969, 7.541208, 65.55107), met {  }
    stag_buck cut try 1: hp 36.0 -> 0.0, state defeated, he (168.0, 8.75, 77.44946), me (168.0001, 8.759351, 78.58104), met {  }
    stag_yearling cut try 1: hp 36.0 -> 8.3, state fleeing, he (133.8951, 6.25, 87.95512), me (133.8952, 6.258468, 89.08681), met {  }
  [PASS] EF2 the cut takes health from every foe: { "bandit_skirmisher": 12.0, "bandit_cleaver": 11.2, "bandit_marksman": 13.2, "wolf_alpha": 27.7, "wolf_stalker": 27.7, "wolf_runner": 17.8, "stag_hart": 29.3, "stag_buck": 36.0, "stag_yearling": 27.7 }
  no open side: []
    bandit_skirmisher bolt try 1: hp 85.0 -> 85.0, state chase, he (-41.78691, 20.5, 165.7944), me (-38.87242, 20.5002, 168.4325), met { "position": (-42.15926, 21.62165, 165.1573), "normal": (0.690843, 0.0, 0.723005), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1012890866774>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0079765319824, "shooter_id": 1001, "element": "fire", "dir": (-0.68991, -0.05221, -0.72201) }
    bandit_skirmisher bolt try 2: hp 85.0 -> 85.0, state windup, he (-39.33584, 20.5, 168.2456), me (-38.25138, 20.5002, 169.3299), met { "position": (-43.73331, 20.5, 162.9154), "normal": (0.0, 1.0, 0.0), "collider": ValleyTerrainCollision:<StaticBody3D#943919729582>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0466156005859, "shooter_id": 1001, "element": "fire", "dir": (-0.621571, -0.170483, -0.764582) }
    bandit_skirmisher bolt try 3: hp 85.0 -> 85.0, state staggered, he (-39.33584, 20.5, 168.1255), me (-39.33584, 20.50021, 173.2456), met { "position": (-39.34525, 21.62288, 168.9054), "normal": (-0.026135, 0.0, 0.999658), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1012890866774>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0074768066406, "shooter_id": 1001, "element": "fire", "dir": (0.026099, -0.055431, -0.998121) }
    bandit_skirmisher bolt try 4: hp 85.0 -> 85.0, state staggered, he (-39.28613, 20.5, 167.8149), me (-39.33584, 20.50021, 173.1255), met { "position": (-39.34644, 21.62704, 168.5899), "normal": (-0.167531, 0.0, 0.985867), "collider": HitBody_bandit_skirmisher:<StaticBody3D#1012890866774>, "damage": 29.1, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0069389343262, "shooter_id": 1001, "element": "fire", "dir": (0.022786, -0.051627, -0.998406) }
  [PASS] EF3 planted: bandit_skirmisher, given his health back, is told apart
  [PASS] EF4 down in the barrow, 8 foes
    barrow_skeleton_1 bolt try 1: hp 64.0 -> 26.3, he (8175.158, 1.5, -2.097433) lurk false, me (8176.614, 1.5, -3.550729), wall 0.6 m behind
    barrow_skeleton_2 bolt try 1: hp 64.0 -> 26.3, he (8181.612, 1.5, -14.62749) lurk false, me (8180.129, 1.5, -13.75339), wall 2.5 m behind
    barrow_skeleton_3 bolt try 1: hp 64.0 -> 26.3, he (8177.218, 1.5, -12.47965) lurk false, me (8175.224, 1.5, -11.96074), wall 1.1 m behind
    barrow_giant_spider_4 bolt try 1: hp 90.0 -> 90.0, he (8192.562, 4.2, 12.9375) lurk true, me (8194.181, 2.5, 13.37677), wall 5.3 m behind
    barrow_giant_spider_4 bolt try 2: hp 90.0 -> 90.0, he (8192.562, 2.5, 12.9375) lurk false, me (8194.188, 2.5, 13.375), wall 5.3 m behind
    barrow_giant_spider_4 bolt try 3: hp 90.0 -> 90.0, he (8192.562, 2.5, 12.9375) lurk false, me (8194.351, 2.5, 13.41906), wall 5.3 m behind
    barrow_giant_spider_4 bolt try 4: hp 90.0 -> 90.0, he (8192.562, 2.5, 12.9375) lurk false, me (8194.351, 2.5, 13.41906), wall 5.3 m behind
    barrow_giant_spider_4 bolt try 5: hp 90.0 -> 34.4, he (8192.349, 2.5, 12.88643) lurk false, me (8194.321, 2.5, 13.41063), wall 5.3 m behind
    barrow_giant_spider_5 bolt try 1: hp 90.0 -> 90.0, he (8192.75, 4.2, 14.8125) lurk true, me (8192.766, 2.5, 13.12913), wall 4.0 m behind
    barrow_giant_spider_5 bolt try 2: hp 90.0 -> 90.0, he (8192.75, 4.2, 14.8125) lurk true, me (8192.896, 2.5, 13.21074), wall 4.0 m behind
    barrow_giant_spider_5 bolt try 3: hp 90.0 -> 90.0, he (8192.75, 4.2, 14.8125) lurk true, me (8192.896, 2.5, 13.21073), wall 4.0 m behind
    barrow_giant_spider_5 bolt try 4: hp 90.0 -> 90.0, he (8192.747, 2.5, 15.20246) lurk false, me (8192.81, 2.5, 13.1598), wall 4.0 m behind
    barrow_giant_spider_5 bolt try 5: hp 90.0 -> 90.0, he (8192.736, 2.5, 15.54062) lurk false, me (8192.822, 2.5, 13.54247), wall 3.6 m behind
    barrow_goblin_tribe_6 bolt try 1: hp 60.0 -> 30.9, he (8172.676, 2.5, 10.28753) lurk false, me (8174.334, 2.509437, 10.1094), wall 0.8 m behind
    barrow_goblin_tribe_7 bolt try 1: hp 60.0 -> 31.0, he (8182.039, 2.5, 19.32364) lurk false, me (8181.875, 2.5, 17.69622), wall 0.8 m behind
    barrow_goblin_tribe_8 bolt try 1: hp 60.0 -> 60.0, he (8186.687, 2.5, 14.58497) lurk false, me (8187.33, 2.5, 12.84883), wall 0.6 m behind
    barrow_goblin_tribe_8 bolt try 2: hp 60.0 -> 60.0, he (8186.409, 2.5, 14.61756) lurk false, me (8187.014, 2.5, 12.94479), wall 0.6 m behind
    barrow_goblin_tribe_8 bolt try 3: hp 60.0 -> 60.0, he (8185.902, 2.5, 14.17468) lurk false, me (8187.238, 2.5, 13.28336), wall 0.4 m behind
    barrow_goblin_tribe_8 bolt try 4: hp 60.0 -> 60.0, he (8186.732, 2.5, 14.619) lurk false, me (8186.282, 2.5, 12.59518), wall 0.5 m behind
    barrow_goblin_tribe_8 bolt try 5: hp 60.0 -> 60.0, he (8186.279, 2.5, 14.26067) lurk false, me (8187.188, 2.5, 13.0), wall 0.5 m behind
  no open side: []
  [FAIL] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 37.7, "barrow_skeleton_2": 37.7, "barrow_skeleton_3": 37.7, "barrow_giant_spider_4": 55.6, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.1, "barrow_goblin_tribe_7": 29.0, "barrow_goblin_tribe_8": 0.0 }, 5 of them before a wall UNHURT ["barrow_giant_spider_5", "barrow_goblin_tribe_8"]
    barrow_skeleton_1 cut try 1: hp 64.0 -> 64.0, he (8187.902, 2.5, 12.93597) lurk false, me (8189.852, 2.5, 13.14886), wall 2.2 m behind
    barrow_skeleton_1 cut try 2: hp 64.0 -> 64.0, he (8187.538, 2.5, 12.61993) lurk false, me (8188.482, 2.5, 13.81789), wall 1.3 m behind
    barrow_skeleton_1 cut try 3: hp 64.0 -> 64.0, he (8187.539, 2.5, 12.6291) lurk false, me (8188.014, 2.5, 13.91108), wall 0.8 m behind
    barrow_skeleton_1 cut try 4: hp 64.0 -> 64.0, he (8186.471, 2.5, 12.36484) lurk false, me (8187.664, 2.5, 13.20733), wall 0.8 m behind
    barrow_skeleton_1 cut try 5: hp 64.0 -> 64.0, he (8186.399, 2.5, 12.35587) lurk false, me (8187.371, 2.5, 13.24338), wall 0.4 m behind
    barrow_skeleton_2 cut try 1: hp 64.0 -> 48.9, he (8188.244, 2.5, 11.25415) lurk false, me (8189.424, 2.5, 11.25034), wall 0.8 m behind
    barrow_skeleton_3 cut try 1: hp 64.0 -> 64.0, he (8189.011, 2.5, 13.08304) lurk false, me (8189.72, 2.508959, 13.84897), wall 2.5 m behind
    barrow_skeleton_3 cut try 2: hp 64.0 -> 43.5, he (8188.591, 2.5, 12.28753) lurk false, me (8189.806, 2.5, 13.81282), wall 2.2 m behind
    barrow_giant_spider_4 cut try 1: hp 90.0 -> 90.0, he (8186.433, 2.5, 14.65482) lurk false, me (8187.158, 2.5, 13.74905), wall 0.4 m behind
    barrow_giant_spider_4 cut try 2: hp 90.0 -> 68.4, he (8186.406, 2.5, 14.65566) lurk false, me (8187.048, 2.508382, 13.96974), wall 0.4 m behind
    barrow_giant_spider_5 cut try 1: hp 90.0 -> 76.1, he (8188.394, 2.5, 15.35633) lurk false, me (8189.145, 2.509116, 15.66185), wall 0.9 m behind
    barrow_goblin_tribe_6 cut try 1: hp 60.0 -> 60.0, he (8186.427, 2.5, 14.52962) lurk false, me (8186.802, 2.5, 12.91388), wall 1.3 m behind
    barrow_goblin_tribe_6 cut try 2: hp 60.0 -> 60.0, he (8185.736, 2.5, 14.19757) lurk false, me (8187.034, 2.5, 13.52142), wall 0.5 m behind
    barrow_goblin_tribe_6 cut try 3: hp 60.0 -> 60.0, he (8185.041, 2.5, 14.39833) lurk false, me (8185.849, 2.508999, 13.07354), wall 0.5 m behind
    barrow_goblin_tribe_6 cut try 4: hp 60.0 -> 60.0, he (8185.15, 2.5, 12.54875) lurk false, me (8184.453, 2.509436, 13.93474), wall 0.6 m behind
    barrow_goblin_tribe_6 cut try 5: hp 60.0 -> 46.1, he (8184.984, 2.5, 12.29732) lurk false, me (8184.265, 2.508455, 13.0484), wall 0.4 m behind
    barrow_goblin_tribe_7 cut try 1: hp 60.0 -> 45.4, he (8185.491, 2.5, 14.13807) lurk false, me (8186.745, 2.5, 13.77526), wall 0.7 m behind
    barrow_goblin_tribe_8 cut try 1: hp 60.0 -> 38.4, he (8186.435, 2.5, 12.38634) lurk false, me (8186.822, 2.5, 13.12192), wall 0.4 m behind
  no open side: []
  [FAIL] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 0.0, "barrow_skeleton_2": 15.1, "barrow_skeleton_3": 20.5, "barrow_giant_spider_4": 21.6, "barrow_giant_spider_5": 13.9, "barrow_goblin_tribe_6": 13.9, "barrow_goblin_tribe_7": 14.6, "barrow_goblin_tribe_8": 21.6 }, 7 of them before a wall UNHURT ["barrow_skeleton_1"]
SUMMARY: 3/6 PASS, 3 FAIL
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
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
| every_foe_PARENT | **FAIL** (exit 1) | 162 | 2.4 |  |
| every_foe_REPAIRED | **FAIL** (exit 1) | 138 | 2.4 |  |
| measure_flora_shots | PASS | 60 | 2.3 |  |
| test_overhaul_p6b_live_combat | PASS | 86 | 4.7 |  |
| test_projectile_aim | PASS | 4 | 0.3 |  |
| test_ws8b_ranged_spells | PASS | 24 | 0.7 |  |
| test_yard_lessons_near | PASS | 275 | 2.4 |  |

```
every_foe_PARENT
  [FAIL] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 26.1, "bandit_cleaver": 23.8, "bandit_marksman": 28.7, "wolf_alpha": 38.0, "wolf_stalker": 37.9, "wolf_runner": 37.9, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.2 } UNHURT ["stag_hart", "stag_buck"]
  [FAIL] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 37.7, "barrow_skeleton_2": 37.7, "barrow_skeleton_3": 37.7, "barrow_giant_spider_4": 55.6, "barrow_giant_spider_5": 0.0, "barrow_goblin_tribe_6": 29.1, "barrow_goblin_tribe_7": 29.0, "barrow_goblin_tribe_8": 0.0 }, 5 of them before a wall UNHURT ["barrow_giant_spider_5", "barrow_goblin_tribe_8"]
  [FAIL] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 0.0, "barrow_skeleton_2": 15.1, "barrow_skeleton_3": 20.5, "barrow_giant_spider_4": 21.6, "barrow_giant_spider_5": 13.9, "barrow_goblin_tribe_6": 13.9, "barrow_goblin_tribe_7": 14.6, "barrow_goblin_tribe_8": 21.6 }, 7 of them before a wall UNHURT ["barrow_skeleton_1"]
every_foe_REPAIRED
  [FAIL] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 26.2, "bandit_cleaver": 24.1, "bandit_marksman": 27.2, "wolf_alpha": 37.9, "wolf_stalker": 37.9, "wolf_runner": 37.6, "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 29.1 } UNHURT ["stag_hart", "stag_buck"]
```
