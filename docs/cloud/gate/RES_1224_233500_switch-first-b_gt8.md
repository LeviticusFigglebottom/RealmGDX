# Result 1224_233500_switch-first-b_gt8 (final, 03:42 UTC, by GT8)
- branch: claude/cloud-t-switch@d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_camp_days_e2e (REALM_REGION=0) | **FAIL** | 1 | 657 | 0 | 1 |
| test_camp_pay_e2e (REALM_REGION=0) | **FAIL** | 1 | 363 | 0 | 1 |
| test_ruler_save (REALM_REGION=0) | **FAIL** | 1 | 178 | 0 | 1 |
| test_sk_magic_saves (REALM_REGION=0) | **FAIL** | 1 | 372 | 0 | 1 |
| test_camp_days_e2e | **FAIL** | 1 | 624 | 0 | 1 |
| test_camp_pay_e2e | **FAIL** | 1 | 347 | 0 | 1 |
| test_compass_goal | PASS | 0 | 147 | 0 | 1 |
| test_config_live_defeat | PASS | 0 | 167 | 0 | 1 |
| test_controls_remap_page | PASS | 0 | 89 | 0 | 0 |
| test_every_place_page_inn | PASS | 0 | 129 | 0 | 1 |
| test_first_morning | PASS | 0 | 152 | 0 | 1 |
| test_flagon_door | PASS | 0 | 87 | 0 | 1 |
| test_ruler_save | **FAIL** | 1 | 240 | 0 | 1 |
| test_sk_magic_saves | **FAIL** | 1 | 565 | 0 | 1 |

**test_camp_days_e2e (REALM_REGION=0)** (rc=1, 657 s)
```
CHECK FAIL planted: the same said by another on that day is found 
TEST camp_days_e2e FAIL (88 checks, 1 failed)
(tail)
CHECK ok   W8: the store holds at most 14 
CHECK ok   W8: a full store asks for no more fish, so nobody is paid for it bare_racks
CHECK ok   W8: and Ukko takes no more 
CHECK ok   planted: without the store's rule he would be paid for ever 
516 key presses
TEST camp_days_e2e FAIL (88 checks, 1 failed)
WARNING: 2828 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_camp_pay_e2e (REALM_REGION=0)** (rc=1, 363 s)
```
CHECK FAIL P6: and every one shuts 
CHECK FAIL P6: a page opens with F1 
CHECK FAIL P6: and every one shuts 
TEST camp_pay_e2e FAIL (57 checks, 3 failed)
```

**test_ruler_save (REALM_REGION=0)** (rc=1, 178 s)
```
CHECK FAIL RS9: the realm's ruler is the heir by name ["heir_too_small", "Edda of Loriwick", "Rowan Hearthbrook", "Edda of Loriwick"]
CHECK FAIL RS10: a succession by right, in the annals with both names []
CHECK FAIL RS11: saved, loaded, and the heir rules ["", ""]
TEST ruler_save FAIL (12 checks, 3 failed)
```

**test_sk_magic_saves (REALM_REGION=0)** (rc=1, 372 s)
```
FAIL MS5 one of the barrow's own, burning and rotted: as he was  [site_0/hero_room/draugr#0 in the barrow: { "rotted": 179.892424242424, "burning": 4.89242424242424 } -> {  }]
(tail)
PASS MS1 a load leaves nothing of the other journey's spells  [had { "rotted": 180.0, "wet": 18.0, "off_balance": 5.0 }, planted { "rotted": 179.904700666667, "wet": 17.9047006666667, "off_balance": 4.90470066666667 }, after {  }, Will 74, his 32]
PASS MS2 rot, water and earth on a toll-taker, the caster's Will: as they were  [{ "rotted": 179.627952666667, "wet": 17.6279526666667, "off_balance": 4.62795266666667 } -> { "off_balance": 4.58481733333333, "rotted": 179.584817333333, "wet": 17.5848173333333 }, armour less 0.40 -> 0.40, his Will 16
PASS MS3 his Will, the hush, the mantle and the burn: as they were  [{ "will_m": 20000, "hush_ms": 11833, "mantle": { "school": "sanctity", "mods": [], "left_ms": 17807, "k_m": 1000, "lasts_m": 3000 }, "burn": [8951, 1500] } -> { "will_m": 20000, "hush_ms": 11600, "mantle": { "school": "sanctity", "
PASS MS4 a save without them loads and brings none back  [{  }, {  }]
FAIL MS5 one of the barrow's own, burning and rotted: as he was  [site_0/hero_room/draugr#0 in the barrow: { "rotted": 179.892424242424, "burning": 4.89242424242424 } -> {  }]
sk_magic_saves: 6 checks, 1 failed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_camp_days_e2e** (rc=1, 624 s)
```
CHECK FAIL planted: the same said by another on that day is found 
TEST camp_days_e2e FAIL (88 checks, 1 failed)
(tail)
CHECK ok   W8: the store holds at most 14 
CHECK ok   W8: a full store asks for no more fish, so nobody is paid for it bare_racks
CHECK ok   W8: and Ukko takes no more 
CHECK ok   planted: without the store's rule he would be paid for ever 
511 key presses
TEST camp_days_e2e FAIL (88 checks, 1 failed)
WARNING: 2828 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_camp_pay_e2e** (rc=1, 347 s)
```
CHECK FAIL P6: and every one shuts 
CHECK FAIL P6: a page opens with F1 
CHECK FAIL P6: and every one shuts 
TEST camp_pay_e2e FAIL (57 checks, 3 failed)
```

**test_compass_goal** (rc=0, 147 s)
```
```

**test_config_live_defeat** (rc=0, 167 s)
```
  rescued: { "handed": { "politics.plot_rate": "high", "combat.defeat_outcomes": ["rescued"], "combat.wounds": "off" }, "coin_before": 150, "minute_before": 2875140, "sky_before": 900, "planned": { "outcome": &"rescued", "victor": &"bandit", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.0, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" }, "woke": { "outcome": &"rescued", "victor": &"bandit", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.0, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "", "woke": "town", "woke_at": (0.0, 3.35, 0.0) }, "up": true, "hp_frac": 0.5, "coin_after": 150, "minute_after": 2875380, "sky_after": 1140, "log": [{ "slot": 0, "outcome": "rescued", "victor": "bandit", "coin_taken": 0, "hours": 4, "wound": "" }] }
  [PASS] [DF04] "Hours have passed": the clock the player sees moves the same four hours -- 240 minutes
CONFIG_LIVE_DEFEAT_SUMMARY: passed=8 failed=0
```

**test_controls_remap_page** (rc=0, 89 s)
```
CONTROLS_REMAP_PAGE_SUMMARY: passed=75 failed=0
```

**test_every_place_page_inn** (rc=0, 129 s)
```
EVERY_PLACE_INN_SUMMARY: passed=190 failed=0 cut=0
```

**test_first_morning** (rc=0, 152 s)
```
```

**test_flagon_door** (rc=0, 87 s)
```
SLICE_WS2_FLAGON_DOOR_SUMMARY: passed=13 failed=0 total=13
```

**test_ruler_save** (rc=1, 240 s)
```
CHECK FAIL RS9: the realm's ruler is the heir by name ["heir_too_small", "Edda of Loriwick", "Rowan Hearthbrook", "Edda of Loriwick"]
CHECK FAIL RS10: a succession by right, in the annals with both names []
CHECK FAIL RS11: saved, loaded, and the heir rules ["", ""]
TEST ruler_save FAIL (12 checks, 3 failed)
```

**test_sk_magic_saves** (rc=1, 565 s)
```
FAIL MS1 a load leaves nothing of the other journey's spells  [had { "rotted": 180.0, "wet": 18.0, "off_balance": 5.0 }, planted { "rotted": 179.851590666667, "wet": 17.8515906666667, "off_balance": 4.85159066666668 }, after { "rotted": 179.333333333333, "wet": 17.3333333333333, "off_balance": 4.33333333333334 }, Will 74, his 32]
FAIL MS2 rot, water and earth on a toll-taker, the caster's Will: as they were  [{ "rotted": 179.333333333333, "wet": 17.3333333333333, "off_balance": 4.33333333333333 } -> {  }, armour less 0.00 -> 0.00, his Will 6.2 -> 6.2 of 32]
FAIL MS5 one of the barrow's own, burning and rotted: as he was  [site_0/hero_room/draugr#0 in the barrow: { "rotted": 179.892111151515, "burning": 4.89211115151515 } -> {  }]
```

**Taken by GT8, 23:28 UTC: test_camp_days_e2e, test_camp_pay_e2e, test_world_opening, test_config_live_defeat, test_valley_extended_wiring_save, test_controls_remap_page, test_world_key_receivers_saddle, test_every_place_page_inn, test_ws8_dungeon_occupants, test_ws8c_barrow_fire_save, test_ruler_save, test_ws5b_people_save, test_valley_saddle, test_flagon_door, test_sk_magic_saves.** What is not named here is not mine.

Parts named BASE_REGION_0_* are the same suite on the same sha with REALM_REGION=0, run only where the row with the country on is red.
**And taken by GT8: test_first_morning, test_compass_goal.**
What had not begun on d7bfed25 is in RES_1224_233500_switch-first-b_gt8_on.md.
**test_sk_magic_saves MS1 and MS2 are the test's timing, not the game's saving.** Red with the country on (d7bfed25, 4d04747b): the second F9 is pressed while the loading card of the first still holds him (T's cause). With T's mended test ce8ec5fe on 4d04747b the loads are right: after the load nothing of the spells is left (`after {}`), and MS2 and MS3 are green. **MS1 is still red there for one more reason, for T:** the caster has 22 of 32 Will where more than nine tenths are asked; the test now waits for the ground, and in that time he can begin a spell. MS2 already reckons with that (`begun`, from `c.stats.begun`), MS1 does not: the same allowance there. That he had begun one is read from the numbers (10 Will gone), not traced. MS5 (one of the barrow's own, burning and rotted) is red with the country on and off: an older fault.
<!-- whose -->

| red suite | whose | rows |
|---|---|---|
| test_camp_days_e2e | the tree's own: the same rows red with REALM_REGION=0 | CHECK FAIL planted: the same said by another on that day is found |
| test_camp_pay_e2e | the tree's own: the same rows red with REALM_REGION=0 | CHECK FAIL P6: and every one shuts<br>CHECK FAIL P6: a page opens with F1 |
| test_ruler_save | the tree's own: the same rows red with REALM_REGION=0 | CHECK FAIL RS9: the realm's ruler is the heir by name ["heir_too_small", "Edda of Loriwick", "Rowan Hearthbrook", "Edda of Loriwick"]<br>CHECK FAIL RS10: a succession by right, in the annals with both names []<br>CHECK FAIL RS11: saved, loaded, and the heir rules ["", ""] |
| test_sk_magic_saves | **in part the SWITCH'S: these rows are red only with the country on** | FAIL MS1 a load leaves nothing of the other journey's spells  [had { "rotted": 180.0, "wet": 18.0, "off_balance": 5.0 }, planted { "rotted": 179.851590666667, "wet": 17.8515906666667, "off_balance": 4.85159066666668 }, after { "ro<br>FAIL MS2 rot, water and earth on a toll-taker, the caster's Will: as they were  [{ "rotted": 179.333333333333, "wet": 17.3333333333333, "off_balance": 4.33333333333333 } -> {  }, armour less 0.00 -> 0.00, his Will 6.2 -> 6.2 of 32 |
<!-- /whose -->

