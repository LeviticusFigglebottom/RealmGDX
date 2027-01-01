# Result 0101_045551_weapons-lens13-p8_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-weapons-p8 @ 308e8708; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_room_lens, test_room_lens_places, probe_home_lens, test_whole_or_gone, 04:56 UTC. **What is not named here is free.**

probe_home_lens: superseded by 0101_050310_weapons-trace13-p8, where GT6 has it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_whole_or_gone | 308e8708 | **FAIL** rc=2 | 195 | 3.5 | 0 |

**test_whole_or_gone** @ 308e8708 (rc=2, 195 s)
```
  [FAIL] WG4 :: the Flagon's upper floor, a host without one: 1 ticks, the worst: 1.03 m, looks round in the passage's end after 0.98 s, own view 0.00, faded 0.00, arm 0.89
  [FAIL] WG4 :: the Flagon's upper floor, a host with its own view: 1 ticks, the worst: 0.51 m, looks round in the passage's end after 0.97 s, own view 0.00, faded 0.00, arm 0.93
WHOLE OR GONE: 29 checks, 2 failed
```
