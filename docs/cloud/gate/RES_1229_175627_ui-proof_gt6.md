# Result 1229_175627_ui-proof_gt6 (complete, by GT6)
- branch: claude/prod-ui-r29 @ 7a1860f5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 2

taken by GT6: suites test_keys_after_the_pack, test_keys_photo, test_keys_photo_valley, test_vault_hero, test_playtest3_wave2, test_voice_conductor, test_grammar_fixes, test_audit11_fixes, test_n_evening_e2e, 17:57 UTC. **What is not named here is free.**

GT6 takes besides, 18:04 UTC: test_n_evening; .

- **test_voice_conductor does not compile** on 7a1860f5: line 206 (the new VC5 row) gives `_ok` its words and its condition in the wrong order; the signature is (tag, what, cond, detail). In a copy with the two exchanged the suite is green, VC5 too: the row REPAIRED_COPY below.
- **test_keys_photo_valley PH4** is red: for the six nearest people no talk opened with a picture (`shot` stayed empty). Which of the two halves fails, the test does not say.
- test_n_evening_e2e was not asked for (the request says test_n_evening); it ran by my mistake, and both are in the table.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_keys_after_the_pack | 7a1860f5 | pass | 155 | 5.6 | 0 |
| test_keys_photo | 7a1860f5 | pass | 151 | 5.6 | 0 |
| test_keys_photo_valley | 7a1860f5 | **FAIL** rc=1 | 128 | 4.4 | 0 |
| test_vault_hero | 7a1860f5 | pass | 64 | 5.3 | 0 |
| test_playtest3_wave2 | 7a1860f5 | pass | 76 | 6.5 | 0 |
| test_voice_conductor | 7a1860f5 | **FAIL** rc=1 | 2 | 0.0 | 3 |
| test_grammar_fixes | 7a1860f5 | pass | 46 | 3.4 | 0 |
| test_audit11_fixes | 7a1860f5 | pass | 46 | 3.3 | 0 |
| test_n_evening_e2e | 7a1860f5 | pass | 331 | 5.3 | 0 |
| test_voice_conductor (REPAIRED_COPY_line_206) | 7a1860f5 | pass | 44 | 3.4 | 0 |
| test_n_evening | 7a1860f5 | pass | 199 | 3.9 | 0 |

**test_keys_photo_valley** @ 7a1860f5 (rc=1, 128 s)
```
  [FAIL] PH4 :: a talk is open and has its picture
```

**test_voice_conductor** @ 7a1860f5 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Invalid argument for "_ok()" function: argument 2 should be "String" but is "bool".
SCRIPT ERROR: Parse Error: Cannot pass a value of type "String" as "bool".
SCRIPT ERROR: Parse Error: Invalid argument for "_ok()" function: argument 3 should be "bool" but is "String".
```
