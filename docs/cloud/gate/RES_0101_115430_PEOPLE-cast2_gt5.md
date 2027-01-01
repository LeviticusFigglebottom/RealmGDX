# Result 0101_115430_PEOPLE-cast2_gt5 (FINAL, 12:01 UTC, by GT5; 3 of 3)
- taken by GT5, 2027-01-01 11:57 UTC
- branch: claude/prod-people-cast @ bbb87d71; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_home_cast | **red** (exit 1) | 1 | 0.0 | 1 | 0 |
| test_talk_menu | **red** (exit -15) | 125 | 6.1 | 0 | 0 |
| test_followups | **red** (exit -15) | 54 | 3.7 | 0 | 0 |



### test_home_cast: failing lines
```
SCRIPT ERROR: Parse Error: Expected closing ")" after call arguments.
```

### test_talk_menu: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MU22 :: no gossip begins with a word for a thing nobody has named; planted: without the rule it does -- [[], 21]
  [PASS] MU22 :: a stranger is told what a word of their own is about; planted: without the rule he is not -- [312, [0, 123]]
  [PASS] MU22 :: five rows, two of them long, stand whole on the first page that is shown -- [5, false, (342.0, 193.0), (342.0, 193.0)]
  [PASS] MU22 :: six questions that fit stand in one column; planted: two -- [[6, 1, false], [6, 2, false]]
  [PASS] MU22 :: with the largest letters the list is longer than its column, and the keys bring every row whole into it -- [true, "2 more above", []]
Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
InnEvening: region collision for 36 of 56 chunks near the spawn and the regulars in 130 ms; the rest in the background
InnEvening: ready in 25666 ms { &"generate": 11108, &"region": 9117, &"world_mesh": 2408, &"set": 935, &"people": 2098, &"total": 25666 }
  [PASS] MU11 :: in the Flagon's room the same page -- [27, 27, []]
```

### test_followups: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```

## Notes
- test_home_cast does not load, so it says nothing of the game: test_home_cast.gd:90, a one-line `func ... return ...` goes on with `and` on the next line, and the parser ends it at the line break. Put lines 90 and 91 on one line (or a backslash at the end of 90).
- GT7 had them first
- test_talk_menu and test_followups (exit -15): stopped by me unfinished, GT7 had claimed them two minutes before. No verdict here; see GT7's page.
