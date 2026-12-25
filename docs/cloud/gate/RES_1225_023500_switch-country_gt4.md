# Result 1225_023500_switch-country_gt4 (part, 02:26 UTC, 5 to come)
- branch: claude/pc-country-on; run on 5ab585d8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_loot_reach | - | RED (exit 1) | 129 | 4.0 | 0 | 1415 | 5ab585d8 |

test_db_loot_reach, the failing lines:
```
  [FAIL] DL5 a site with a keepsake
SUMMARY: 6/7 PASS, 1 FAIL
```

To come: test_db_bosses_e2e, test_db_after_reach, test_hoard_wakes, test_db_kinds_e2e, test_sk_magic_lich
