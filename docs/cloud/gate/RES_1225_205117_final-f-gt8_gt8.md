# Result 1225_205117_final-f-gt8_gt8 (part, 1 to come, 21:36 UTC, by GT8)
- branch: claude/cloud-z-final@4efd5919; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| BASE_2671836802_test_bout_and_guard | no verdict (killed) | 137 | 76 | 0 | 0 |
| test_any_sword | no verdict (killed) | 137 | 97 | 0 | 0 |
| test_bout_and_guard | **FAIL** | 1 | 234 | 0 | 1 |
| test_collision_stream_alone | PASS | 0 | 63 | 0 | 0 |
| test_crowd_leaves | PASS | 0 | 109 | 0 | 0 |
| test_frame_asks | PASS | 0 | 90 | 0 | 0 |
| test_m2_ux_and_knobs | no verdict (killed) | 137 | 58 | 0 | 0 |
| test_take_seat | PASS | 0 | 241 | 0 | 0 |

**BASE_2671836802_test_bout_and_guard** (rc=137, 76 s)
```
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

/home/user/gt8/g.sh: line 8:  4021 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**test_any_sword** (rc=137, 97 s)
```
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

/home/user/gt8/g.sh: line 8:  4287 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**test_bout_and_guard** (rc=1, 234 s)
```
  [FAIL] [BT2] and is on his guard for it
SUMMARY: 40/41 PASS, 1 FAIL
(tail)
  [PASS] [BT3] and the town's keys are his again
  [PASS] [BT3] and Ser Aldric walks back to his post (31 m off when it ended, 1.5 m now)
  [PASS] [BT4] a shot of the lesson at him: { "watch": 0, "said": ["Ser Aldric turns the blow aside. \"Past me, not at me.\" He steps out of your line."], "off": 2.6237370967865 }; back at his post 1.2 m; planted, no lesson: { "watch": 1, "said": ["Ser Aldric turns the blow aside. \"Ask first, and I
  [PASS] [NM1] every find that reads like code has a name of its own []
  [PASS] [NM1] 196 finds told by the name of what he got []
SUMMARY: 40/41 PASS, 1 FAIL
WARNING: 1414 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_collision_stream_alone** (rc=0, 63 s)
```
```

**test_crowd_leaves** (rc=0, 109 s)
```
```

**test_frame_asks** (rc=0, 90 s)
```
```

**test_m2_ux_and_knobs** (rc=137, 58 s)
```
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

== U1/U2: dialogue camera framing (Marta) & pause-menu prompt suppression
/home/user/gt8/g.sh: line 8:  6577 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```

**test_take_seat** (rc=0, 241 s)
```
```

**Taken by GT8, 20:55 UTC: test_shot_as_drawn, test_any_sword, test_bout_and_guard, test_take_seat, test_m2_ux_and_knobs, test_collision_stream_alone, test_throwing, test_crowd_leaves, test_frame_asks, test_valley_mounts.** What is not named here is not mine.

**test_shot_as_drawn and test_valley_mounts run on the newer head d2183722 (1225_210112), at GT8.**

**BT2, five runs more (INBOX, 21:07 UTC): GT8 is full until about 21:35** with the horse and with settings, closed and quit of part a. GT5 has taken them (RES_1225_205117_final-f-bout_gt5). GT8 adds one run on the plain 2671836802, with others beside.

