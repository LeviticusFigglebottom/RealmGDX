# Result 1222_202523_dungeons (final, 20:36 UTC, by GT3)
- branch: claude/prod-dungeon-ends @ b4118e88, base b0ed0215; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

**Is red 4B 4C 6D old? Yes:** test_wave7_dungeon_reliquary gives 29 PASS, 3 FAIL on both commits, the same three with the same counts.
```
[FAIL] 4B. Slot 0 solo inspection routes exclusively to Slot 0 CaptionStrip & log (0 bleed to Slot 1) (c0=1 c1=0)
[FAIL] 4C. Slot 1 solo frieze inspection routes exclusively to Slot 1 CaptionStrip & log (0 bleed to Slot 0) (c0=1 c1=1)
[FAIL] 6D. Canonical SHA-256 WAVE7_DUNGEON_DIGEST computed cleanly
```

| suite | verdict | seconds |
|---|---|---|
| test_wave7_dungeon_reliquary | FAIL 29/32, base the same | 62, base 68 |
| test_vault_fight | PASS | 69 |
| test_vault_hero | PASS | 62 |
| test_vault_journey | PASS | 302 |
| test_ws5c_one_purse | PASS | 119 |
| test_flagon_door | PASS | 149 |
| test_inn_purse | PASS | 218 |
| test_valley_router_purse_complete | PASS | 34 |
