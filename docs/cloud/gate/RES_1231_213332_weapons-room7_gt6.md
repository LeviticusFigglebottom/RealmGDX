# Result 1231_213332_weapons-room7_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-weapons-p8 @ 7126e1a2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_tall_foe_in_hall, test_room_lens_places, 21:34 UTC. **What is not named here is free.**

**test_tall_foe_in_hall on 7126e1a2: 3 of 7, and nearly there:** 1 of 24 pictures not whole in each host (4 and 3 on d22897e2), both times the same place: the corner, 1.5 m from a foe of 2.5 m, the arm 0.1 and 0.3 m. Without a view of his own he is still not in that picture at all. TF2: 122 and 119 of 1238 ticks (129 and 141), only the soles, a hair over the edge (-1.01, -1.02); that row alone would go green with the lens a finger higher or the bound at -1.03. TF3 (ceiling) stays green at 13 %.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | 7126e1a2 | **FAIL** rc=4 | 48 | 3.6 | 0 |

**test_tall_foe_in_hall** @ 7126e1a2 (rc=4, 48 s)
```
  [FAIL] TF1 :: a host without one: 1 of 24 not whole: corner, 1.5 m, 2.5 tall: { "soles": (-0.18, -5.98), "head": (-0.34, 1.44), "his crest": (-0.19, 1.19), "he is not in it": (1.0, 0.0) } (arm 0.1, lens 1.5 up, pitch -0.18, fov 62, tight true)
  [FAIL] TF2 :: a host without one: 122 of 1238 ticks, at most 0.88 s on end ({ "soles": (0.22, -1.01) })
  [FAIL] TF1 :: a host with its own view: 1 of 24 not whole: corner, 1.5 m, 2.5 tall: { "soles": (0.18, -1.03), "his crest": (-0.5, 1.03) } (arm 0.3, lens 2.3 up, pitch -0.61, fov 83, tight true)
  [FAIL] TF2 :: a host with its own view: 119 of 1238 ticks, at most 0.38 s on end ({ "soles": (0.26, -1.02) })
TALL FOE IN HALL: 7 checks, 4 failed
```
