# Result 1222_224649_weapons-rows (final)
- branch: claude/fix-yard-rows @ 7bf4f650; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 1 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

- Every YN line, whole:
```
  [PASS] YN6 there is an open lane of 17 m by the yard ([(31.375, 2.75, 15.3125), (-0.707107, 0.0, 0.707107)])
  [PASS] YN1 tp: Aldric's practice staff is in his hand
  [PASS] YN1 tp: the bolt strikes the straw man at { 0.8: true, 1.0: true, 2.0: true, 2.6: true, 4.0: true, 5.5: true } m
  [PASS] YN1 tp planted: the touch, which 4 of them were by reach alone, strikes nobody
  [PASS] YN5 tp: pressed looking past him and turned onto him, it strikes at { 1.0: true, 2.0: true, 4.0: true } m
  [PASS] YN5 tp: turned away before it leaves, it goes where he looks (9 degrees off) and spares him
  [PASS] YN5 tp: he steps aside as it is cast, the crosshair on him: { "0.8 m left": true, "0.8 m right": true }
  [FAIL] YN6 tp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 0.00 m (lens beside the hand 10.8 deg); 5 m turned 20: 0.00 m (lens beside the hand 9.9 deg); 5 m turned -20: 0.00 m (lens beside the hand 8.9 deg); 15 m turned 0: 0.00 m (lens beside the hand 6.5 deg); 15 m turned 20: 0.00 m (lens beside the hand 2.9 deg); 15 m turned -20: inf m (lens beside the hand -nan deg)
  [PASS] YN6 tp planted: measured to where the lens has slid by the release, the same bolt is 0.80 m off
  [PASS] YN7 tp: a javelin is in his hand
  [PASS] YN7 tp: flicked at him it strikes: { "1.0 m thrust": true, "2.0 m thrust": true, "4.0 m thrown": true }
  [PASS] YN7 tp: pressed looking past him and turned onto him it strikes: { "1.0 m thrust": true, "2.0 m thrust": true, "4.0 m thrown": true }
  [PASS] YN7 tp: turned away before it leaves, it spares him
  [PASS] YN2 tp: the arrow strikes him at { 0.8: true, 1.0: true, 2.0: true, 2.6: true, 4.0: true, 5.5: true } m
  [PASS] YN3 tp: a quick cut strikes him at { 0.8: true, 1.0: true, 1.4: true } m
  [PASS] YN3 tp: a heavy blow strikes him at { 0.8: true, 1.0: true, 1.4: true } m
  [PASS] YN1 fp: Aldric's practice staff is in his hand
  [PASS] YN1 fp: the bolt strikes the straw man at { 0.8: true, 1.0: true, 2.0: true, 2.6: true, 4.0: true, 5.5: true } m
  [PASS] YN1 fp planted: the touch, which 3 of them were by reach alone, strikes nobody
  [PASS] YN5 fp: pressed looking past him and turned onto him, it strikes at { 1.0: true, 2.0: true, 4.0: true } m
  [PASS] YN5 fp: turned away before it leaves, it goes where he looks (0 degrees off) and spares him
  [PASS] YN5 fp: he steps aside as it is cast, the crosshair on him: { "0.5 m left": true, "0.5 m right": true }
  [FAIL] YN6 fp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 0.07 m (lens beside the hand 1.9 deg); 5 m turned 20: 0.00 m (lens beside the hand 2.6 deg); 5 m turned -20: 0.00 m (lens beside the hand 2.6 deg); 15 m turned 0: 0.22 m (lens beside the hand 0.7 deg); 15 m turned 20: 0.00 m (lens beside the hand 0.7 deg); 15 m turned -20: 0.00 m (lens beside the hand 0.7 deg)
  [PASS] YN7 fp: a javelin is in his hand
  [PASS] YN7 fp: flicked at him it strikes: { "1.0 m thrust": true, "2.0 m thrust": true, "4.0 m thrown": true }
  [PASS] YN7 fp: pressed looking past him and turned onto him it strikes: { "1.0 m thrust": true, "2.0 m thrust": true, "4.0 m thrown": true }
  [PASS] YN7 fp: turned away before it leaves, it spares him
  [PASS] YN2 fp: the arrow strikes him at { 0.8: true, 1.0: true, 2.0: true, 2.6: true, 4.0: true, 5.5: true } m
  [PASS] YN3 fp: a quick cut strikes him at { 0.8: true, 1.0: true, 1.4: true } m
  [PASS] YN3 fp: a heavy blow strikes him at { 0.8: true, 1.0: true, 1.4: true } m
  [PASS] YN4 the ground before his feet takes the touch form
  [PASS] YN4 no staff, no spell (no staff in hand)
SUMMARY: 30/32 PASS, 2 FAIL
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_yard_lessons_near | **FAIL** (exit 1) | 269 | 2.4 |  |

```
test_yard_lessons_near
  [FAIL] YN6 tp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 0.00 m (lens beside the hand 10.8 deg); 5 m turned 20: 0.00 m (lens beside the hand 9.9 deg); 5 m turned -20: 0.00 m (lens beside the hand 8.9 deg); 15 m turned 0: 0.00 m (lens beside the hand 6.5 deg); 15 m turned 20: 0.00 m (lens beside the hand 2.9 deg); 15 m turned -20: inf m (lens beside the hand -nan deg)
  [FAIL] YN6 fp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 0.07 m (lens beside the hand 1.9 deg); 5 m turned 20: 0.00 m (lens beside the hand 2.6 deg); 5 m turned -20: 0.00 m (lens beside the hand 2.6 deg); 15 m turned 0: 0.22 m (lens beside the hand 0.7 deg); 15 m turned 20: 0.00 m (lens beside the hand 0.7 deg); 15 m turned -20: 0.00 m (lens beside the hand 0.7 deg)
```
