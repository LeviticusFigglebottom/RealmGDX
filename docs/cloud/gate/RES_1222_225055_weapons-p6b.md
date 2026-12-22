# Result 1222_225055_weapons-p6b (GT4)
**The base is red too: P6B-08 fails 3 of 3 on trial-s4b d001a62b and 2 of 2 on 25abcb74, always with the same numbers. It is not this branch's.**
```
25abcb74, yardrep1:   [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
25abcb74, yardrep2:   [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
d001a62b, yardbase:   [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
d001a62b, yardbase1:   [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
d001a62b, yardbase2:   [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
```

## The merge that turned P6B-08 red: claude/prod-home-land bf8dbfa4 (f40ab503)
| commit | P6B-08 | wolf2_hp |
|---|---|---|
| 2d56f5a5 (trial-s4b before it) | PASS | 46 -> 0 |
| bf8dbfa4 (claude/prod-home-land by itself, on b0ed0215) | **FAIL** | 46 -> 46 |
| f40ab503 (the merge) | **FAIL** | 46 -> 46 |
| 01d7fb85, 950e90a4, d001a62b (after it) | FAIL | 46 -> 46 |

- One run each, d001a62b three; the result never changed between runs of one commit. b0ed0215, on which that branch stands, was not run by itself; 996f4ee5, which stands on it, is green.
