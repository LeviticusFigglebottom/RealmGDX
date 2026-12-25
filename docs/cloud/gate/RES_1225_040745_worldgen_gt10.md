# Result 1225_040745_worldgen_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-worldgen-country @ 8f9e60ba; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 0

**Taken by GT10, 04:10 UTC: test_every_script_loads, test_wild_country_nests, test_home_land.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 8f9e60ba | **FAIL** rc=1 | 140 | 2.6 | 3 |

**test_every_script_loads** @ 8f9e60ba (rc=1, 140 s)
```
SCRIPT ERROR: Parse Error: Function "_set_down()" not found in base self.
SCRIPT ERROR: Parse Error: Cannot find member "any" in base "PackedStringArray".
SCRIPT ERROR: Parse Error: Function "any()" not found in base PackedStringArray.
FAIL ES0 2935 scripts load  [res://tests/sk/test_sk_magic_saves.gd, res://tests/saves/test_country_kept.gd]
```
