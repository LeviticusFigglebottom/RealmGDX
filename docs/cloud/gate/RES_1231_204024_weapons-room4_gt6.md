# Result 1231_204024_weapons-room4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-p8 @ fb4f15ba; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6, 21:10 UTC: test_tall_foe_in_hall, test_lock_choice, test_lock_sight, on fb4f15ba, the branch's newest commit. test_room_lens, test_whole_or_gone and test_room_lens_places are superseded by 1231_204953_weapons-room5 (GT9 and GT6).

**test_tall_foe_in_hall on fb4f15ba: 1 of 7, 6 red, and every number is the same as on 1973f33f** (GT5, 1231_192012_weapons-p8e): 10 and 8 of 24 pictures not whole, 309 and 322 of 1238 ticks, 1.60 and 1.38 s on end, 100 % ceiling. So the lens under a roof has changed nothing where he faces a tall foe in a hall; it seems not to be at work there (not looked into: the lock, perhaps). What is cut in the worst pictures are the soles, his and the foe's. TF3 is the one a player would mind: at worst the whole picture is ceiling.

test_lock_choice and test_lock_sight had not begun: superseded by 1231_211140_weapons-room6 (d22897e2); test_lock_sight is not asked for there and is let go.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | fb4f15ba | **FAIL** rc=6 | 50 | 3.6 | 0 |

**test_tall_foe_in_hall** @ fb4f15ba (rc=6, 50 s)
```
  [FAIL] TF1 :: a host without one: 10 of 24 not whole: across, 1.5 m, 2.1 tall: { "soles": (-0.29, -1.17) } (arm 1.9, lens 2.7 up, pitch -0.38, fov 61, tight true)
  [FAIL] TF2 :: a host without one: 309 of 1238 ticks, at most 1.60 s on end ({ "soles": (0.24, -1.01) })
  [FAIL] TF3 :: a host without one: at most 100 % ceiling
  [FAIL] TF1 :: a host with its own view: 8 of 24 not whole: back to the end wall, 1.5 m, 2.1 tall: { "soles": (-0.31, -1.25), "his soles": (0.37, -1.05) } (arm 1.7, lens 2.6 up, pitch -0.37, fov 61, tight true)
  [FAIL] TF2 :: a host with its own view: 322 of 1238 ticks, at most 1.38 s on end ({ "soles": (0.25, -1.01) })
  [FAIL] TF3 :: a host with its own view: at most 100 % ceiling
TALL FOE IN HALL: 7 checks, 6 failed
```
