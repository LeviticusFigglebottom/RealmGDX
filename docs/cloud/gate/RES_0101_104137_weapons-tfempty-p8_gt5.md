# Result 0101_104137_weapons-tfempty-p8_gt5 (FINAL, 11:06 UTC, by GT5; 1 of 1)
- taken by GT5, 2027-01-01 10:43 UTC
- branch: claude/prod-weapons-tfempty @ bc1598be; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | **red** (exit 3) | 58 | 3.5 | 0 | 0 |

### test_tall_foe_in_hall: failing lines
```
  [FAIL] TF1 :: a host without one: 1 of 24 not whole: corner, 3.0 m, 2.1 tall: { "his crest": (-1.3, 0.37) } (arm 1.9, lens 2.8 up, pitch -0.63, fov 61, tight true)
  [FAIL] TFS a host without one :: tick 268 to 273; soles,his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles; he at (2.5, 0.0, 3.6), the foe 1.5 m off, arm 0.93, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 953 to 957; soles soles soles soles soles; he at (1.5, 0.0, -3.0), the foe 1.5 m off, arm 0.74, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 965 to 965; soles; he at (1.6, 0.0, -2.9), the foe 1.6 m off, arm 0.36, tight true, fade 0.00
  [FAIL] TFS a host without one :: tick 1401 to 1407; soles soles soles soles soles soles soles; he at (-1.7, 0.0, 5.0), the foe 2.6 m off, arm 0.30, tight true, fade 0.00
  [FAIL] TF1 :: a host with its own view: 1 of 24 not whole: corner, 3.0 m, 2.1 tall: { "his crest": (-1.13, 0.38) } (arm 2.3, lens 2.7 up, pitch -0.57, fov 61, tight true)
  [FAIL] TFS a host with its own view :: tick 51 to 57; his crest his crest his crest his crest his crest his crest his crest; he at (1.1, 0.0, 4.8), the foe 1.7 m off, arm 0.70, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 268 to 273; his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles,his crest his soles; he at (2.5, 0.0, 3.6), the foe 1.5 m off, arm 1.00, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 956 to 962; soles soles soles soles soles soles soles; he at (1.6, 0.0, -2.9), the foe 1.5 m off, arm 0.30, tight true, fade 0.00
  [FAIL] TFS a host with its own view :: tick 1416 to 1423; soles soles soles soles soles soles soles soles; he at (-1.9, 0.0, 5.0), the foe 2.8 m off, arm 0.30, tight true, fade 0.00
  [FAIL] TF2 :: a host with its own view: 28 of 1238 ticks, at most 0.13 s on end ({ "soles": (0.29, -1.06) })
```

## Notes
- TF2 is down to 19 ticks of 1238 (0.12 s on end, green) without and 28 (0.13 s, red) with a view of its own; on de4df4e1 they were 30 and 43. TF1 has one corner not whole in each that de4df4e1 had not: 3.0 m, 2.1 tall, "his crest" a little out at the side. The TFS lines above say at which ticks. TF3 and TF4 (planted, 16 of 24) are green.
