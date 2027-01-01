# Result 0101_115840_sk-after-d_gt8 (FINAL, 12:13 UTC, by GT8)
- branch: claude/cloud-sk-after@c3bf45a3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_any_sword | PASS | 0 | 302 | 0 | 1 |
| test_every_aim_has_a_place | PASS | 0 | 208 | 0 | 0 |
| test_place_moments | PASS | 0 | 239 | 0 | 1 |
| test_place_word | PASS | 0 | 54 | 0 | 0 |
| test_player_words | **FAIL** | 1 | 164 | 0 | 1 |
| test_story_engine | PASS | 0 | 52 | 0 | 1 |

**test_any_sword** (rc=0, 302 s)
```
CHECK ok   AS10 0 SCRIPT ERROR []
```

**test_every_aim_has_a_place** (rc=0, 208 s)
```
SUMMARY 3/3
```

**test_place_moments** (rc=0, 239 s)
```
PASS PM8 no SCRIPT ERROR  [0 []]
test_place_moments: 14/14 passed
```

**test_place_word** (rc=0, 54 s)
```
test_place_word: 7/7 passed
```

**test_player_words** (rc=1, 164 s)
```
  [FAIL] [PW11] Ser Aldric is in his yard when the first line says he is (and by his hours not at dusk) -- ["Sleep at the Flagon, and ask Ser Aldric in the morning.", "from Morning into Dusk, 08:00 to 17:30"]
PLAYER WORDS SUMMARY: passed=10 failed=1
(tail)
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
  [PASS] [PW4] the valley's pages are in plain words -- 24 pages, 0 words
  [PASS] [PW5] one year on every page -- the Chronicle 5, the almanac YEAR 5, the pause menu Ciderfall, Year 5 · Afternoon
PLAYER WORDS SUMMARY: passed=10 failed=1
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
ERROR: 1 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
```

**test_story_engine** (rc=0, 52 s)
```
PASS SE6d a week on somebody has a word, once, for three weeks; the dead have none; a year on it is talk  [[["met", false, true, true, false, "met", 2], ["missed", false, true, true, false, "passed", 2], ["dead", false, false, true, false, "passed", 2]]]
SUMMARY 21/21
```

**Taken by GT8, 12:01 UTC: test_place_word, test_place_moments, test_story_engine, test_any_sword, test_player_words, test_every_aim_has_a_place.** What is not named here is free.

**GT8's six on c3bf45a3: five green (place_word, place_moments, story_engine, any_sword, every_aim_has_a_place); test_player_words 10 of 11, PW11 red by an old number in the test.** Since 6c63377010 ("Ser Aldric in his yard until evening") his hours on the yard read "from Morning into Dusk, 08:00 to 17:30"; the row still wants "08:00 to 13:00" (test_player_words.gd:142). The words of the aim ("ask Ser Aldric in the morning") are right and he is in the yard all morning. Cure: "08:00 to 17:30" in the row. It will be red on every sha that holds that commit.

