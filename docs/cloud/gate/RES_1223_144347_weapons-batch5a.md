# Result 1223_144347_weapons-batch5a (part, 15:11 UTC)
- branch: claude/pc-one-batch5 @ 6db56d50; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 3 red; SCRIPT ERROR 0

**For batch 5: claude/prod-slopes-keep is not in it (6db56d50 lacks f81463df and bd0264cb), so it has the natural slopes with all their known faults:** old saves lose their ground (test_home_land is green only on bd0264cb), and the ferry landing, three waystones, the Flagon's kitchen and the wandering minstrel are not placed (the same six warnings in the logs here).

**test_valley_mounts 111 of 112: the stable's rail.** `STABLE :: ... rail within 8 m of the road's edge — 48.7 m out, road 9.3 m`: the same number as on batch 2 (9f1d60db); green on batch 1; mended in f81463df (`RAIL_M := 7.9`). The PERF rows are green (ridden 84.5 us).

**test_valley_saddle 54 of 55: the known FIND row of batch 4** (1223_124338_weapons-batch4b, with its cause): beside the horse the stable's counter is nearer than she is, so the key opens "Harrow's Stable". It goes with the stable's place above.

**test_siege_town 13 of 14 on 6db56d50: "the siege comes to its end" is red, and before it the test prints twice `the lines' card did not open: prompt ''`: at the siege lines the key does nothing.** What is suspected: the rule of aedbd37e, "in a fight the world offers nothing to use". ValleySiege asks `ValleyKeyGate.yields(host, d)` without naming itself (valley_siege.gd:562), and in a fight that answers "not yours"; in a siege foes stand near. Two runs settle it: the same suite with that rule off by its own test switch (siege_town_rule_off, running), and on plain claude/one 818bd4e4, which does not have the rule (siege_town_on_claude_one, asked by the lead, next).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_door_in_a_fight | - | PASS | 217 | 3.7 | 0 | 122 | 6db56d50 |
| test_bout_and_guard | - | PASS | 247 | 4.2 | 0 | 122 | 6db56d50 |
| test_valley_mounts | - | RED (exit 1) | 326 | 3.7 | 0 | 244 | 6db56d50 |
| test_siege_town | - | RED (exit 1) | 471 | 3.6 | 0 | 122 | 6db56d50 |
| test_small_crown | - | PASS | 601 | 5.0 | 0 | 244 | 6db56d50 |
| test_valley_saddle | - | RED (exit 1) | 338 | 3.6 | 0 | 366 | 6db56d50 |
| test_war_march | - | PASS | 312 | 3.7 | 0 | 122 | 6db56d50 |
| siege_town_rule_off | - | PASS | 273 | 3.5 | 0 | 122 | 6db56d50 |

test_valley_mounts, the failing lines:
```
  [FAIL] STABLE :: at Belorgard's edge (25 to 60 m from the crossroads) by a road (rail within 8 m of the road's edge) — 48.7 m out, road 9.3 m
SUMMARY 111/112
```

test_siege_town, the failing lines:
```
FAIL [TOWN] the siege comes to its end: raised by the defenders, or, the walls left alone after eight days of it, a peace under them  (after 4 days: {  }; told [])
```

test_valley_saddle, the failing lines:
```
  [FAIL] FIND :: up in the riding saddle the attack key is refused and he is told of the war saddle
VALLEY_SADDLE_SUMMARY: passed=54 failed=1
```

To come: siege_town_on_claude_one
