# Result 1223_124338_weapons-batch4b (part, 13:07 UTC)
- branch: claude/pc-one-batch4 @ cef96a0f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 4 pass, 1 red; SCRIPT ERROR 0

**test_db_boss_duels: only DD1, the known old red:** ["barrow_king/dodge:fell boss 32%", "house_founder/guard:fell boss 4%", "grey_lady/dodge:fell boss 6%", "grey_lady/guard:fell boss 11%"]
On 6578bc11 five fights were lost (1223_095739_netflask).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_boss_duels | - | RED (exit 1) | 560 | 4.2 | 0 | - | cef96a0f |
| test_db_low_foes | - | PASS | 79 | 2.0 | 0 | - | cef96a0f |
| test_db_low_foes_2 | - | PASS | 75 | 2.0 | 0 | - | cef96a0f |
| test_db_bosses_e2e | - | PASS | 229 | 4.7 | 0 | 122 | cef96a0f |
| test_saddle_fight | --fixed-fps 60 | PASS | 32 | 0.3 | 0 | - | cef96a0f |

test_db_boss_duels, the failing lines:
```
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 32%", "house_founder/guard:fell boss 4%", "grey_lady/dodge:fell boss 6%", "grey_lady/guard:fell boss 11%"]
SUMMARY: 5/6 PASS, 1 FAIL
```

To come: test_valley_saddle, test_n_water_e2e, test_strike_window
