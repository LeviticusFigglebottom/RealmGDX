# Result 1225_113039_sk-traces_gt4 (final)
- branch: claude/cloud-sk-magic-ten as joined into claude/cloud-z-batch10; run on 303b539c, 5c5f66ad; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 16 pass, 1 not green; SCRIPT ERROR 0

**Runs on batch 10, 5c5f66ad8, which holds this branch whole:** nobody had taken it for four hours, and the joined tree is what counts now. test_every_script_loads, test_bout_and_guard and test_yard_lessons_near run for 1225_152433_z-b10-second on the same tree.

**test_rumours_journey, 11 of 12: RJ8, known (U has it), and by its numbers the test's.** She sells him the map, he pays once (130 to 118 coppers, and nothing the second time), and the map does open: 1401 cells known before, 1419 after, 18 new. The row wants more than 20 new ones. He has walked and read signposts before that, so there is little left to reveal.

What had not begun by 16:31 runs on 303b539ce, the tree of 1225_162730_z-b10-third (the last column says which); test_town_voices_live and test_z_first_hour are asked there by name and run for that request.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_sk_traces | - | PASS | 46 | 3.0 | 0 | - | 5c5f66ad |
| test_rumours_journey | - | RED (exit 1) | 566 | 4.9 | 0 | 1415 | 5c5f66ad |
| test_sk_traces_country | - | PASS | 299 | 4.9 | 0 | 1415 | 5c5f66ad |
| test_sk_river | - | PASS | 288 | 4.8 | 0 | 1414 | 5c5f66ad |
| test_sk_old_rites_country | - | PASS | 226 | 4.5 | 0 | 1415 | 5c5f66ad |
| test_sk_places | - | PASS | 208 | 4.6 | 0 | 1415 | 5c5f66ad |
| test_rumours_model | - | PASS | 46 | 3.0 | 0 | - | 5c5f66ad |
| test_sk_magic_saves | - | PASS | 653 | 5.0 | 0 | 1415 | 5c5f66ad |
| test_country_rumours | - | PASS | 177 | 4.2 | 0 | 1414 | 5c5f66ad |
| test_map_stall | - | PASS | 223 | 4.4 | 0 | 1414 | 5c5f66ad |
| test_hungry_night | - | PASS | 397 | 4.8 | 0 | 1414 | 5c5f66ad |
| test_wild_places_data | - | PASS | 46 | 3.1 | 0 | - | 303b539c |
| test_wild_places_journey | - | PASS | 299 | 4.7 | 0 | 1414 | 303b539c |
| test_dg_works_e2e | - | PASS | 259 | 5.5 | 0 | 1415 | 303b539c |
| test_sk_magic_core | - | PASS | 352 | 4.9 | 0 | 1414 | 303b539c |
| test_sk_magic_law | - | PASS | 316 | 4.9 | 0 | 1414 | 303b539c |
| test_pad_first_hour | - | PASS | 298 | 5.1 | 0 | 1414 | 303b539c |

test_rumours_journey, the failing lines:
```
FAIL RJ8 a trader sells the valley's map: paid once, every road and its band revealed  [marta_quillfeather ["matters:claim", "errand:ask", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:prices", "topic:reasons", "topic:town", "flagon:room", "family:court", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "stories:ask", "rumours:map", "rumours:tales", "rumours:other_side", "teach:charm", "farewell"] coin 130 -> 118 -> 118 cells 1401 -> 1419]
RUMOURS JOURNEY: 11/12 passed
```
