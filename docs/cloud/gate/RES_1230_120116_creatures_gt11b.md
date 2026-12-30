# Result 1230_120116_creatures_gt11b (part, 1 to come, 12:10 UTC, by GT11's second session)
- branch: claude/prod-creatures-halls @ 7b4ec95246; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 12:01 UTC: the suites named here; what nobody has named is free.

Still to come: test_lord_rooms

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_lord_bodies | 7b4ec95246 | pass | 64 | 3.2 | 0 | 0 | 2 |
