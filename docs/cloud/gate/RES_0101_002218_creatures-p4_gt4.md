# Result 0101_002218_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-b13; run on 3fbe2a92; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

The suite had ended before the newer request (0101_002448) was read; it runs again there on 6e7ac136.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wild_arts | - | PASS | 64 | 3.4 | 0 | - | 3fbe2a92 |

test_wild_arts, the lines asked for:
```
ok   WA3 he goes to the doors and knocks once at each, round the house too: [(36.69989, 0.0, -0.010376), (46.96277, 0.0, 0.265717)]
ok   WA3 no dog whines over his knock: 10.5 s between at the least
ok   WA3 where nobody is in he does not knock
ok   WA3 by day he lies at home
ok   WA3 and knocks no more
ok   WA15 whoever tells of him tells of the fire, and truly (40 of 40; planted, without it: 0)
ok   WA15 burnt-out torches stand about his grave (8 pieces)
ok   WA15 the grass there is thin, short and black, and green again outward (207 columns; middle [33, 10.8730047047138, 0.27495280187577], edge [76, 63.809521317482, 14.8630262315273])
ok   WA3 a house is asked by the hours its people keep
```
