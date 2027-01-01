# Result 0101_132305_interface-pt1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ 857cab10; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 4; leak or orphan lines: 2

**Taken by GT9, 13:27 UTC, all on the branch's newest commit 857cab10, which holds the one asked for: test_map_country, test_every_script_loads, test_ten_screens_host, test_player_words.** 

**test_map_country does not load: `var named` stands twice in one function** (lines 359 and 477, Parse Error), so this red says nothing about the map. With that one renamed in a copy the next comes up: `bare` is declared twice too (test_map_country_gt9). No verdict on the map from this commit; the suite runs on a232f8c0 (0101_133315_interface-pv1-p4).

**test_player_words, two rows, both found before and not from the map or the Character page:**
- **PW1 is the game's:** 24 pages of the codex, all of them lords of dungeons (`bestiary:boss_*`), say "Carries" and then nothing. It is one line in `codex_words.gd`; MQ has the cure on cloud-mq-reds 5ed72f7a01, which is not in 857cab10.
- **PW11 is the test's:** it asks the yard's card of the first line as it was; the hint is empty now. MQ has that too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country | 857cab10 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_every_script_loads | 857cab10 | **FAIL** rc=1 | 144 | 3.7 | 2 |
| test_ten_screens_host [--fixed-fps 30] | 857cab10 | pass | 60 | 3.7 | 0 |
| test_player_words | 857cab10 | **FAIL** rc=1 | 151 | 4.8 | 0 |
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

**test_player_words** @ 857cab10 (rc=1, 151 s)
```
  [FAIL] [PW11] the yard's card names Ser Aldric's hours -- 
  [FAIL] [PW1] every page of the codex in plain words -- 953 entries, 12 about the program left out, 0 words, 24 thin
```

**test_map_country_gt9 (the_second_named_renamed)** @ 857cab10 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "bare" declared in this scope.
```

test_map_country_gt9 (the_second_named_renamed) @ 857cab10, lines asked for:
```
(none printed)
```
