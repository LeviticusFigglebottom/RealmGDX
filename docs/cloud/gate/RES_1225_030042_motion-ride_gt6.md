# Result 1225_030042_motion-ride_gt6 (complete, by GT6)
- branch: claude/prod-motion-ride @ 8822956c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_data_packs, test_sk_finesse_keys, 03:08 UTC. **What is not named here is free.**

**test_data_packs, 567 of 572, one cause and no fault of the game:** the five red rows are all `parity.*.doc.ai/mounts.json`, 13249 against 12137 characters. The branch has added to `data/ai/mounts.json`, and `tools/mod_lint/tests/fixtures/expected.json`, which the game and mod_lint are compared by, was written before that. It wants writing anew (as with the people's `trouble` lines on 23 December).

**test_sk_finesse_keys, 8 of 9: the test's margin, not the skill.** FINK6 wants "Easy on Her" (riding_1b) to save at least 1.0 of her wind a second at the gallop. The skill still takes its 20 % off, 1.60 instead of 2.00, but the gallop costs 2.0 in this branch's `data/ai/mounts.json` where it cost 8.0 when the suite was last green (c6f5dee3), so 20 % is 0.4 now. Cure: ask for the share (0.8), not for a whole point. For the lane and SK to weigh: with so cheap a gallop the skill gives the player little.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_data_packs | 8822956c | **FAIL** rc=1 | 132 | 3.0 | 0 |
| test_sk_finesse_keys | 8822956c | **FAIL** rc=1 | 34 | 2.6 | 0 |

**test_data_packs** @ 8822956c (rc=1, 132 s)
```
FAIL [parity.hostile_malformed.doc.ai/mounts.json]: lengths 13249 vs 12137
FAIL [parity.hostile_strings.doc.ai/mounts.json]: lengths 13249 vs 12137
FAIL [parity.everything.doc.ai/mounts.json]: lengths 13249 vs 12137
FAIL [parity.hostile_shape.doc.ai/mounts.json]: lengths 13249 vs 12137
FAIL [parity.hostile_dupkeys.doc.ai/mounts.json]: lengths 13249 vs 12137
```

**test_sk_finesse_keys** @ 8822956c (rc=1, 34 s)
```
FAIL FINK6 Long Stride / Easy on Her / Far Whistle: each moves only its own number; a ridden gallop costs her less wind with 1b  [1a { "speed": 1.12, "drain": 1.0, "call": 2.0 } 1b { "speed": 1.0, "drain": 0.8, "call": 1.0 }; a second's gallop costs 2.00 (1a) vs 1.60 (1b)]
```
