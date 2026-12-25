# Result 1225_023500_switch-country_gt4 (final)
- branch: claude/pc-country-on; run on 5ab585d8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 2 not green; SCRIPT ERROR 0

**test_db_loot_reach, 6 of 7: DL5 found no keepsake to fetch.** The test walks every site of the country for one whose room gives a keepsake and passes over those in chests that ask a price; on this tree none is left (green on 6478a595 and 9839c4ed, 23 and 24 December). DL0 to DL4 are green: rooms, the boss's hoard, the purse, nothing twice. It cannot tell from the log whether this country has no keepsakes at all or only priced ones; both would be for DB: the sites of the seed have changed with the new ground and lands. A line that prints the unfiltered count would say.

**test_sk_magic_lich: no verdict on the lich.** ML0: seed 1's country has no place with the bone lich any more, so the test ends there. The same root as DL5: the new ground and lands lay other sites for the same seed. Both tests want another seed, or a search over a few (as test_wild_country_encounters or the bodies' stand do), and both say something of the world too: how many of the first ten seeds have a lich and a keepsake at all is worth one count by DB.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_loot_reach | - | RED (exit 1) | 129 | 4.0 | 0 | 1415 | 5ab585d8 |
| test_db_bosses_e2e | - | PASS | 172 | 4.2 | 0 | 1415 | 5ab585d8 |
| test_hoard_wakes | - | PASS | 120 | 3.7 | 0 | 1414 | 5ab585d8 |
| test_db_kinds_e2e | - | PASS | 98 | 3.8 | 0 | 1415 | 5ab585d8 |
| test_sk_magic_lich | - | RED (exit 1) | 100 | 3.8 | 0 | 1414 | 5ab585d8 |
| test_db_after_reach | - | PASS | 340 | 4.8 | 0 | 1415 | 5ab585d8 |

test_db_loot_reach, the failing lines:
```
  [FAIL] DL5 a site with a keepsake
SUMMARY: 6/7 PASS, 1 FAIL
```

test_sk_magic_lich, the failing lines:
```
FAIL ML0 a place where the bone lich lives  [seed 1]
```
