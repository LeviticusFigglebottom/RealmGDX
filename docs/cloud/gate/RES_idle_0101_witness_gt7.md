# RES idle_0101_witness_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 16:52 UTC. claude/cloud-n-drill 5a72338ac. GT7's own question while the queue is empty: why of those who saw the theft only one says so (test_town_services_gate, witness; 0101_133118_n-drill2).
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

## Red
- `test_town_services_gate:the witnesses of Haliathas, 2` rc 1, 306 s, 0 SCRIPT ERROR, peak 5848 MB, 0 beside at start
    - FAIL Haliathas (hedgefolk, village, seed 7, settlement_hamlet_3): witness  [3 saw it, 1 said so ["settlement_hamlet_3_p5: I saw you raise your hand to them. Keep it down while I am by."]28]
    - SERVICES GATE: 1 FAILED

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_town_services_gate -- the witnesses of Haliathas, 1 | 5a72338ac | pass | 308 | 5.8 | yes |
