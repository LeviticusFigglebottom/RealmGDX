# Result 0101_022203_t-player2-key-p4_gt4 (FINAL)
- branch: claude/cloud-t-as-player-p4; run on eb1142ca; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 5

test_key_as_told: first start stopped by me after two minutes for the trade window's list; no verdict of it, it starts again.

**test_key_by_the_look on eb1142ca: 15 of 18, with 5 script errors, all from one start.** The suite takes two of the village who stand out of doors and can be spoken to (test_key_by_the_look.gd:322) and finds only one: `out[1]` is out of bounds, and KL2 planted, KL7 and KL3 then work without the second one (`_b` is null). KL8 and the rest are green. Mended by T in 8e61c48b: the suite goes on at 0101_025800_t-player3-look-p4, so the run as before is not needed.

test_inn_purse: killed for memory once, no verdict; superseded by 0101_032502_t-player5-nights-p4, where another runner has it. test_key_as_told is green on eb1142ca.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_flagon_own_hall | - | PASS | 372 | 4.7 | 0 | - | eb1142ca |
| test_key_by_the_look | - | RED (exit 1) | 695 | 5.0 | 5 | - | eb1142ca |
| test_key_as_told (second start) | - | PASS | 758 | 4.9 | 0 | - | eb1142ca |

test_key_by_the_look, the failing lines:
```
SCRIPT ERROR: Out of bounds get index '1' (on base: 'Array[Agent]')
SCRIPT ERROR: Invalid access to property or key 'pos' on a base object of type 'Nil'.
CHECK FAIL KL2 planted: weighed as before, the neighbour answers 0
CHECK FAIL KL7 somebody by the wayside shrine (places:wp:wayshrine) is spoken with from 192 places ["0/0, 1.4 m: needs:healer", "135/60, 1.4 m: needs:healer", "135/60, 2.2 m: needs:healer", "135/90, 1.4 m: needs:healer", "135/90, 2.2 m: needs:healer", "135/120, 1.4 m: needs:healer"]
CHECK FAIL KL3 a fallen man's things at his elbow do not take the key { "id": "needs:healer", "kind": "needs", "ref": "healer", "pos": (88.6364, 3.573211, -15.0364), "reach": 2.2, "fixed": false, "bias_deg": 0.0, "distance_m": 1.19999980926514, "angle_deg": 0.0, "score": 7.19999885559082 }
SCRIPT ERROR: Invalid assignment of property or key 'pos' with value of type 'Vector3' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'pos' with value of type 'Vector3' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid assignment of property or key 'pos' with value of type 'Vector3' on a base object of type 'Nil'.
```
