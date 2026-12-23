# Result 1223_095739_netflask (final)
- branch: claude/prod-weapons-netflask @ 69aff63f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 1 red; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|
| test_overhaul_p6b_live_combat | PASS | 125 | 5.5 | 0 | 122 | 69aff63f |
| test_db_boss_duels | RED (exit 1) | 506 | 4.3 | 0 | - | 69aff63f |

test_db_boss_duels, the failing lines:
```
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 32%", "barrow_king/guard:fell boss 21%", "house_founder/guard:fell boss 4%", "grey_lady/dodge:fell boss 6%", "grey_lady/guard:fell boss 11%"]
SUMMARY: 5/6 PASS, 1 FAIL
```
