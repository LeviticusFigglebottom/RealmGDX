# Result 1225_044127_motion-ride_gt4 (part, 04:48 UTC, 3 to come)
- branch: claude/prod-motion-ride; run on 35658503; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_sk_finesse_keys | - | PASS | 48 | 2.9 | 0 | - | 35658503 |
| test_data_packs | - | RED (exit 1) | 145 | 3.0 | 0 | - | 35658503 |

test_data_packs, the failing lines:
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='975a33e7'
```

To come: test_we_water_unit, test_we_water_e2e, test_n_water_e2e
