# Result 1224_233500_switch-config_gt6 (complete, by GT6)
- branch: claude/pc-country-on @ 4d04747b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 26; leak or orphan lines: 2

Taken by GT6, 25 December 01:59 UTC: test_config_live_people, test_config_live_quests, test_config_live_magic, test_config_live_camera, test_config_live_road_sims, test_config_live_wilds, which stood in nobody's RES file any more. claude/pc-country-on 4d04747b, REALM_REGION unset. A row marked (country_off) is the same suite with REALM_REGION=0.

## Whose the reds are
- **test_config_live_people: not the switch's.** The same row alone is red with the country off: `dialogue.quirk_tics` at 0.0 and at 1.0 give the same talk. Every newest earlier row of the suite on the hub was green, so something in next6 did it. It also prints 13 script errors, at `valley_deeds.gd:140`: `int(s.get(&"active_settlement_id"))` where the test's stand-in session has no such field. The game's own session has it, so that is the test's; whether it is also why the tics no longer show is not tried.
- **test_config_live_quests: not the switch's.** The same row alone is red with the country off: `quests.complication_rate` at 2.0 and at 1.0 give the same quests over 14 days (6 quests, 1 nudge, 6 spawned).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_config_live_people | 4d04747b | **FAIL** rc=1 | 38 | 2.7 | 13 |
| test_config_live_quests | 4d04747b | **FAIL** rc=1 | 34 | 2.6 | 0 |
| test_config_live_magic | 4d04747b | pass | 74 | 2.9 | 0 |
| test_config_live_camera | 4d04747b | pass | 151 | 4.0 | 0 |
| test_config_live_road_sims | 4d04747b | pass | 40 | 2.6 | 0 |
| test_config_live_wilds | 4d04747b | pass | 231 | 4.4 | 0 |
| test_config_live_people (country_off) | 4d04747b | **FAIL** rc=1 | 42 | 2.7 | 13 |
| test_config_live_quests (country_off) | 4d04747b | **FAIL** rc=1 | 40 | 2.6 | 0 |

**test_config_live_people** @ 4d04747b (rc=1, 38 s)
```
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
CHECK FAIL dialogue.quirk_tics: 0.0 against 1.0 changes the talk [[{ "who": 72057594037927937, "text": "Blast it, another wan vs [[{ "who": 72057594037927937, "text": "Blast it, another wan
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
TEST config_live_people FAIL (27 checks, 1 failed)
```

**test_config_live_quests** @ 4d04747b (rc=1, 34 s)
```
CHECK FAIL quests.complication_rate: 2.0 against 1.0 changes the valley's quests over 14 days 6 quests, 1 nudges, 6 spawned: [["succession", "active", "simmer", 0, "", 3, false, 1038360, "@-1", ""], ["heresy", "active", "hidden", 0, "", 3, false, 1054080
TEST config_live_quests FAIL (11 checks, 1 failed)
```

**test_config_live_people (country_off)** @ 4d04747b (rc=1, 42 s)
```
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
CHECK FAIL dialogue.quirk_tics: 0.0 against 1.0 changes the talk [[{ "who": 72057594037927937, "text": "Blast it, another wan vs [[{ "who": 72057594037927937, "text": "Blast it, another wan
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
TEST config_live_people FAIL (27 checks, 1 failed)
```

**test_config_live_quests (country_off)** @ 4d04747b (rc=1, 40 s)
```
CHECK FAIL quests.complication_rate: 2.0 against 1.0 changes the valley's quests over 14 days 6 quests, 1 nudges, 6 spawned: [["succession", "active", "simmer", 0, "", 3, false, 1038360, "@-1", ""], ["heresy", "active", "hidden", 0, "", 3, false, 1054080
TEST config_live_quests FAIL (11 checks, 1 failed)
```
