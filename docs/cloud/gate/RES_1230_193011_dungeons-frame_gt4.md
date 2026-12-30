# Result 1230_193011_dungeons-frame_gt4 (part, 19:37 UTC, 3 to come)
- branch: claude/cloud-db-preview-next; run on bbe864cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 19:34 UTC: test_defeat_frame and test_sleep_frame on bbe864cbe7, each alone on the box;** e92107fb2a beside it on the same machine if a row is red.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_defeat_frame on bbe864cb, alone | - | RED (exit 1) | 256 | 4.8 | 0 | - | bbe864cb |

test_defeat_frame on bbe864cb, alone, the failing lines:
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 116 ms, clock 116 ms, an hour's step 0.1 ms]
DEFEAT FRAME: 18/19 passed
```

To come: test_sleep_frame on bbe864cb, alone, test_defeat_frame on e92107fb, alone, test_sleep_frame on e92107fb, alone
