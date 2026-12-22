# Result 1222_185020_weapons-saddle-alone (final)
- branch: claude/prod-weapons-saddle-alone @ 4a778655; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 1 red; SCRIPT ERROR 0; leaks at exit: none

- data_tools 68 of 76. The lane's own: save_audit (tests and mapping), `UNMAPPED game/tools/combat_anim/saddle_dump.gd::_run (line 11, write)`: add its row to docs/SAVES.md. The other six (raw_rng_lint and its tests, op_lint, audio_bus_lint twice, the world_grammar golden) are the reds of the trial-s4b line before 12539b2e; that commit is green in all of them, so a merge of it cures them.

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| data_tools | **FAIL** (exit 1) | 565 | 0.9 |  |
| test_ride_pose | PASS | 7 | 0.2 |  |
| test_saddle_fight | PASS | 29 | 0.3 |  |
| test_save_released_formats | PASS | 40 | 1.3 |  |
| test_valley_mounts | PASS | 178 | 2.8 |  |
| test_valley_saddle | PASS | 233 | 3.0 |  |

```
data_tools
  FAILED tools/save_audit/tests/test_save_audit.py::test_real_repo_mapping_is_complete
  -- FAIL: save_audit tests (9 s)
  -- FAIL: save_audit mapping (--check docs/SAVES.md) (6 s)
  FAILED tools/world_grammar/tests/test_world_grammar.py::test_plan_is_deterministic_and_matches_golden
  -- FAIL: world_grammar tests (1 s)
  FAILED tools/determinism_lint/tests/test_raw_rng_lint.py::test_repo_passes_its_own_baseline
  -- FAIL: determinism_lint tests (14 s)
  -- FAIL: raw_rng_lint check (14 s)
  op_lint: FAIL. Give the value a type before computing with it (the head of tools/op_lint/op_lint.py says why).
  -- FAIL: op_lint check (no open operators in worker code) (59 s)
  audio_bus_lint: FAIL, 1
  FAILED tools/audio_bus_lint/tests/test_audio_bus_lint.py::test_the_game_is_clean
  -- FAIL: audio_bus_lint tests (6 s)
  audio_bus_lint: FAIL, 1
```
