# Result 1223_182359_first-morning (final)
- branch: claude/pc-playtest3 (frozen, the first morning is inside)  @ 5ab9c11b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 16 pass, 3 red; SCRIPT ERROR 0

**20 of 21 green; the one red is the trunk's old one. The first morning brings no red of its own.**

**Run on the frozen playtest tree, claude/pc-playtest3 5ab9c11b, not on the lane branch (lead, 14:26 ET).** Four of the 21 were already run on this very sha in the playtest round and are green: test_z_first_hour (187 s), test_z_audit2 (261 s), test_z_leftovers (81 s), test_z_one_on_the_way (129 s), see RES_1223_155637_one-playtest3_c.md. The other 17 are below.

**test_player_words 10 of 11, PW3: an old red, not the first morning's.** 81 words on the title's pages, on the settings' controls page: builders' words in the actions' descriptions, which the player reads there. The same number was red on 83245ec2 and on 5f10b7bc before it (RES_1223_123238_worldgen). The rows on the valley's pages and the codex (PW1, PW4) are green. Repeated: the same; **on claude/one 818bd4e4: red the same way (see the rows).**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 123 | 2.2 | 0 | - | 5ab9c11b |
| test_z_opening_hour | - | PASS | 30 | 2.3 | 0 | - | 5ab9c11b |
| test_first_morning | - | PASS | 109 | 3.2 | 0 | 122 | 5ab9c11b |
| test_q6_morning_errand | - | PASS | 131 | 3.2 | 0 | 122 | 5ab9c11b |
| test_orientation_card_moves_on | - | PASS | 85 | 3.1 | 0 | 122 | 5ab9c11b |
| test_compass_goal | - | PASS | 83 | 3.4 | 0 | 122 | 5ab9c11b |
| test_first_look | - | PASS | 113 | 3.5 | 0 | 122 | 5ab9c11b |
| test_journey_experiences | - | PASS | 105 | 3.6 | 0 | 244 | 5ab9c11b |
| test_orientation_live | - | PASS | 198 | 4.5 | 0 | 366 | 5ab9c11b |
| test_flagon_night_counts | - | PASS | 230 | 3.5 | 0 | 366 | 5ab9c11b |
| test_l10n_runtime_leak_audit | - | PASS | 38 | 2.2 | 0 | - | 5ab9c11b |
| test_l10n_string_table | - | PASS | 2 | 0.0 | 0 | - | 5ab9c11b |
| test_martas_room | - | PASS | 93 | 4.8 | 0 | 122 | 5ab9c11b |
| test_map_truth | - | PASS | 163 | 3.6 | 0 | 244 | 5ab9c11b |
| test_player_words | - | RED (exit 1) | 79 | 3.4 | 0 | 122 | 5ab9c11b |
| test_w_dear_morning | - | PASS | 65 | 3.4 | 0 | 122 | 5ab9c11b |
| player_words_again | - | RED (exit 1) | 85 | 3.4 | 0 | 122 | 5ab9c11b |
| test_pad_first_hour | - | PASS | 265 | 3.5 | 0 | 122 | 5ab9c11b |
| player_words_on_one_818bd4e4 | - | RED (exit 1) | 85 | 3.4 | 0 | 122 | 818bd4e4 |

test_player_words, the failing lines:
```
  [FAIL] [PW3] the title's pages are in plain words -- 20 pages, 81 words
PLAYER WORDS SUMMARY: passed=10 failed=1
```

player_words_again, the failing lines:
```
  [FAIL] [PW3] the title's pages are in plain words -- 20 pages, 81 words
PLAYER WORDS SUMMARY: passed=10 failed=1
```

player_words_on_one_818bd4e4, the failing lines:
```
  [FAIL] [PW3] the title's pages are in plain words -- 20 pages, 81 words
PLAYER WORDS SUMMARY: passed=10 failed=1
```
