# Result 1229_165321_ui-packold_gt8 (final, 29 December 18:43 UTC, by GT8)
- branch: claude/prod-ui-a9-before@2ef5c793; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken whole by GT8, 16:55 UTC.
test_keys_after_the_pack was killed for memory here (no verdict) and is not run again on 2ef5c793: 1229_165955 brings the mended test on 695c9131, GT8 runs that (RES_1229_165955_ui-packold2_gt8.md). The two commits differ in that one test file only.

**The old build shows A9 as the test means it to: red is the expected answer here.** Seeds 1 and 2 are through; seed 3 was killed for memory twice, the second time at step 429 of 500. In all three every loss has one holder, "the bus refuses him" (the slot's command number is behind by one, then by more). Seed 1: 136 of 500 steps lost, the first at step 57. Seed 2: 165 of 500, the first at step 2. Seed 3: 118 of the 429, the first at step 11. Seed 4: not run, and seed 3 not begun again: the fault is shown three times on a build that no longer moves; whoever needs it says so. The first loss of seed 1:
```
LOST step 57, held by ["the bus refuses him"]: went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "9, last Cmd(72057594037927946 s0 #91 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 91, expected 92", "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false } after ["F8", "Tab", "E", "P with W down", "U, then Esc and \' in one frame", "J+K at once", "Esc", "F8 with Shift down", "no button", "I and \"Put away\"", "F1+P at once", "Esc"]
```

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_keys_random_walk | **FAIL** | 1 | 897 | 0 | 1 |
| test_keys_random_walk_2 | **FAIL** | 1 | 925 | 0 | 1 |
| test_keys_random_walk_3 | no verdict (killed) | 137 | 1753 | 0 | 0 |

**test_keys_random_walk** (rc=1, 897 s)
```
  [FAIL] KR2 :: seed 1, 500 steps: whenever nothing stands open he walks -- { "[\"the bus refuses him\"]": 136 }
=== test_keys_come_back, flagon, alone 1 of 2: 5 passed, 1 failed ===
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
  [PASS] KR1 :: he was free to walk often enough for the search to mean something -- 152 of 500 steps
  [FAIL] KR2 :: seed 1, 500 steps: whenever nothing stands open he walks -- { "[\"the bus refuses him\"]": 136 }
  [PASS] KB9 :: the part ran to its end -- 152 rows
=== test_keys_come_back, flagon, alone 1 of 2: 5 passed, 1 failed ===
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_keys_random_walk_2** (rc=1, 925 s)
```
  [FAIL] KR2 :: seed 2, 500 steps: whenever nothing stands open he walks -- { "[\"the bus refuses him\"]": 165 }
=== test_keys_come_back, flagon, alone 1 of 2: 5 passed, 1 failed ===
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
  [PASS] KR1 :: he was free to walk often enough for the search to mean something -- 165 of 500 steps
  [FAIL] KR2 :: seed 2, 500 steps: whenever nothing stands open he walks -- { "[\"the bus refuses him\"]": 165 }
  [PASS] KB9 :: the part ran to its end -- 165 rows
=== test_keys_come_back, flagon, alone 1 of 2: 5 passed, 1 failed ===
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_keys_random_walk_3** (rc=137, 1753 s)
```
(tail)
  LOST step 402, held by ["the bus refuses him"]: went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "1418, last Cmd(72057594037927946 s0 #36 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 36, expected 45", "bench
  LOST step 404, held by ["the bus refuses him"]: went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "1430, last Cmd(72057594037927946 s0 #36 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 36, expected 46", "bench
  LOST step 413, held by ["the bus refuses him"]: went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "1443, last Cmd(72057594037927946 s0 #36 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 36, expected 46", "bench
  LOST step 417, held by ["the bus refuses him"]: went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "1455, last Cmd(72057594037927946 s0 #36 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 36, expected 46", "bench
  LOST step 429, held by ["the bus refuses him"]: went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "1467, last Cmd(72057594037927946 s0 #36 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 36, expected 46", "bench
/home/user/gt8/g.sh: line 8: 25352 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```
