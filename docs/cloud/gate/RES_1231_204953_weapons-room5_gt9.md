# Result 1231_204953_weapons-room5_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-weapons-p8 @ fb4f15ba; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 20:57 UTC: test_room_lens, test_whole_or_gone, test_canopy_fade.** What is not named here is free.

**test_room_lens was green on 95d85273 (GT6, 189 s: in the middle of the picture in 0 of 1525 ticks, at most 0.33 m in a tick) and is red on fb4f15ba**: in the small house he stands in the middle of the picture in 179 and 232 of 1525 ticks and the lens leaps 0.52 and 0.46 m. So it came with one of 9536648a, a49942c5, fb4f15ba. The row "middle step" is the same suite on 9536648a.

It is green on 9536648a and green again on d22897e2 (1231_211140_weapons-room6_gt9): only a49942c5/fb4f15ba had it. Nothing to do.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | fb4f15ba | **FAIL** rc=4 | 178 | 3.6 | 0 |
| test_whole_or_gone | fb4f15ba | **FAIL** rc=1 | 172 | 3.6 | 0 |
| test_canopy_fade | fb4f15ba | pass | 36 | 3.5 | 0 |
| test_room_lens (middle_step) | 9536648a | pass | 179 | 3.6 | 0 |

**test_room_lens** @ fb4f15ba (rc=4, 178 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 179 of 1525 ticks
  [FAIL] RL3 :: a small house, a host without one: at most 0.52 m in a tick (looks round at the door again after 1.63 s)
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 232 of 1525 ticks
  [FAIL] RL3 :: a small house, a host with its own view: at most 0.46 m in a tick (looks round at the door again after 1.60 s)
ROOM LENS: 17 checks, 4 failed
```

**test_whole_or_gone** @ fb4f15ba (rc=1, 172 s)
```
  [FAIL] WG8 :: the Flagon's upper floor, a host with its own view: 1 ticks, the worst: 0.42 s on end, 38 % of it, to the hero's room after 0.30 s, own view 0.00, faded 0.00, arm 1.00
WHOLE OR GONE: 29 checks, 1 failed
```
