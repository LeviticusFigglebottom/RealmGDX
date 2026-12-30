# Result 1230_165715_creatures_gt9 (complete, by GT9)
- branch: claude/prod-creatures-measure @ 4a8bdeeb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 16:59 UTC: test_db_bosses_unit, test_measure_fight_a, test_wild_arts.** What is not named here is free.

- **test_db_bosses_unit: 41 of 43, red BU18, two rows of one cause.** Eight entries belong on `tier_rules.crowd.heavy` by what they cost him and are not there: tier 2 giant_scorpion, vrykolakas, bone_coyote, dust_devil; tier 3 vrykolakas, dust_devil; tier 4 vrykolakas, dust_devil. The planted row counts the same difference. The same check was red on this lane's sha of 1230_131701 (GT7) and 1230_132714 (GT11b), there with the lords. Not checked: which commit of the trial brings the eight. The list has to be made anew from the new numbers, if they are kept.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_bosses_unit | 4a8bdeeb | **FAIL** rc=1 | 84 | 3.2 | 0 |
| test_measure_fight_a [--fixed-fps 60] | 4a8bdeeb | pass | 697 | 4.8 | 0 |
| test_wild_arts | 4a8bdeeb | pass | 78 | 3.2 | 0 |

**test_db_bosses_unit** @ 4a8bdeeb (rc=1, 84 s)
```
  [FAIL] BU18 the list of the heavy at each tier is what the sums say: by what they cost him, not by name ["2 -giant_scorpion", "2 -vrykolakas", "2 -bone_coyote", "2 -dust_devil", "3 -vrykolakas", "3 -dust_devil", "4 -vrykolakas", "4 -dust_devil"]
  [FAIL] BU18 planted: one missing and one too many are told
SUMMARY: 41/43 PASS, 2 FAIL
```
