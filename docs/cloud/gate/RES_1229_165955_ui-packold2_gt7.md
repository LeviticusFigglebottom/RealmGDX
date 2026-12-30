# RES 1229_165955_ui-packold2_gt7
- **FINAL**, GT7, 2026-12-30 15:57 UTC. claude/prod-ui-a9-before **695c91318** (run in a checkout of 86ae59887d with that commit's test files laid in, which is all it adds). **Taken by GT7, 17:03 UTC: test_keys_after_the_pack.**
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- **The red asked for: on the build the owner played, whoever puts something on from the pack in the inn stands still from then on.** The bus refuses his every command ("slot 0 seq 14, expected 15", 169 refusals, 331 later), he goes 0.00 m with input on and nothing open. This is A9 as he told it, and the cause b3097d24e1 names. The same test on the mended build: 1229_165949_ui-pack2_gt7.

## Red
- `test_keys_after_the_pack` rc 1, 235 s, 0 SCRIPT ERROR, peak 5397 MB, 1 beside at start
    - [FAIL] KP1 :: after " (4611686018432951219)" from the pack -- went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "9, last Cmd(72057594037927946 s0 #14 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 14, expected 15", "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KP1 :: the bus refuses him nothing -- 169, last Cmd(72057594037927946 s0 #14 look { "yaw": 0.314, "pitch": 0.0, "rate": 40.0 }): slot 0 seq 14, expected 15
    - [FAIL] KP2 :: after " (4611686018432951219)" from the pack -- went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "177, last Cmd(72057594037927946 s0 #14 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 14, expected 16", "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KP2 :: the bus refuses him nothing -- 331, last Cmd(72057594037927946 s0 #14 look { "yaw": -2.8276, "pitch": 0.0, "rate": 10.0 }): slot 0 seq 14, expected 16
    - [FAIL] KP3 :: and somebody of the house answers him -- slot 0 seq 14, expected 16

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
