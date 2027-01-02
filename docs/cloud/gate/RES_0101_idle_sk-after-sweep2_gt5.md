# Result 0101_idle_sk-after-sweep2_gt5 (FINAL, 04:38 UTC, by GT5; 55 of 55)
- taken by GT5, 2027-01-02 02:25 UTC
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_sk_magic_law | PASS | 412 | 5.5 | 0 | 1 |
| test_sk_magic_law_rules | PASS | 61 | 3.7 | 0 | 0 |
| test_sk_river_keys | PASS | 67 | 3.5 | 0 | 0 |
| test_skirts | PASS | 140 | 3.6 | 0 | 0 |
| test_snow_cover | PASS | 52 | 3.6 | 0 | 0 |
| test_sk_street_eyes | **red** (exit 1) | 314 | 5.2 | 0 | 0 |
| test_slip_out | PASS | 286 | 3.6 | 0 | 0 |
| test_sound_and_parking | PASS | 65 | 3.6 | 0 | 0 |
| test_stand_tick | PASS | 60 | 3.7 | 0 | 0 |
| test_snow_rule | PASS | 215 | 4.4 | 0 | 0 |
| test_swim_and_needs | PASS | 58 | 3.6 | 0 | 0 |
| test_swim_pose | PASS | 199 | 3.7 | 0 | 0 |
| test_step_slopes | PASS | 719 | 3.7 | 0 | 0 |
| test_story_fight_fall | PASS | 62 | 3.6 | 0 | 0 |
| test_story_wishes | PASS | 218 | 5.0 | 0 | 0 |
| test_swing_contact | PASS | 80 | 3.6 | 0 | 0 |
| test_table_sets | PASS | 53 | 3.6 | 0 | 0 |
| test_stop_and_ask | PASS | 1288 | 5.5 | 0 | 1 |
| test_take_seat_e2e | PASS | 233 | 5.1 | 0 | 1 |
| test_tavern_interior | PASS | 149 | 4.5 | 0 | 0 |
| test_ui_safe_zone | PASS | 103 | 4.0 | 0 | 2 |
| test_ui_scale_limit | PASS | 77 | 3.7 | 0 | 0 |
| test_vault_lodgers | PASS | 76 | 5.5 | 0 | 0 |
| test_vault_warden_body | PASS | 57 | 3.7 | 0 | 0 |
| test_voice_choice | PASS | 50 | 3.6 | 0 | 0 |
| test_village_ground | PASS | 136 | 3.7 | 0 | 0 |
| test_wall_step | PASS | 158 | 3.9 | 0 | 0 |
| test_water | PASS | 117 | 4.4 | 0 | 0 |
| test_wayside_model | PASS | 49 | 3.7 | 0 | 0 |
| test_wayside_things | PASS | 53 | 3.6 | 0 | 0 |
| test_throwing | PASS | 204 | 5.0 | 0 | 0 |
| test_told_spell_keys | PASS | 257 | 5.3 | 0 | 0 |
| test_torch_at_brazier | PASS | 184 | 5.2 | 0 | 0 |
| test_town_acts | PASS | 62 | 3.6 | 0 | 0 |
| test_town_council_hall | PASS | 266 | 5.3 | 0 | 1 |
| test_town_fair | PASS | 54 | 3.6 | 0 | 0 |
| test_town_inn_bed | PASS | 378 | 5.4 | 0 | 1 |
| test_town_matters | PASS | 59 | 3.6 | 0 | 0 |
| test_town_penance | PASS | 404 | 5.4 | 0 | 0 |
| test_toll_takers_strike | **red** (exit 1) | 1679 | 5.8 | 1 | 1 |
| test_town_pride | PASS | 139 | 3.6 | 0 | 0 |
| test_town_talk_names | PASS | 66 | 3.6 | 0 | 0 |
| test_two_countries | PASS | 851 | 5.4 | 0 | 0 |
| test_valley_crime_chain | PASS | 62 | 3.6 | 0 | 0 |
| test_valley_extended_wiring_save | PASS | 66 | 3.8 | 0 | 1 |
| test_valley_ground | PASS | 163 | 3.7 | 0 | 0 |
| test_valley_life_hook | PASS | 146 | 4.8 | 0 | 0 |
| test_valley_matter_perf | PASS | 137 | 3.7 | 0 | 0 |
| test_valley_quest_board | PASS | 60 | 3.6 | 0 | 0 |
| test_valley_cold_site | **no end** (cut at 1800 s) | 1800 | 3.7 | 0 | 0 |
| test_valley_saddle | PASS | 336 | 5.5 | 0 | 2 |
| test_valley_town_voices | **red** (exit 1) | 86 | 3.6 | 0 | 0 |
| test_valley_site_dungeon_mount | PASS | 437 | 6.8 | 0 | 3 |
| test_sk_street_eyes_again | **red** (exit 1) | 271 | 5.1 | 0 | 1 |
| test_villains_hear_journey | PASS | 1081 | 5.3 | 0 | 2 |



### test_sk_street_eyes: failing lines
```
FAIL SE3 Flame beside them: they start back  [["maelis_coin", 2.60192275047302, 11.4946603775024, { "mood": "", "back": [], "fled": [], "look": [], "said": [], "cast": [true, true, "harm"] }]]
```

### test_toll_takers_strike: failing lines
```
FAIL TT1 walking the road, two toll-takers wait ahead (seed 0)
SCRIPT ERROR: Trying to assign invalid previously freed instance.
```

### test_valley_cold_site: failing lines
```
   at: is_task_completed (core/object/worker_thread_pool.cpp:397)
   GDScript backtrace (most recent call first):
       [0] _end (res://scenes/valley/tests/test_valley_cold_site.gd:41)
ERROR: Invalid Task ID
   at: is_task_completed (core/object/worker_thread_pool.cpp:397)
   GDScript backtrace (most recent call first):
       [0] _end (res://scenes/valley/tests/test_valley_cold_site.gd:41)
ERROR: Invalid Task ID
   at: is_task_completed (core/object/worker_thread_pool.cpp:397)
   GDScript backtrace (most recent call first):
       [0] _end (res://scenes/valley/tests/test_valley_cold_site.gd:41)
ERROR: Invalid Task ID
   at: is_task_completed (core/object/worker_thread_pool.cpp:397)
   GDScript backtrace (most recent call first):
       [0] _end (res://scenes/valley/tests/test_valley_cold_site.gd:41)
```

### test_valley_town_voices: failing lines
```
CHECK FAIL TV3 passers-by bark about the fire (4 of 4 barks in 6 hours) [["town.bark.fire.here", "Buckets! Quick!"], ["town.bark.fire.here", "Wet the roofs!"], ["town.bark.fire.here", "It\'s spreading!"], ["town.bark.fire.here", "Fire! Buckets!"]]
TEST valley_town_voices FAIL (18 checks, 1 failed)
```

### test_sk_street_eyes_again: failing lines
```
FAIL SE3 Flame beside them: they start back  [["marta_quillfeather", 2.60192179679871, 3.34866213798523, { "mood": "licensed", "back": ["marta_quillfeather"], "fled": [], "look": [], "said": [], "cast": [true, true, "charged"] }]]
```

## Notes
- Nobody asked for these; they run behind every request. **GT3: the last 60 names of your "still GT3's" list as it stood at 02:21 UTC (test_sk_magic_law to test_wayside_things); please leave them out.**
- test_sk_street_eyes, 9 of 10: SE3 comes and goes (red, then green on the repeat, on an older page too). In this run the Flame fan is booked as "harm", so it struck somebody, and then the street's rules for a mere show do not apply; Maelis did run, she was 11.5 m off a moment later. Runs again.
- test_toll_takers_strike: **no fault; green on this same commit with another runner (1791 s).** In my run he walked for 27 minutes and met four toll-takers where the suite looks for a pair ("waits ahead: highwaymen (4)"); with no more seeds to try it gave up at TT1. The SCRIPT ERROR is its own tidying up after that.
- GT6 has them on the same build
- test_valley_cold_site: no end here, **green in 90 s with GT6 on the same build; a race in the test.** Its `_end` asks `WorkerThreadPool.is_task_completed` every frame; if the task has been collected already the pool answers "Invalid Task ID" and never true, and the suite waits for ever (50 MB of log). For SK: leave the loop when the caster's job is gone. In a full run it can hang like test_stalls_open.
GT6 and I had taken the same last fifty within a minute; what I have not begun is GT6's.
- test_valley_town_voices, TV3: **old**, red on 86ae5988, e7710a3f and 9ea60e94 too, and with GT6 on this build. In six hours there are 4 barks, all of them about the fire, as wanted; the row asks for more of them.
- test_sk_street_eyes, second run: SE3 red again, but for another reason, by 5 cm: Marta does start back (mood licensed, `back` names her), from 2.60 to 3.35 m, and the row wants 0.8 m. So what the player sees is there in both runs; the row is fussy about who stands nearest and how much room there is behind them. For SK, if at all.
