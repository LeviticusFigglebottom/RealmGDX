# RES 0101_120341_motion-kit2-p8_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 12:14 UTC. claude/prod-motion-kitseat-p8 5629a79be. **Taken by GT7, 12:05 UTC: test_kit_rider.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Lines asked for

`test_kit_rider`, every line:
```
       round, halt: { "board_in_him": 0.02, "board_in_her": 0.01163289730365, &"off": 0.06817802786827, &"off_at": 0.38, &"hem_over": 0.0200012922287 }
  [PASS] KR1 round, halt: the board 6.8 cm off his back, 8.1 on foot
  [PASS] KR2 round, halt: the board 1.2 cm in her, 2.0 in him (2.0 on foot)
       round, walk: { "board_in_him": 0.06, "board_in_her": 0.01582456090946, &"off": 0.06818184256554, &"off_at": 0.38, &"hem_over": 0.02013623714447 }
  [PASS] KR1 round, walk: the board 6.8 cm off his back, 8.1 on foot
  [FAIL] KR2 round, walk: the board 1.6 cm in her, 6.0 in him (2.0 on foot)
       round, trot: { "board_in_him": 0.04, "board_in_her": 0.00837223285284, &"off": 0.08210520446301, &"off_at": 0.36, &"hem_over": 0.02000069618225 }
  [PASS] KR1 round, trot: the board 8.2 cm off his back, 8.1 on foot
  [PASS] KR2 round, trot: the board 0.8 cm in her, 4.0 in him (2.0 on foot)
       round, canter: { "board_in_him": 0.04, "board_in_her": 0.01602209164546, &"off": 0.08210520446301, &"off_at": 0.36, &"hem_over": 0.02000105381012 }
  [PASS] KR1 round, canter: the board 8.2 cm off his back, 8.1 on foot
  [PASS] KR2 round, canter: the board 1.6 cm in her, 4.0 in him (2.0 on foot)
       round, gallop: { "board_in_him": 0.06, "board_in_her": 0.0, &"off": 0.06048591434956, &"off_at": 0.08, &"hem_over": 0.0249148607254 }
  [PASS] KR1 round, gallop: the board 6.0 cm off his back, 8.1 on foot
  [FAIL] KR2 round, gallop: the board 0.0 cm in her, 6.0 in him (2.0 on foot)
       round_small, halt: { "board_in_him": 0.04, "board_in_her": 0.00925681774433, &"off": 0.08576926589012, &"off_at": 0.34, &"hem_over": 0.02000117301941 }
  [PASS] KR1 round_small, halt: the board 8.6 cm off his back, 6.9 on foot
  [PASS] KR2 round_small, halt: the board 0.9 cm in her, 4.0 in him (2.0 on foot)
       round_small, walk: { "board_in_him": 0.04, "board_in_her": 0.01430148809727, &"off": 0.08344697207212, &"off_at": 0.34, &"hem_over": 0.02012777328491 }
  [PASS] KR1 round_small, walk: the board 8.3 cm off his back, 6.9 on foot
  [PASS] KR2 round_small, walk: the board 1.4 cm in her, 4.0 in him (2.0 on foot)
       round_small, trot: { "board_in_him": 0.06, "board_in_her": 0.01992098429264, &"off": 0.08351655304432, &"off_at": 0.34, &"hem_over": 0.02000093460083 }
  [PASS] KR1 round_small, trot: the board 8.4 cm off his back, 6.9 on foot
  [FAIL] KR2 round_small, trot: the board 2.0 cm in her, 6.0 in him (2.0 on foot)
       round_small, canter: { "board_in_him": 0.08, "board_in_her": 0.01510280462412, &"off": 0.083516523242, &"off_at": 0.34, &"hem_over": 0.02000093460083 }
  [PASS] KR1 round_small, canter: the board 8.4 cm off his back, 6.9 on foot
  [FAIL] KR2 round_small, canter: the board 1.5 cm in her, 8.0 in him (2.0 on foot)
       round_small, gallop: { "board_in_him": 0.06, "board_in_her": 0.0, &"off": 0.08351662755013, &"off_at": 0.34, &"hem_over": 0.02000021934509 }
  [PASS] KR1 round_small, gallop: the board 8.4 cm off his back, 6.9 on foot
  [FAIL] KR2 round_small, gallop: the board 0.0 cm in her, 6.0 in him (2.0 on foot)
       heater, halt: { "board_in_him": 0.02, "board_in_her": 0.01163289730365, &"off": 0.06817802786827, &"off_at": 0.38, &"hem_over": 0.02000081539154 }
  [PASS] KR1 heater, halt: the board 6.8 cm off his back, 8.1 on foot
  [PASS] KR2 heater, halt: the board 1.2 cm in her, 2.0 in him (2.0 on foot)
       heater, walk: { "board_in_him": 0.06, "board_in_her": 0.01582456090946, &"off": 0.06818184256554, &"off_at": 0.38, &"hem_over": 0.02013123035431 }
  [PASS] KR1 heater, walk: the board 6.8 cm off his back, 8.1 on foot
  [FAIL] KR2 heater, walk: the board 1.6 cm in her, 6.0 in him (2.0 on foot)
       heater, trot: { "board_in_him": 0.04, "board_in_her": 0.00837223285284, &"off": 0.08210520446301, &"off_at": 0.36, &"hem_over": 0.02000117301941 }
  [PASS] KR1 heater, trot: the board 8.2 cm off his back, 8.1 on foot
  [PASS] KR2 heater, trot: the board 0.8 cm in her, 4.0 in him (2.0 on foot)
       heater, canter: { "board_in_him": 0.04, "board_in_her": 0.01602209164546, &"off": 0.08210520446301, &"off_at": 0.36, &"hem_over": 0.02000033855438 }
  [PASS] KR1 heater, canter: the board 8.2 cm off his back, 8.1 on foot
  [PASS] KR2 heater, canter: the board 1.6 cm in her, 4.0 in him (2.0 on foot)
       heater, gallop: { "board_in_him": 0.06, "board_in_her": 0.0, &"off": 0.06048591434956, &"off_at": 0.08, &"hem_over": 0.02491497993469 }
  [PASS] KR1 heater, gallop: the board 6.0 cm off his back, 8.1 on foot
  [FAIL] KR2 heater, gallop: the board 0.0 cm in her, 6.0 in him (2.0 on foot)
       heater_bare, halt: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.05598863959312, &"off_at": 0.16 }
  [PASS] KR1 heater_bare, halt: the board 5.6 cm off his back, 7.5 on foot
  [PASS] KR2 heater_bare, halt: the board 0.0 cm in her, 2.0 in him (4.0 on foot)
       heater_bare, walk: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.05608190596104, &"off_at": 0.16 }
  [PASS] KR1 heater_bare, walk: the board 5.6 cm off his back, 7.5 on foot
  [PASS] KR2 heater_bare, walk: the board 0.0 cm in her, 2.0 in him (4.0 on foot)
       heater_bare, trot: { "board_in_him": 0.06, "board_in_her": 0.0, &"off": 0.07315653562546, &"off_at": 0.06 }
  [PASS] KR1 heater_bare, trot: the board 7.3 cm off his back, 7.5 on foot
  [PASS] KR2 heater_bare, trot: the board 0.0 cm in her, 6.0 in him (4.0 on foot)
       heater_bare, canter: { "board_in_him": 0.06, "board_in_her": 0.0, &"off": 0.05295343697071, &"off_at": 0.14 }
  [PASS] KR1 heater_bare, canter: the board 5.3 cm off his back, 7.5 on foot
  [PASS] KR2 heater_bare, canter: the board 0.0 cm in her, 6.0 in him (4.0 on foot)
       heater_bare, gallop: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.07315662503242, &"off_at": 0.06 }
  [PASS] KR1 heater_bare, gallop: the board 7.3 cm off his back, 7.5 on foot
  [PASS] KR2 heater_bare, gallop: the board 0.0 cm in her, 2.0 in him (4.0 on foot)
       heater_small, halt: { "board_in_him": 0.04, "board_in_her": 0.00925681774433, &"off": 0.08576926589012, &"off_at": 0.34, &"hem_over": 0.02000117301941 }
  [PASS] KR1 heater_small, halt: the board 8.6 cm off his back, 6.9 on foot
  [PASS] KR2 heater_small, halt: the board 0.9 cm in her, 4.0 in him (2.0 on foot)
       heater_small, walk: { "board_in_him": 0.04, "board_in_her": 0.01430148809727, &"off": 0.08344697207212, &"off_at": 0.34, &"hem_over": 0.0201210975647 }
  [PASS] KR1 heater_small, walk: the board 8.3 cm off his back, 6.9 on foot
  [PASS] KR2 heater_small, walk: the board 1.4 cm in her, 4.0 in him (2.0 on foot)
       heater_small, trot: { "board_in_him": 0.06, "board_in_her": 0.01992098429264, &"off": 0.08351655304432, &"off_at": 0.34, &"hem_over": 0.02000069618225 }
  [PASS] KR1 heater_small, trot: the board 8.4 cm off his back, 6.9 on foot
  [FAIL] KR2 heater_small, trot: the board 2.0 cm in her, 6.0 in him (2.0 on foot)
       heater_small, canter: { "board_in_him": 0.08, "board_in_her": 0.01510280462412, &"off": 0.083516523242, &"off_at": 0.34, &"hem_over": 0.02000105381012 }
  [PASS] KR1 heater_small, canter: the board 8.4 cm off his back, 6.9 on foot
  [FAIL] KR2 heater_small, canter: the board 1.5 cm in her, 8.0 in him (2.0 on foot)
       heater_small, gallop: { "board_in_him": 0.06, "board_in_her": 0.0, &"off": 0.08351662755013, &"off_at": 0.34, &"hem_over": 0.02000021934509 }
  [PASS] KR1 heater_small, gallop: the board 8.4 cm off his back, 6.9 on foot
  [FAIL] KR2 heater_small, gallop: the board 0.0 cm in her, 6.0 in him (2.0 on foot)
       heater_large, halt: { "board_in_him": 0.02, "board_in_her": 0.0077272433501, &"off": 0.08144976198673, &"off_at": 0.42, &"hem_over": 0.02000057697296 }
  [PASS] KR1 heater_large, halt: the board 8.1 cm off his back, 8.5 on foot
  [PASS] KR2 heater_large, halt: the board 0.8 cm in her, 2.0 in him (6.0 on foot)
       heater_large, walk: { "board_in_him": 0.06, "board_in_her": 0.01093124976525, &"off": 0.11604788154364, &"off_at": 0.42, &"hem_over": 0.02015471458435 }
  [FAIL] KR1 heater_large, walk: the board 11.6 cm off his back, 8.5 on foot
  [PASS] KR2 heater_large, walk: the board 1.1 cm in her, 6.0 in him (6.0 on foot)
       heater_large, trot: { "board_in_him": 0.06, "board_in_her": 0.0, &"off": 0.12632814049721, &"off_at": 0.1, &"hem_over": 0.02100682258606 }
  [FAIL] KR1 heater_large, trot: the board 12.6 cm off his back, 8.5 on foot
  [PASS] KR2 heater_large, trot: the board 0.0 cm in her, 6.0 in him (6.0 on foot)
       heater_large, canter: { "board_in_him": 0.08, "board_in_her": 0.00307417771755, &"off": 0.12632817029953, &"off_at": 0.1, &"hem_over": 0.02000105381012 }
  [FAIL] KR1 heater_large, canter: the board 12.6 cm off his back, 8.5 on foot
  [PASS] KR2 heater_large, canter: the board 0.3 cm in her, 8.0 in him (6.0 on foot)
       heater_large, gallop: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.06021064519882, &"off_at": 0.12, &"hem_over": 0.1387482881546 }
  [PASS] KR1 heater_large, gallop: the board 6.0 cm off his back, 8.5 on foot
  [PASS] KR2 heater_large, gallop: the board 0.0 cm in her, 2.0 in him (6.0 on foot)
       heater_bow, halt: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.1156310737133, &"off_at": 0.38, "bow_in_him": 0.02, "bow_in_her": 0.0, &"hem_over": 0.02000117301941 }
  [PASS] KR1 heater_bow, halt: the board 11.6 cm off his back, 14.4 on foot
  [PASS] KR2 heater_bow, halt: the board 0.0 cm in her, 2.0 in him (2.0 on foot)
  [PASS] KR4 heater_bow, halt: the bow 0.0 cm in her, 2.0 in him (0.0 on foot)
       heater_bow, walk: { "board_in_him": 0.04, "board_in_her": 0.0063835158578, &"off": 0.12751111388206, &"off_at": 0.2, "bow_in_him": 0.02, "bow_in_her": 0.0, &"hem_over": 0.02012610435486 }
  [PASS] KR1 heater_bow, walk: the board 12.8 cm off his back, 14.4 on foot
  [PASS] KR2 heater_bow, walk: the board 0.6 cm in her, 4.0 in him (2.0 on foot)
  [PASS] KR4 heater_bow, walk: the bow 0.0 cm in her, 2.0 in him (0.0 on foot)
       heater_bow, trot: { "board_in_him": 0.04, "board_in_her": 0.02428036102882, &"off": 0.17612984776497, &"off_at": 0.38, "bow_in_him": 0.04, "bow_in_her": 0.0, &"hem_over": 0.02000117301941 }
  [FAIL] KR1 heater_bow, trot: the board 17.6 cm off his back, 14.4 on foot
  [PASS] KR2 heater_bow, trot: the board 2.4 cm in her, 4.0 in him (2.0 on foot)
  [FAIL] KR4 heater_bow, trot: the bow 0.0 cm in her, 4.0 in him (0.0 on foot)
       heater_bow, canter: { "board_in_him": 0.04, "board_in_her": 0.02508506958301, &"off": 0.18893340229988, &"off_at": 0.38, "bow_in_him": 0.04, "bow_in_her": 0.0, &"hem_over": 0.02000069618225 }
  [FAIL] KR1 heater_bow, canter: the board 18.9 cm off his back, 14.4 on foot
  [PASS] KR2 heater_bow, canter: the board 2.5 cm in her, 4.0 in him (2.0 on foot)
  [FAIL] KR4 heater_bow, canter: the bow 0.0 cm in her, 4.0 in him (0.0 on foot)
       heater_bow, gallop: { "board_in_him": 0.04, "board_in_her": 0.0, &"off": 0.11485752463341, &"off_at": 0.06, "bow_in_him": 0.02, "bow_in_her": 0.0, &"hem_over": 0.0249148607254 }
  [PASS] KR1 heater_bow, gallop: the board 11.5 cm off his back, 14.4 on foot
  [PASS] KR2 heater_bow, gallop: the board 0.0 cm in her, 4.0 in him (2.0 on foot)
  [PASS] KR4 heater_bow, gallop: the bow 0.0 cm in her, 2.0 in him (0.0 on foot)
       heater_bow_small, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"off": 0.1389042660594, &"off_at": 0.34, "bow_in_him": 0.02, "bow_in_her": 0.0, &"hem_over": 0.0200012922287 }
  [PASS] KR1 heater_bow_small, halt: the board 13.9 cm off his back, 17.2 on foot
  [PASS] KR2 heater_bow_small, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR4 heater_bow_small, halt: the bow 0.0 cm in her, 2.0 in him (2.0 on foot)
       heater_bow_small, walk: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.14326845109463, &"off_at": 0.34, "bow_in_him": 0.02, "bow_in_her": 0.0, &"hem_over": 0.02011251449585 }
  [PASS] KR1 heater_bow_small, walk: the board 14.3 cm off his back, 17.2 on foot
  [PASS] KR2 heater_bow_small, walk: the board 0.0 cm in her, 2.0 in him (0.0 on foot)
  [PASS] KR4 heater_bow_small, walk: the bow 0.0 cm in her, 2.0 in him (2.0 on foot)
       heater_bow_small, trot: { "board_in_him": 0.04, "board_in_her": 0.00303713725163, &"off": 0.17764750123024, &"off_at": 0.32, "bow_in_him": 0.04, "bow_in_her": 0.0, &"hem_over": 0.02000117301941 }
  [PASS] KR1 heater_bow_small, trot: the board 17.8 cm off his back, 17.2 on foot
  [FAIL] KR2 heater_bow_small, trot: the board 0.3 cm in her, 4.0 in him (0.0 on foot)
  [PASS] KR4 heater_bow_small, trot: the bow 0.0 cm in her, 4.0 in him (2.0 on foot)
       heater_bow_small, canter: { "board_in_him": 0.04, "board_in_her": 0.00372317754305, &"off": 0.15753731131554, &"off_at": 0.34, "bow_in_him": 0.04, "bow_in_her": 0.0, &"hem_over": 0.02000093460083 }
  [PASS] KR1 heater_bow_small, canter: the board 15.8 cm off his back, 17.2 on foot
  [FAIL] KR2 heater_bow_small, canter: the board 0.4 cm in her, 4.0 in him (0.0 on foot)
  [PASS] KR4 heater_bow_small, canter: the bow 0.0 cm in her, 4.0 in him (2.0 on foot)
       heater_bow_small, gallop: { "board_in_him": 0.04, "board_in_her": 0.0, &"off": 0.17764765024185, &"off_at": 0.32, "bow_in_him": 0.04, "bow_in_her": 0.0, &"hem_over": 0.02000021934509 }
  [PASS] KR1 heater_bow_small, gallop: the board 17.8 cm off his back, 17.2 on foot
  [FAIL] KR2 heater_bow_small, gallop: the board 0.0 cm in her, 4.0 in him (0.0 on foot)
  [PASS] KR4 heater_bow_small, gallop: the bow 0.0 cm in her, 4.0 in him (2.0 on foot)
       kite, halt: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.10730072855949, &"off_at": 0.0, &"hem_over": 0.02000081539154 }
  [PASS] KR1 kite, halt: the board 10.7 cm off his back, 10.0 on foot
  [PASS] KR2 kite, halt: the board 0.0 cm in her, 2.0 in him (2.0 on foot)
       kite, walk: { "board_in_him": 0.04, "board_in_her": 0.0, &"off": 0.09766568243504, &"off_at": 0.0, &"hem_over": 0.02015161514282 }
  [PASS] KR1 kite, walk: the board 9.8 cm off his back, 10.0 on foot
  [PASS] KR2 kite, walk: the board 0.0 cm in her, 4.0 in him (2.0 on foot)
       kite, trot: { "board_in_him": 0.04, "board_in_her": 0.03274123118474, &"off": 0.11202037334442, &"off_at": 0.38, &"hem_over": 0.02000045776367 }
  [PASS] KR1 kite, trot: the board 11.2 cm off his back, 10.0 on foot
  [PASS] KR2 kite, trot: the board 3.3 cm in her, 4.0 in him (2.0 on foot)
       kite, canter: { "board_in_him": 0.04, "board_in_her": 0.02734749683967, &"off": 0.07536372542381, &"off_at": 0.3, &"hem_over": 0.02000105381012 }
  [PASS] KR1 kite, canter: the board 7.5 cm off his back, 10.0 on foot
  [PASS] KR2 kite, canter: the board 2.7 cm in her, 4.0 in him (2.0 on foot)
       kite, gallop: { "board_in_him": 0.08, "board_in_her": 0.0, &"off": 0.11202046275139, &"off_at": 0.38, &"hem_over": 0.0249148607254 }
  [PASS] KR1 kite, gallop: the board 11.2 cm off his back, 10.0 on foot
  [FAIL] KR2 kite, gallop: the board 0.0 cm in her, 8.0 in him (2.0 on foot)
       kite_small, halt: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.08412896096706, &"off_at": 0.0, &"hem_over": 0.02000105381012 }
  [PASS] KR1 kite_small, halt: the board 8.4 cm off his back, 9.3 on foot
  [PASS] KR2 kite_small, halt: the board 0.0 cm in her, 2.0 in him (2.0 on foot)
       kite_small, walk: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.07990202307701, &"off_at": 0.12, &"hem_over": 0.02011275291443 }
  [PASS] KR1 kite_small, walk: the board 8.0 cm off his back, 9.3 on foot
  [PASS] KR2 kite_small, walk: the board 0.0 cm in her, 2.0 in him (2.0 on foot)
       kite_small, trot: { "board_in_him": 0.04, "board_in_her": 0.02878130032466, &"off": 0.06453603506088, &"off_at": 0.16, &"hem_over": 0.02000093460083 }
  [PASS] KR1 kite_small, trot: the board 6.5 cm off his back, 9.3 on foot
  [PASS] KR2 kite_small, trot: the board 2.9 cm in her, 4.0 in him (2.0 on foot)
       kite_small, canter: { "board_in_him": 0.08, "board_in_her": 0.02495730473445, &"off": 0.06606636941433, &"off_at": 0.18, &"hem_over": 0.02000105381012 }
  [PASS] KR1 kite_small, canter: the board 6.6 cm off his back, 9.3 on foot
  [FAIL] KR2 kite_small, canter: the board 2.5 cm in her, 8.0 in him (2.0 on foot)
       kite_small, gallop: { "board_in_him": 0.06, "board_in_her": 0.0, &"off": 0.07340162992477, &"off_at": 0.08, &"hem_over": 0.02000021934509 }
  [PASS] KR1 kite_small, gallop: the board 7.3 cm off his back, 9.3 on foot
  [FAIL] KR2 kite_small, gallop: the board 0.0 cm in her, 6.0 in him (2.0 on foot)
       kite_large_bow, halt: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.16398546099663, &"off_at": 0.0, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000153064728 }
  [PASS] KR1 kite_large_bow, halt: the board 16.4 cm off his back, 15.7 on foot
  [PASS] KR2 kite_large_bow, halt: the board 0.0 cm in her, 2.0 in him (0.0 on foot)
  [PASS] KR4 kite_large_bow, halt: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, walk: { "board_in_him": 0.02, "board_in_her": 0.0, &"off": 0.14904235303402, &"off_at": 0.0, "bow_in_him": 0.02, "bow_in_her": 0.0, &"hem_over": 0.0201416015625 }
  [PASS] KR1 kite_large_bow, walk: the board 14.9 cm off his back, 15.7 on foot
  [PASS] KR2 kite_large_bow, walk: the board 0.0 cm in her, 2.0 in him (0.0 on foot)
  [PASS] KR4 kite_large_bow, walk: the bow 0.0 cm in her, 2.0 in him (0.0 on foot)
       kite_large_bow, trot: { "board_in_him": 0.02, "board_in_her": 0.00378123552371, &"off": 0.21538332104683, &"off_at": 0.1, "bow_in_him": 0.04, "bow_in_her": 0.0, &"hem_over": 0.02000117301941 }
  [FAIL] KR1 kite_large_bow, trot: the board 21.5 cm off his back, 15.7 on foot
  [PASS] KR2 kite_large_bow, trot: the board 0.4 cm in her, 2.0 in him (0.0 on foot)
  [FAIL] KR4 kite_large_bow, trot: the bow 0.0 cm in her, 4.0 in him (0.0 on foot)
       kite_large_bow, canter: { "board_in_him": 0.04, "board_in_her": 0.01117495023287, &"off": 0.30243571102619, &"off_at": 0.1, "bow_in_him": 0.02, "bow_in_her": 0.0, &"hem_over": 0.02000093460083 }
  [FAIL] KR1 kite_large_bow, canter: the board 30.2 cm off his back, 15.7 on foot
  [FAIL] KR2 kite_large_bow, canter: the board 1.1 cm in her, 4.0 in him (0.0 on foot)
  [PASS] KR4 kite_large_bow, canter: the bow 0.0 cm in her, 2.0 in him (0.0 on foot)
       kite_large_bow, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"off": 0.12767124176025, &"off_at": 0.08, "bow_in_him": 0.02, "bow_in_her": 0.0, &"hem_over": 0.1387482881546 }
  [PASS] KR1 kite_large_bow, gallop: the board 12.8 cm off his back, 15.7 on foot
  [PASS] KR2 kite_large_bow, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR4 kite_large_bow, gallop: the bow 0.0 cm in her, 2.0 in him (0.0 on foot)
       bow, halt: { "bow_in_him": 0.02, "bow_in_her": 0.0, &"hem_over": -0.29379737377167 }
  [PASS] KR4 bow, halt: the bow 0.0 cm in her, 2.0 in him (4.0 on foot)
       bow, walk: { "bow_in_him": 0.02, "bow_in_her": 0.0, &"hem_over": -0.28726959228516 }
  [PASS] KR4 bow, walk: the bow 0.0 cm in her, 2.0 in him (4.0 on foot)
       bow, trot: { "bow_in_him": 0.04, "bow_in_her": 0.0, &"hem_over": -0.06024825572968 }
  [PASS] KR4 bow, trot: the bow 0.0 cm in her, 4.0 in him (4.0 on foot)
       bow, canter: { "bow_in_him": 0.04, "bow_in_her": 0.0, &"hem_over": -0.17119038105011 }
  [PASS] KR4 bow, canter: the bow 0.0 cm in her, 4.0 in him (4.0 on foot)
       bow, gallop: { "bow_in_him": 0.04, "bow_in_her": 0.0, &"hem_over": 0.24756360054016 }
  [PASS] KR4 bow, gallop: the bow 0.0 cm in her, 4.0 in him (4.0 on foot)
       heater, halt as it was: { "board_in_him": 0.02, "board_in_her": 0.03387237145351, &"off": 0.0814805328846, &"off_at": 0.12, &"hem_over": -0.30411720275879 }
       heater, walk as it was: { "board_in_him": 0.04, "board_in_her": 0.03251182166741, &"off": 0.06345920264721, &"off_at": 0.12, &"hem_over": -0.30960977077484 }
       heater, trot as it was: { "board_in_him": 0.04, "board_in_her": 0.0, &"off": 0.04455244541168, &"off_at": 0.2, &"hem_over": -0.13750433921814 }
       heater, canter as it was: { "board_in_him": 0.04, "board_in_her": 0.0, &"off": 0.04457381367683, &"off_at": 0.2, &"hem_over": -0.1761212348938 }
       heater, gallop as it was: { "board_in_him": 0.06, "board_in_her": 0.0, &"off": 0.06048591434956, &"off_at": 0.08, &"hem_over": 0.0249148607254 }
  [FAIL] PLANT as it was: red in ["KR2"]
KIT_RIDER_SUMMARY: passed=103 failed=28
```

## Red
- `test_kit_rider` rc 1, 108 s, 0 SCRIPT ERROR, peak 3816 MB, 1 beside at start
    - [FAIL] KR2 round, walk: the board 1.6 cm in her, 6.0 in him (2.0 on foot)
    - [FAIL] KR2 round, gallop: the board 0.0 cm in her, 6.0 in him (2.0 on foot)
    - [FAIL] KR2 round_small, trot: the board 2.0 cm in her, 6.0 in him (2.0 on foot)
    - [FAIL] KR2 round_small, canter: the board 1.5 cm in her, 8.0 in him (2.0 on foot)
    - [FAIL] KR2 round_small, gallop: the board 0.0 cm in her, 6.0 in him (2.0 on foot)
    - [FAIL] KR2 heater, walk: the board 1.6 cm in her, 6.0 in him (2.0 on foot)
    - [FAIL] KR2 heater, gallop: the board 0.0 cm in her, 6.0 in him (2.0 on foot)
    - [FAIL] KR2 heater_small, trot: the board 2.0 cm in her, 6.0 in him (2.0 on foot)
    - [FAIL] KR2 heater_small, canter: the board 1.5 cm in her, 8.0 in him (2.0 on foot)
    - [FAIL] KR2 heater_small, gallop: the board 0.0 cm in her, 6.0 in him (2.0 on foot)
    - [FAIL] KR1 heater_large, walk: the board 11.6 cm off his back, 8.5 on foot
    - [FAIL] KR1 heater_large, trot: the board 12.6 cm off his back, 8.5 on foot
    - [FAIL] KR1 heater_large, canter: the board 12.6 cm off his back, 8.5 on foot
    - [FAIL] KR1 heater_bow, trot: the board 17.6 cm off his back, 14.4 on foot
    - [FAIL] KR4 heater_bow, trot: the bow 0.0 cm in her, 4.0 in him (0.0 on foot)
    - [FAIL] KR1 heater_bow, canter: the board 18.9 cm off his back, 14.4 on foot
    - [FAIL] KR4 heater_bow, canter: the bow 0.0 cm in her, 4.0 in him (0.0 on foot)
    - [FAIL] KR2 heater_bow_small, trot: the board 0.3 cm in her, 4.0 in him (0.0 on foot)
    - [FAIL] KR2 heater_bow_small, canter: the board 0.4 cm in her, 4.0 in him (0.0 on foot)
    - [FAIL] KR2 heater_bow_small, gallop: the board 0.0 cm in her, 4.0 in him (0.0 on foot)
    - [FAIL] KR2 kite, gallop: the board 0.0 cm in her, 8.0 in him (2.0 on foot)
    - [FAIL] KR2 kite_small, canter: the board 2.5 cm in her, 8.0 in him (2.0 on foot)
    - [FAIL] KR2 kite_small, gallop: the board 0.0 cm in her, 6.0 in him (2.0 on foot)
    - [FAIL] KR1 kite_large_bow, trot: the board 21.5 cm off his back, 15.7 on foot
    - [FAIL] KR4 kite_large_bow, trot: the bow 0.0 cm in her, 4.0 in him (0.0 on foot)
    - [FAIL] KR1 kite_large_bow, canter: the board 30.2 cm off his back, 15.7 on foot
    - [FAIL] KR2 kite_large_bow, canter: the board 1.1 cm in her, 4.0 in him (0.0 on foot)
    - [FAIL] PLANT as it was: red in ["KR2"]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
