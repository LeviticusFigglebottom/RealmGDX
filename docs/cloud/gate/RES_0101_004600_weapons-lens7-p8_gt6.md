# Result 0101_004600_weapons-lens7-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ 99102909; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

GT6 ran only test_room_lens here (it had begun). test_whole_or_gone, test_tight_camera, test_room_lens_places are superseded by 0101_010559_weapons-lens8-p8, where GT6 has them.

**test_room_lens on 99102909: new red RL9 "the leaf of a door on its wall gives way"**, green on every commit before (0faa0538's own line of commits up to b4e7b856). The commit's subject is that very thing ("nor into a door with the open behind it"). RL2 in the small house as before (191 and 198 of 1522 ticks, the same numbers). Whether 0cc82517 has RL9 too comes in 0101_010559_weapons-lens8-p8.

**RL9 is the test's stage, not the lens:** see 0101_010559_weapons-lens8-p8_gt6.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_room_lens | 99102909 | **FAIL** rc=3 | 209 | 3.6 | 0 |

**test_room_lens** @ 99102909 (rc=3, 209 s)
```
  [FAIL] RL2 :: a small house, a host without one: in the middle of the picture in 191 of 1522 ticks looks round at the corner by the post after 0.57 s arm 1.96 raised 0.00 side 0.62 narrow 0.6; looks round at the end wall after 1.43 s arm 0.74 raised 0.00 side 0.65 narrow 0.0; looks round at the other corner after 1.40 s arm 0.68 raised 0.00 side -0.32 narrow 0.0; looks round at the other corner after 3.35 s arm 1.06 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 4.02 s arm 0.92 raised 1.00 side 0.47 narrow 0.0; 
  [FAIL] RL2 :: a small house, a host with its own view: in the middle of the picture in 198 of 1522 ticks looks round at the corner by the post after 0.55 s arm 2.10 raised 0.00 side 0.68 narrow 0.5; looks round at the corner by the post after 4.10 s arm 0.85 raised 0.70 side -0.05 narrow 0.0; looks round at the other corner after 1.30 s arm 0.65 raised 0.00 side 0.20 narrow 0.0; looks round at the other corner after 3.23 s arm 1.02 raised 1.00 side -0.80 narrow 0.0; looks round at the other corner after 3.90 s arm 0.92 raised 1.00 side -0.05 narrow 0.0; 
  [FAIL] RL9 :: the leaf of a door on its wall gives way
ROOM LENS: 24 checks, 3 failed
```
