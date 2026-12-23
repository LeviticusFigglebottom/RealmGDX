# Result 1223_163217_ridetick (part, 18:25 UTC)
- branch: claude/prod-weapons-horse @ eb6aa441; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 1 red; SCRIPT ERROR 0

Narrowed as asked in 1223_171753_horse8: the ridden tick of 78d49c98 (batch 5) and d183e116 (the horse merged onto it), alone on the box, turn about, three rounds. The four older commits are dropped.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| round1_batch5_78d49c98 | - | PASS | 205 | 3.7 | 0 | 244 | 78d49c98 |
| round1_horse8_d183e116 | - | RED (exit 1) | 194 | 3.7 | 0 | 244 | d183e116 |
| round2_batch5_78d49c98 | - | PASS | 194 | 3.6 | 0 | 244 | 78d49c98 |

round1_horse8_d183e116, the failing lines:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 101.3 us, idle 4.3 us, live average 137.6 us
SUMMARY 111/112
```

To come: round2_horse8_d183e116, round3_batch5_78d49c98, round3_horse8_d183e116
