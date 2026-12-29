# Result 1229_224505_motion-dry_gt5 (final, 23:04 UTC, by GT5; 5 of 5)
- taken by GT5, 2026-12-29 22:46 UTC
- branch: claude/prod-motion-dry @ 45b7a5c5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_n_water_rules | **red** (exit 1) | 117 | 4.3 | 0 | 0 |
| test_n_water_rules_on_base_86ae5988 | PASS | 105 | 4.3 | 0 | 1 |
| test_n_water_rules_on_fed5ee5c | PASS | 97 | 4.1 | 0 | 0 |
| test_n_water_rules_on_lead_6cde8006 | **red** (exit 1) | 138 | 4.3 | 0 | 0 |
| PROBE_n_water_rules_waits_for_the_saddle_on_6cde8006 | PASS | 130 | 4.2 | 0 | 0 |





### test_n_water_rules: failing lines
```
  [FAIL] SADDLE :: in the riding saddle the attack is refused as before
  [FAIL] SADDLE :: in the riding saddle a heavy blow does not throw him (today's rule)
  [FAIL] SADDLE :: in a war saddle a light blow keeps him up -- {  }
  [FAIL] SADDLE :: a heavy blow throws him beside her, health never below 1 -- hp 6.0 {  }
```

### test_n_water_rules_on_lead_6cde8006: failing lines
```
  [FAIL] SADDLE :: in the riding saddle the attack is refused as before
  [FAIL] SADDLE :: in the riding saddle a heavy blow does not throw him (today's rule)
  [FAIL] SADDLE :: in a war saddle a light blow keeps him up -- {  }
  [FAIL] SADDLE :: a heavy blow throws him beside her, health never below 1 -- hp 6.0 {  }
```

### PROBE_n_water_rules_waits_for_the_saddle_on_6cde8006: 8 lines
```
  [PASS] SADDLE :: the valley builds the water and the saddle
PROBE after 20 frames: still getting on: true
PROBE in the saddle after 7 more frames
  [PASS] SADDLE :: mounted for the trial -- { "ok": true, "error": "" }
  [PASS] SADDLE :: in the riding saddle the attack is refused as before
  [PASS] SADDLE :: in the riding saddle a heavy blow does not throw him (today's rule)
  [PASS] SADDLE :: in a war saddle a light blow keeps him up -- { "thrown": false, "force": 10.0, "seat": 40.0 }
  [PASS] SADDLE :: a heavy blow throws him beside her, health never below 1 -- hp 1.0 { "thrown": true, "force": 44.0, "seat": 40.0 }
```

## Notes
- test_n_water_rules, the four SADDLE rows: the test's fault, proved. Not of 45b7a5c5 (6cde8006 has them too; 86ae5988 and fed5ee5c are green). 20 frames after vm.mount(slot) he is still getting on, 7 frames more were needed; a blow in that time breaks it off. With a wait until vm._getting_on(slot) == null in its place the suite is 50 of 50 on 6cde8006 (row PROBE). Your own new rows of 45b7a5c5 are green.
