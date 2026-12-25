# Result 1225_114100_motion-water10c_gt3 (final, 12:27 UTC, by GT3)
- branch: claude/prod-motion-water @ 82c0bee85; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_n_water_e2e: all 65 rows pass, the two of SWIM too that were red on c2766f794.** Its seconds are too small, the runner's clock stood for a long suite beside it.

**data_tools: 111 of 112; the red one is not motion's.** mod_lint `test_spec_covers_every_open_data_file`: `themes/fantasy/hamlets/matters.json` has no line in the mod kit's spec. The file came with batch 9; today's claude/cloud-z-batch9 (82690425f) has the mend already, 3f4e51b54.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_n_water_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| data_tools | **red** | 1442 | 2.7 | 2 |
| test_n_water_e2e | PASS | 38 | 4.9 | 1 |

data_tools:
```
=================================== FAILURES ===================================
FAILED tools/mod_lint/tests/test_mod_lint.py::test_spec_covers_every_open_data_file
-- FAIL: mod_lint tests (429 s)
FAILED: mod_lint tests
```
