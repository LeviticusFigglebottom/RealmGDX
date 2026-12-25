# Result 1225_040745_worldgen_gt10 (complete, by GT10)
- branch: claude/prod-worldgen-country @ 8f9e60ba; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 2

**Taken by GT10, 04:10 UTC: test_every_script_loads, test_wild_country_nests, test_home_land.** What is not named here is free.

**test_every_script_loads: 2933 of 2935; every script of the game loads, two test files do not:**
- **tests/saves/test_country_kept.gd, line 63, this branch's own new test:** `any()` is asked of a PackedStringArray, which has none ("Cannot find member "any" in base "PackedStringArray""). Wrap it: `Array(<it>).any(...)`. Until then this suite proves nothing about the places a journey keeps.
- tests/sk/test_sk_magic_saves.gd, line 86: `_set_down()` is missing; it came in with claude/pc-country-on and is mended there in 0e188984 (take that file).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 8f9e60ba | **FAIL** rc=1 | 140 | 2.6 | 3 |
| test_wild_country_nests | 8f9e60ba | pass | 295 | 4.6 | 0 |
| test_home_land | 8f9e60ba | pass | 652 | 4.6 | 0 |

**test_every_script_loads** @ 8f9e60ba (rc=1, 140 s)
```
SCRIPT ERROR: Parse Error: Function "_set_down()" not found in base self.
SCRIPT ERROR: Parse Error: Cannot find member "any" in base "PackedStringArray".
SCRIPT ERROR: Parse Error: Function "any()" not found in base PackedStringArray.
FAIL ES0 2935 scripts load  [res://tests/sk/test_sk_magic_saves.gd, res://tests/saves/test_country_kept.gd]
```
