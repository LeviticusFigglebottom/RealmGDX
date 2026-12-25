# Result 1225_090533_perf-quick2_gt3 (final, 09:14 UTC, by GT3)
- branch: claude/prod-perf-quicksave @ ac9583f1d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Red by the same one row, and now it tells: nothing of the talk is lost, one memory is ADDED.** On land 55120011 `memories` held 0 before and 1 after; attitudes, topics and deed_surfacing are the same, the old save's skill book is gone from the new one as meant. On land 7 memories stay the same and the row is ok.

`overrides` goes from 0 to 2 on both lands, but the row does not ask about it.

As I read it (not proved): the journey runs between opening and saving, and in that time somebody on this land takes note of something. So the row is too strict, not the save at fault: ask that every memory of the old save is still there, instead of that the two are equal. All other rows of both lands are ok.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_owned_places

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_owned_places | **red** | 419 | 4.6 | 1 |

test_owned_places:
```
FAIL land 55120011, an old save: his people's talk is whole, asks the journey's own skill book, and is written without the copy of it the old save had
SUMMARY 1 FAILED
```
