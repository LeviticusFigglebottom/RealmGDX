# Result 0101_005020_creatures-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-creatures-language-p4 @ 4de271de; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_blow_reach, 00:51 UTC (pushed seven seconds before GT4's page; GT4, please leave it).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_blow_reach [--fixed-fps 60] | 4de271de | pass | 56 | 3.6 | 0 |

test_blow_reach [--fixed-fps 60] @ 4de271de, lines asked for:
```
BLOW bandit_skirmisher light_slash dir right heavy false: parry yes, tip at the coil (-0.04 1.92 -0.74) of 1.62 m, live down 1.25 m and across 4.22 m, ends at 0.75, 36 ticks wind 10 live
BLOW bandit_skirmisher combo_second dir left heavy false: parry yes, tip at the coil (0.68 1.50 -0.20) of 1.62 m, live down 0.50 m and across 3.90 m, ends at 1.25, 30 ticks wind 10 live
BLOW bandit_skirmisher buckler_bash dir thrust heavy false: parry yes, tip at the coil (0.54 1.39 -0.17) of 1.62 m, live down 0.22 m and across 1.84 m, ends at 1.19, 30 ticks wind 9 live
BLOW bandit_cleaver overhead_chop dir overhead heavy true: parry NO, tip at the coil (0.91 2.27 -0.79) of 1.62 m, live down 1.89 m and across 3.70 m, ends at 0.68, 51 ticks wind 13 live
RING overhead_chop  -45: 0.8@0.98head*1.50 1.0@0.98head*1.50 1.2@0.98head*1.50 1.4@1.05arm*0.70
RING overhead_chop  -30: 0.8@0.97head*1.50 1.0@0.97head*1.50 1.2@0.98head*1.50 1.4@1.00head*1.50 1.6@1.02arm*0.70 1.8@1.03arm*0.70
RING overhead_chop  -15: 1.0@0.98head*1.50 1.2@1.00head*1.50 1.4@1.00head*1.50 1.6@1.00head*1.50 1.8@1.02arm*0.70 2.0@1.03arm*0.70 2.2@1.03arm*0.70
RING overhead_chop    0: 1.2@1.02head*1.50 1.4@1.02head*1.50 1.6@1.02head*1.50 1.8@1.03head*1.50
RING overhead_chop strikes 21 of 312 places
BLOW bandit_cleaver sweep dir right heavy false: parry yes, tip at the coil (-0.41 0.68 -1.75) of 1.62 m, live down 0.58 m and across 8.10 m, ends at 0.54, 45 ticks wind 15 live
RING sweep -180: 1.2@0.78leg*0.75 1.4@0.78leg*0.75 1.6@0.78leg*0.75
RING sweep -165: 1.0@0.78leg*0.75 1.2@0.78leg*0.75 1.4@0.78leg*0.75 1.6@0.78leg*0.75 1.8@0.78leg*0.75
RING sweep -150: 1.0@0.78leg*0.75 1.2@0.78leg*0.75 1.4@0.78leg*0.75 1.6@0.78leg*0.75 1.8@0.78leg*0.75
RING sweep -135: 1.0@0.78leg*0.75 1.2@0.78leg*0.75 1.4@0.78leg*0.75 1.6@0.78leg*0.75 1.8@0.80leg*0.75
RING sweep -120: 1.0@0.80leg*0.75 1.2@0.80leg*0.75 1.4@0.80leg*0.75 1.6@0.80leg*0.75 1.8@0.80leg*0.75
RING sweep -105: 0.8@0.82leg*0.75 1.0@0.80leg*0.75 1.2@0.80leg*0.75 1.4@0.80leg*0.75 1.6@0.82leg*0.75 1.8@0.82leg*0.75
RING sweep  -90: 0.8@0.82leg*0.75 1.0@0.82leg*0.75 1.2@0.82leg*0.75 1.4@0.82leg*0.75 1.6@0.82leg*0.75 1.8@0.82leg*0.75
RING sweep  -75: 1.0@0.82leg*0.75 1.2@0.83leg*0.75 1.4@0.83leg*0.75 1.6@0.83leg*0.75 1.8@0.83leg*0.75
RING sweep  -60: 1.0@0.85leg*0.75 1.2@0.85leg*0.75 1.4@0.85leg*0.75 1.6@0.85leg*0.75 1.8@0.85leg*0.75
RING sweep  -45: 1.0@0.87torso*1.00 1.2@0.87torso*1.00 1.4@0.85torso*1.00 1.6@0.85torso*1.00 1.8@0.87torso*1.00 2.0@0.87arm*0.70 2.2@0.87arm*0.70
RING sweep  -30: 1.0@0.87torso*1.00 1.2@0.87torso*1.00 1.4@0.87torso*1.00 1.6@0.87torso*1.00 1.8@0.87torso*1.00 2.0@0.88arm*0.70 2.2@0.88arm*0.70
RING sweep  -15: 1.0@0.88torso*1.00 1.2@0.88torso*1.00 1.4@0.88torso*1.00 1.6@0.88torso*1.00 1.8@0.88arm*0.70 2.0@0.88arm*0.70 2.2@0.88arm*0.70
RING sweep    0: 1.0@0.90torso*1.00 1.2@0.90torso*1.00 1.4@0.90torso*1.00 1.6@0.90torso*1.00 1.8@0.90torso*1.00
RING sweep   15: 1.0@0.92torso*1.00 1.2@0.92torso*1.00 1.4@0.90torso*1.00 1.6@0.90torso*1.00 1.8@0.90torso*1.00
RING sweep   30: 1.0@0.93torso*1.00 1.2@0.92torso*1.00 1.4@0.92torso*1.00 1.6@0.92torso*1.00 1.8@0.92torso*1.00
RING sweep   45: 1.0@0.93torso*1.00 1.2@0.93torso*1.00 1.4@0.93torso*1.00 1.6@0.93torso*1.00 1.8@0.93torso*1.00
RING sweep   60: 0.8@0.98torso*1.00 1.0@0.95torso*1.00 1.2@0.95torso*1.00 1.4@0.95torso*1.00 1.6@0.95torso*1.00 1.8@0.95torso*1.00
RING sweep   75: 1.0@0.98leg*0.75 1.2@0.98leg*0.75 1.4@0.98leg*0.75 1.6@0.97leg*0.75 1.8@0.98leg*0.75
RING sweep   90: 1.2@0.98leg*0.75 1.4@0.98leg*0.75 1.6@0.98leg*0.75
RING sweep strikes 100 of 312 places
BLOW bandit_marksman kick dir thrust heavy false: parry yes, tip at the coil (-0.32 0.02 -0.01) of 1.62 m, live down 0.00 m and across 0.10 m, ends at 0.02, 30 ticks wind 9 live
BLOW outlaw_caster strike dir right heavy false: parry yes, tip at the coil (-0.12 1.99 -0.67) of 1.62 m, live down 0.24 m and across 2.18 m, ends at 1.97, 39 ticks wind 10 live
BLOW outlaw_caster strike dir left heavy false: parry yes, tip at the coil (-0.14 1.97 -0.61) of 1.62 m, live down 0.26 m and across 2.18 m, ends at 1.92, 39 ticks wind 10 live
BLOW duelist_ser_aldric strike dir right heavy false: parry yes, tip at the coil (0.00 1.89 -0.75) of 1.62 m, live down 1.29 m and across 4.33 m, ends at 0.72, 45 ticks wind 11 live
BLOW duelist_ser_aldric strike dir left heavy false: parry yes, tip at the coil (0.64 1.50 -0.20) of 1.62 m, live down 0.53 m and across 3.87 m, ends at 1.21, 45 ticks wind 11 live
BLOW duelist_ser_aldric sweep dir right heavy true: parry NO, tip at the coil (0.56 1.46 -1.03) of 1.62 m, live down 1.23 m and across 5.25 m, ends at 0.71, 63 ticks wind 15 live
BLOW townsman strike dir right heavy false: parry yes, tip at the coil (-0.27 1.17 -0.19) of 1.62 m, live down 0.23 m and across 1.99 m, ends at 0.93, 39 ticks wind 10 live
BLOW townsman strike dir left heavy false: parry yes, tip at the coil (0.17 1.10 0.28) of 1.62 m, live down 0.05 m and across 0.90 m, ends at 1.10, 39 ticks wind 10 live
```
