# Result 1230_122604_slopes-another-planted_gt4 (final)
- branch: claude/prod-slopes-falls; run on d6b4a7c3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**FINAL: test_another_ground on d6b4a7c3d7 is red in one row, as its commit says it should be until the cure: the planted chance is found.** All else in the suite is ok.

```
ok   the new one has uncovered 104 squares round the old one's windmill, 2 forms are being shaped
ok   the old journey is opened inside the running new one
ok   37244 places are held outside the world, 32477 of them the same at every opening
FAIL and the same when it is opened inside another journey: 20 differ
ok   planted: the stable where the other ground had it is found
SUMMARY 1 FAILED
```
Under the FAIL, whole:
```
     /MemoryPlaces~1.rows[0][mid]  (-25.96735, 3.248549, 95.26547), by itself (106.3106, 4.75, 37.24735)
     /MemoryPlaces~1.rows[1][mid]  (45.9923, 3.0, 123.961), by itself (16.41384, 2.0, 84.48788)
     /PlaceBodies~1.rows[wp:gibbet_cage][pos]  <null>, by itself (180.0, 9.0, -24.0)
     /PlaceBodies~1.rows[wp:gibbet_cage][lie][mid]  <null>, by itself (175.6866, 0.0, -27.60625)
     /PlaceBodies~1.rows[wp:gibbet_cage][row][pos]  <null>, by itself (180.0, 9.0, -24.0)
     /PlaceBodies~1.rows[wp:gibbet_cage][row][mid]  <null>, by itself (175.6866, 9.0, -27.60625)
     /PlaceBodies~1.rows[wp:windmill][pos]  <null>, by itself (120.0, 5.5, -48.0)
     /PlaceBodies~1.rows[wp:windmill][lie][mid]  <null>, by itself (112.0, 0.0, -46.5)
     /PlaceBodies~1.rows[wp:windmill][row][pos]  <null>, by itself (120.0, 5.5, -48.0)
     /PlaceBodies~1.rows[wp:windmill][row][mid]  <null>, by itself (112.0, 5.25, -46.5)
     /PlaceBodies~1.rows[wp:hanging_tree][pos]  <null>, by itself (204.0, 14.5, -156.0)
     /PlaceBodies~1.rows[wp:hanging_tree][lie][mid]  <null>, by itself (210.4699, 0.0, -159.9788)
     /PlaceBodies~1.rows[wp:hanging_tree][row][pos]  <null>, by itself (204.0, 14.5, -156.0)
     /PlaceBodies~1.rows[wp:hanging_tree][row][mid]  <null>, by itself (210.4699, 15.5, -159.9788)
     /PlaceBodies~1.rows[stag_hollow][pos]  <null>, by itself (140.0, 6.75, 94.0)
     /PlaceBodies~1.rows[stag_hollow][lie][mid]  <null>, by itself (136.7855, 0.0, 107.7606)
     /PlaceBodies~1.rows[stag_hollow][row][pos]  <null>, by itself (140.0, 6.75, 94.0)
     /PlaceBodies~1.rows[east_warren][pos]  <null>, by itself (190.0, 9.5, 30.0)
     /PlaceBodies~1.rows[east_warren][lie][mid]  <null>, by itself (186.3973, 0.0, 23.91553)
     /PlaceBodies~1.rows[east_warren][row][pos]  <null>, by itself (190.0, 9.5, 30.0)
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_another_ground | - | RED (exit 1) | 344 | 4.7 | 0 | - | d6b4a7c3 |

test_another_ground, the failing lines:
```
FAIL and the same when it is opened inside another journey: 20 differ
SUMMARY 1 FAILED
```
