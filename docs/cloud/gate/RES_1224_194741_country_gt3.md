# Result 1224_194741_country_gt3 (part, 3 to come, 20:20 UTC, by GT3)
- branch: claude/pc-country-ground @ da4f449c8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

4 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_inn_hour, test_inn_town

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_hub_bridge_ridden | PASS | 189 | 3.2 | 2 |
| test_inn_hour | PASS | 98 | 4.1 | 3 |
| test_inn_town | PASS | 314 | 4.9 | 3 |
| test_we_start_season | PASS | 55 | 2.4 | 2 |
| test_we_water_unit | **red** | 182 | 3.4 | 2 |
| test_we_water_unit.on_next6_c1294f9b | **red** | 159 | 3.4 | 2 |

test_we_water_unit:
```
FAIL H river at 1.0: no way in for her at 15 of 16 places; from the middle she comes out everywhere (caught at [])
```

test_we_water_unit.on_next6_c1294f9b:
```
FAIL H river at 1.0: no way in for her at 15 of 16 places; from the middle she comes out everywhere (caught at [])
```
