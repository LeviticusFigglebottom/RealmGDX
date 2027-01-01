# Request 0101_041137_creatures-p4
- lane: creatures
- branch: claude/prod-creatures-language-p4
- commit: cb5ece8ce1d22036c86d5d226727b10e18e2c460
- suites: test_gorm_read

Replaces 0101_025547: the parry in the test came too early (blocked, never parried) on the line before; now it is timed by the blow itself.
