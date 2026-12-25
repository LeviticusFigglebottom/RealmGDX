# Result 1224_233500_switch-sk_gt8 (final, 03:42 UTC, by GT8)
- branch: claude/pc-country-on@4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_sk_balance (REALM_REGION=0) | **FAIL** | 1 | 140 | 0 | 0 |
| test_sk_finesse (REALM_REGION=0) | **FAIL** | 1 | 232 | 0 | 2 |
| test_sk_magic_marks (REALM_REGION=0) | **FAIL** | 1 | 216 | 0 | 1 |
| test_sk_acts_keys | PASS | 0 | 73 | 0 | 0 |
| test_sk_acts_rules | PASS | 0 | 35 | 0 | 1 |
| test_sk_balance | **FAIL** | 1 | 154 | 0 | 0 |
| test_sk_bars | PASS | 0 | 145 | 0 | 1 |
| test_sk_finesse | **FAIL** | 1 | 263 | 0 | 2 |
| test_sk_grit | PASS | 0 | 160 | 0 | 2 |
| test_sk_lore | PASS | 0 | 229 | 0 | 2 |
| test_sk_lore_keys | PASS | 0 | 31 | 0 | 0 |
| test_sk_magic_bodies | PASS | 0 | 236 | 0 | 1 |
| test_sk_magic_bodies_keys | PASS | 0 | 60 | 0 | 0 |
| test_sk_magic_core | PASS | 0 | 289 | 0 | 1 |
| test_sk_magic_foes | PASS | 0 | 334 | 0 | 1 |
| test_sk_magic_foes_keys | PASS | 0 | 54 | 0 | 0 |
| test_sk_magic_law | PASS | 0 | 291 | 0 | 1 |
| test_sk_magic_marks | **FAIL** | 1 | 248 | 0 | 1 |
| test_sk_magic_places | PASS | 0 | 189 | 0 | 1 |
| test_sk_magic_rain | PASS | 0 | 150 | 0 | 1 |
| test_sk_magic_seat | PASS | 0 | 261 | 0 | 1 |
| test_sk_magic_town | PASS | 0 | 347 | 0 | 1 |
| test_sk_might | PASS | 0 | 181 | 0 | 2 |
| test_sk_might_keys | PASS | 0 | 39 | 0 | 0 |
| test_sk_points | PASS | 0 | 151 | 0 | 1 |
| test_sk_presence | PASS | 0 | 173 | 0 | 2 |
| test_sk_reach_player | PASS | 0 | 163 | 0 | 2 |
| test_sk_river | PASS | 0 | 269 | 0 | 1 |
| test_sk_river_keys | PASS | 0 | 39 | 0 | 0 |
| test_sk_trees_live | PASS | 0 | 170 | 0 | 2 |
| test_sk_wits | PASS | 0 | 529 | 0 | 2 |

**test_sk_balance (REALM_REGION=0)** (rc=1, 140 s)
```
FAIL BL4 three at once, and a day of fights, are the fighter's ground  [three: 13 s against 29 s, the casters' Will at the end -0.44 of the pool; a day: blood 38 against 31]
FAIL BL5 neither is better over the same fights  [blood lost a fight: fighters 26, casters 12; won 100% and 100%]
FAIL BL6 no school is always right and none is useless  [first at each: { "one": "stone", "mail": "tide", "bones": "flame", "three": "storm" }; too slow: ["storm one 20 s"]]
```

**test_sk_finesse (REALM_REGION=0)** (rc=1, 232 s)
```
FAIL FIN2 an arrow loosed with the attack key strikes the post and raises the bow (weapon_hit:ranged)  [xp 0.0 -> 0.0 use short shot none]
FAIL FIN3 mounted with the interact key, forward and sprint held: the metres ridden raise riding (riding:ride)  [saddled=true mounted=false ridden 0.0 -> 0.0 m, top 0.00 m/s, xp 449.00 -> 449.00]
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast '']
FAIL FIN6 E at the Flagon (where its prompt says Rest) and a night: the choice card opens; its buttons choose ten finesse perks; 'decide later' closes it  [rested=false opened=false card { "pressed": [], "others": [], "missed": ["short_1b", "short_2b", "short_3b", "short_4b", "ranged_1b", "ranged_2b", "ranged_3b", "ranged_4a", "riding_1a", "riding_2a"] } chosen=["blade_1a", "smithing_1a"]]
FAIL FIN5 planted fault (no perk): a dagger stab 75 degrees off the post's back is a plain blow; the arrow's speed, damage at its draw and head shot are the table's  [front 14.6 side 15.4 backstab=false; arrow draw 1.00 speed 0.00 dmg 0.0 ap 0.00 head x0.00]
FAIL FIN8 Flat Shot, Snap Shot, War Bow, Eye for the Head: the arrow is faster, bites at a short draw, carries the bow's pierce and lands a x1.875 head shot  [bow base 0.0 -> 0.0; draw 1.00 speed 0.00 dmg 0.0 ap 0.00 -> 0.00 (felt +0.00) head x0.000 head dmg 0.0]
FAIL FIN7 Light Hands, From the Flank, Deep Cut: the dagger costs 15% less; 75 degrees off his back is now a stab in the back at x2.6  [stamina mult 0.999 -> 1.000 (want 0.850) spent 9.98 -> 0.00; front 14.6 -> 15.4; 75 deg 15.4 -> 15.4 (x0.95 against the front) backstab=false]
FAIL FIN9 Far Whistle: from 232 m she hears and sets off toward him; Long Stride: ridden she runs at x1.12; Easy on Her (1b, not chosen) leaves her wind x1.0; off the saddle x1.0  [called=false arrived=false in 0.0 s; rider_speed 1.00 drain 1.00; top 0.00 -> 0.00 m/s]
FAIL FIN10 quick save and quick load keep every finesse choice and its numbers  [{ "short.backstab_arc_deg": 0.0, "ranged.arrow_speed_mult": 1.0, "riding.call_radius_mult": 1.0 } -> { "short.backstab_arc_deg": 0.0, "ranged.arrow_speed_mult": 1.0, "riding.call_radius_mult": 1.0 }]
SK FINESSE: 3/12 passed
```

**test_sk_magic_marks (REALM_REGION=0)** (rc=1, 216 s)
```
FAIL MK11 a rotted hand is spoken of and trusted less, a light on him moves the devout  [by the interact key: . 360 greetings: 0 speak of a clean hand, 57 of a grey one, 16 of the light; charm in all -169, rotted -529, lit -117]
(tail)
PASS MK9 the marks go down into the barrow and grow there, and come up again  [below true, (0.4, 0.0, 0.0, 0.0) -> (0.7, 0.0, 0.0, 0.0) -> (0.7, 0.0, 0.0, 0.0), up true '[@interact] Go down into Hollowbone Barrow']
PASS MK10 the mill pond takes the soot off his hands and leaves the scar  [(0.7, 0.0, 0.0, 0.0) -> (0.0, 0.0, 0.0, 0.0), in the water true]
PASS MK13 a written fire counts once, a vigil as six blessings  [written true, no matter here, matter false, fires +1, vigil +6]
FAIL MK11 a rotted hand is spoken of and trusted less, a light on him moves the devout  [by the interact key: . 360 greetings: 0 speak of a clean hand, 57 of a grey one, 16 of the light; charm in all -169, rotted -529, lit -117]
PASS MK12 another person, in another seat or another journey, has none of it  [0 0]
sk_magic_marks: 15 checks, 1 failed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_sk_acts_keys** (rc=0, 73 s)
```
SK acts keys: 9/9 checks passed
```

**test_sk_acts_rules** (rc=0, 35 s)
```
SK acts rules: 12/12 checks passed
```

**test_sk_balance** (rc=1, 154 s)
```
FAIL BL4 three at once, and a day of fights, are the fighter's ground  [three: 13 s against 29 s, the casters' Will at the end -0.44 of the pool; a day: blood 38 against 31]
FAIL BL5 neither is better over the same fights  [blood lost a fight: fighters 26, casters 12; won 100% and 100%]
FAIL BL6 no school is always right and none is useless  [first at each: { "one": "stone", "mail": "tide", "bones": "flame", "three": "storm" }; too slow: ["storm one 20 s"]]
```

**test_sk_bars** (rc=0, 145 s)
```
```

**test_sk_finesse** (rc=1, 263 s)
```
FAIL FIN2 an arrow loosed with the attack key strikes the post and raises the bow (weapon_hit:ranged)  [xp 0.0 -> 0.0 use short shot none]
FAIL FIN3 mounted with the interact key, forward and sprint held: the metres ridden raise riding (riding:ride)  [saddled=true mounted=false ridden 0.0 -> 0.0 m, top 0.00 m/s, xp 449.00 -> 449.00]
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast '']
FAIL FIN6 E at the Flagon (where its prompt says Rest) and a night: the choice card opens; its buttons choose ten finesse perks; 'decide later' closes it  [rested=false opened=false card { "pressed": [], "others": [], "missed": ["short_1b", "short_2b", "short_3b", "short_4b", "ranged_1b", "ranged_2b", "ranged_3b", "ranged_4a", "riding_1a", "riding_2a"] } chosen=["blade_1a", "smithing_1a"]]
FAIL FIN5 planted fault (no perk): a dagger stab 75 degrees off the post's back is a plain blow; the arrow's speed, damage at its draw and head shot are the table's  [front 14.6 side 15.4 backstab=false; arrow draw 1.00 speed 0.00 dmg 0.0 ap 0.00 head x0.00]
FAIL FIN8 Flat Shot, Snap Shot, War Bow, Eye for the Head: the arrow is faster, bites at a short draw, carries the bow's pierce and lands a x1.875 head shot  [bow base 0.0 -> 0.0; draw 1.00 speed 0.00 dmg 0.0 ap 0.00 -> 0.00 (felt +0.00) head x0.000 head dmg 0.0]
FAIL FIN7 Light Hands, From the Flank, Deep Cut: the dagger costs 15% less; 75 degrees off his back is now a stab in the back at x2.6  [stamina mult 0.999 -> 1.000 (want 0.850) spent 9.98 -> 0.00; front 14.6 -> 15.4; 75 deg 15.4 -> 15.4 (x0.95 against the front) backstab=false]
FAIL FIN9 Far Whistle: from 232 m she hears and sets off toward him; Long Stride: ridden she runs at x1.12; Easy on Her (1b, not chosen) leaves her wind x1.0; off the saddle x1.0  [called=false arrived=false in 0.0 s; rider_speed 1.00 drain 1.00; top 0.00 -> 0.00 m/s]
FAIL FIN10 quick save and quick load keep every finesse choice and its numbers  [{ "short.backstab_arc_deg": 0.0, "ranged.arrow_speed_mult": 1.0, "riding.call_radius_mult": 1.0 } -> { "short.backstab_arc_deg": 0.0, "ranged.arrow_speed_mult": 1.0, "riding.call_radius_mult": 1.0 }]
SK FINESSE: 3/12 passed
```

**test_sk_grit** (rc=0, 160 s)
```
SK GRIT: 12/12 passed
```

**test_sk_lore** (rc=0, 229 s)
```
SK LORE: 13/13 passed
```

**test_sk_lore_keys** (rc=0, 31 s)
```
SK lore keys: 16/16 checks passed
```

**test_sk_magic_bodies** (rc=0, 236 s)
```
```

**test_sk_magic_bodies_keys** (rc=0, 60 s)
```
```

**test_sk_magic_core** (rc=0, 289 s)
```
```

**test_sk_magic_foes** (rc=0, 334 s)
```
```

**test_sk_magic_foes_keys** (rc=0, 54 s)
```
```

**test_sk_magic_law** (rc=0, 291 s)
```
```

**test_sk_magic_marks** (rc=1, 248 s)
```
FAIL MK11 a rotted hand is spoken of and trusted less, a light on him moves the devout  [by the interact key: . 360 greetings: 0 speak of a clean hand, 53 of a grey one, 16 of the light; charm in all -174, rotted -534, lit -122]
(tail)
PASS MK9 the marks go down into the barrow and grow there, and come up again  [below true, (0.4, 0.0, 0.0, 0.0) -> (0.7, 0.0, 0.0, 0.0) -> (0.7, 0.0, 0.0, 0.0), up true '[@interact] Go down into Hollowbone Barrow']
PASS MK10 the mill pond takes the soot off his hands and leaves the scar  [(0.7, 0.0, 0.0, 0.0) -> (0.0, 0.0, 0.0, 0.0), in the water true]
PASS MK13 a written fire counts once, a vigil as six blessings  [written true, no matter here, matter false, fires +1, vigil +6]
FAIL MK11 a rotted hand is spoken of and trusted less, a light on him moves the devout  [by the interact key: . 360 greetings: 0 speak of a clean hand, 53 of a grey one, 16 of the light; charm in all -174, rotted -534, lit -122]
PASS MK12 another person, in another seat or another journey, has none of it  [0 0]
sk_magic_marks: 15 checks, 1 failed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_sk_magic_places** (rc=0, 189 s)
```
```

**test_sk_magic_rain** (rc=0, 150 s)
```
```

**test_sk_magic_seat** (rc=0, 261 s)
```
```

**test_sk_magic_town** (rc=0, 347 s)
```
```

**test_sk_might** (rc=0, 181 s)
```
SK might: 11/11 passed
```

**test_sk_might_keys** (rc=0, 39 s)
```
SK might keys: 12/12 checks passed
```

**test_sk_points** (rc=0, 151 s)
```
```

**test_sk_presence** (rc=0, 173 s)
```
SK PRESENCE: 15/15 passed
```

**test_sk_reach_player** (rc=0, 163 s)
```
SK reach (player): 8/8 checks passed
```

**test_sk_river** (rc=0, 269 s)
```
```

**test_sk_river_keys** (rc=0, 39 s)
```
```

**test_sk_trees_live** (rc=0, 170 s)
```
SK trees live: 11/11 checks passed
```

**test_sk_wits** (rc=0, 529 s)
```
SK WITS: 13/13 passed
```

**Taken by GT8 on claude/pc-country-on 4d04747b: test_sk_acts, test_sk_acts_keys, test_sk_acts_rules, test_sk_balance, test_sk_bars, test_sk_finesse, test_sk_grit, test_sk_lore, test_sk_lore_keys, test_sk_magic_bodies, test_sk_magic_bodies_keys, test_sk_magic_core, test_sk_magic_foes, test_sk_magic_foes_keys, test_sk_magic_law.** What is not named here is free.

test_sk_acts: not run here, GT3 has it on the same commit (1225_002007_actson).

**GT8 has this whole list, 00:31 UTC: also test_sk_magic_marks, test_sk_magic_places, test_sk_magic_rain, test_sk_magic_seat, test_sk_magic_town, test_sk_might, test_sk_might_keys, test_sk_points, test_sk_presence, test_sk_reach_player, test_sk_river, test_sk_river_keys, test_sk_trees_live, test_sk_wits.**
<!-- whose -->

| red suite | whose | rows |
|---|---|---|
| test_sk_balance | the tree's own: the same rows red with REALM_REGION=0 | FAIL BL4 three at once, and a day of fights, are the fighter's ground  [three: 13 s against 29 s, the casters' Will at the end -0.44 of the pool; a day: blood 38 against 31]<br>FAIL BL5 neither is better over the same fights  [blood lost a fight: fighters 26, casters 12; won 100% and 100%]<br>FAIL BL6 no school is always right and none is useless  [first at each: { "one": "stone", "mail": "tide", "bones": "flame", "three": "storm" }; too slow: ["storm one 20 s"]] |
| test_sk_finesse | the tree's own: the same rows red with REALM_REGION=0 | FAIL FIN2 an arrow loosed with the attack key strikes the post and raises the bow (weapon_hit:ranged)  [xp 0.0 -> 0.0 use short shot none]<br>FAIL FIN3 mounted with the interact key, forward and sprint held: the metres ridden raise riding (riding:ride)  [saddled=true mounted=false ridden 0.0 -> 0.0 m, top 0.00 m/s, xp 449.00 -> 449.00]<br>FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast '']<br>FAIL FIN6 E at the Flagon (where its prompt says Rest) and a night: the choice card opens; its buttons choose ten finesse perks; 'decide later' closes it  [rested=false opened=false card { "pressed": [], "others": [], "missed": ["<br>FAIL FIN5 planted fault (no perk): a dagger stab 75 degrees off the post's back is a plain blow; the arrow's speed, damage at its draw and head shot are the table's  [front 14.6 side 15.4 backstab=false; arrow draw 1.00 speed 0.00<br>FAIL FIN8 Flat Shot, Snap Shot, War Bow, Eye for the Head: the arrow is faster, bites at a short draw, carries the bow's pierce and lands a x1.875 head shot  [bow base 0.0 -> 0.0; draw 1.00 speed 0.00 dmg 0.0 ap 0.00 -> 0.00 (felt |
| test_sk_magic_marks | the tree's own: the same rows red with REALM_REGION=0 | FAIL MK11 a rotted hand is spoken of and trusted less, a light on him moves the devout  [by the interact key: . 360 greetings: 0 speak of a clean hand, 53 of a grey one, 16 of the light; charm in all -174, rotted -534, lit -122] |
<!-- /whose -->

