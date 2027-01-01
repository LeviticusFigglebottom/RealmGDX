# Result 0101_044939_interface-heard3-p4_gt8 (part, 1 to come, 20:27 UTC, by GT8)
- branch: claude/prod-interface-p4@b322380b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_at_ease | PASS | 0 | 267 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 134 | 0 | 0 |
| test_keys_photo | **FAIL** | 1 | 157 | 0 | 0 |
| test_town_election_day | **FAIL** | 1 | 197 | 0 | 1 |
| test_trade_window | PASS | 0 | 51 | 0 | 0 |
| test_wild_evenings_journey_probe | PASS | 0 | 602 | 0 | 1 |

**test_at_ease** (rc=0, 267 s)
```
```

**test_every_script_loads** (rc=0, 134 s)
```
```

**test_keys_photo** (rc=1, 157 s)
```
  [FAIL] PH2 :: station: it frees the mouse, and then gives it back -- ["activity"], then []
  [FAIL] PH2 :: tales_gear: it frees the mouse, and then gives it back -- ["tales"], then []
=== test_keys_come_back, flagon, alone 1 of 2: 11 passed, 2 failed ===
```

**test_town_election_day** (rc=1, 197 s)
```
FAIL ED1p planted: at 18.6 h of the eve nobody speaks of it yet
FAIL ED2 the evening before (18.7 h, after 15 nights) the inn's card and the board name them
FAIL ED3 at 18.7 h nothing yet, at 18.7 h a table and two candidates, and the seven who vote on the square  [[], crowd 0]
TOWN ELECTION DAY: 2/5 passed
```

**test_trade_window** (rc=0, 51 s)
```
```

**test_wild_evenings_journey_probe** (rc=0, 602 s)
```
    TOAST [d1 19:19] You walk with them a mile. Their leader says: They passed two farms with no smoke and no dogs. They did not stop to ask.
  LATER ["You walk with them a mile. Their leader says: They steered by a lit window that had been dark all week, and one of them wept to see it.", "You walk with them a mile. Their leader says: They passed two farms with no smoke and no dogs. They did not stop to ask."]
PASS EJ5 dark_age: the next people met tell of 'evening_ember', once, also over F5 and F9  [["You walk with them a mile. Their leader says: They steered by a lit window that had been d", "You walk with them a mile. Their leader says: They passed two farms with no smoke and no d"]]
PASS EJ6 dark_age: no SCRIPT ERROR  [[]]
test_wild_evenings_journey (dark_age, seed 11): 10/10 passed
```

**Taken by GT8, 04:53 UTC: test_every_script_loads, test_trade_window.** What is not named here is free.

