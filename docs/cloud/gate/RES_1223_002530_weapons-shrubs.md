# Result 1223_002530_weapons-shrubs (part, 00:33 UTC)
- branch: claude/fix-bare-foes @ 2bfa65bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 4 pass, 1 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 3 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

test_shots_and_shrubs, every line:
```
  [PASS] SP1 hazel: its box stands in the way (true), arrow true and bolt true strike the foe behind, the crosshair is on him true, the assist's line is free true
  [PASS] SP1 hawthorn: its box stands in the way (true), arrow true and bolt true strike the foe behind, the crosshair is on him true, the assist's line is free true
  [PASS] SP1 holly: its box stands in the way (true), arrow true and bolt true strike the foe behind, the crosshair is on him true, the assist's line is free true
  [PASS] SP1 briar: its box stands in the way (true), arrow true and bolt true strike the foe behind, the crosshair is on him true, the assist's line is free true
  [PASS] SP1 oak_young: its box stands in the way (true), arrow true and bolt true strike the foe behind, the crosshair is on him true, the assist's line is free true
  [PASS] SP1 thicket: its box stands in the way (true), arrow true and bolt true strike the foe behind, the crosshair is on him true, the assist's line is free true
  [PASS] SP2 planted, without the mark, hazel: it stops arrow true, bolt true, crosshair true and the assist's line true
  [PASS] SP2 planted, without the mark, hawthorn: it stops arrow true, bolt true, crosshair true and the assist's line true
  [PASS] SP2 planted, without the mark, holly: it stops arrow true, bolt true, crosshair true and the assist's line true
  [PASS] SP2 planted, without the mark, briar: it stops arrow true, bolt true, crosshair true and the assist's line true
  [PASS] SP2 planted, without the mark, oak_young: it stops arrow true, bolt true, crosshair true and the assist's line true
  [PASS] SP2 planted, without the mark, thicket: it stops arrow true, bolt true, crosshair true and the assist's line true
  [PASS] SP3 the trunk of oak_old: it stops arrow true, bolt true, crosshair true and the assist's line true
  [PASS] SP3 the trunk of pine_a: it stops arrow true, bolt true, crosshair true and the assist's line true
  [PASS] SP3 the trunk of birch_a: it stops arrow true, bolt true, crosshair true and the assist's line true
  [PASS] SP5 wood inside a marked box stops the arrow (true) and the crosshair (true); beside the wood the arrow goes on to the foe (true)
  [PASS] SP4 of the plants that stand in the valley the shrubs alone are marked; wrongly: {  }; shrubs marked: ["hazel 360", "hawthorn 240", "holly 160", "briar 36", "oak_young 261", "thicket 147"]
  [PASS] SP4 a shot goes through those that stand there, walking meets them: { "hazel": true, "holly": true, "hawthorn": true, "thicket": true, "briar": true, "oak_young": true }
SUMMARY: 18/18 PASS, 0 FAIL
```

test_every_foe_hurts, EF_STAGS=1: hart and buck, up to EF1:
```
foes: ["stag_hart", "stag_buck", "stag_yearling"]
      a bolt left true, touch wanted false, crosshair on Flora_3_2:<StaticBody3D#991600579143> at (150.4706, 8.570265, 100.1563)
    stag_hart bolt try 1: hp 42.0 -> 42.0, state fleeing, he (150.0, 6.5, 87.5696), me (150.0, 7.500195, 103.0), met { "position": (150.4706, 8.570263, 100.1563), "normal": (0.029816, 0.0, 0.999555), "collider": Flora_3_2:<StaticBody3D#991600579143>, "damage": 27.7, "armor_pierce": 0.3, "impact_material": "stone", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0110206604004, "shooter_id": 1001, "element": "fire", "dir": (0.233464, -0.111668, -0.965932) }
      a bolt left false, touch wanted true, crosshair on Flora_3_2:<StaticBody3D#991600579143> at (168.0, 10.31015, 108.9124)
    stag_buck bolt try 1: hp 36.0 -> 36.0, state fleeing, he (168.0, 9.25, 105.2446), me (168.0, 9.500196, 119.0), met {  }
      a bolt left true, touch wanted false, crosshair on HitBody_stag_buck:<StaticBody3D#1021984118225> at (167.0578, 9.784315, 102.8551)
    stag_buck bolt try 2: hp 36.0 -> 7.0, state staggered, he (164.5254, 8.75, 97.63962), me (169.9134, 9.500196, 109.864), met { "position": (166.4203, 9.51746, 101.2469), "normal": (0.503116, -0.17508, 0.846299), "collider": HitBody_stag_buck:<StaticBody3D#1021984118225>, "damage": 29.0, "armor_pierce": 0.3, "impact_material": "flesh", "is_headshot": false, "variant": "spell_bolt", "speed_mps": 34.0476989746094, "shooter_id": 1001, "element": "fire", "dir": (-0.364122, -0.153647, -0.91859) }
  [FAIL] EF1 the bolt takes health from every foe: { "stag_buck": 29.0, "stag_yearling": 29.1 }
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| STAGS_test_every_foe_hurts | **FAIL** (exit 1) | 108 | 2.4 |  |
| test_every_foe_hurts | PASS | 103 | 2.4 |  |
| test_projectile_aim | PASS | 4 | 0.3 |  |
| test_shots_and_shrubs | PASS | 59 | 2.3 |  |
| test_ws8b_ranged_spells | PASS | 22 | 0.7 |  |

```
STAGS_test_every_foe_hurts
  [FAIL] EF1 the bolt takes health from every foe: { "stag_buck": 29.0, "stag_yearling": 29.1 }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
```

To come: test_bare_foes_aim, test_overhaul_p6b_live_combat, test_shots_fly_through, test_throwing, test_yard_lessons_near
