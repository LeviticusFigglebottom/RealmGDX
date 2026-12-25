# Result 1225_003124_motion-ride_gt5 (final, 02:45 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 02:16 UTC
- branch: claude/prod-motion-ride @ c8bd3f20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_ride_beats_running | **red** (exit 1) | 897 | 4.0 | 0 | 1 |

### test_ride_beats_running: failing lines
```
  [FAIL] TRACK mare: the road 620,40 620,40 619,38 619,37 618,35 618,34 617,32 616,30 616,29 615,27 615,26 614,24 613,23 613,21 612,19 611,17 610,16 610,14
  [FAIL] TRACK mare: 617.5,33.5 v9.1 21>21 y27.6  | 618.1,35.0 v7.9 13>13 y27.7  | 618.5,36.4 v6.7 -1>-1 y27.6  | 618.5,37.6 v5.5 -17>-17 y27.6  | 618.4,38.6 v4.5 -36>-36 y27.6  | 617.9,39.4 v4.5 -54>-54 y27.6  | 617.3,40.0 v4.4 -73>-73 y27.6 
  [FAIL] TRACK mare: 616.6,40.3 v3.9 -92>-92 y27.6  | 615.8,40.4 v3.9 -112>-112 y27.6  | 615.0,40.3 v4.0 -131>-131 y27.6  | 614.3,39.8 v4.6 -149>-149 y27.6  | 613.7,39.0 v5.2 -163>-163 y27.6  | 613.2,38.1 v5.8 -172>-172 y27.6  | 612.9,36.9 v6.4 -178>-178 y27.6 
  [FAIL] TRACK mare: 612.8,35.5 v7.0 177>177 y27.6  | 612.8,34.1 v7.6 174>174 y27.7  | 612.9,32.5 v8.2 171>171 y27.6  | 613.1,30.8 v8.2 171>171 y27.6  | 613.3,29.3 v8.3 174>174 y27.7  | 613.5,27.5 v8.9 179>179 y27.6 
  [FAIL] ROAD :: she keeps to the road -- 5.7 m at (613, 38), 5.7 m/s
```

## Notes
- test_ride_beats_running on c8bd3f20: one row red, and at another place than before: ROAD, 5.7 m off at (613, 38) at 5.7 m/s (67e29b01: 6.2 m at (487, 282)). By the track she rides a full loop there beside the road's bend at (616 to 620, 30 to 40), her heading going once round from 21 over -92 to -178 degrees, and goes on along it. All else is green; on foot he keeps within 2.9 m.
