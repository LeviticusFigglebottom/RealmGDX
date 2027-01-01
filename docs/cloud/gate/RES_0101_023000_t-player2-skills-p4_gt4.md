# Result 0101_023000_t-player2-skills-p4_gt4 (part, 03:00 UTC, 2 to come)
- branch: claude/cloud-t-as-player-p4; run on f5452c6c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_night_in_the_hall on f5452c6c: 18 of 20. The night works in all three hours (19:00, 23:45, 01:00): the card lets the bed, he wakes mended in his room upstairs.** The two red rows are the clock's tolerance: NH4 and NH5 read 07:04 where at most 07:03 may stand. The suite waits 60 frames after he wakes, and the clock goes by real time, at some 83 ms a frame here. Read the clock before those frames, or allow more minutes. The run as before has no sense for this suite; I left it out.
**To look at: the price was 0 in all three nights** ("it has cost him one night's price -- [350, 350, 0]"), so these rows, and NH6's "paid and not slept", prove no payment. Is a bed free for him on the third night too? If not, `room_rate("sunken_flagon", 0)` gives 0 where it should not; if so, the row wants a night that costs something.
test_no_template_words is green on f5452c6c (268 s).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_no_template_words | - | PASS | 268 | 5.7 | 0 | - | f5452c6c |
| test_night_in_the_hall | - | RED (exit 1) | 433 | 5.4 | 0 | - | f5452c6c |

test_night_in_the_hall, the failing lines:
```
FAIL NH4 he wakes at seven, one night later -- ["07:04", 1]
FAIL NH5 he wakes at seven, one night later -- ["07:04", 0]
NIGHT IN THE HALL: 18/20 passed
```

To come: test_sk_acts, test_sk_finesse
