# Result 0101_063928_weapons-lens14-p8_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-weapons-p8 @ a959c466; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 06:42 UTC: test_whole_or_gone, test_room_lens.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_whole_or_gone | a959c466 | **FAIL** rc=2 | 172 | 3.6 | 0 |

**test_whole_or_gone** @ a959c466 (rc=2, 172 s)
```
  [FAIL] WG4 :: the Flagon's upper floor, a host without one: 1 ticks, the worst: 0.69 m, looks round in the passage's end after 1.45 s, own view 0.00, faded 0.00, arm 0.89
  [FAIL] WG4 :: the Flagon's upper floor, a host with its own view: 1 ticks, the worst: 0.55 m, looks round in the passage's end after 1.45 s, own view 0.00, faded 0.00, arm 0.90
WHOLE OR GONE: 29 checks, 2 failed
```
