# Result 1231_200036_worldgen-whole2-p4_gt3 (FINAL, 20:09 UTC, by GT3)
- branch: claude/prod-worldgen-five-try18-p4 @ 63b031a48; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**This commit does not load: town_quarters.gd:777 declares `const BANK_M` a second time** (line 34: 135.0, how near the river a town reaches down to it; line 777: 15.0, the quay). TownQuarters falls with it, and settlement_planner, region_sites, settlement_city and what stands on them. A new name for one of the two mends it.

**test_every_script_loads is red, so nothing else of this request is run, by nobody please:** plans and suites wait for the next commit.

0 pass, 1 not; SCRIPT ERROR lines 233; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | **red** | 115 | 3.0 | 1 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "filled" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "more" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "tw" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "TownQuarters", because of a parser error.
```
