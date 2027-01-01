# Result 0101_045929_people-ready2-p4_gt4 (FINAL)
- branch: claude/prod-people-p4-join; run on c624268b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_town_voices_live | - | PASS | 952 | 5.9 | 0 | 2 | c624268b |
| test_sk_house_burns | - | PASS | 517 | 5.3 | 0 | - | c624268b |
| test_n_known_e2e | - | PASS | 669 | 5.6 | 0 | 2 | c624268b |

test_sk_house_burns, the lines asked for:
```
PASS HB3 whom he talks with says there is a fire, and goes  [["marta_quillfeather", true, "Fire! I have to go."]]
PASS HB3 the town comes with water  [["about", 12, "came", 2, "buckets", 1, "called", 13]]
```
