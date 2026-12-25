# Result 1225_085753_motion-water6_gt5 (final, 09:27 UTC, by GT5; 5 of 5)
- taken by GT5, 2026-12-25 08:59 UTC
- branch: claude/prod-motion-water @ ec26c75a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 232 | 2.9 | 0 | 0 |
| test_swim_pose | PASS | 221 | 3.0 | 0 | 0 |
| test_at_ease | PASS | 401 | 3.0 | 0 | 0 |
| test_n_water_e2e | PASS | 993 | 4.8 | 0 | 2 |
| test_shoulder_closed | PASS | 652 | 3.1 | 0 | 0 |



### test_swim_pose: 5 lines
```
  [PASS] SP12 :: the head's joint over the water, lowest and highest: fresh 0.03 0.07, tired -0.09 0.03
  [PASS] SP12 :: planted, rested again he is not taken for tired (0.03)
  [PASS] SP14 :: out of wind: gone after 12.5 s; each time from ["3.4", "5.4", "7.8", "10.6"] s, his head's joint up to ["0.03", "0.04", "0.02", "0.03"] and down to ["-0.10", "-0.22", "-0.34", "-0.47"]; then down to -4.59
  [PASS] SP14 :: out of wind, in mail: gone after 6.9 s; each time from ["0.9", "3.1", "5.9"] s, his head's joint up to ["-0.01", "-0.01", "-0.02"] and down to ["-0.17", "-0.32", "-0.16"]; then down to -4.72
  [PASS] SP14 :: planted, with wind left: he swims on (0.00)
```

### test_n_water_e2e: 0 lines
```

```

## Notes
- test_n_water_e2e is green; it prints no line that starts with 'drown ' on ec26c75a, and no script of that commit has DROWN_TRACE or such a line in it (it seems to have stayed on another commit). Its DROWN rows: [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 11.5 s, hp 0.0 [PASS] DROWN :: Osric Wade had him out: he wakes by the post, three hours on, for the price it says -- Osric Wade saw you go under and had you out with a boathook. He sat by you until you could breathe, and he asks 38  [PASS] DROWN :: a purse with nothing in it pays nothing, a full one never more than the most 
