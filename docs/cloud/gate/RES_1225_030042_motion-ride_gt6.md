# Result 1225_030042_motion-ride_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-motion-ride @ 8822956c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_data_packs, test_sk_finesse_keys, 03:08 UTC. **What is not named here is free.**

**test_data_packs, 567 of 572, one cause and no fault of the game:** the five red rows are all `parity.*.doc.ai/mounts.json`, 13249 against 12137 characters. The branch has added to `data/ai/mounts.json`, and `tools/mod_lint/tests/fixtures/expected.json`, which the game and mod_lint are compared by, was written before that. It wants writing anew (as with the people's `trouble` lines on 23 December).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_data_packs | 8822956c | **FAIL** rc=1 | 132 | 3.0 | 0 |

**test_data_packs** @ 8822956c (rc=1, 132 s)
```
FAIL [parity.hostile_malformed.doc.ai/mounts.json]: lengths 13249 vs 12137
FAIL [parity.hostile_strings.doc.ai/mounts.json]: lengths 13249 vs 12137
FAIL [parity.everything.doc.ai/mounts.json]: lengths 13249 vs 12137
FAIL [parity.hostile_shape.doc.ai/mounts.json]: lengths 13249 vs 12137
FAIL [parity.hostile_dupkeys.doc.ai/mounts.json]: lengths 13249 vs 12137
```
