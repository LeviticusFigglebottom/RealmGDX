# Result 1229_224505_motion-dry_gt5 (partial, 22:59 UTC, by GT5; 4 of 5)
- taken by GT5, 2026-12-29 22:46 UTC
- branch: claude/prod-motion-dry @ 45b7a5c5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_n_water_rules | **red** (exit 1) | 117 | 4.3 | 0 | 0 |
| test_n_water_rules_on_base_86ae5988 | PASS | 105 | 4.3 | 0 | 1 |
| test_n_water_rules_on_fed5ee5c | PASS | 97 | 4.1 | 0 | 0 |
| test_n_water_rules_on_lead_6cde8006 | **red** (exit 1) | 138 | 4.3 | 0 | 0 |

Still to come: PROBE_n_water_rules_waits_for_the_saddle_on_6cde8006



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
