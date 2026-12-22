# Result 1222_100137_weapons-table (in parts)
- branch: claude/prod-weapons @ eae0daab0582c89289d24b5bbe9184c44df19e60; Godot 4.8-beta5 Linux headless, `--fixed-fps 60`, niced, one job at a time beside the queue
- pace: about 40 min a group of 4 weapons x 30 fights here, so all 10 jobs take ~7 h. Parts are appended below as each job ends.

## Part 0 (10:50 UTC)
- bandits group 1 ran to the end (exit 0, 2406 s, 120 RESULT lines, all four arms accepted), but GT lost its SUMMARY lines: they are written to the `out=` file, and GT had pointed `out=` into a temporary user dir it deleted. Fixed (out now goes to GT's log folder); bandits group 1 is rerun last. Order now: bandits 2-5, aldric 1-5, bandits 1.
