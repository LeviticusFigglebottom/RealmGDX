# Result 0101_000127_people-menu9-p4_gt4 (FINAL)
- branch: claude/prod-people-p4-menu2; run on ea6e93cc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

test_every_script_loads, test_n_known_e2e: superseded by 0101_001328_people-menu10-p4, run there on a2af0c5b.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_talk_menu | - | RED (exit 1) | 737 | 5.5 | 0 | - | ea6e93cc |

test_talk_menu, the failing lines:
```
  [FAIL] MU21 :: what has just come over the place is said first; idle talk leaves the greeting its place -- [["place!"], ["hook"]]
  [FAIL] MU12 :: greetings are sentences, and none comes twice within eight (country) -- [48, 33, [["again", "Here you are again."]]]
SUMMARY 0/0
```
