# Result 1224_233500_switch-first-b_gt8_on (final, 03:42 UTC, by GT8)
- branch: claude/pc-country-on@4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_sk_magic_saves (REALM_REGION=0) | **FAIL** | 1 | 384 | 0 | 1 |
| test_valley_saddle (REALM_REGION=0) | **FAIL** | 1 | 262 | 0 | 2 |
| test_sk_magic_saves | **FAIL** | 1 | 551 | 0 | 1 |
| test_valley_extended_wiring_save | PASS | 0 | 46 | 0 | 1 |
| test_valley_saddle | **FAIL** | 1 | 336 | 0 | 2 |
| test_world_key_receivers_saddle | PASS | 0 | 294 | 0 | 1 |
| test_world_opening | PASS | 0 | 122 | 0 | 0 |
| test_ws5b_people_save | PASS | 0 | 57 | 0 | 0 |
| test_ws8_dungeon_occupants | PASS | 0 | 118 | 0 | 1 |
| test_ws8c_barrow_fire_save | PASS | 0 | 278 | 0 | 1 |
| with_the_mended_test_ce8ec5fe_test_sk_magic_saves | **FAIL** | 1 | 707 | 0 | 1 |

**test_sk_magic_saves (REALM_REGION=0)** (rc=1, 384 s)
```
FAIL MS2 rot, water and earth on a toll-taker, the caster's Will: as they were  [{ "rotted": 179.641966333333, "wet": 17.6419663333333, "off_balance": 4.64196633333332 } -> { "off_balance": 4.69333333333333, "rotted": 179.693333333333, "wet": 17.6933333333333 }, armour less 0.40 -> 0.40, his Will 16.0 -> 16.1 of 32]
FAIL MS5 one of the barrow's own, burning and rotted: as he was  [site_0/hero_room/draugr#0 in the barrow: { "rotted": 179.884361444444, "burning": 4.88436144444446 } -> {  }]
(tail)
PASS MS1 a load leaves nothing of the other journey's spells  [had { "rotted": 180.0, "wet": 18.0, "off_balance": 5.0 }, planted { "rotted": 179.907163333333, "wet": 17.9071633333333, "off_balance": 4.90716333333333 }, after {  }, Will 74, his 32]
FAIL MS2 rot, water and earth on a toll-taker, the caster's Will: as they were  [{ "rotted": 179.641966333333, "wet": 17.6419663333333, "off_balance": 4.64196633333332 } -> { "off_balance": 4.69333333333333, "rotted": 179.693333333333, "wet": 17.6933333333333 }, armour less 0.40 -> 0.40, his Will 16
PASS MS3 his Will, the hush, the mantle and the burn: as they were  [{ "will_m": 20000, "hush_ms": 11817, "mantle": { "school": "sanctity", "mods": [], "left_ms": 17817, "k_m": 1000, "lasts_m": 3000 }, "burn": [8961, 1500] } -> { "will_m": 20000, "hush_ms": 11684, "mantle": { "school": "sanctity", "
PASS MS4 a save without them loads and brings none back  [{  }, {  }]
FAIL MS5 one of the barrow's own, burning and rotted: as he was  [site_0/hero_room/draugr#0 in the barrow: { "rotted": 179.884361444444, "burning": 4.88436144444446 } -> {  }]
sk_magic_saves: 6 checks, 2 failed
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_valley_saddle (REALM_REGION=0)** (rc=1, 262 s)
```
  [FAIL] SADDLE :: and the steel is in him -- 0.47 m from his body
VALLEY_SADDLE_SUMMARY: passed=54 failed=1
(tail)
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: saved in the riding saddle he comes back in it, the war saddle still his -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "riding_saddle" } }
  [PASS] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle -- You cannot fight from a riding saddle. Dismount, or buy a war saddle at Harrow's Stable.
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
VALLEY_SADDLE_SUMMARY: passed=54 failed=1
WARNING: 4242 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_sk_magic_saves** (rc=1, 551 s)
```
FAIL MS1 a load leaves nothing of the other journey's spells  [had { "rotted": 180.0, "wet": 18.0, "off_balance": 5.0 }, planted { "rotted": 179.873204333333, "wet": 17.8732043333333, "off_balance": 4.87320433333333 }, after { "rotted": 179.346224, "wet": 17.346224, "off_balance": 4.346224 }, Will 74, his 32]
FAIL MS2 rot, water and earth on a toll-taker, the caster's Will: as they were  [{ "rotted": 179.386246666667, "wet": 17.3862466666667, "off_balance": 4.38624666666667 } -> {  }, armour less 0.00 -> 0.00, his Will 6.2 -> 6.2 of 32]
FAIL MS5 one of the barrow's own, burning and rotted: as he was  [site_0/hero_room/draugr#0 in the barrow: { "rotted": 179.884645333333, "burning": 4.88464533333333 } -> {  }]
```

**test_valley_extended_wiring_save** (rc=0, 46 s)
```
VALLEY_EXTENDED_WIRING_SAVE_SUMMARY: passed=20 failed=0 total=20
```

**test_valley_saddle** (rc=1, 336 s)
```
  [FAIL] SADDLE :: and the steel is in him -- 0.43 m from his body
VALLEY_SADDLE_SUMMARY: passed=54 failed=1
(tail)
region settlement hamlet_3 "Beloias" at (-480, -220): grain, cross round green, 13 buildings, fjordfolk, mixed_forest
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: saved in the riding saddle he comes back in it, the war saddle still his -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "riding_saddle" } }
  [PASS] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle -- You cannot fight from a riding saddle. Dismount, or buy a war saddle at Harrow's Stable.
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
VALLEY_SADDLE_SUMMARY: passed=54 failed=1
WARNING: 4242 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_world_key_receivers_saddle** (rc=0, 294 s)
```
WORLD_KEY_RECEIVERS_SUMMARY: passed=6 failed=0
```

**test_world_opening** (rc=0, 122 s)
```
```

**test_ws5b_people_save** (rc=0, 57 s)
```
SUMMARY 17/17
```

**test_ws8_dungeon_occupants** (rc=0, 118 s)
```
SUMMARY: 11/11 PASS, 0 FAIL (73465 ms)
```

**test_ws8c_barrow_fire_save** (rc=0, 278 s)
```
SUMMARY: 11/11 PASS, 0 FAIL (242471 ms)
```

**with_the_mended_test_ce8ec5fe_test_sk_magic_saves** (rc=1, 707 s)
```
FAIL MS1 a load leaves nothing of the other journey's spells  [had { "rotted": 180.0, "wet": 18.0, "off_balance": 5.0 }, planted { "rotted": 179.883333333333, "wet": 17.8833333333333, "off_balance": 4.88333333333334 }, after {  }, Will 74, his 22]
FAIL MS5 one of the barrow's own, burning and rotted: as he was  [site_0/hero_room/draugr#0 in the barrow: { "rotted": 179.884722222222, "burning": 4.88472222222222 } -> {  }]
(tail)
ValleyWorld arrival: a plant stands at (110.98, 23.60, -269.39); set down beside it at (111.73, 23.54, -269.39)
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 57 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 21 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 22 buildings, fenfolk, pine_upland
FAIL MS5 one of the barrow's own, burning and rotted: as he was  [site_0/hero_room/draugr#0 in the barrow: { "rotted": 179.884722222222, "burning": 4.88472222222222 } -> {  }]
sk_magic_saves: 6 checks, 2 failed
WARNING: 1415 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**GT8's suites of first-b that had not begun on d7bfed25, now on claude/pc-country-on 4d04747b (INBOX, T): test_valley_extended_wiring_save test_valley_saddle test_world_key_receivers_saddle test_world_opening test_ws5b_people_save test_ws8_dungeon_occupants test_ws8c_barrow_fire_save.** The rows on d7bfed25 stand in RES_1224_233500_switch-first-b_gt8.md.
**test_sk_magic_saves MS1 and MS2 are the test's timing, not the game's saving.** Red with the country on (d7bfed25, 4d04747b): the second F9 is pressed while the loading card of the first still holds him (T's cause). With T's mended test ce8ec5fe on 4d04747b the loads are right: after the load nothing of the spells is left (`after {}`), and MS2 and MS3 are green. **MS1 is still red there for one more reason, for T:** the caster has 22 of 32 Will where more than nine tenths are asked; the test now waits for the ground, and in that time he can begin a spell. MS2 already reckons with that (`begun`, from `c.stats.begun`), MS1 does not: the same allowance there. That he had begun one is read from the numbers (10 Will gone), not traced. MS5 (one of the barrow's own, burning and rotted) is red with the country on and off: an older fault.
<!-- whose -->

| red suite | whose | rows |
|---|---|---|
| test_sk_magic_saves | **in part the SWITCH'S: these rows are red only with the country on** | FAIL MS1 a load leaves nothing of the other journey's spells  [had { "rotted": 180.0, "wet": 18.0, "off_balance": 5.0 }, planted { "rotted": 179.873204333333, "wet": 17.8732043333333, "off_balance": 4.87320433333333 }, after { "ro |
| test_valley_saddle | the tree's own: the same rows red with REALM_REGION=0 | [FAIL] SADDLE :: and the steel is in him -- 0.43 m from his body |
<!-- /whose -->

