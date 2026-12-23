# Result 1223_002530_weapons-shrubs (final)
- branch: claude/fix-bare-foes @ 2bfa65bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 9 pass, 1 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 7 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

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

test_shots_fly_through, every line:
```
region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 13 buildings, imperial, temperate_meadow
     deadfall [[(-0.063259, 0.375, -0.00218), (3.026218, 1.25, 1.444264), true], [(-1.463184, 0.2388, 0.0), (0.226368, 0.4776, 0.6), false], [(-0.675, 0.1968, 0.0), (1.35, 0.3936, 0.432), false], [(0.675, 0.1752, 0.0), (1.35, 0.3504, 0.3456), false]]
ok   deadfall: 88 of 934 lines its wood stops meet nothing drawn (2242 of 3240 with the box a walker meets); its 3 boxes of wood lie inside that one: true
     apple_wild [[(-0.063568, 0.975, -0.065019), (0.313312, 1.95, 0.312854), true], [(0.006563, 3.6, -0.075361), (3.092907, 0.3, 3.078353), true], [(0.079486, 4.0, -0.064533), (1.44463, 0.5, 1.396337), true], [(-0.007012, 0.35, -0.017583), (0.2002, 0.7, 0.217982), false], [(-0.001907, 0.825, -0.01012), (0.189989, 0.25, 0.203056), false], [(-0.001941, 1.075, -0.003343), (0.190059, 0.25, 0.189502), false], [(-0.004462, 1.325, -0.002724), (0.192644, 0.25, 0.184826), false], [(-0.006794, 1.575, -0.007493), (0.184939, 0.25, 0.176192), false], [(-0.006794, 1.825, -0.007493), (0.184939, 0.25, 0.176192), false]]
ok   apple_wild: 54 of 288 lines its wood stops meet nothing drawn (222 of 456 with the box a walker meets); its 6 boxes of wood lie inside that one: true
ok   the valley: 20102 boxes, 0 shrubs that stop a shot, 0 others that let it through, 0 of no kind
ok   the country: 117 bodies, 45 of shrubs, 2473 boxes, 0 shrubs that stop a shot, 0 others that let it through, 0 of no kind
ok   the check sees shrubs without the mark (495) and trunks with it (1978)
ok   layer 1 still meets the shrubs: 40 of 40
SHOTS FLY THROUGH PASS, 0 fails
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
| test_bare_foes_aim | PASS | 191 | 2.4 |  |
| test_every_foe_hurts | PASS | 103 | 2.4 |  |
| test_overhaul_p6b_live_combat | PASS | 102 | 4.8 |  |
| test_projectile_aim | PASS | 4 | 0.3 |  |
| test_shots_and_shrubs | PASS | 59 | 2.3 |  |
| test_shots_fly_through | PASS | 288 | 2.2 |  |
| test_throwing | PASS | 78 | 2.3 |  |
| test_ws8b_ranged_spells | PASS | 22 | 0.7 |  |
| test_yard_lessons_near | PASS | 277 | 2.4 |  |

```
STAGS_test_every_foe_hurts
  [FAIL] EF1 the bolt takes health from every foe: { "stag_buck": 29.0, "stag_yearling": 29.1 }
  [FAIL] EF2 the cut takes health from every foe: { "stag_hart": 0.0, "stag_buck": 0.0, "stag_yearling": 0.0 } UNHURT ["stag_hart", "stag_buck", "stag_yearling"]
```
