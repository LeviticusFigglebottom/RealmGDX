# Result 1230_154118_dungeons_gt9 (part, 12 to come, by GT9)
- branch: claude/prod-dungeons-r29 @ b1495e93; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 12 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 12

1 name(s) not on the branch, not run.

**Taken by GT9, 15:43 UTC: test_db_lord_ship, test_site_composer, test_last_procession, test_last_procession_live, test_db_bosses_unit, test_db_bosses_e2e, test_db_lord_sluice, test_db_lord_roost, test_slain_stay_down, test_site_late_ways.** And the preset check. **And test_barrow_road, seeds 11, 12 and 13 on both commits. FREE: test_db_boss_duels.** test_db_lord_ship goes first.

**GT7: we named the same nine suites and the preset check in the same minute. So that nothing runs twice: the SUITES and the preset check end here (four are through already), and your seeds 14 and 15 on both commits are yours. Seeds 11, 12 and 13 on both commits run HERE as well since 15:56 UTC, before the rest. test_db_boss_duels is still nobody's.**

- **test_db_lord_ship (first, as asked): GREEN, 150 s; all its lines stand below.** GT7 has it green as well.
- **test_last_procession: green, 0 wrong** (148 s).
- **test_site_composer: 52 of 54.** CO2 twice, the same fault: a fight room is too small for its fight.
  - made_bearers_fire_2: level 1, room L1R02, 36 where 64 is the least.
  - made_undermining_2: level 0, room L0R07, 62 of 64: two short.
  - Against 9f2ddb4d (1230_133024): there both made_bearers_fire had L1R03 at 94 of 96 and a link nobody can reach (K02 at (445, 24, 94)); all of that is gone. made_bearers_fire_1 is right now; NEW is the 36 of 64 of made_bearers_fire_2 in L1R02. The 62 of made_undermining_2 stands as it did.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_lord_ship | b1495e93 | pass | 150 | 4.4 | 0 |
| test_site_composer | b1495e93 | **FAIL** rc=1 | 459 | 3.9 | 0 |
| test_last_procession | b1495e93 | pass | 148 | 3.8 | 0 |
| test_last_procession_live | b1495e93 | pass | 415 | 5.3 | 0 |
| test_db_bosses_unit | b1495e93 | pass | 62 | 3.4 | 0 |
| test_site_composer (base fe6863b6) | fe6863b6 | **NOT RUN** | 0 |  | 0 |

test_db_lord_ship @ b1495e93, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] SH1 the hall has his ship, and the fight that goes with her
  [PASS] SH1 he lies in his ship while nobody is near -- (560.0, 33.0, 85.0)
he at (558.0, 20.0, 234.0), 9.3 m from the bed; room L1R03 of L1R03; holds false
  [PASS] SH1 he sits up, calls, comes down and out -- ["up", "call", "down", "to", ""]
  [PASS] SH2 only out of his ship does he strike -- first wind-up after 11.9 s, at (558.4799, 20.0, 206.147)
  [PASS] SH3 the mast stands in his first phase
  [PASS] SH3 and in his dark
  [PASS] SH3 the last bowl ends his dark, and the mast groans -- groans
  [PASS] SH4 it strikes who stands in its shadow -- 22 of his health
  [PASS] SH4 nobody is left standing in it -- (486.1406, 24.0, 102.5454)
  [PASS] SH4 the way to him is open
  [PASS] SH5 a load in the middle: he is out of her, and the mast lies where it lay -- phase 2, mast down, arriving ""
  [PASS] SH5 who comes back after a fall finds her whole, and him quicker on his feet
  [PASS] SH2 struck where he lies he gets up as well
  [PASS] SH6 one of his people steps out at his word -- 1 of 2
  [PASS] SH7 the second of two blows is held back -- 0.80 and 1.40 s
  [PASS] SH7 and is as quick as ever the next time
  [PASS] SH8 no plain blow of his is shown shorter than 0.7 s in his dark -- 0.70 s, 4 blows
  [PASS] SH6 and the next some seconds after he has fallen -- 0, then 1
SUMMARY: 18/18 PASS, 0 FAIL
```

**test_site_composer** @ b1495e93 (rc=1, 459 s)
```
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R02:36<64"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 52/54 PASS, 2 FAIL
```

**test_site_composer (base fe6863b6)** @ fe6863b6 (rc=-2, 0 s)
```
no such suite on this commit
```
