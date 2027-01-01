# Result 0101_003809_people-menu14-p4_gt5 (FINAL, 01:58 UTC, by GT5; 2 of 2)
- taken by GT5, 2027-01-01 00:47 UTC
- branch: claude/prod-people-p4-menu2 @ 5686cd1d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_sk_house_burns | **red** (exit 1) | 533 | 5.1 | 0 | 1 |
| test_town_givers | PASS | 325 | 4.9 | 0 | 1 |



### test_sk_house_burns: failing lines
```
FAIL HB3 whom he talks with says there is a fire, and goes  [["marta_quillfeather", true, "I have to go. Walk with me, if you like."]]
FAIL HB3 the town comes with water  [["about", 10, "came", 1, "buckets", 0, "called", 11]]
```

## Notes
- Not begun; the lane asks for its suites on the joined tree 5dffb480 now (0101_012802 and 0101_015157_people-SET-ENV-REALM_ROOMS-2), they go on there.
- test_sk_house_burns, HB3 twice, two different things. **(1) 'the town comes with water': not this branch's.** About 10, came 1, buckets 0, called 11: the very same figures at GT4 on c689ab75 (0101_003441_sk-burn-p4), which does not have the menu. **(2) 'whom he talks with says there is a fire, and goes': this branch's row.** She does leave, but with words of called_away 'other' ('I have to go. Walk with me, if you like.') where the row wants one of 'fire'. So the talk does not know yet, at that moment, that it is the fire that calls her away.
