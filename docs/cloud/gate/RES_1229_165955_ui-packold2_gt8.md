# Result 1229_165955_ui-packold2_gt8 (final, 29 December 17:15 UTC, by GT8)
- branch: claude/prod-ui-a9-before@695c9131; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken whole by GT8, 17:02 UTC.
GT7 has taken this one too (17:03 UTC, a minute before me); mine was running already.

**The old build shows the owner's fault A9, as the test means it to: KP1, KP2 and KP3 red.** After something taken from the pack he goes 0.00 m, and the bus refuses every command: "slot 0 seq 14, expected 15" (16 after the second). Nothing else holds him: no pause, no mute, not sitting, not down.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_keys_after_the_pack | **FAIL** | 1 | 223 | 0 | 1 |

**test_keys_after_the_pack** (rc=1, 223 s)
```
  [FAIL] KP1 :: after " (4611686018432951219)" from the pack -- went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "9, last Cmd(72057594037927946 s0 #14 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 14, expected 15", "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
  [FAIL] KP1 :: the bus refuses him nothing -- 169, last Cmd(72057594037927946 s0 #14 look { "yaw": 0.314, "pitch": 0.0, "rate": 40.0 }): slot 0 seq 14, expected 15
  [FAIL] KP2 :: after " (4611686018432951219)" from the pack -- went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "177, last Cmd(72057594037927946 s0 #14 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 14, expected 16", "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
  [FAIL] KP2 :: the bus refuses him nothing -- 331, last Cmd(72057594037927946 s0 #14 look { "yaw": 0.314, "pitch": 0.0, "rate": 40.0 }): slot 0 seq 14, expected 16
  [FAIL] KP3 :: and somebody of the house answers him -- slot 0 seq 14, expected 16
=== test_keys_come_back, flagon, alone 1 of 2: 6 passed, 5 failed ===
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
  [FAIL] KP2 :: the bus refuses him nothing -- 331, last Cmd(72057594037927946 s0 #14 look { "yaw": 0.314, "pitch": 0.0, "rate": 40.0 }): slot 0 seq 14, expected 16
  [FAIL] KP3 :: and somebody of the house answers him -- slot 0 seq 14, expected 16
  [PASS] KB9 :: the part ran to its end -- 2 rows
=== test_keys_come_back, flagon, alone 1 of 2: 6 passed, 5 failed ===
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
