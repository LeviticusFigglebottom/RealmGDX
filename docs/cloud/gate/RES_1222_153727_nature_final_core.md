# Result 1222_153727_nature_final, answered by GT2 (file named _core for GT2's push rule; the request has no core part)
- branch: claude/prod-nature, commit a305a1204b4b305b1e7f9b32517090a57404c27c; base claude/trial-stage3 (merges aee052b3)
- runner: the named suites run directly (`godot --headless --path game --script res://<path>`; none is a CI row here), 2 parallel jobs (test_region_valley_build needs ~5 GB), own XDG_DATA_HOME each, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified. GT2 took this request per INBOX_GT2 10:40 ET; GT can drop it.

| suite | result | s | notes |
|---|---|---|---|
| test_nature | **FAIL** | 147 (alone: FAIL 105) | `FAIL N9 with the country no leaves stop a body: 489 crowns collide lower than 2.9 m ["(-135.0854, -223.4476) 0.82", "(-135.2708, -223.1492) 1.65", "(-50.30679, -150.4732) 0.75", "(-50.24555, -150.7867) 1.50", "(-193.5228, -42.66729) 0.83"]`, the same for `without the country`; `FAILS 2`. **New since a215626b** (PASS alone, 49 s, `FAILS 0`). Likely e3d2bc24 "crowns collide from over a rider's head" or a7e10019: the check wants no crown collider below 2.9 m and finds 489 |
| test_region_close | PASS | 592 | slow: near the 900 s guard under load |
| test_region_far | PASS | 241 | |
| test_region_valley_build | PASS | 197 | |
| test_region_safety | PASS | 265 | |
| test_launcher | PASS | 212 | |

0 SCRIPT ERROR, no ObjectDB leak at exit.
