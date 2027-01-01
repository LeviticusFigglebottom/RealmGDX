# Result 0101_112628_t-newhall-a_gt5 (partial, 12:13 UTC, by GT5; 2 of 3)
- taken by GT5, 2027-01-01 11:29 UTC
- branch: claude/cloud-t-newhall @ 8fabf5d2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_first_evening_keys | **red** (exit 1) | 469 | 5.6 | 0 | 1 |
| test_first_ten_minutes_hall | **red** (exit 1) | 396 | 5.6 | 0 | 0 |

Still to come: test_first_evening_old_room

### test_first_evening_keys: failing lines
```
FAIL FE3 E opens the talk of whom the prompt names, two more guests, and Esc ends it -- [["baker", true, "[@interact] Talk to Goodwife Annis Tull", 9, ""], ["ser_aldric", true, "", 3, ""]]
FAIL FE3 PLANTED: a lens set elsewhere in the middle of a talk is counted -- [0, 4]
FAIL FE4 no goal, prompt or line names nobody -- ["[@interact] Answer Ser Aldric   [@sit] Sit down", "[@interact] Talk to Ser Aldric   [@sit] Sit down", "[@interact] Talk to Pip Larkspur   [@sit] Sit down", "[@interact] Talk to Goodwife Annis Tull   [@sit] Sit down"]
```

### test_first_ten_minutes_hall: failing lines
```
FAIL HT1 half a minute in the hall at dusk, and two of them have said something -- {  }
```
