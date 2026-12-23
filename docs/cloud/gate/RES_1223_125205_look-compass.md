# Result 1223_125205_look-compass (final, 13:25 UTC, by GT8)
- branch: claude/prod-ui-compass@c09edd67; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| BASE_test_flagon_first_minute | 1 | 93 | 0 | 1 |
| BASE_test_hud_layout | 0 | 74 | 0 | 0 |
| BASE_test_onboarding_card_height | 1 | 7 | 0 | 0 |
| BASE_test_valley_polish | 1 | 407 | 0 | 10 |
| alone_test_overhaul_p6b_live_combat | 0 | 232 | 0 | 2 |
| compass_goal_mended_copy | 1 | 0 | 1 | 0 |
| compass_goal_mended_copy2 | 1 | 134 | 0 | 1 |
| test_cartography_integrated | 0 | 48 | 0 | 0 |
| test_colour_not_alone | 0 | 39 | 0 | 0 |
| test_compass_goal | 1 | 1 | 1 | 0 |
| test_first_look | 0 | 184 | 0 | 1 |
| test_flagon_first_minute | 1 | 109 | 0 | 1 |
| test_hud_layout | 1 | 48 | 0 | 0 |
| test_input_and_prefs_wiring | 0 | 33 | 0 | 0 |
| test_living_valley_integrated | 0 | 338 | 0 | 1 |
| test_onboarding_card_height | 1 | 7 | 0 | 0 |
| test_orientation_card_moves_on | 1 | 118 | 0 | 1 |
| test_orientation_line | 0 | 39 | 0 | 0 |
| test_orientation_live | 0 | 351 | 0 | 2 |
| test_orientation_never_sticks | 0 | 33 | 0 | 0 |
| test_orientation_save_and_multislot | 0 | 65 | 0 | 1 |
| test_overhaul_p6b_live_combat | 137 | 155 | 0 | 0 |
| test_pad_first_hour | 0 | 315 | 0 | 1 |
| test_player_screens | 0 | 51 | 0 | 0 |
| test_qa_first_hour_and_save_fuzz_bot | 0 | 42 | 0 | 0 |
| test_settlement_reasons | 0 | 167 | 0 | 1 |
| test_ten_screens_host | 0 | 52 | 0 | 0 |
| test_ui_safe_zone | 0 | 98 | 0 | 0 |
| test_valley_polish | 1 | 490 | 0 | 10 |
| test_voice_slips | 0 | 192 | 0 | 1 |
| test_your_place | 0 | 347 | 0 | 1 |
| test_z_e_rule | 0 | 278 | 0 | 1 |
| test_z_first_hour | 0 | 213 | 0 | 1 |

**BASE_test_flagon_first_minute** (rc=1, 93 s)
```
  [FAIL] [FF01] the valley's quiet HUD in the inn -- vitals 0.35 weapons 1.00 words 0 spell bar 0.00
FLAGON_FIRST_MINUTE_SUMMARY: passed=6 failed=1
(tail)
Dungeon: loaded from cache
InnEvening: region collision for 36 of 56 chunks near the spawn and the regulars in 97 ms; the rest in the background
Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
InnEvening: ready in 16549 ms { &"generate": 397, &"region": 5539, &"world_mesh": 1985, &"set": 2667, &"people": 5961, &"total": 16549 }
  [PASS] [FF06] built behind play, the room is dressed the same -- built true in 17065 ms; chair voxels left before the fire 0, soot on the jambs 432, flames in the firebox 1, world HUD { "eb.onboarding": 8.515, "eb.calendar_toasts": 2.526, "eb.screens_host": 4.455, "eb.dev_console": 1.804, "eb.pill
FLAGON_FIRST_MINUTE_SUMMARY: passed=6 failed=1
WARNING: 146 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**BASE_test_hud_layout** (rc=0, 74 s)
```
```

**BASE_test_onboarding_card_height** (rc=1, 7 s)
```
  [FAIL] CH1 :: the arrival beats and the notes, worst 244 -- [["beat 0", 244.0]]
ONBOARDING CARD HEIGHT: FAIL (5 checks, 1 failed)
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] CH1 :: the arrival beats and the notes, worst 244 -- [["beat 0", 244.0]]
  [PASS] CH2 :: 104 cards of the guided road, worst 216 -- []
  [PASS] CH3 :: each still says what to do -- []
  [PASS] CH4 :: the journal keeps the full words -- []
  [PASS] CH5 :: planted: the full words are 328 -- 
ONBOARDING CARD HEIGHT: FAIL (5 checks, 1 failed)
```

**BASE_test_valley_polish** (rc=1, 407 s)
```
  [FAIL] INPUT :: zero_raw_key_inputmap_action_routing_verified — player_keys_open_nothing=true dev_f8_opens=true f8_closes=true book=true esc=true ctrl_f1_hints=true dev_f2_only_burns=true E_shift=0->0 E_grain=0->0
VALLEY_POLISH_SUITE FAIL passed=20 failed=1 total=21
(tail)
  [PASS] LAUNCHER :: start_world_valley_mounts_full_stack_with_menu_return — scene=valley stack_ok=true btn=true
  [PASS] LAUNCHER :: return_to_menu_tears_down_valley_with_0_orphans_and_discovers_saves — saves=2 orphans=0 lpf=0 paused=false
  [PASS] LAUNCHER :: launcher_teardown_0_orphans — orphans=0
  [PASS] TEARDOWN :: zero_orphan_nodes_at_suite_exit — orphans=0 lpf=0
DETERMINISTIC_DIGEST=2f790f10360b1b04661b159117a8553e4282c6a78e989ef5d4e4776a0b263c3a
VALLEY_POLISH_SUITE FAIL passed=20 failed=1 total=21
WARNING: 484 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**alone_test_overhaul_p6b_live_combat** (rc=0, 232 s)
```
PHASE6B_LIVE_COMBAT_SUMMARY: passed=10 failed=0 total=10
```

**compass_goal_mended_copy** (rc=1, 0 s)
```
SCRIPT ERROR: Parse Error: Cannot call non-static function "call()" on the class "res://quests/quest_goal.gd" directly. Make an instance instead.
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Cannot call non-static function "call()" on the class "res://quests/quest_goal.gd" directly. Make an instance instead.
          at: GDScript::reload (res://tests/ui/test_compass_goal_gt8.gd:408)
ERROR: Failed to load script "res://tests/ui/test_compass_goal_gt8.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**compass_goal_mended_copy2** (rc=1, 134 s)
```
CHECK FAIL CG2: Ser Aldric walks and the mark goes with him (worst 12.55 degrees, it moved 0) 
CHECK FAIL CG15: at (1280, 720) the banner, the lock mark, talk over a head and the prompt's side are true [3960.11474609375, 1079.56091308594, 1079.56091308594, [0.0, 1.0]]
CHECK FAIL CG15: at (1920, 1080) the banner, the lock mark, talk over a head and the prompt's side are true [3964.57495117188, 1079.56091308594, 1079.56091308594, [0.0, 1.0]]
CHECK FAIL CG15: at (2560, 1440) the banner, the lock mark, talk over a head and the prompt's side are true [3964.60180664062, 1079.56103515625, 1079.56103515625, [0.0, 1.0]]
CHECK FAIL CG15: at (3440, 1440) the banner, the lock mark, talk over a head and the prompt's side are true [3964.43798828125, 1079.56091308594, 1079.56091308594, [0.0, 1.0]]
CHECK FAIL CG16: 30 to 40 cm over a head of 0.00 m and one of 0.00 m; Ser Aldric stands 0.00 m []
TEST compass_goal FAIL (39 checks, 6 failed)
```

**test_cartography_integrated** (rc=0, 48 s)
```
=== CARTOGRAPHY GATE SUMMARY: 21 passed, 0 failed (15122 ms) -> PASS ===
```

**test_colour_not_alone** (rc=0, 39 s)
```
```

**test_compass_goal** (rc=1, 1 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "over" declared in this scope.
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: There is already a variable named "over" declared in this scope.
          at: GDScript::reload (res://tests/ui/test_compass_goal.gd:406)
ERROR: Failed to load script "res://tests/ui/test_compass_goal.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**test_first_look** (rc=0, 184 s)
```
FIRST_LOOK_SUMMARY: passed=15 failed=0
```

**test_flagon_first_minute** (rc=1, 109 s)
```
  [FAIL] [FF01] the valley's quiet HUD in the inn -- vitals 0.35 weapons 1.00 words 0 spell bar 0.00
FLAGON_FIRST_MINUTE_SUMMARY: passed=6 failed=1
(tail)
Dungeon: loaded from cache
InnEvening: region collision for 36 of 56 chunks near the spawn and the regulars in 278 ms; the rest in the background
Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
InnEvening: ready in 19237 ms { &"generate": 498, &"region": 7092, &"world_mesh": 2164, &"set": 2544, &"people": 6939, &"total": 19237 }
  [PASS] [FF06] built behind play, the room is dressed the same -- built true in 19761 ms; chair voxels left before the fire 0, soot on the jambs 432, flames in the firebox 1, world HUD { "eb.onboarding": 9.682, "eb.calendar_toasts": 2.525, "eb.screens_host": 4.28, "eb.dev_console": 1.79, "eb.pill":
FLAGON_FIRST_MINUTE_SUMMARY: passed=6 failed=1
WARNING: 146 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_hud_layout** (rc=1, 48 s)
```
FAIL L9 locked target bar shows poise 0.3 inside the compass region  [[P: (600.0, 100.0), S: (400.0, 95.0)], [P: (504.0, 32.0), S: (592.0, 150.0)], 0.3]
(tail)
ok   L11 a landmark dead ahead to the north sits on the notch
ok   L11 looking east reads east (body)
ok   L11 a landmark dead ahead to the east sits on the notch
ok   L11 looking south reads south (body)
ok   L11 a landmark dead ahead to the south sits on the notch
ok   L11 looking west reads west (body)
ok   L11 a landmark dead ahead to the west sits on the notch
test_hud_layout: 124 checks, 1 failed
```

**test_input_and_prefs_wiring** (rc=0, 33 s)
```
```

**test_living_valley_integrated** (rc=0, 338 s)
```
LIVING_VALLEY_INTEGRATED ALL_PASS passed=29 failed=0 total=29
```

**test_onboarding_card_height** (rc=1, 7 s)
```
  [FAIL] CH1 :: the arrival beats and the notes, worst 244 -- [["beat 0", 244.0]]
ONBOARDING CARD HEIGHT: FAIL (5 checks, 1 failed)
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] CH1 :: the arrival beats and the notes, worst 244 -- [["beat 0", 244.0]]
  [PASS] CH2 :: 104 cards of the guided road, worst 216 -- []
  [PASS] CH3 :: each still says what to do -- []
  [PASS] CH4 :: the journal keeps the full words -- []
  [PASS] CH5 :: planted: the full words are 328 -- 
ONBOARDING CARD HEIGHT: FAIL (5 checks, 1 failed)
```

**test_orientation_card_moves_on** (rc=1, 118 s)
```
  FAIL OM1 a night taken before the Flagon was entered: in the morning the card asks for the market  ["arrival", "rest", "A Night Under the Flagon\'s Roof"]
  FAIL OM2 a lesson struck before the yard's card counts  [1, { "ahead": { "yard.light": 1 }, "arrival_tick": 2875140, "bought_base": 0, "card_hidden": false, "coin_cp": 0, "done": ["arrival", "welcome"], "drive": "drive.debt", "finished_tick": -1, "flavour": "blade", "items": [], "marta": 1, "night_over": 0, "offer_pending": false, "offered_tick": 2875140, "pinned": ["arrival", "welcome", "rest"], "progress": { "rested": 1 }, "rest_base": 0, "rewarded": ["arrival", "welcome"], "schema_version": 1, "set_aside": [], "started_tick": 2875140, "status": "active", "step": 2, "step_tick": 2875140 }]
  FAIL OM3 an old save with the card stuck moves on by itself  ["welcome", "rest"]
  FAIL OM4 no night at all: gone in the forenoon, not before  [[1380, "arrival"], "arrival"]
ORIENTATION MOVES ON: FAIL (4 checks, 4 failed)
```

**test_orientation_line** (rc=0, 39 s)
```
```

**test_orientation_live** (rc=0, 351 s)
```
PROD_QUEST_LIVE: passed=19 failed=0
```

**test_orientation_never_sticks** (rc=0, 33 s)
```
CHECK ok   ON4 a step passed over is closed in the journal and pays its gift once [true, ["arrival", "welcome", "rest", "yard"], ["errand", "road"], 50]
```

**test_orientation_save_and_multislot** (rc=0, 65 s)
```
```

**test_overhaul_p6b_live_combat** (rc=137, 155 s)
```
(tail)
         [3] interact_candidates (res://scenes/valley/living_valley.gd:3267)
         [4] interact_target (res://scenes/valley/living_valley.gd:3330)
         [5] key_use (res://scenes/valley/living_valley.gd:3355)
         [6] interact_prompt (res://scenes/valley/living_valley.gd:3344)
         [7] _resolve_parent_proximity_prompt (res://scenes/valley/valley_hud.gd:1207)
         [8] _sync_prompt (res://scenes/valley/valley_hud.gd:1166)
         [9] _process (res://scenes/valley/valley_hud.gd:1052)
/home/user/gt8/g.sh: line 8: 16602 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**test_pad_first_hour** (rc=0, 315 s)
```
=== test_pad_first_hour: 48 passed, 0 failed ===
```

**test_player_screens** (rc=0, 51 s)
```
PLAYER SCREENS SUITE: PASS (34/34 passed, failed=0, 8713 ms)
```

**test_qa_first_hour_and_save_fuzz_bot** (rc=0, 42 s)
```
ok   [FUZZ_1_MARKET] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
ok   [FUZZ_2_QUEST] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
ok   [FUZZ_3_DEED] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
ok   [FUZZ_4_FINAL] SaveGame.validate_file passed Format-3 CRC/TLV/END_ verification
```

**test_settlement_reasons** (rc=0, 167 s)
```
SETTLEMENT REASONS: PASS (53 passed, 0 failed)
SUMMARY 53/53
```

**test_ten_screens_host** (rc=0, 52 s)
```
TEN SCREENS & HUD SUITE: PASS (19/19 passed, failed=0, 17216 ms)
```

**test_ui_safe_zone** (rc=0, 98 s)
```
SUMMARY 382/382
```

**test_valley_polish** (rc=1, 490 s)
```
  [FAIL] INPUT :: zero_raw_key_inputmap_action_routing_verified — player_keys_open_nothing=true dev_f8_opens=true f8_closes=true book=true esc=true ctrl_f1_hints=true dev_f2_only_burns=true E_shift=0->0 E_grain=0->0
VALLEY_POLISH_SUITE FAIL passed=20 failed=1 total=21
(tail)
  [PASS] LAUNCHER :: start_world_valley_mounts_full_stack_with_menu_return — scene=valley stack_ok=true btn=true
  [PASS] LAUNCHER :: return_to_menu_tears_down_valley_with_0_orphans_and_discovers_saves — saves=2 orphans=0 lpf=0 paused=false
  [PASS] LAUNCHER :: launcher_teardown_0_orphans — orphans=0
  [PASS] TEARDOWN :: zero_orphan_nodes_at_suite_exit — orphans=0 lpf=0
DETERMINISTIC_DIGEST=2f790f10360b1b04661b159117a8553e4282c6a78e989ef5d4e4776a0b263c3a
VALLEY_POLISH_SUITE FAIL passed=20 failed=1 total=21
WARNING: 484 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_voice_slips** (rc=0, 192 s)
```
PASS VS6 0 SCRIPT ERRORs
```

**test_your_place** (rc=0, 347 s)
```
```

**test_z_e_rule** (rc=0, 278 s)
```
Z E RULE: 8/8 passed
```

**test_z_first_hour** (rc=0, 213 s)
```
FIRST HOUR: 5 passed, 0 failed
```

**test_compass_goal does not load:** "There is already a variable named "over" declared in this scope" at line 406 (the first is at 254). Nothing of it runs on c09edd67. To have a verdict all the same, GT8 runs a copy in which only the second one is renamed (`overs`, lines 406, 410, 413, 414): the row compass_goal_mended_copy. The branch itself is untouched.

Behind it stands a second one, at line 408: `Goal.call(&"_resident", ...)` on the script itself ("Cannot call non-static function "call()" on the class"). Written `Goal._resident(v, a.speaker)` in the copy: row compass_goal_mended_copy2. (compass_goal_mended_copy has only the first mend and does not load.)

**test_orientation_card_moves_on: 4 of 4 red** on c09edd67 (OM1 to OM4: the card does not move on). Whether the base has it: GT6 runs it on af736fff (1223_125825).

**The mended copy loads and runs: 33 of 39 checks green, 6 red.**
- **CG2:** when Ser Aldric is moved, the mark does not go with him (it moved 0 degrees; 12.55 off at worst). No window is involved in this one.
- **CG16:** no resident with a rig was found ("0.00 m and one of 0.00 m"), nor a height for Aldric, so the banner's height was not measured at all. Headless may be the reason; not traced.
- **CG15, four sizes:** banner, lock mark and talk are 1080 to 3960 px off, almost the same at every size. That smells of a window that is not really resized without a display: the number only, no verdict; please look on the PC.

test_orientation_live, test_your_place, line, never_sticks, save_and_multislot and the save fuzz bot are green.

- **test_orientation_card_moves_on: red on the base too** (af736fff, GT6 in 1223_125825: the same four). Not the compass.
- test_overhaul_p6b_live_combat: rc 137 is the kernel killing it for memory beside three others, no verdict; it runs again almost alone (alone_).
- **test_hud_layout L9** (locked target bar inside the compass region) and **test_onboarding_card_height CH1** (beat 0 is 244 high) are red; both being run on af736fff (BASE_).
- **test_hud_layout L9 is this branch's red:** green on af736fff. The target bar of a locked foe is no longer where the test wants it inside the compass region (the FAIL line below has the numbers).
- test_onboarding_card_height CH1: red on the base too (the same 244). Not the compass.
- test_flagon_first_minute FF01 (vitals 0.35, weapons 1.00 in the inn) and test_valley_polish INPUT are red; both being run on af736fff. The one SCRIPT ERROR once shown for test_voice_slips was the words "0 SCRIPT ERRORs" in its own report.
- L9 in numbers: the bar reaches y 195 where the region ends at 182, 13 px too low.
- **test_overhaul_p6b_live_combat, alone: 10 of 10 green.** test_player_screens, test_settlement_reasons, test_z_e_rule green.
- test_flagon_first_minute FF01: red on the base too, the same numbers. Not the compass.
- test_valley_polish INPUT: red on the base too, the same line. Not the compass.

**In all, of 26 suites:** the compass's own reds are test_compass_goal (does not load; mended, CG2 and the ones that want a screen) and test_hud_layout L9. Red on the base as well: card_moves_on, card_height CH1, flagon FF01, valley_polish INPUT. The other 20 are green.


