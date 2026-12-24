# Result 1224_010036_key-looks (part, 33 to come, by GT6)
- branch: claude/prod-key-looks @ 565484fc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 33 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

Taken by GT6, 24 December 01:07 UTC. The long suite test_site_puzzles_by_hand runs in parts: once over all places without PH6, then PH6 place by place (REALM_PZ_QUICK=1 with REALM_PZ_ONLY).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_z_audit2 | 565484fc | **FAIL** rc=1 | 257 | 4.3 | 0 |

**test_z_audit2** @ 565484fc (rc=1, 257 s)
```
FAIL ZA3 on the Flagon's step the words are the door's own  [4 of 45 other: ["1.3/0.5/0.6 \'[@interact] Open your chest\'", "1.3/1.0/0.6 \'[@interact] Open your chest\'", "1.7/0.5/0.6 \'[@interact] Open your chest\'", "1.7/1.0/0.6 \'[@interact] Open your chest\'"]]
```
