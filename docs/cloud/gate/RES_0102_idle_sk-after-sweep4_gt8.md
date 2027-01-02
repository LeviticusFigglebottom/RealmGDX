# Result 0102_idle_sk-after-sweep4_gt8 (FINAL, 06:35 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_a_fight_won | PASS | 0 | 40 | 0 | 0 |
| test_built_waters_weather | **FAIL** | 1 | 187 | 0 | 0 |
| test_config_menu_offer | PASS | 0 | 58 | 0 | 1 |
| test_db_barrow_refuge | PASS | 0 | 992 | 0 | 0 |
| test_db_boss_duels | PASS | 0 | 708 | 0 | 0 |
| test_db_lord_halls | PASS | 0 | 524 | 0 | 0 |
| test_db_site_after | PASS | 0 | 55 | 0 | 0 |
| test_deed_frame | PASS | 0 | 113 | 0 | 0 |
| test_dismount_hillside | PASS | 0 | 40 | 0 | 0 |
| test_dodge_feet | PASS | 0 | 92 | 0 | 0 |
| test_flagon_first_minute | PASS | 0 | 100 | 0 | 1 |
| test_getting_down | PASS | 0 | 120 | 0 | 1 |
| test_hero_way | PASS | 0 | 128 | 0 | 0 |
| test_in_the_air | PASS | 0 | 44 | 0 | 0 |
| test_key_as_told_country | **FAIL** | 3 | 615 | 0 | 1 |
| test_life_curfew | PASS | 0 | 346 | 0 | 2 |
| test_line_climb | PASS | 0 | 87 | 0 | 0 |
| test_living_valley_integrated | PASS | 0 | 354 | 0 | 1 |
| test_lord_sounds | PASS | 0 | 110 | 0 | 0 |
| test_m4_proof | PASS | 0 | 48 | 0 | 0 |
| test_orientation_save_and_multislot | PASS | 0 | 58 | 0 | 1 |
| test_overhaul_p5_locomotion | PASS | 0 | 63 | 0 | 1 |
| test_pad_pages | **FAIL** | 1 | 126 | 0 | 1 |
| test_realm_ledger | PASS | 0 | 45 | 0 | 1 |
| test_riddle_memory | PASS | 0 | 154 | 0 | 0 |
| test_roll_held | PASS | 0 | 99 | 0 | 0 |
| test_roll_key | PASS | 0 | 137 | 0 | 0 |
| test_room_words | PASS | 0 | 42 | 0 | 0 |
| test_rumours_model | PASS | 0 | 42 | 0 | 0 |
| test_save_scale_recovery_and_migration | PASS | 0 | 51 | 0 | 0 |
| test_shot_as_drawn | PASS | 0 | 356 | 0 | 1 |
| test_sit_by_key | PASS | 0 | 391 | 0 | 0 |
| test_sk_magic_core | PASS | 0 | 335 | 0 | 0 |
| test_sk_magic_foes | PASS | 0 | 371 | 0 | 1 |
| test_sk_magic_town | PASS | 0 | 312 | 0 | 1 |
| test_step0_core | PASS | 0 | 51 | 0 | 0 |
| test_text_fit_in_world | PASS | 0 | 289 | 0 | 1 |
| test_town_givers | **FAIL** | 1 | 280 | 1 | 1 |
| test_valley_polish | **FAIL** | 1 | 259 | 0 | 10 |
| test_valley_soak | PASS | 0 | 206 | 0 | 2 |
| test_vault_way_up | PASS | 0 | 190 | 0 | 0 |
| test_village | PASS | 0 | 76 | 0 | 0 |
| test_village_fixes | PASS | 0 | 140 | 0 | 0 |
| test_we_hamlet_sky | PASS | 0 | 94 | 0 | 1 |
| test_we_land_snow | PASS | 0 | 46 | 0 | 0 |
| test_we_open_sky | PASS | 0 | 43 | 0 | 0 |
| test_we_road_ahead | PASS | 0 | 195 | 0 | 0 |
| test_we_roads_unit | PASS | 0 | 47 | 0 | 0 |
| test_we_settlement_sky | **FAIL** | 0 | 70 | 2 | 1 |
| test_we_start_season | PASS | 0 | 46 | 0 | 0 |
| test_we_underfoot | PASS | 0 | 133 | 0 | 0 |
| test_we_water_unit | PASS | 0 | 145 | 0 | 0 |
| test_weather_acts | PASS | 0 | 42 | 0 | 0 |
| test_weather_carry | PASS | 0 | 40 | 0 | 0 |
| test_weather_climate_integrated | PASS | 0 | 42 | 0 | 0 |
| test_weather_lands | PASS | 0 | 50 | 0 | 0 |
| test_weather_turns | PASS | 0 | 105 | 0 | 0 |
| test_whole_notices | PASS | 0 | 38 | 0 | 0 |
| test_wild_encounter_save | PASS | 0 | 645 | 0 | 1 |
| test_wild_road_party | **FAIL** | 1 | 133 | 0 | 0 |

**test_a_fight_won** (rc=0, 40 s)
```
```

**test_built_waters_weather** (rc=1, 187 s)
```
FAIL W4 the thaw gives the water back  [frost 0.00, he stands 0.31 under it]
BUILT WATERS WEATHER: 9/10 passed
(tail)
region settlement hamlet_1 "Halafell" at (160, -680): fish, strand round well_square, 29 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS W3 loaded, it is ice from the first frame  [frost 1.00 then 1.00]
PASS W3 and he stands on it where he was  [(1.7, 3.812513, -7.0), ice at 3.81]
FAIL W4 the thaw gives the water back  [frost 0.00, he stands 0.31 under it]
PASS W4 he climbs out over the rim  [78 ticks, at (3.605243, 3.259344, -5.211923), ground 3.25]
BUILT WATERS WEATHER: 9/10 passed
```

**test_config_menu_offer** (rc=0, 58 s)
```
```

**test_db_barrow_refuge** (rc=0, 992 s)
```
SUMMARY: 17 PASS, 0 FAIL
```

**test_db_boss_duels** (rc=0, 708 s)
```
SUMMARY: 10/10 PASS, 0 FAIL
```

**test_db_lord_halls** (rc=0, 524 s)
```
SUMMARY: 15/15 PASS, 0 FAIL
```

**test_db_site_after** (rc=0, 55 s)
```
DB_SITE_AFTER_SUMMARY: passed=38 failed=0 total=38
```

**test_deed_frame** (rc=0, 113 s)
```
```

**test_dismount_hillside** (rc=0, 40 s)
```
```

**test_dodge_feet** (rc=0, 92 s)
```
```

**test_flagon_first_minute** (rc=0, 100 s)
```
FLAGON_FIRST_MINUTE_SUMMARY: passed=7 failed=0
```

**test_getting_down** (rc=0, 120 s)
```
```

**test_hero_way** (rc=0, 128 s)
```
```

**test_in_the_air** (rc=0, 44 s)
```
```

**test_key_as_told_country** (rc=3, 615 s)
```
  [FAIL] [KC3] at the words E does something, for each kind  [{ "stall": false } | { "Trade with Ulf of Bramostead": false }]
  [FAIL] [KC3b] in a site's level the HUD names the way out and E takes it
  [FAIL] [KC4] PLANTED FAULT: a card with no words, and a place without any, are caught  [1039140 min, 120 copper, 0 nights, window false, talk false, mounted false, below false -> 1039140 min, 120 copper, 0 nights, window false, talk false, mounted false, below false]
KEY AS TOLD: 3 passed, 3 failed
```

**test_life_curfew** (rc=0, 346 s)
```
FIX CRIME: 19/19 passed
```

**test_line_climb** (rc=0, 87 s)
```
```

**test_living_valley_integrated** (rc=0, 354 s)
```
LIVING_VALLEY_INTEGRATED ALL_PASS passed=29 failed=0 total=29
```

**test_lord_sounds** (rc=0, 110 s)
```
SUMMARY: 28 passed, 0 failed
```

**test_m4_proof** (rc=0, 48 s)
```
```

**test_orientation_save_and_multislot** (rc=0, 58 s)
```
```

**test_overhaul_p5_locomotion** (rc=0, 63 s)
```
P5_LOCOMOTION_SUMMARY: passed=19 failed=0 total=19
```

**test_pad_pages** (rc=1, 126 s)
```
CHECK FAIL stall: X opens the card 
CHECK FAIL worldline: Back then Y opens it from the hub 
CHECK FAIL worldline: focus lands on the page (pad) /root/LivingValley/ValleyGear/ExchangeWindow/Window/Window/Column/Content/Columns/Middle/Acts/ActButton
CHECK FAIL worldline: the right stick reads on (room 24) [0, 0]
CHECK FAIL worldline: Down reads on 0
TEST pad_pages FAIL (76 checks, 5 failed)
```

**test_realm_ledger** (rc=0, 45 s)
```
REALM_LEDGER_SUMMARY: passed=173 failed=0
```

**test_riddle_memory** (rc=0, 154 s)
```
SUMMARY: 11/11 PASS, 0 FAIL
```

**test_roll_held** (rc=0, 99 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] [RH1] arming_sword: 15 presses from the blow landing on, 15 rolls; the longest waited 0.35 s
       as it was: 4 of 15
  [PASS] [RH1] great_dane_axe: 23 presses from the blow landing on, 23 rolls; the longest waited 0.62 s
       as it was: 4 of 23
  [PASS] [RH1] ash_spear: 18 presses from the blow landing on, 18 rolls; the longest waited 0.43 s
       as it was: 5 of 18
  [PASS] [RH1] rondel_dagger: 10 presses from the blow landing on, 10 rolls; the longest waited 0.18 s
       as it was: 4 of 10
  [PASS] [RH1] spell_staff: 12 presses from the blow landing on, 12 rolls; the longest waited 0.40 s
       as it was: 0 of 12
  [PASS] [RH1] bastard_longsword: 19 presses from the blow landing on, 19 rolls; the longest waited 0.48 s
       as it was: 4 of 19
  [PASS] [PLANT] as it was 76 of these presses did nothing
  [PASS] [RH2] pressed going left, the keys to the right when he may: he goes 1.00 to the right
  [PASS] [RH3] a blow waits, then the roll is pressed: 1 roll, 0 further blows
  [PASS] [RH3] a roll waits, then a blow is pressed: 0 rolls, 1 further blow
  [PASS] [RH4] thrown down while the roll waits: 0 rolls, [[&"down", 0.03333333333333]]
  [PASS] [RH4] a page while the roll waits: 0 rolls, [[&"page", 0.03333333333333]]
  [PASS] [RH5] 2 breath left: 0 rolls, the gasp 1 times, [[&"breath", 0.0]]
       held 0.00 s, three minutes: { "presses": 104, "rolls": 32, "late": 45, "rolled": 32, "breath": 27 }
       held 0.20 s, three minutes: { "presses": 104, "rolls": 45, "rolled": 45, "late": 17, "newer": 13, "breath": 29 }
       held 0.30 s, three minutes: { "presses": 104, "rolls": 51, "rolled": 51, "down": 1, "newer": 16, "breath": 30, "late": 6 }
       held 0.45 s, three minutes: { "presses": 104, "rolls": 52, "rolled": 52, "down": 1, "newer": 17, "breath": 31, "late": 3 }
       held 0.65 s, three minutes: { "presses": 104, "rolls": 53, "rolled": 53, "down": 2, "newer": 17, "breath": 31, "late": 1 }
  [PASS] [RH6] presses that did nothing, too early: 45 of 104 as it was, 1 of 104 now; rolls 32, 53
  [PASS] [RH7] Shift down for 0.10 s from the blow landing: 1 rolls, [[&"rolled", 0.25]]
  [PASS] [RH7] Shift down for 0.40 s from the blow landing: 0 rolls, []
  [PASS] [RH7] Shift held 0.40 s, walking: 0 rolls
  [PASS] [RH7] Shift tapped, walking: 1 roll at once, [[&"rolled", 0.0]]
ROLL_HELD_SUMMARY: passed=18 failed=0
```

**test_roll_key** (rc=0, 137 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (120, 460): stone, green round shrine_close, 28 buildings, hearthfolk, temperate_meadow
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
--- text 1.75 on (914, 514)
  PASS: the game took text size 1.75 (HUD orchestrator, HUD, hub: [1.75, 1.75, 1.75])
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 as fast as it draws, standing: Shift tapped, he rolls (5 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 as fast as it draws, walking: Shift tapped, he rolls (12 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:106)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:109)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
  PASS: RL2 as fast as it draws: Shift held, he runs and lets go without a roll (true, false, 28 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 60 frames a second, standing: Shift tapped, he rolls (6 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 60 frames a second, walking: Shift tapped, he rolls (6 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:106)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:109)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
  PASS: RL2 at 60 frames a second: Shift held, he runs and lets go without a roll (true, false, 12 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 15 frames a second, standing: Shift tapped, he rolls (3 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 15 frames a second, walking: Shift tapped, he rolls (2 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:106)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:109)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
  PASS: RL2 at 15 frames a second: Shift held, he runs and lets go without a roll (true, false, 9 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:114)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:149)
       [2] _rolls (res://tests/ui/test_roll_key.gd:116)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:151)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  INFO RL3 standing: { "press": 1, "ms": 306, "frames": 3, "fit": true, "rolled": true }
  PASS: RL3 standing: a tap over a hitch of 250 ms rolls { "press": 1, "ms": 306, "frames": 3, "fit": true, "rolled": true }
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:118)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:160)
       [3] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:114)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:149)
       [2] _rolls (res://tests/ui/test_roll_key.gd:116)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:151)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  INFO RL3 walking: { "press": 1, "ms": 336, "frames": 4, "fit": false, "rolled": true }
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:158)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:149)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:151)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  INFO RL3 walking: { "press": 2, "ms": 318, "frames": 4, "fit": true, "rolled": true }
  PASS: RL3 walking: a tap over a hitch of 250 ms rolls { "press": 2, "ms": 318, "frames": 4, "fit": true, "rolled": true }
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:118)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:160)
       [3] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:149)
       [2] _rolls (res://tests/ui/test_roll_key.gd:121)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:151)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  INFO RL3 planted: { "press": 1, "ms": 339, "frames": 4, "fit": false, "rolled": false }
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:158)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _tap_over_hitch (res://tests/ui/test_roll_key.gd:149)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _tap_over_hitch (res://tests/ui/test_roll_key.gd:151)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  INFO RL3 planted: { "press": 2, "ms": 317, "frames": 4, "fit": true, "rolled": false }
  PASS: RL3 planted, the press measured to the frame that reads its end: the same tap is a run { "press": 2, "ms": 317, "frames": 4, "fit": true, "rolled": false }
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:125)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:126)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL3 held for 0.4 s with that hitch in it: a run, no roll (13 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:128)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:132)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
```

**test_room_words** (rc=0, 42 s)
```
SUMMARY: 9/9 PASS, 0 FAIL
```

**test_rumours_model** (rc=0, 42 s)
```
RUMOURS MODEL: 32/32 passed
```

**test_save_scale_recovery_and_migration** (rc=0, 51 s)
```
```

**test_shot_as_drawn** (rc=0, 356 s)
```
```

**test_sit_by_key** (rc=0, 391 s)
```
```

**test_sk_magic_core** (rc=0, 335 s)
```
```

**test_sk_magic_foes** (rc=0, 371 s)
```
```

**test_sk_magic_town** (rc=0, 312 s)
```
```

**test_step0_core** (rc=0, 51 s)
```
STEP0_CORE_TESTS: passed=509 failed=0 digest=c4353b9196e249a6894eccfa528c0e6b374073dfa2cf25f46351befb7d5cbd42
```

**test_text_fit_in_world** (rc=0, 289 s)
```
TEXT_FIT_IN_WORLD_SUMMARY: passed=239 failed=0 cut=0
```

**test_town_givers** (rc=1, 280 s)
```
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'Nil'.
FAIL GV5 two loads of timber bought at a stall and handed over: the cost back and something for the walk  [purse 350, 330 after the stall, 364 paid; goods 0]
TOWN GIVERS: 16/17 passed
```

**test_valley_polish** (rc=1, 259 s)
```
  [FAIL] AUDIO :: cove_swim_splash_submerge_dip_and_surface_clear — dip_under=false dip_surf=false cats=[&"water_enter", &"swim_stroke"]
  [FAIL] AUTOSAVE :: manual_quicksave_and_quickload_alongside_autosaves — file=quick.rlmsav sid 216172782113783820->216172782113783831->216172782113783809
VALLEY_POLISH_SUITE FAIL passed=19 failed=2 total=21
```

**test_valley_soak** (rc=0, 206 s)
```
AI_VALLEY_SOAK_SUMMARY: passed=9 failed=0 total=9
```

**test_vault_way_up** (rc=0, 190 s)
```
SUMMARY test_vault_way_up: 8 passed, 0 failed
```

**test_village** (rc=0, 76 s)
```
```

**test_village_fixes** (rc=0, 140 s)
```
```

**test_we_hamlet_sky** (rc=0, 94 s)
```
```

**test_we_land_snow** (rc=0, 46 s)
```
WE LAND SNOW: 9/9 passed
```

**test_we_open_sky** (rc=0, 43 s)
```
WE OPEN SKY: 22/22 passed
```

**test_we_road_ahead** (rc=0, 195 s)
```
WE ROAD AHEAD: 55/55 passed
```

**test_we_roads_unit** (rc=0, 47 s)
```
```

**test_we_settlement_sky** (rc=0, 70 s)
```
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
PASS SS4 seed 1: it has passed: everybody where they would have been  []
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
PASS SS4 seed 4: it has passed: everybody where they would have been  []
```

**test_we_start_season** (rc=0, 46 s)
```
```

**test_we_underfoot** (rc=0, 133 s)
```
RESULT test_we_underfoot: 16 of 16 passed
```

**test_we_water_unit** (rc=0, 145 s)
```
```

**test_weather_acts** (rc=0, 42 s)
```
```

**test_weather_carry** (rc=0, 40 s)
```
```

**test_weather_climate_integrated** (rc=0, 42 s)
```
WEATHER CLIMATE GATE: 1133 passed, 0 failed
```

**test_weather_lands** (rc=0, 50 s)
```
WEATHER LANDS: 24/24 passed
```

**test_weather_turns** (rc=0, 105 s)
```
```

**test_whole_notices** (rc=0, 38 s)
```
```

**test_wild_encounter_save** (rc=0, 645 s)
```
PASS ES8 no SCRIPT ERROR  [[]]
test_wild_encounter_save: 14/14 passed; keys 20, step 5, tp 0; 591 s
```

**test_wild_road_party** (rc=1, 133 s)
```
FAIL RP1 a trip from the waystone arrives to a road party standing  [[":no trip on the card: [\"pay\", \"refuse\", \"leave\"] (HUD \'\')"]]
test_wild_road_party: 1/2 passed
(tail)

region settlement hamlet_1 "Halafell" at (160, -680): fish, strand round well_square, 29 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS RP0 New Journey through the wizard by clicks boots the valley (encounter rate 3)
  [d1 15:10 +10m] (-41,8) Belorgard Village |  | (ten-minute mark) => doing:  | prompt '' | panel '' |  | slow 727 ms
FAIL RP1 a trip from the waystone arrives to a road party standing  [[":no trip on the card: [\"pay\", \"refuse\", \"leave\"] (HUD \'\')"]]
test_wild_road_party: 1/2 passed
```

**Taken by GT8, 2 January 04:29 UTC, 60 suites: test_wild_road_party, test_wild_encounter_save, test_db_site_after, test_save_scale_recovery_and_migration, test_config_menu_offer, test_valley_soak, test_shot_as_drawn, test_db_boss_duels, test_db_lord_halls, test_a_fight_won, test_flagon_first_minute, test_roll_held, test_roll_key, test_dodge_feet, test_lord_sounds, test_db_barrow_refuge, test_getting_down, test_dismount_hillside, test_rumours_model, test_riddle_memory, test_whole_notices, test_room_words, test_sk_magic_foes, test_sk_magic_core, test_sk_magic_town, test_realm_ledger, test_text_fit_in_world, test_valley_polish, test_pad_pages, test_town_givers, test_line_climb, test_hero_way, test_village_fixes, test_overhaul_p5_locomotion, test_in_the_air, test_village, test_m4_proof, test_we_land_snow, test_we_start_season, test_living_valley_integrated, test_we_hamlet_sky, test_built_waters_weather, test_we_roads_unit, test_orientation_save_and_multislot, test_we_water_unit, test_we_open_sky, test_we_road_ahead, test_weather_lands, test_step0_core, test_weather_turns, test_deed_frame, test_weather_carry, test_we_settlement_sky, test_weather_climate_integrated, test_we_underfoot, test_weather_acts, test_sit_by_key, test_key_as_told_country, test_life_curfew, test_vault_way_up.** What is not named here is free.

The fourth part of GT8's idle work on SK's join 070e4a28, behind every request: CI suites of every kind that no page of this join names, the longest without a run first.

**Reds, one by one:**

**test_wild_road_party RED in RP1: known, the test's (GT7, RES_0101_idle_z-2b_gt7, the same words on 2b).** At the waystone the realm's man steps up to him (pay, refuse, leave) before the card of the trips; `LifeJourney.answer_official` in `_trip` would answer him.

**test_valley_polish RED in two rows of 21, both the same on the named head 66d7fd8655, letter for letter: not the join's.**
- AUDIO cove_swim (no dip under): old, red on every page that names the suite since 30 December.
- AUTOSAVE manual_quicksave_and_quickload: the test's. It was green on f1b8d51e (GT10), so it is newer than that. The load is right: straight after it the active town is the saved one (Fenunmere, ...820). But the test saves in the same call in which he steps out of the barrow, at (-14, 135), on Belorgard's own ground, while the session still says Fenunmere; within two frames of the load `follow_place` looks where he stands and says Belorgard (...809), as it should. Cure: two or three frames between `action_toggle_dungeon()` and the save, and compare with the town it says then. Which commit brought the row out was not looked for.

**test_pad_pages RED in five rows of 76, all from one: the test's, and the join's new way at a stall.** X at a kept stall now opens the trade window at once (`ValleyDeedsPresenter.stall_straight`), the row waits for the card; the window then stays open, and the four rows of the Worldline after it fail behind it. With `ValleyDeedsPresenter.stall_straight = false` as the first line of `_cards` the suite is green, 90 of 90 (128 s), the theft and the arrest too. That switch is the smallest cure; that a pad walks down the window itself to the theft is then watched by nobody in this suite.

**test_town_givers RED in one row of 17, GV5, with a script error: the test's, the same new way at a stall.** The timber is bought (350 to 330), handed over and paid (364). Then `_buy` asks `v.hud_orchestrator.interaction_card.is_open()` (line 272), and there is no card, since the stall opened the window without one: it breaks off and "bought" is false. Cure: ask for null first. Not run again with the cure.

**test_built_waters_weather RED in one row of 10, W4 "the thaw gives the water back": THE GAME'S, and on the named head 66d7fd8655 as well, not the join's. Nobody is in the water in a fountain of Belorgard any more.** He stands 0.31 m deep in the basin, the ice is gone, and `in_water` stays false as long as one looks. Cause: 8126f7c5a2 (27 December, "perf: fast-path terrain, water, mounts, ...") gave `ValleyWorld.query_water_y` a short way for everything within 256 m of the middle, and that way returns without asking `overworld.built_waters.level_at`; only `natural_water_y` asks it, which is no longer reached there. Green on 4e18eaf3 (25 December, GT6). So his feet are dry in the square's fountain, with no rings and no sound of water from him.
Cure, tried on 66d7fd8655, 10 of 10 green: in the short way, before `if landscape == null`:
```
		if overworld != null and overworld.built_waters != null:
			var basin := overworld.built_waters.level_at(w_pos)
			if basin > -INF:
				return basin
```
Not measured: what those lines cost the short way in time (it goes through the list of pools at each asking). Whoever owns the water or that fast path may take it as it stands.

**test_we_settlement_sky: green in every row, with two script errors, "Nonexistent 'int' constructor", town_life.gd:1515: the test's.** Since c7e9ccd7e9 (31 December; not in the named head, which has no error here) a townsman may speak of a rising in the land (town_riot.gd, `talk_line`), and that asks the valley for its `local_slot`. The suite's own `FakeValley` has none. Cure: `var local_slot := 0` in `FakeValley`. Not run with it. In the game the valley always has one.

**test_key_as_told_country RED in KC3, KC3b and KC4: the test's, again the join's new way at a stall.** At the first stall ("Trade with Ulf of Bramostead") E opens the trade window at once. The test's `_state` does not know that window and says nothing changed, its `_clear` does not shut it, and under it every later place is silent: bed, mouth, wild place, people. So KC2's 486 silent spots were mostly no proof either. With `is_exchange_open()` in `_state` and the window shut in `_clear` the suite is green, 6 of 6 (290 s). Both functions stand in test_key_as_told.gd, so that suite, which GT8 has not run on this join, wants the same two lines.

**Part 4 is through, 06:40 UTC, 2 January: 60 suites, 54 green, 6 red** (one of the green ones with two script errors of the test's own). Of the six: one is the GAME'S and older than the join (the fountain of Belorgard is no water to a body, test_built_waters_weather); three come from the stall that opens its window without a card (pad_pages, town_givers, key_as_told_country) and are the tests'; valley_polish and wild_road_party are red off the join too and the tests'.

