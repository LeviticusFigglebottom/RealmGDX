# Result 0101_121009_PEOPLE-cast4_gt5 (FINAL, 12:37 UTC, by GT5; 4 of 4)
- taken by GT5, 2027-01-01 12:15 UTC
- branch: claude/prod-people-cast @ 9add78b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_home_cast | **red** (exit 1) | 56 | 3.6 | 0 | 0 |
| test_talk_menu | PASS | 668 | 6.5 | 0 | 1 |
| test_every_script_loads | PASS | 205 | 3.6 | 0 | 0 |
| test_life_regard | PASS | 1010 | 5.3 | 0 | 1 |



### test_home_cast: failing lines
```
  [FAIL] HC3 imperial 1: 37 people, no name of the preset's, no two alike -- [[], 37]
  [FAIL] HC3 imperial 7: 36 people, no name of the preset's, no two alike -- [[], 36]
  [FAIL] HC3 imperial 4242: 38 people, no name of the preset's, no two alike -- [[], 38]
TEST home_cast FAIL (121 of 124)
```

## Notes
- test_home_cast, 121 of 124: **HC3 is red for the imperial town only, and it is the game: 6 to 8 people of 44 are missing there.** Seen with a small script on this commit: seed 1 lacks alden, bram, torin, jaskar, sable_jack, marek, lorne; seed 7 those and rusk; seed 4242 bram, torin, jaskar, sable_jack, marek, lorne. All men, all of `others`. The Roman first names for men run out (some 18: Gaius, Marcus, Titus...): `draw` tries 24 times for a name nobody has, and for `others` it then leaves the person out; the officers would take a used one. All other peoples have 44. **Seen beside it, no row asks: every woman of the imperial town bears her family's name as first name too:** "Lutatinia Lutatinia", "Warden Pompidia Pompidia", "Caravaner Naevia Naevia".
