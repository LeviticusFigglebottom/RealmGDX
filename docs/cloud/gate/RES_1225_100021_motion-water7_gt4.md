# Result 1225_100021_motion-water7_gt4 (final)
- branch: claude/prod-motion-water; run on 3a0f3bfa; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

test_n_water_e2e runs here **once**, on the box where it failed on 932b17740 (4 cores, 16 GB); two more machines are wanted.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_water_rules | - | RED (exit -15) | 86 | 4.0 | 0 | - | 3a0f3bfa |

test_n_water_rules, the failing lines:
```
  [PASS] SAVE :: a good record is read and staged
  [PASS] SAVE :: once both readers took it, nothing is left staged
  [PASS] SAVE :: planted faults are refused and nothing is kept (4/4)
  [PASS] COAST :: the same day gives the same wind -- { "from_deg": 45.0, "kts": 22.3 }
  [PASS] COAST :: a reach arrives -- 5.09 h
  [PASS] COAST :: a leg into the wind is beaten up in tacks and takes longer -- { "bearing": 90.0, "nm": 18.0, "point_of_sail": "beating", "tacks": 11, "hours": 5.79, "becalmed": false } vs { "bearing": 90.0, "nm": 18.0, "point_of_sail": "beam_reach", "tacks": 0, "hours": 2.63, "becalmed": false }
  [PASS] COAST :: pressing on is faster than sailing steady -- 2.72 vs 4.17
  [PASS] COAST :: in a gale pressing on strains the hull, steady does not; a repair, never a sinking
  [PASS] COAST :: out of a gale pressing on costs nothing
  [PASS] COAST :: sailed back, the legs run in reverse with their bearings turned about -- [[225.0, 12.0], [270.0, 18.0]]
  [PASS] COAST :: Saltmouth's harbour offers its two passages with each helm's time -- ["gullhaven", "cragport"]
  [PASS] COAST :: an unknown helm or a route from elsewhere is refused
```
