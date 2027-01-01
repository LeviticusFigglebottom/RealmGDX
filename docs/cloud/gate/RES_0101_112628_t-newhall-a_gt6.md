# Result 0101_112628_t-newhall-a_gt6 (part, 2 to come, by GT6)
- branch: claude/cloud-t-newhall @ 8fabf5d2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_w_trading_days_live, test_z_audit2, test_first_evening_old_room, 11:28 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_z_audit2 | 8fabf5d2 | **FAIL** rc=1 | 283 | 5.7 | 0 |

**test_z_audit2** @ 8fabf5d2 (rc=1, 283 s)
```
FAIL ZC2 the sky is read in plain words on the card, one star shape learnt, no notice beside it  [': ' known 0 -> 0]
FAIL ZC2 a second reading the same night: the button is shut and says why  [[{ "id": "stars", "text": "✕ Read the sky above the shrine", "on": false, "hint": "The sky is too bright to read. Come back after dark." }]]
```
