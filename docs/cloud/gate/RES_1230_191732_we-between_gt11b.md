# Result 1230_191732_we-between_gt11b (part, 6 to come, 20:57 UTC, by GT11's second session)
- branch: claude/cloud-we-between @ 624d1026de; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **11 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 19:19 UTC: the suites named here; what nobody has named is free.

Still to come: test_place_shortcuts, test_wild_country_encounters, test_wild_encounter_save, test_wild_encounters_journey, test_wild_evenings_journey, test_wild_road_party

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_card_first_focus | 624d1026de | pass | 43 | 3.1 | 0 | 0 | 2 |
| test_road_quiet | 624d1026de | pass | 1 | 0 | 0 | 0 | 2 |
| test_wild_director | 624d1026de | pass | 42 | 3.1 | 0 | 0 | 2 |
| test_wild_evenings | 624d1026de | pass | 65 | 3.1 | 0 | 0 | 2 |
| test_config_live_wilds | 624d1026de | pass | 238 | 4.9 | 0 | 0 | 2 |
| test_every_script_loads | 624d1026de | pass | 152 | 3.1 | 0 | 0 | 1 |
| test_every_card | 624d1026de | pass | 573 | 4.8 | 0 | 1 | 1 |
| test_first_evening | 624d1026de | pass | 276 | 4.9 | 0 | 0 | 1 |
| test_place_shortcuts | 624d1026de | RED | 116 | 4.3 | 0 | 0 | 1 |
| test_toll_takers_strike | 624d1026de | pass | 859 | 5.2 | 0 | 1 | 1 |
| test_wayside_journey | 624d1026de | pass | 629 | 4.4 | 0 | 0 | 1 |
| test_we_wood_night | 624d1026de | pass | 377 | 5.0 | 0 | 1 | 1 |
| test_wild_country_encounters | 624d1026de | RED | 430 | 4.8 | 0 | 1 | 1 |

### test_place_shortcuts, run 1: RED (exit 1)
```
[FAIL] [PS4] what the towns' doors offer, the short way and the long, over 4 days  [2660 asked, 422 offers, 12 differ: [["day 0", (-19.0, 3.0, -19.25), [], ["town:valley:inn|(-19.0, 3.0, -19.25)|3.200|false"]], ["day 0", (-17.35369, 3.0, -20.23795), [], ["town:valley:inn|(-19.0, 3.0, -19.25)|3.200|false"]], ["day 0", (-18.81762, 3.0, -16.15136), [], ["town:valley:inn|(-19.0, 3.0, -19.25)|3.200|fal
--- last lines
  [FAIL] [PS4] what the towns' doors offer, the short way and the long, over 4 days  [2660 asked, 422 offers, 12 differ: [["day 0", (-19.0, 3.0, -19.25), [], ["town:valley:inn|(-19.0, 3.0, -19.25)|3.200|false"]], ["day 0", (-17.35369, 3.0, -20.23795), [], ["town:valley:inn|(-19.0, 3.0, -19.25)|3.200
  [PASS] [PS5] dug ground is never called clear  [2400 asked, 28 holes, 0 wrong: []]
  [PASS] [PSp] PLANTED: each shortcut gone wrong is found  [tables 1, offers 4, doors 24, earth 28]
KEY AS TOLD: 5 passed, 1 failed
```

### test_wild_country_encounters, run 1: RED (exit 1)
```
FAIL CE4 every walk-in records the ground it stands on as the world has it  [["sky_fire: biome pine_upland, the world says deepwood; facts lack biome_deepwood; town 216172782113783847 at 101 m, the world says 216172782113783847 at 73 m; near_town 0.32, want 0.51"]]
PASS CE7 no SCRIPT ERROR on the walk  [[]]
--- last lines
walk: keys 64, step 0, tp 0; checks seen 53; 381 s
test_wild_country_encounters: 7/8 passed
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
