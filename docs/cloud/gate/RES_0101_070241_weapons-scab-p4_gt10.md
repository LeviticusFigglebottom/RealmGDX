# Result 0101_070241_weapons-scab-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-weapons-p4 @ dbb3ddb5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 07:10 UTC: probe_scabbard.** What is not named here is free.
A measurement, no verdict: every SCAB line says FAIL by the probe's own way of printing; rc=1 means nothing more.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_scabbard [--fixed-fps 60] | dbb3ddb5 | **FAIL** rc=1 | 100 | 3.6 | 0 |

**probe_scabbard [--fixed-fps 60]** @ dbb3ddb5 (rc=1, 100 s)
```
  [FAIL] SCAB 0 deg, kite_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, stand :: in the board 1.8 cm
  [FAIL] SCAB 0 deg, kite_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, walk :: in the board 5.5 cm
  [FAIL] SCAB 0 deg, kite_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, run :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 0 deg, kite_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, halt :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, kite_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, gallop :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, stand :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, walk :: in his body: scabbard 4 cm, sword 4 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, walk :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, run :: in the board 0.6 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, gallop :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, stand :: in the board 2.4 cm
  [FAIL] SCAB 0 deg, heater_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, walk :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, heater_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, run :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, heater_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 0 deg, heater_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, gallop :: in the board 0.0 cm
```

probe_scabbard [--fixed-fps 60] @ dbb3ddb5, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] SCAB 0 deg, kite_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, stand :: in the board 1.8 cm
  [FAIL] SCAB 0 deg, kite_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, walk :: in the board 5.5 cm
  [FAIL] SCAB 0 deg, kite_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, run :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 0 deg, kite_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, halt :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, kite_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, gallop :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, stand :: in the board 2.2 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, walk :: in his body: scabbard 4 cm, sword 4 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, walk :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, run :: in the board 0.6 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, gallop :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, kite_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, stand :: in the board 2.4 cm
  [FAIL] SCAB 0 deg, heater_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, walk :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, heater_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, run :: in the board 2.3 cm
  [FAIL] SCAB 0 deg, heater_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 0 deg, heater_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, gallop :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, stand :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, walk :: in his body: scabbard 4 cm, sword 4 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, walk :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, run :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 0 deg, heater_shield +cloak, gallop :: in the board 0.0 cm
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] SCAB 0 deg, heater_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield, stand :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 10 deg, kite_shield, stand :: in the board 2.2 cm
  [FAIL] SCAB 10 deg, kite_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield, walk :: in the board 2.3 cm
  [FAIL] SCAB 10 deg, kite_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield, run :: in the board 1.3 cm
  [FAIL] SCAB 10 deg, kite_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield, sit :: in the board 1.8 cm
  [FAIL] SCAB 10 deg, kite_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield, halt :: in the board 0.1 cm
  [FAIL] SCAB 10 deg, kite_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield, gallop :: in the board 0.7 cm
  [FAIL] SCAB 10 deg, kite_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, stand :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, walk :: in his body: scabbard 2 cm, sword 2 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, walk :: in the board 2.2 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, run :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, run :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, gallop :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, kite_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, heater_shield, stand :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 10 deg, heater_shield, stand :: in the board 1.9 cm
  [FAIL] SCAB 10 deg, heater_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, heater_shield, walk :: in the board 2.4 cm
  [FAIL] SCAB 10 deg, heater_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, heater_shield, run :: in the board 0.6 cm
  [FAIL] SCAB 10 deg, heater_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, heater_shield, sit :: in the board 1.8 cm
  [FAIL] SCAB 10 deg, heater_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, heater_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, heater_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, heater_shield, gallop :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, heater_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, heater_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, stand :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, walk :: in his body: scabbard 2 cm, sword 2 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, walk :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, run :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, run :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 10 deg, heater_shield +cloak, gallop :: in the board 0.0 cm
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] SCAB 10 deg, heater_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield, stand :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, kite_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield, walk :: in the board 2.2 cm
  [FAIL] SCAB 20 deg, kite_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield, run :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, kite_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield, sit :: in the board 1.8 cm
  [FAIL] SCAB 20 deg, kite_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, kite_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield, gallop :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, kite_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, stand :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, walk :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, walk :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, run :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, run :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, gallop :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, kite_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield, stand :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield, walk :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield, run :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield, sit :: in the board 2.2 cm
  [FAIL] SCAB 20 deg, heater_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield, gallop :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, stand :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, walk :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, walk :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, run :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, run :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 20 deg, heater_shield +cloak, gallop :: in the board 0.0 cm
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] SCAB 20 deg, heater_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, stand :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, walk :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, run :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 30 deg, kite_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield, gallop :: in his body: scabbard 2 cm, sword 2 cm
  [FAIL] SCAB 30 deg, kite_shield, gallop :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, stand :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, stand :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, walk :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, walk :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, run :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, run :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, sit :: in the board 1.6 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, gallop :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, kite_shield +cloak, swim :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, stand :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, stand :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, walk :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, walk :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, run :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, run :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, sit :: in the board 1.7 cm
  [FAIL] SCAB 30 deg, heater_shield, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, halt :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, gallop :: in his body: scabbard 2 cm, sword 2 cm
  [FAIL] SCAB 30 deg, heater_shield, gallop :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield, swim :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield, swim :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, stand :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, stand :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, walk :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, walk :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, run :: in his body: scabbard 0 cm, sword 2 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, run :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, sit :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, sit :: in the board 2.1 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, halt :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, halt :: in the board 0.0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, gallop :: in his body: scabbard 0 cm, sword 0 cm
  [FAIL] SCAB 30 deg, heater_shield +cloak, gallop :: in the board 0.0 cm
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] SCAB 30 deg, heater_shield +cloak, swim :: in the board 0.0 cm
```
