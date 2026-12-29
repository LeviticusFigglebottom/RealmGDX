# Result 1229_181311_worldgen_gt4 (final)
- branch: claude/cloud-z-final; run on 86ae5988; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**The player's body cannot get into any of the four stilt houses on 86ae59887d.** stilt_house (seeds 101 and 202): stops 1.16 m before the door, 1.31 m under its floor. stilt_long (101 and 202): 1.16 m before the door, 1.18 m under its floor. That is at the foot of the steps. The resident's row is green (the crowd sets residents on the steps; they are not walked by physics). One run, exactly this commit, `--fixed-fps 60 -- types=stilt_long,stilt_house`.

So the fault is older than the lane's branch: the red doorways of test_settlement_doors on d8ce9fd4 (stilt_long of hamlet_2) show the same 1.16 m.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_house_entries | --fixed-fps 60 types=stilt_long,stilt_house | RED (exit 1) | 65 | 3.3 | 0 | - | 86ae5988 |

test_house_entries, the failing lines:
```
FAIL the player's body goes in and out of every one of 4 houses by its door ["stilt_house 101: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_house 202: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_long 101: not in: -1.16 m past the door, -1.18 m off its floor", "stilt_long 202: not in: -1.16 m past the door, -1.18 m off its floor"]
SUMMARY 1 FAILED
```

test_house_entries, the lines asked for:
```
ok   every form has a door that is known []
FAIL the player's body goes in and out of every one of 4 houses by its door ["stilt_house 101: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_house 202: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_long 101: not in: -1.16 m past the door, -1.18 m off its floor", "stilt_long 202: not in: -1.16 m past the door, -1.18 m off its floor"]
ok   a resident goes home and out again at every one, on the steps and through nothing []
SUMMARY 1 FAILED
```
