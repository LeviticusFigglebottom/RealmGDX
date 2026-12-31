# Result 1231_181017_weapons-p5b_gt5 (partial, 18:29 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-31 18:14 UTC
- branch: claude/prod-weapons-p4 @ 1154ca3b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_gear_between_ticks | **red** (exit 1) | 52 | 3.5 | 0 | 0 |

Still to come: test_gear_on_back

### test_gear_between_ticks: failing lines
```
  [FAIL] GT1 :: his arms change, arms_back: 4.3 cm off (Weapon_great_dane_axe, not in the list)
  [FAIL] GT1 :: his arms change, arms_hip: 4.5 cm off (Scabbard, not in the list)
  [FAIL] GT1 :: is set down elsewhere, arms_back: 4.6 cm off (Weapon_great_dane_axe)
  [FAIL] GT1 :: is set down elsewhere, shield_back: 4.6 cm off (Shield_heater_shield)
  [FAIL] GT1 :: is set down elsewhere, arms_hip: 4.6 cm off (Scabbard)
  [FAIL] GT1 :: is set down elsewhere, stow_hip: 4.6 cm off (Weapon_arming_sword)
  [FAIL] GT1 :: seen through his own eyes and back, arms_back: 4.6 cm off (Weapon_great_dane_axe)
  [FAIL] GT1 :: seen through his own eyes and back, shield_back: 4.6 cm off (Shield_heater_shield)
  [FAIL] GT1 :: seen through his own eyes and back, arms_hip: 4.6 cm off (Scabbard)
  [FAIL] GT1 :: seen through his own eyes and back, stow_hip: 4.6 cm off (Weapon_arming_sword)
```
