# Result 1229_172413_ui-before_gt4 (final)
- branch: claude/prod-ui-r29-before; run on 6f16614b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 6 not green; SCRIPT ERROR 10

**These suites are meant to be red here:** 6f16614b is fed5ee5cde with the interface lane's tests and without its cures (its own message says so). What matters is which rows bite, and that they are the lane's new ones.

**test_commands, 22 of 24: the two new A9 rows bite and no other.** After a page has sent an `equip` for the same slot, the player's own `move` is refused ("and he still walks"), and so is the count of one for one slot. So the fault A9 describes is in fed5ee5cde.

**test_keys_after_the_pack: the owner's fault as he meets it, by keys alone, on fed5ee5cde.** Something is put on from the pack (KP1, KP2), and from then on he goes 0.00 m: input on, not paused, nothing muted, and the bus refuses every command of his ("slot 0 seq 14, expected 15", then 16: one more for every thing put on; 169 refusals by the end of KP1, 323 by KP2). KP3, somebody of the house answers him, is refused for the same reason. Before the pack is touched he walks.

**test_audit11_fixes: does not load here, so no verdict:** the lane's file calls `SettlementTalk.matter_alone()` and `ValleyTalk.rescue_fits()`, which this tree does not have. It cannot serve as the "before" of its rows in this form.

**Memory on my box:** test_closed_in_the_valley starts a second game; that child was killed by the kernel for memory at 17:46 (dmesg), which is the "ends with 137" of its row CV1: no verdict on CV1 from that run. test_settled_line was killed twice beside it. Both run again alone on the box (rows of their own).

**test_settled_line, alone on the box: it bites on fed5ee5cde.** The line that says why he stays put is missing in all three (sitting, yielded, resting: SL1 to SL3), and after having yielded or rested a step does not set him free: he goes 0.00 m (yielded still true; at rest his input is off). After sitting a step does. SL4, nothing of the kind before, is green.


**test_closed_in_the_valley, alone on the box: green**, so the reds of the first run were the memory killer only.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_commands | - | RED (exit 2) | 3 | 0 | 0 | - | 6f16614b |
| test_keys_after_the_pack | - | RED (exit 1) | 341 | 5.0 | 0 | - | 6f16614b |
| test_audit11_fixes | - | RED (exit 1) | 3 | 0 | 10 | - | 6f16614b |
| test_settled_line | - | killed for memory, no verdict | 400 | 4.2 | 0 | - | 6f16614b |
| test_closed_in_the_valley | - | RED (exit 4) | 1108 | 7.1 | 0 | - | 6f16614b |
| test_settled_line, alone on the box | - | RED (exit 1) | 222 | 5.1 | 0 | - | 6f16614b |
| test_closed_in_the_valley, alone on the box | - | PASS | 532 | 7.1 | 0 | - | 6f16614b |

test_commands, the failing lines:
```
FAIL and he still walks
FAIL one counter for one slot
SUMMARY 22/24
```

test_keys_after_the_pack, the failing lines:
```
  [FAIL] KP1 :: after " (4611686018432951219)" from the pack -- went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "9, last Cmd(72057594037927946 s0 #14 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 14, expected 15", "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
  [FAIL] KP1 :: the bus refuses him nothing -- 169, last Cmd(72057594037927946 s0 #14 look { "yaw": 0.314, "pitch": 0.0, "rate": 40.0 }): slot 0 seq 14, expected 15
  [FAIL] KP2 :: after " (4611686018432951219)" from the pack -- went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "177, last Cmd(72057594037927946 s0 #14 look { \"yaw\": 0.314, \"pitch\": 0.0, \"rate\": 40.0 }): slot 0 seq 14, expected 16", "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
  [FAIL] KP2 :: the bus refuses him nothing -- 323, last Cmd(72057594037927946 s0 #14 look { "yaw": -2.8276, "pitch": 0.0, "rate": 10.0 }): slot 0 seq 14, expected 16
  [FAIL] KP3 :: and somebody of the house answers him -- slot 0 seq 14, expected 16
```

test_audit11_fixes, the failing lines:
```
SCRIPT ERROR: Parse Error: Static function "matter_alone()" not found in base "SettlementTalk".
SCRIPT ERROR: Parse Error: Cannot infer the type of "p" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Static function "matter_alone()" not found in base "SettlementTalk".
SCRIPT ERROR: Parse Error: Cannot infer the type of "q" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Static function "rescue_fits()" not found in base "ValleyTalk".
SCRIPT ERROR: Parse Error: Static function "rescue_fits()" not found in base "ValleyTalk".
SCRIPT ERROR: Parse Error: Static function "stood_a_drink()" not found in base "TownEvening".
SCRIPT ERROR: Parse Error: Cannot infer the type of "named" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "other" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "now" variable because the value doesn't have a set type.
```

test_settled_line, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

=== test_keys_come_back, flagon, alone 1 of 2 ===
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 25 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
```

test_closed_in_the_valley, the failing lines:
```
FAIL CV1 closed 1 s after the valley stands: ends with 137, left in the pool []
FAIL CV1 closed 3 s after the valley stands: ends with 137, left in the pool []
FAIL CV2 
FAIL CV2 at the tree's end the sheets have tasks and groups open: nothing said
```

test_settled_line, alone on the box, the failing lines:
```
  [FAIL] SL1 :: "hud.settled.sitting" stands there at once and after four seconds -- "Read the bounty notices", then "Read the bounty notices"
  [FAIL] SL2 :: "hud.settled.yielded" stands there at once and after four seconds -- "Read the bounty notices", then "Read the bounty notices"
  [FAIL] SL2 :: and he walks -- went 0.00 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": true, "down": false, "refused": "1, last Cmd(72057594037927946 s0 #2 prefs { \"assist\": 0.5 }): prefs: missing arg style", "bench": false, "fsm": 11, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
  [FAIL] SL3 :: "hud.settled.resting" stands there at once and after four seconds -- "Talk to Mags", then "Talk to Mags"
  [FAIL] SL3 :: and he walks -- went 0.00 m; { "input": false, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "refused": "1, last Cmd(72057594037927946 s0 #2 prefs { \"assist\": 0.5 }): prefs: missing arg style", "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": true }
```
