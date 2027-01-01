# Result 0101_061011_weapons-air-older2-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-air-older2 @ e6c5e914; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

taken by GT6: suites probe_board_air, 06:12 UTC. **What is not named here is free.**

**test_gear_on_back.gd does not compile since aebac25601, so nothing that stands on it can run (probe_board_air, table_gear_on_back, test_gear_on_back):** line 299 asks `FigureOps.BONES`; the list is in `RigParts` (rig/rig_parts.gd:23). Still so on the tip 65d6c248e0. **The rows "one_word_mended" are run with that one word changed in GT6's own tree, nothing else.**
On the older tree two more names of the test do not exist (ArmsWorn.flat_crossbow, GearSeat.on_a_copy, both only for planted faults): taken out in GT6's tree for this run.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_board_air (one_word_mended) [--fixed-fps 60] | e6c5e914 | **FAIL** rc=1 | 2 | 0.0 | 1 |

**probe_board_air (one_word_mended) [--fixed-fps 60]** @ e6c5e914 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_gear_on_back.gd".
```

probe_board_air (one_word_mended) [--fixed-fps 60] @ e6c5e914, lines asked for:
```
(none printed)
```
