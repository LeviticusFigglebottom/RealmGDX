# Result 1222_225055_weapons-p6b (GT4)
**The base is red too: P6B-08 fails 3 of 3 on trial-s4b d001a62b and 2 of 2 on 25abcb74, always with the same numbers. It is not this branch's.**
```
25abcb74, yardrep1:   [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
25abcb74, yardrep2:   [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
d001a62b, yardbase:   [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
d001a62b, yardbase1:   [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
d001a62b, yardbase2:   [FAIL] [P6B-08] Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m -- wolf1_hp 58.0->0.0 wolf2_hp 46.0->46.0 stag_state=fleeing
```
- It was green (90 s) on claude/fix-playtest2-fights 996f4ee5 this evening. GT4 looks for the merge that brought it (2d56f5a5, 01d7fb85 and 950e90a4 are running).
