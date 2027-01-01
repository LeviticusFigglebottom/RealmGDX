# Result 0101_132305_interface-pt1-p4_gt9 (part, 2 to come, by GT9)
- branch: claude/prod-interface-p4 @ 857cab10; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 3 red, 2 to come**; SCRIPT ERROR lines: 4; leak or orphan lines: 0

**Taken by GT9, 13:27 UTC, all on the branch's newest commit 857cab10, which holds the one asked for: test_map_country, test_every_script_loads, test_ten_screens_host, test_player_words.** 

**test_map_country does not load: `var named` stands twice in one function** (lines 359 and 477, Parse Error), so this red says nothing about the map. A copy with the second one renamed (lines 477 to 487, nothing else) runs next as test_map_country_gt9; its rows are the verdict.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country | 857cab10 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_every_script_loads | 857cab10 | **FAIL** rc=1 | 144 | 3.7 | 2 |
| test_map_country_gt9 (the_second_named_renamed) | 857cab10 | **FAIL** rc=1 | 2 | 0.0 | 1 |

**test_map_country** @ 857cab10 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "named" declared in this scope.
```

**test_every_script_loads** @ 857cab10 (rc=1, 144 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "named" declared in this scope.
SCRIPT ERROR: Parse Error: There is already a variable named "bare" declared in this scope.
FAIL ES0 4054 scripts load  [res://tests/ui/test_map_country.gd, res://tests/ui/test_map_country_gt9.gd]
```

**test_map_country_gt9 (the_second_named_renamed)** @ 857cab10 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "bare" declared in this scope.
```

test_map_country_gt9 (the_second_named_renamed) @ 857cab10, lines asked for:
```
(none printed)
```
