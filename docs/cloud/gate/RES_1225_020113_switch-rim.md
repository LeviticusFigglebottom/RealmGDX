# Result 1225_020113_switch-rim (part, 1 to come, by GT6)
- branch: claude/prod-worldgen-country @ c41e50f6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 1

Taken by GT6 whole, 25 December 02:03 UTC, before everything: the bake check first, then the three suites.

**The bake check passes and the rim is right (02:08 UTC).** Word for word:
```
c41e50f60b3c5a02acd651d8096400816aa2830b 02:06:04, REALM_REGION unset, files of game/shipped_cache changed against the commit: 0
BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16398562 bytes, 67.4 s -> /tmp/shipped_cache.CRZpw5/out
shipped_cache_check: 20 files, 16398562 bytes shipped
shipped_cache_check: PASS (rebaked bytes equal the shipped ones)
exit 0
```
test_shipped_cache and test_country_rim are green.

**test_every_script_loads: one script does not load, a test:** `tests/sk/test_sk_magic_saves.gd`, "Function _set_down() not found", lost in the merge. The 2932 others load, all of the game among them. Mended already in 0e188984, which changes that file alone.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_rim | c41e50f6 | pass | 201 | 4.4 | 0 |
| test_shipped_cache | c41e50f6 | pass | 46 | 2.7 | 0 |
| test_every_script_loads | c41e50f6 | **FAIL** rc=1 | 120 | 2.6 | 1 |
| shipped_cache_check | c41e50f6 | pass | 108 | 4.0 | 0 |

**test_every_script_loads** @ c41e50f6 (rc=1, 120 s)
```
SCRIPT ERROR: Parse Error: Function "_set_down()" not found in base self.
FAIL ES0 2933 scripts load  [res://tests/sk/test_sk_magic_saves.gd]
```

shipped_cache_check @ c41e50f6, lines asked for:
```
ROW | c41e50f60b3c5a02acd651d8096400816aa2830b 02:06:04, REALM_REGION unset, files of game/shipped_cache changed against the commit: 0
ROW | BAKE: 20 files ({ "craft": 17, "dungeon": 1, "field": 1, "terrain": 1 }), 16398562 bytes, 67.4 s -> /tmp/shipped_cache.CRZpw5/out
ROW | shipped_cache_check: 20 files, 16398562 bytes shipped
ROW | shipped_cache_check: PASS (rebaked bytes equal the shipped ones)
ROW | exit 0
```
