# Result 1223_000323_weapons-saddle-alone (final)
- branch: claude/prod-weapons-saddle-alone @ 056f638a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 9 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs, 244 objects in 2 runs, 366 objects in 2 runs, 632 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- **All suites green. The planted run (launcher.gd without `_inn_build`) is green too, orphans=0, 47 of 47: in one run the ORPHANS row did not catch the plant.** As you wrote, it can only be red if the inn is still being built when the program ends, and here it seems to have been done by then. So this run does not prove the repair, nor speak against it. To make the row sure, the test would have to end while `_inn_build` is set.
- `test_valley_economy` does not exist on this branch; the nearest, `test_ws7_economy`, was run.

test_valley_saddle, every line:
```
== horse gear and fighting from the saddle, from New Journey ==
  [PASS] RIDE :: stock gear changes nothing in how she goes, tires and turns -- 480 ticks
  [PASS] RIDE :: planted: a curb bridle or mail does, and is seen here
  [PASS] START :: New Journey launches -- settlement=Galormar seed=1
  [PASS] START :: the Living Valley is ready
  [PASS] GEAR :: the saddle node is built with the valley
    (on foot: 1.21 m off, took 21.70 of 900; { "hit": true, "reach_m": 1.55, "arc_deg": 140.0, "lunge_m": 0.5, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_77", "contact_gap_m": -0.08735249191523, "contact_clip_t": 0.28127777777778, "contact_dist_m": 1.372746944427)
  [PASS] GEAR :: interact at the rail opens Harrow's Stable
  [PASS] GEAR :: the horse is bought
  [PASS] GEAR :: owning a horse, the stable's card offers tack and gear -- ["saddle", "talk", "gear", "leave"]
  [PASS] FIND :: the card says what the war saddle costs and what it is for -- A war saddle (60 copper) lets you fight from her back. Bridles and barding too
  [PASS] FIND :: Maud tells of it when asked -- Not in a riding saddle. Swing at a man from that and you'll be the one on the ground. The war saddle has a high cantle to brace on. Sixty copper, at the rail.
  [PASS] FIND :: the refusal in a riding saddle names it -- You cannot fight from a riding saddle. Dismount, or buy a war saddle at Harrow's Stable.
  [PASS] GEAR :: the gear card opens
  [PASS] GEAR :: it offers the war saddle, the curb bridle and barding -- ["fit:riding_saddle", "buy:war_saddle", "fit:snaffle_bridle", "buy:curb_bridle", "fit:no_barding", "buy:quilted_caparison", "buy:mail_barding", "leave"]
  [PASS] GEAR :: the war saddle is bought and fitted -- 350 -> 290
  [PASS] GEAR :: barding slows her and costs her stamina; taken off, she is herself -- mail 0.90/1.25
  [PASS] SADDLE :: an ash spear is in hand -- wpn.polearm.spear
  [PASS] SADDLE :: the training yard has its timber straw man
  [PASS] SADDLE :: whistled, she comes -- 7.5 s
  [PASS] SADDLE :: interact puts the rider in the saddle
  [PASS] SADDLE :: a man stands in the lane
    (charge: peak 10.9 m/s, run-up 0.0 m)
  [PASS] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- { "handled": true, "ok": true, "kind": "lance", "damage_mult": 2.788, "speed_mps": 9.6, "weapon_id": "wpn.polearm.spear", "lance_shattered": false, "hit": true, "target_id": "lane_man", "damage": 94.5, "horse_stamina": 69.0 }
  [PASS] SADDLE :: its point is in him when it strikes -- 0.04 m from his body
  [PASS] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 68.9
  [PASS] SADDLE :: there is open ground to ride by a man on -- (26.55994, 25.37362), he fell at (19.375, 16.0)
  [PASS] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.077, "speed_mps": 1.7, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 33.6, "horse_stamina": 96.1 } lance=94.5
  [PASS] SADDLE :: and the steel is in him -- -0.02 m from his body
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.222, "speed_mps": 1.41, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 35.7, "horse_stamina": 96.2 } lance=94.5
  [PASS] SADDLE :: and the steel is in him -- -0.07 m from his body
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.0, "horse_stamina": 96.3 } lance=94.5
  [PASS] SADDLE :: and the steel is in him -- -0.11 m from his body
  [PASS] THROWN :: he is in the saddle when the blow comes
  [PASS] THROWN :: he falls: from the saddle's height, never back up it, down to the ground -- saddle 4.36, first 4.36, lowest 2.60, greatest rise in a frame 0.036
  [PASS] THROWN :: to the side the blow drives him -- 1.39 m
  [PASS] THROWN :: it throws him: beside her, on his feet, alive -- hp 30, 1.4 m from her, { "thrown": true, "force": 74.0, "seat": 40.0 }
  [PASS] THROWN :: and the saddle's fighting is gone with it
    (on foot: 1.21 m off, took 21.70 of 900; { "hit": true, "reach_m": 1.55, "arc_deg": 140.0, "lunge_m": 0.5, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_3669", "contact_gap_m": -0.06821274012327, "contact_clip_t": 0.28127777777778, "contact_dist_m": 1.3727226257)
  [PASS] THROWN :: on foot his cut lands and is no rider's blow -- 21.70, before the saddle 21.70
  [PASS] THROWN :: and is worth what it was before he had the saddle -- 21.700 and 21.700
    (on foot: 1.21 m off, took 26.40 of 900; { "hit": true, "reach_m": 1.55, "arc_deg": 140.0, "lunge_m": 0.5, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_3931", "contact_gap_m": -0.0912167802453, "contact_clip_t": 0.28127777777778, "contact_dist_m": 1.37272262573)
  [PASS] THROWN :: planted: a blow worth a fifth more is told apart -- 26.400
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }
  [PASS] GEARSAVE :: in her stall she keeps the gear he bought -- { "ok": true, "error": "", "line": "I\'ll rub her down and see she\'s fed. She\'ll be here when you want her." }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: saved in the riding saddle he comes back in it, the war saddle still his -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "riding_saddle" } }
  [PASS] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle -- You cannot fight from a riding saddle. Dismount, or buy a war saddle at Harrow's Stable.
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
VALLEY_SADDLE_SUMMARY: passed=47 failed=0
WARNING: 366 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

The same with the line of launcher.gd taken back to [_parked_valley, _parked_inn] (scratch copy):
```
== horse gear and fighting from the saddle, from New Journey ==
  [PASS] RIDE :: stock gear changes nothing in how she goes, tires and turns -- 480 ticks
  [PASS] RIDE :: planted: a curb bridle or mail does, and is seen here
  [PASS] START :: New Journey launches -- settlement=Galormar seed=1
  [PASS] START :: the Living Valley is ready
  [PASS] GEAR :: the saddle node is built with the valley
    (on foot: 1.21 m off, took 21.70 of 900; { "hit": true, "reach_m": 1.55, "arc_deg": 140.0, "lunge_m": 0.5, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_75", "contact_gap_m": -0.08871052414179, "contact_clip_t": 0.28127777777778, "contact_dist_m": 1.372746944427)
  [PASS] GEAR :: interact at the rail opens Harrow's Stable
  [PASS] GEAR :: the horse is bought
  [PASS] GEAR :: owning a horse, the stable's card offers tack and gear -- ["saddle", "talk", "gear", "leave"]
  [PASS] FIND :: the card says what the war saddle costs and what it is for -- A war saddle (60 copper) lets you fight from her back. Bridles and barding too
  [PASS] FIND :: Maud tells of it when asked -- Not in a riding saddle. Swing at a man from that and you'll be the one on the ground. The war saddle has a high cantle to brace on. Sixty copper, at the rail.
  [PASS] FIND :: the refusal in a riding saddle names it -- You cannot fight from a riding saddle. Dismount, or buy a war saddle at Harrow's Stable.
  [PASS] GEAR :: the gear card opens
  [PASS] GEAR :: it offers the war saddle, the curb bridle and barding -- ["fit:riding_saddle", "buy:war_saddle", "fit:snaffle_bridle", "buy:curb_bridle", "fit:no_barding", "buy:quilted_caparison", "buy:mail_barding", "leave"]
  [PASS] GEAR :: the war saddle is bought and fitted -- 350 -> 290
  [PASS] GEAR :: barding slows her and costs her stamina; taken off, she is herself -- mail 0.90/1.25
  [PASS] SADDLE :: an ash spear is in hand -- wpn.polearm.spear
  [PASS] SADDLE :: the training yard has its timber straw man
  [PASS] SADDLE :: whistled, she comes -- 7.5 s
  [PASS] SADDLE :: interact puts the rider in the saddle
  [PASS] SADDLE :: a man stands in the lane
    (charge: peak 10.9 m/s, run-up 0.0 m)
  [PASS] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- { "handled": true, "ok": true, "kind": "lance", "damage_mult": 2.788, "speed_mps": 9.6, "weapon_id": "wpn.polearm.spear", "lance_shattered": false, "hit": true, "target_id": "lane_man", "damage": 94.5, "horse_stamina": 69.0 }
  [PASS] SADDLE :: its point is in him when it strikes -- 0.04 m from his body
  [PASS] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 68.9
  [PASS] SADDLE :: there is open ground to ride by a man on -- (26.55994, 25.37362), he fell at (19.375, 16.0)
  [PASS] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.077, "speed_mps": 1.7, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 33.6, "horse_stamina": 96.1 } lance=94.5
  [PASS] SADDLE :: and the steel is in him -- -0.02 m from his body
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.222, "speed_mps": 1.41, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 35.7, "horse_stamina": 96.2 } lance=94.5
  [PASS] SADDLE :: and the steel is in him -- -0.07 m from his body
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.0, "horse_stamina": 96.3 } lance=94.5
  [PASS] SADDLE :: and the steel is in him -- -0.10 m from his body
  [PASS] THROWN :: he is in the saddle when the blow comes
  [PASS] THROWN :: he falls: from the saddle's height, never back up it, down to the ground -- saddle 4.37, first 4.37, lowest 2.60, greatest rise in a frame 0.036
  [PASS] THROWN :: to the side the blow drives him -- 1.39 m
  [PASS] THROWN :: it throws him: beside her, on his feet, alive -- hp 30, 1.4 m from her, { "thrown": true, "force": 74.0, "seat": 40.0 }
  [PASS] THROWN :: and the saddle's fighting is gone with it
    (on foot: 1.21 m off, took 21.70 of 900; { "hit": true, "reach_m": 1.55, "arc_deg": 140.0, "lunge_m": 0.5, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_3661", "contact_gap_m": -0.06174252182245, "contact_clip_t": 0.27758333333333, "contact_dist_m": 1.3727226257)
  [PASS] THROWN :: on foot his cut lands and is no rider's blow -- 21.70, before the saddle 21.70
  [PASS] THROWN :: and is worth what it was before he had the saddle -- 21.700 and 21.700
    (on foot: 1.21 m off, took 26.40 of 900; { "hit": true, "reach_m": 1.55, "arc_deg": 140.0, "lunge_m": 0.5, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_3923", "contact_gap_m": -0.09388756006956, "contact_clip_t": 0.28127777777778, "contact_dist_m": 1.3727226257)
  [PASS] THROWN :: planted: a blow worth a fifth more is told apart -- 26.400
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }
  [PASS] GEARSAVE :: in her stall she keeps the gear he bought -- { "ok": true, "error": "", "line": "I\'ll rub her down and see she\'s fed. She\'ll be here when you want her." }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: saved in the riding saddle he comes back in it, the war saddle still his -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "riding_saddle" } }
  [PASS] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle -- You cannot fight from a riding saddle. Dismount, or buy a war saddle at Harrow's Stable.
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
VALLEY_SADDLE_SUMMARY: passed=47 failed=0
WARNING: 366 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| PLANTED test_valley_saddle | PASS | 188 | 2.8 |  |
| test_door_parking | PASS | 297 | 4.6 |  |
| test_horse_ride | PASS | 6 | 0.2 |  |
| test_launcher | PASS | 202 | 4.0 |  |
| test_projectile_aim | PASS | 4 | 0.3 |  |
| test_throwing | PASS | 84 | 2.4 |  |
| test_valley_mounts | PASS | 156 | 2.8 |  |
| test_valley_saddle | PASS | 199 | 2.8 |  |
| test_ws7_economy | PASS | 90 | 2.7 |  |
