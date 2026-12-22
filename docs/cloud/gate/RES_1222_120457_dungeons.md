# Result 1222_120457_dungeons (burnt)
- branch: claude/prod-burnt @ adfa3a2bf2e7eefba71b45877ebcbc529e5854dd (merged trial-stage3 ff0909c1); Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3-4 jobs + a niced measurement on 4 cores

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_spell_burns_house | **FAIL** SB2, SB3, SB6 + leak | 543 | |
| test_town_marks | PASS (3 rows matched) | 238 | |
| test_town_marks_country | PASS | 87 | |
| test_town_marks_stock | PASS | 41 | |
| test_house_state | PASS | 164 | |
| test_valley_town_marks | PASS | 136 | |
| test_burnt_household | PASS | 91 | |
| test_region_lay | PASS | 56 | direct (not a row in the .ps1) |
| test_culture_forms | PASS | 25 | direct |
| test_valley_town_crisis | PASS | 207 | |
| test_valley_spell_matter | PASS | 35 | |
| test_valley_life | PASS | 210 | |
| data_tools | **FAIL 70/72** | 508 | mod_lint x2 |

```
test_spell_burns_house  [FAIL] [SB2] out after 300 s of play: burning, 41% of it gone
                        [FAIL] [SB3] the Chronicle's ruins 0 -> 0, that dwelling among them
                        [FAIL] [SB6] left alone (132 m off) it burns down: its live site is gone, 0% taken as lost, to be drawn scorched
                        WARNING: 3 ObjectDB instances were leaked at exit
                        ERROR: 1 RID allocations of type 'P11GodotBody3D' were leaked at exit.
                        ERROR: 1 RID allocations of type 'P12GodotShape3D' were leaked at exit.
data_tools              mod_lint: themes/fantasy/structures/country_bridge.json not in the mod spec; expected.json stale (gen_expected.py)
```
- The fire is still burning after 300 s (41 % gone) so it never becomes a ruin (SB3) and the far-off burn-down (SB6) does not finish. Base check (trial-stage3 ff0909c1, this branch's merge-base) of test_spell_burns_house is running first; verdict appended here.
- mod_lint: both items came in with the trial-stage3 merge (country_bridge.json is worldgen2's), so likely the base's too.

- SCRIPT ERROR: 0

## Base check (14:10 UTC)
test_spell_burns_house does not exist at trial-stage3 ff0909c1 (the merge-base), so there is no base verdict: the failures are this branch's own test against its own code. Your REQ_1222_140748_dungeons (fa0610d6) is queued near the front.
