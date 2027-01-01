# Result 0101_022202_t-player2-road-p4_gt5 (partial, 02:55 UTC, by GT5; 1 of 5)
- taken by GT5, 2027-01-01 02:29 UTC
- branch: claude/cloud-t-as-player-p4 @ eb1142ca; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_errands_walked | **red** (exit 1) | 508 | 5.1 | 0 | 1 |

Still to come: test_errands_walked_as_before, test_killing_in_the_hall, test_w_travel_live, test_w_lord_live

### test_errands_walked: failing lines
```
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 4, "click": 4, "Escape": 1 }]
```

## Notes
- test_errands_walked, EW1 (the only row): he sleeps in the hall on days 1, 2 and 3 and never gets out to ask anybody. After the second night the walk to (-23, -16) ends at (-19.8, -20.6), 5 snags, 'Read the letter' on the HUD: he is still inside, and the walk does not go by the hall's door. Green on deea9c3e and 4708d2d3, which begin the old way. It runs once more with REALM_TEST_AS_BEFORE=1.
