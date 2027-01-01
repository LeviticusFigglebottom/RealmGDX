# Result 0101_022200_t-player2-nights-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/cloud-t-as-player-p4 @ eb1142ca; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_n_evening_e2e, test_n_family_e2e, 02:23 UTC. **What is not named here is free.**

test_n_evening_e2e: green on eb1142ca.

**test_n_family_e2e: 54 of 64 on eb1142ca; the ten reds are one: "standing in the bandit camp the player falls".** He stands by `_bandit_home` for 7200 frames and nobody kills him, so no heir, tax, notice or save of them follows. Everything before (courting, vows, dice, songs, the child) is green. Green before on fa7c85d3 and e7710a3f. Running now: the same with REALM_TEST_AS_BEFORE=1, and on fab4e31a (base).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_evening_e2e | eb1142ca | pass | 492 | 5.7 | 0 |
| test_n_family_e2e | eb1142ca | **FAIL** rc=10 | 437 | 6.6 | 0 |
| test_n_family_e2e (base) | fab4e31a | pass | 446 | 6.3 | 0 |
| test_gt6_camp (probe_camp) | fab4e31a | pass | 181 | 5.1 | 0 |

**test_n_family_e2e** @ eb1142ca (rc=10, 437 s)
```
  [FAIL] DEATH :: standing in the bandit camp the player falls
  [FAIL] DEATH :: the heir takes up the road (generation 2) -- Maren Tanner
  [FAIL] DEATH :: the parent is in the lineage, dead
  [FAIL] DEATH :: the purse passes on less the tax -- tax=-1 purse 90 -> 90
  [FAIL] DEATH :: the heir stands at home on their feet
  [FAIL] DEATH :: a notice remembers the parent
  [FAIL] DEATH :: the last card names parent and heir
  [FAIL] DEATH :: a resident remarks on the parent -- Marta Quillfeather: "Not bad at all."
  [FAIL] SAVE :: the family's records come back the same
  [FAIL] SAVE :: the heir, the lineage, the children and the pet
```

test_gt6_camp (probe_camp) @ fab4e31a, lines asked for:
```
PROBE before: he (4.9, 3.259167, 15.6) camp (-42.0, 20.5, 172.0) health <null> down false hold false asking false truce { "villain_chief_lookout": [(-66.0, 0.0, 156.0), 10.0] } rows [{ "slot": 0, "actor": Actor1001:<CharacterBody3D#2097152017696>, "pos": (4.9, 3.259167, 15.6), "sprinting": false, "gait": "sneak", "untouchable": false, "held": false, "down": false, "proxy": false, "eyes": 1.0, "scent": 1.0 }] | ["bandit_skirmisher alive=true state=idle aggro=false held=<null> 157 m from him at (-42.0, 20.5, 164.0)", "bandit_cleaver alive=true state=idle aggro=false held=<null> 162 m from him at (-34.0, 20.58854, 172.0)", "bandit_marksman alive=true state=idle aggro=false held=<null> 172 m from him at (-48.0, 20.5, 178.0)"]
PROBE after 300 frames: he (-41.12675, 20.93871, 171.1359) camp (-42.0, 20.5, 172.0) health <null> down false hold false asking false truce { "villain_chief_lookout": [(-66.0, 0.0, 156.0), 10.0] } rows [{ "slot": 0, "actor": Actor1001:<CharacterBody3D#2097152017696>, "pos": (-41.12675, 20.93871, 171.1359), "sprinting": false, "gait": "sneak", "untouchable": false, "held": false, "down": false, "proxy": false, "eyes": 1.0, "scent": 1.0 }] | ["bandit_skirmisher alive=true state=recover aggro=true held=false 1 m from him at (-41.94175, 20.5, 170.3086)", "bandit_cleaver alive=true state=chase aggro=true held=false 2 m from him at (-40.31182, 20.5, 169.3224)", "bandit_marksman alive=true state=chase aggro=true held=false 12 m from him at (-45.32109, 20.64368, 182.6051)"]
PROBE after 600 frames: he (-40.6949, 20.94699, 171.1032) camp (-42.0, 20.5, 172.0) health <null> down false hold false asking false truce { "villain_chief_lookout": [(-66.0, 0.0, 156.0), 10.0] } rows [{ "slot": 0, "actor": Actor1001:<CharacterBody3D#2097152017696>, "pos": (-40.6949, 20.94699, 171.1032), "sprinting": false, "gait": "sneak", "untouchable": false, "held": false, "down": false, "proxy": false, "eyes": 1.0, "scent": 1.0 }] | ["bandit_skirmisher alive=true state=chase aggro=true held=false 3 m from him at (-43.3656, 20.5, 170.9209)", "bandit_cleaver alive=true state=chase aggro=true held=false 2 m from him at (-39.95219, 20.5, 169.4575)", "bandit_marksman alive=true state=chase aggro=true held=false 13 m from him at (-50.23174, 20.58829, 179.181)"]
PROBE after 900 frames: he (-40.83284, 20.94699, 171.3312) camp (-42.0, 20.5, 172.0) health <null> down false hold false asking false truce { "villain_chief_lookout": [(-66.0, 0.0, 156.0), 10.0] } rows [{ "slot": 0, "actor": Actor1001:<CharacterBody3D#2097152017696>, "pos": (-40.83284, 20.94699, 171.3312), "sprinting": false, "gait": "sneak", "untouchable": false, "held": false, "down": false, "proxy": false, "eyes": 1.0, "scent": 1.0 }] | ["bandit_skirmisher alive=true state=windup aggro=true held=false 2 m from him at (-42.30268, 20.5, 170.8488)", "bandit_cleaver alive=true state=chase aggro=true held=false 2 m from him at (-39.40313, 20.5, 169.7597)", "bandit_marksman alive=true state=chase aggro=true held=false 12 m from him at (-45.45948, 20.64962, 182.6731)"]
PROBE after 1200 frames: he (-40.59364, 20.94699, 171.251) camp (-42.0, 20.5, 172.0) health <null> down false hold false asking false truce { "villain_chief_lookout": [(-66.0, 0.0, 156.0), 10.0] } rows [{ "slot": 0, "actor": Actor1001:<CharacterBody3D#2097152017696>, "pos": (-40.59364, 20.94699, 171.251), "sprinting": false, "gait": "sneak", "untouchable": false, "held": false, "down": false, "proxy": false, "eyes": 1.0, "scent": 1.0 }] | ["bandit_skirmisher alive=true state=chase aggro=true held=false 2 m from him at (-38.84661, 20.5, 171.2518)", "bandit_cleaver alive=true state=chase aggro=true held=false 3 m from him at (-38.4556, 20.5, 172.6432)", "bandit_marksman alive=true state=chase aggro=true held=false 12 m from him at (-49.75301, 20.57711, 179.6516)"]
PROBE after 1500 frames: he (-40.59364, 20.94699, 171.251) camp (-42.0, 20.5, 172.0) health <null> down false hold false asking false truce { "villain_chief_lookout": [(-66.0, 0.0, 156.0), 10.0] } rows [{ "slot": 0, "actor": Actor1001:<CharacterBody3D#2097152017696>, "pos": (-40.59364, 20.94699, 171.251), "sprinting": false, "gait": "sneak", "untouchable": false, "held": false, "down": false, "proxy": false, "eyes": 1.0, "scent": 1.0 }] | ["bandit_skirmisher alive=true state=chase aggro=true held=false 3 m from him at (-38.01495, 20.5, 169.9073)", "bandit_cleaver alive=true state=chase aggro=true held=false 2 m from him at (-38.85028, 20.5, 171.2511)", "bandit_marksman alive=true state=recover aggro=true held=false 12 m from him at (-50.18891, 20.58417, 179.1511)"]
PROBE after 1800 frames: he (-40.52733, 20.94699, 171.095) camp (-42.0, 20.5, 172.0) health <null> down true hold false asking false truce { "villain_chief_lookout": [(-66.0, 0.0, 156.0), 10.0] } rows [{ "slot": 0, "actor": Actor1001:<CharacterBody3D#2097152017696>, "pos": (-40.52733, 20.94699, 171.095), "sprinting": false, "gait": "sneak", "untouchable": true, "held": false, "down": true, "proxy": false, "eyes": 1.0, "scent": 1.0 }] | ["bandit_skirmisher alive=true state=chase aggro=true held=false 2 m from him at (-38.89489, 20.5, 169.5314)", "bandit_cleaver alive=true state=chase aggro=true held=false 2 m from him at (-38.69571, 20.5, 171.0619)", "bandit_marksman alive=true state=chase aggro=true held=false 13 m from him at (-45.46216, 20.6518, 182.7011)"]
```
