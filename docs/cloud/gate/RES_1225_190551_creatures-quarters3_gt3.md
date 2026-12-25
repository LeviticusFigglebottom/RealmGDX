# Result 1225_190551_creatures-quarters3_gt3 (part, 1 to come, 19:24 UTC, by GT3)
- branch: claude/prod-creatures-quarters @ 0fe3ae44d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_yard_animals.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_quarter_beasts: 4 rows red still, now without a SCRIPT ERROR.** QB1: no wild_gull and no cat in the landing, no horse in the posting_yard, no mule in the market_green, and pigs in the farmyard that are not wanted there. QB4: the flock is home in 57 s, 8 of 8, but the longest step is 1.72. QB5 gulls. QB7.
- `[FAIL] QB1 each quarter has the beasts of its reason (planted: noble quarters have none) -- ["no wild_gull in the landing", "no cat in the landing", "no horse in the posting_yard", "no mule in the market_green", "pig in the farmyard"] { "fold": { "sheep": 8, "dog": 1 }, "farmyard": { "cow": 3, "goose": 4, "pig": 2, "dog": 1, "hen": 4, "cockerel": 1 } }`
- `[FAIL] QB4 out on the grass by day, in the fold by night, on foot between (planted: shut in by houses they stay in) -- ["home: 8 of 8 there after 57 s, longest step 1.72, 0 steps in walls, 6569 on foot"]`
- `[FAIL] QB7 the flock is led to the water -- [{ "id": "tv/q_fold_sheep/0", "rule": "q_fold_sheep", "species": "sheep", "n": 8, "coats": ["cream", "grey", "cream", "cream", "grey", "cream", "black"], "at": (32.5, 27.2), "radius_m": 2.9, "habit": "pen_flock", "ring": true, "avoid": [(31.5, 27.9, 0.5), (35.1, 26.0, 1.0), (29.5, 23.5, 1.6)], "house": "tv_q0_b1", "day": { "out": ["06:30", "18:30"], "at": (65.74644, 30.55579), "radius_m": 6.5, "way": [(35.3, 30.75), (35.3, 30.75), (61.19653, 30.58481)] } }]`
- `[FAIL] QB5 gulls`

**test_creatures: only BAKED is left** (the goose is out of the ground now): stale ["goose", "mammoth", "mammoth_young", "pony", "pony+riding_tack"]: run tools/creatures/bake_creatures.gd.

1 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_creature_voices

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_creature_voices | PASS | 132 | 4.2 | 1 |
| test_creatures | **red** | 92 | 3.1 | 2 |
| test_quarter_beasts | **red** | 228 | 3.2 | 1 |

test_creatures:
```
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["goose", "mammoth", "mammoth_young", "pony", "pony+riding_tack"] (run tools/creatures/bake_creatures.gd)
```

test_quarter_beasts:
```
  [FAIL] QB1 each quarter has the beasts of its reason (planted: noble quarters have none) -- ["no wild_gull in the landing", "no cat in the landing", "no horse in the posting_yard", "no mule in the market_green", "pig in the farmyard"] { "fold": { "sheep": 8, "dog": 1 }, "farmyard": { "cow": 3, "goose": 4, "pig": 2, "dog": 1, "hen": 4, "cockerel": 1 } }
  [FAIL] QB4 out on the grass by day, in the fold by night, on foot between (planted: shut in by houses they stay in) -- ["home: 8 of 8 there after 57 s, longest step 1.72, 0 steps in walls, 6569 on foot"]
  [FAIL] QB7 the flock is led to the water -- [{ "id": "tv/q_fold_sheep/0", "rule": "q_fold_sheep", "species": "sheep", "n": 8, "coats": ["cream", "grey", "cream", "cream", "grey", "cream", "black"], "at": (32.5, 27.2), "radius_m": 2.9, "habit": "pen_flock", "ring": true, "avoid": [(31.5, 27.9, 0.5), (35.1, 26.0, 1.0), (29.5, 23.5, 1.6)], "house": "tv_q0_b1", "day": { "out": ["06:30", "18:30"], "a
  [FAIL] QB5 gulls
QUARTER BEASTS: FAIL (4)
```
