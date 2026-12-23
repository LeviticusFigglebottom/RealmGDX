# Result 1223_010342_weapons-lance (final)
- branch: claude/prod-weapons-saddle-alone @ 6886c5cc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 3 red; SCRIPT ERROR 0; leaks at exit: 366 objects in 3 runs

**As it is, both runs the same: 1 red, the test's own control row "planted: where he stood she would have run him through", 0.78 m. The throw works: he goes down, lies 0.97 m from her line, gets up.**
- With `_throw_down` taken out "the blow throws him down" is red, as it must be. **"out of her way" stays green: 0.85 m without any throw, so that row does not catch the plant.** Together with the 0.78 m of the control row: she already passes him at that distance when he is not moved. Both rows split at 0.75 m (lines 355 and 356): she misses that by 3 cm without the throw. Aim her run closer to him and both rows tell the truth.
- The suites that name "knockdown": test_combat_sys, test_combat_rules, test_anim_events (and test_valley_saddle itself).

Run 1: the LANCE and SADDLE lines, a FAIL with 15 lines before it:
```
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
  [PASS] SADDLE :: there is a meadow to gallop on -- (53.91283, -1.018399), the yard is at (31.375, 2.75, 13.3125)
  [PASS] SADDLE :: a man stands in it
  [PASS] LANCE :: the blow throws him down
  [PASS] LANCE :: and out of her way: she passes him -- 0.97 m from her middle line to him
  [FAIL] LANCE :: planted: where he stood she would have run him through -- 0.78 m
  [PASS] LANCE :: and he gets up again
  [PASS] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- { "handled": true, "ok": true, "kind": "lance", "damage_mult": 3.14, "speed_mps": 11.04, "weapon_id": "wpn.polearm.spear", "lance_shattered": false, "hit": true, "target_id": "lane_man", "damage": 106.5, "horse_stamina": 73.0 }
  [PASS] SADDLE :: its point is in him when it strikes -- -0.01 m from his body
  [PASS] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 78.8
  [PASS] SADDLE :: there is open ground to ride by a man on -- (61.91283, -1.018399), he fell at (53.91283, -1.018399)
  [PASS] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.077, "speed_mps": 1.7, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 33.6, "horse_stamina": 96.1 } lance=106.5
  [PASS] SADDLE :: and the steel is in him -- -0.01 m from his body
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 36.2, "horse_stamina": 96.2 } lance=106.5
  [PASS] SADDLE :: and the steel is in him -- -0.14 m from his body
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.0, "horse_stamina": 96.2 } lance=106.5
  [PASS] SADDLE :: and the steel is in him -- -0.08 m from his body
VALLEY_SADDLE_SUMMARY: passed=51 failed=1
```

Run 2: the LANCE and SADDLE lines, a FAIL with 15 lines before it:
```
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
  [PASS] SADDLE :: there is a meadow to gallop on -- (53.91283, -1.018399), the yard is at (31.375, 2.75, 13.3125)
  [PASS] SADDLE :: a man stands in it
  [PASS] LANCE :: the blow throws him down
  [PASS] LANCE :: and out of her way: she passes him -- 0.97 m from her middle line to him
  [FAIL] LANCE :: planted: where he stood she would have run him through -- 0.78 m
  [PASS] LANCE :: and he gets up again
  [PASS] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- { "handled": true, "ok": true, "kind": "lance", "damage_mult": 3.14, "speed_mps": 11.04, "weapon_id": "wpn.polearm.spear", "lance_shattered": false, "hit": true, "target_id": "lane_man", "damage": 106.5, "horse_stamina": 73.0 }
  [PASS] SADDLE :: its point is in him when it strikes -- -0.01 m from his body
  [PASS] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 78.9
  [PASS] SADDLE :: there is open ground to ride by a man on -- (61.91283, -1.018399), he fell at (53.91283, -1.018399)
  [PASS] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.077, "speed_mps": 1.7, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 33.6, "horse_stamina": 96.1 } lance=106.5
  [PASS] SADDLE :: and the steel is in him -- -0.01 m from his body
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 36.2, "horse_stamina": 96.2 } lance=106.5
  [PASS] SADDLE :: and the steel is in him -- -0.13 m from his body
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.0, "horse_stamina": 96.2 } lance=106.5
  [PASS] SADDLE :: and the steel is in him -- -0.07 m from his body
VALLEY_SADDLE_SUMMARY: passed=51 failed=1
```

Planted: _throw_down taken out (scratch copy): the LANCE and SADDLE lines, a FAIL with 15 lines before it:
```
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
  [PASS] SADDLE :: there is a meadow to gallop on -- (53.91283, -1.018399), the yard is at (31.375, 2.75, 13.3125)
  [PASS] SADDLE :: a man stands in it
  [FAIL] LANCE :: the blow throws him down
  [PASS] LANCE :: and out of her way: she passes him -- 0.85 m from her middle line to him
  [FAIL] LANCE :: planted: where he stood she would have run him through -- 0.78 m
  [PASS] LANCE :: and he gets up again
  [PASS] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- { "handled": true, "ok": true, "kind": "lance", "damage_mult": 3.14, "speed_mps": 11.04, "weapon_id": "wpn.polearm.spear", "lance_shattered": false, "hit": true, "target_id": "lane_man", "damage": 106.5, "horse_stamina": 73.0 }
  [PASS] SADDLE :: its point is in him when it strikes -- -0.01 m from his body
  [PASS] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 78.8
  [PASS] SADDLE :: there is open ground to ride by a man on -- (61.91283, -1.018399), he fell at (53.91283, -1.018399)
  [PASS] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.077, "speed_mps": 1.7, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 33.6, "horse_stamina": 96.1 } lance=106.5
  [PASS] SADDLE :: and the steel is in him -- -0.01 m from his body
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 36.2, "horse_stamina": 96.2 } lance=106.5
  [PASS] SADDLE :: and the steel is in him -- -0.14 m from his body
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.0, "horse_stamina": 96.2 } lance=106.5
  [PASS] SADDLE :: and the steel is in him -- -0.07 m from his body
VALLEY_SADDLE_SUMMARY: passed=50 failed=2
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| PLANTED test_valley_saddle | **FAIL** (exit 1) | 230 | 2.8 |  |
| test_anim_events | PASS | 6 | 0.3 |  |
| test_combat_rules | PASS | 4 | 0.2 |  |
| test_combat_sys | PASS | 2 | 0.2 |  |
| test_horse_ride | PASS | 6 | 0.2 |  |
| test_projectile_aim | PASS | 10 | 0.3 |  |
| test_valley_saddle run 1 | **FAIL** (exit 1) | 228 | 2.7 |  |
| test_valley_saddle run 2 | **FAIL** (exit 1) | 225 | 2.8 |  |

```
PLANTED test_valley_saddle
  [FAIL] LANCE :: the blow throws him down
  [FAIL] LANCE :: planted: where he stood she would have run him through -- 0.78 m
test_valley_saddle run 1
  [FAIL] LANCE :: planted: where he stood she would have run him through -- 0.78 m
test_valley_saddle run 2
  [FAIL] LANCE :: planted: where he stood she would have run him through -- 0.78 m
```
