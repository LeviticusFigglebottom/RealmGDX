# Result 1223_185811_key-looks (complete, by GT6)
- branch: claude/prod-key-looks @ d35dcb30; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **12 pass, 5 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 27

**test_key_by_the_look (new): 4 of 6.**
- **KL1: 1637 of 1672 places are right, 35 wrong.** The test prints twelve of them, and all twelve are one corner: the player's home chest and the Flagon's door beside each other. Before the chest the door takes the key six times, also when the door is 143 to 151 degrees behind his look; before the door it is Marta (3), nobody (2) and the chest (1).
- **KL3 is red by the test's own loot, not by the rule:** it hands `_spawn_loot_drop` a drop without an `id`, and valley_combat_encounters.gd:3371 reads `id` (the one SCRIPT ERROR of the run). So nothing lies there: the drop comes back `{}`, and "looked at, they have it" cannot be. The KL3 row before it is green only because there was nothing at his elbow. Give the drop an `id`.

**test_n_needs_e2e 15 of 16: NE07, "a room at the Flagon: the night passes"; no time passed at all (tick 2876220 before and after, 9 in the morning).** **Green on the trunk 5db69a54.** **It is not this branch's: red in the same way on aaf29368, where the branch left the trunk, and green on 5db69a54. Merging the trunk mends it.**

**test_grounded_props 53 of 58:** wandering_minstrel and flagon_kitchen find no place: the known fault of the natural slopes, mended on the trunk since (5db69a54 is green, run here). **test_n_land_e2e 44 of 45, PEN:** three eggs are laid, and "collect" stands on the card shut off.
**Superseded at 19:45 UTC by 1223_194320_key-looks-b (b86fa50b, with the trunk 5db69a54 in it);** what had not begun is dropped, these reds run again there.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_key_by_the_look | d35dcb30 | **FAIL** rc=1 | 165 | 3.2 | 1 |
| test_valley_interact_pick | d35dcb30 | pass | 74 | 3.1 | 0 |
| test_key_as_told | d35dcb30 | pass | 108 | 3.1 | 0 |
| test_interact_pick | d35dcb30 | pass | 2 | 0.0 | 0 |
| test_ws3_valley_talk_live | d35dcb30 | pass | 82 | 3.1 | 0 |
| test_talk_face_valley | d35dcb30 | pass | 84 | 3.2 | 0 |
| test_orientation_live | d35dcb30 | pass | 239 | 4.5 | 0 |
| test_flagon_door | d35dcb30 | pass | 94 | 4.0 | 0 |
| test_martas_room | d35dcb30 | pass | 98 | 4.4 | 0 |
| test_items_valley_live | d35dcb30 | pass | 120 | 3.4 | 0 |
| test_n_needs_e2e | d35dcb30 | **FAIL** rc=1 | 179 | 3.4 | 0 |
| test_n_family_e2e | d35dcb30 | pass | 337 | 3.7 | 0 |
| test_n_land_e2e | d35dcb30 | **FAIL** rc=1 | 163 | 3.4 | 0 |
| test_grounded_props | d35dcb30 | **FAIL** rc=5 | 88 | 3.0 | 0 |
| test_n_needs_e2e (trunk_5db69a54) | 5db69a54 | pass | 175 | 3.4 | 0 |
| test_n_needs_e2e (where_it_branched_off) | aaf29368 | **FAIL** rc=1 | 183 | 3.4 | 0 |
| test_grounded_props (trunk_5db69a54) | 5db69a54 | pass | 66 | 3.3 | 0 |

**test_key_by_the_look** @ d35dcb30 (rc=1, 165 s)
```
CHECK FAIL KL1 the key is for what he looks at (72 things, 1672 places) 35 wrong ["home_chest from 45, 1.1 m: door:flagon, 1.78 m, 84 degrees", "home_chest from 45, 1.4 m: door:flagon, 1.83 m, 75 degrees", "home_chest from 90, 0.8 m: door:flagon, 1.25 m, 151 degrees", "home_chest from 90, 1.1 m: door:flagon, 1.00 m, 143 degrees", "home_chest from 90, 1.4 m: door:flagon, 0.78 m, 130 degrees", "home_chest from 135, 1.4 m: door:flagon, 0.99 m, 112 degrees", "door:flagon from 90, 1.1 m: nothing, 0.00 m, 0 degrees", "door:flagon from 90, 1.4 m: talk:marta_quillfeather, 2.25 m, 66 degrees", "door:fl
SCRIPT ERROR: Invalid access to property or key 'id' on a base object of type 'Dictionary'.
CHECK FAIL KL3 looked at, they have it [{ "id": "talk:garren_pike", "kind": "talk", "key": "garren_pike", "name": "Garren Pike", "pos": (0.0, 2.881944, 30.0), "reach": 2.8, "fixed": false, "distance_m": 1.20000076293945, "angle_deg": 90.0, "score": 89.2000045776367 }, {  }]
TEST key_by_the_look FAIL (6 checks, 2 failed)
```

**test_n_needs_e2e** @ d35dcb30 (rc=1, 179 s)
```
  [FAIL] [NE07] a room at the Flagon: the night passes and you wake rested -- fatigue 37.5->37.5 tick 2876220->2876220 (minute 540)
```

**test_n_land_e2e** @ d35dcb30 (rc=1, 163 s)
```
  [FAIL] PEN :: the fed hen has laid: the eggs are collected into the goods -- eggs=3 not offered: collect (offered: buy:hen,buy:goat,collect(off),leave)
```

**test_grounded_props** @ d35dcb30 (rc=5, 88 s)
```
  [FAIL] GROUND :: all 10 props are placed — placed=["sparring_ring", "guild_strongbox", "war_council_table", "hunters_trailhead", "herbalist_glade", "hunters_blind", "road_patrol", "wise_bench"]
  [FAIL] GROUND :: wandering_minstrel placed
  [FAIL] GROUND :: flagon_kitchen placed
  [FAIL] OPEN :: every mechanic opens from its own prop — 8/10
  [FAIL] DRAW :: 10 props = 10 meshes, 10 surfaces, no shadow casters (10 draw calls in all) — meshes=8 surfaces=8 shadows=0
SUMMARY 53/58
```

**test_n_needs_e2e (where_it_branched_off)** @ aaf29368 (rc=1, 183 s)
```
  [FAIL] [NE07] a room at the Flagon: the night passes and you wake rested -- fatigue 37.5->37.5 tick 2876220->2876220 (minute 540)
```
