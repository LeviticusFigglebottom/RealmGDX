# Result 0101_071025_people-three-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ 935d14da; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_first_evening_keys, test_first_evening_hall, test_talk_scenes, 07:11 UTC. **What is not named here is free.**

What is not in the table: dropped by the word of 07:17 UTC (the one sha is a3292b54da now).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | 935d14da | **FAIL** rc=-15 | 146 | 5.1 | 0 |

**test_first_evening_keys** @ 935d14da (rc=-15, 146 s)
```
... last lines:
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
    GOAL [d1 15:00 +0m] 'Find a bed for the night at the Sunken Flagon.'
QA BOOT (clicks) { "how": "clicks", "new_game_button": true, "seed_typed": 1, "experience_button": true, "begin_button": true, "boot_ms": 974, "status": "The Old Empire · Seed 1" }
  [d1 15:10 +10m] (4,8) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Find a bed for the night at the Sunken Flagon.' | prompt '' | panel '' |  | slow 84 ms
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt 
INFO his past, outside: Odile taught you your letters, years ago, in another town.
  [d1 15:20 +20m] (-20,-16) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Find a bed for the night at the Sunken Flagon.' | prompt '' | panel '' |  | slow 79 ms
INFO to the door: keys; the prompt: [@interact] Enter the Sunken Flagon
```
