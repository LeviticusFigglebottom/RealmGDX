# Result 0101_003809_people-menu14-p4_gt5 (partial, 01:52 UTC, by GT5; 1 of 6)
- taken by GT5, 2027-01-01 00:47 UTC
- branch: claude/prod-people-p4-menu2 @ 5686cd1d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_sk_house_burns | **red** (exit 1) | 533 | 5.1 | 0 | 1 |

Still to come: test_town_givers, test_life_regard, test_ws3_hamlet_talk_live, test_ws3_talk, test_take_over_servant

### test_sk_house_burns: failing lines
```
FAIL HB3 whom he talks with says there is a fire, and goes  [["marta_quillfeather", true, "I have to go. Walk with me, if you like."]]
FAIL HB3 the town comes with water  [["about", 10, "came", 1, "buckets", 0, "called", 11]]
```
