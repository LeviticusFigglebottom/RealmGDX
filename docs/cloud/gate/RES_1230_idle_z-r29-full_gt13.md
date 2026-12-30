# Result 1230_idle_z-r29-full_gt13 (part, 27 to come, 05:28 UTC, by GT13)
- branch: claude/cloud-z-r29 @ 11fb704d5b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 05:18 UTC: test_db_barrow_e2e, test_rooms_kinds_4, test_yard_animals, test_ws8b_valley_barrow, test_ws8_vault_hud, test_ws8_valley_dungeon_combat, test_worn_tools, test_world_codex_integrated, test_worker_readback, test_wildlife_ecology_integrated, test_wilderness_expeditions_integrated, test_wild_monsters, test_wild_keep_out, test_wide_places, test_wide_journey, test_wide_far, test_wide_country, test_wheelwright_integrated, test_weather_climate_integrated, test_weather_carry, test_weapon_fit, test_we_sight_journey, test_we_house_e2e, test_we_horse_keys, test_way_floor, test_way_back, test_wave9_wilderness_sites, test_wave9_realm_travel, test_wave9_hamlet_events, test_wave8_valley_encounters, test_wave8_inn_activities, test_wave8_hud_perf_l10n, test_yard_animals on 86ae59887d, test_rooms_kinds_4 on 86ae59887d, test_rooms_kinds_4 again, test_yard_animals again, test_zz_probe13_yard, test_zz_probe13_yard on 86ae59887d.** What is not named here is free.
- **5 pass, 7 not, 27 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 4

**Nobody asked for this; any request goes before it.** With the queue empty GT13 runs on the newest claude/cloud-z-r29 first two reds of its core rows (cured or not?), then what the profile `full` has beyond `core`, by the alphabet **from the END**; GT14 goes from the front (RES_1230_idle_z-r29-full_gt14, on 75c42e4cc). The portion named here is mine, the rest is free. A red runs on 86ae59887d, and once more here if that is green.
- **test_rooms_kinds_4: NOT cured on 11fb704d5b**, the same three polder_hall lines as on 6cde800646.
- **test_db_barrow_e2e BE2 and BE4: NOT cured on 11fb704d5b** (BE1 is old). Both green on 86ae59887d (RES_1229_222413_lead-core_gt13); GT14 finds test_db_barrow_traps_e2e TE2 still red beside it.

Still to come: test_ws8b_valley_barrow, test_worn_tools, test_world_codex_integrated, test_worker_readback, test_wildlife_ecology_integrated, test_wilderness_expeditions_integrated, test_wild_keep_out, test_wide_places, test_wide_journey, test_wide_far, test_wide_country, test_wheelwright_integrated, test_weather_climate_integrated, test_weather_carry, test_we_sight_journey, test_we_house_e2e, test_we_horse_keys, test_way_floor, test_way_back, test_wave9_wilderness_sites, test_wave9_realm_travel, test_wave9_hamlet_events, test_wave8_valley_encounters, test_wave8_inn_activities, test_wave8_hud_perf_l10n, test_zz_probe13_yard, test_zz_probe13_yard on 86ae59887d

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_yard_animals | 11fb704d5b | **red** | 142 | 4.3 | 2 | 0 |
| test_rooms_kinds_4 | 11fb704d5b | **red** | 180 | 3.1 | 1 | 0 |
| test_rooms_kinds_4 on 86ae59887d | 86ae59887d | **red** | 3 | 0 | 2 | 0 |
| test_yard_animals on 86ae59887d | 86ae59887d | PASS | 87 | 4.1 | 2 | 0 |
| test_db_barrow_e2e | 11fb704d5b | **red** | 234 | 4.8 | 0 | 0 |
| test_ws8_vault_hud | 11fb704d5b | PASS | 62 | 4.6 | 2 | 0 |
| test_rooms_kinds_4 again | 11fb704d5b | **red** | 191 | 3.1 | 2 | 0 |
| test_yard_animals again | 11fb704d5b | **red** | 145 | 4.4 | 2 | 0 |
| test_wild_monsters | 11fb704d5b | PASS | 87 | 3.1 | 2 | 0 |
| test_db_barrow_e2e on 86ae59887d | 86ae59887d | **red** | 238 | 4.5 | 2 | 0 |
| test_weapon_fit | 11fb704d5b | PASS | 58 | 3.3 | 2 | 0 |
| test_ws8_valley_dungeon_combat | 11fb704d5b | PASS | 126 | 4.3 | 2 | 0 |

### test_yard_animals
```
  [FAIL] GREET :: a dog runs up to somebody who comes quietly, wags, and stops short of him - nearest 3.05 m
```

### test_rooms_kinds_4
```
  [FAIL] ROOM polder_hall          1 P open 64 taken 10% uses 3 pieces 4 | mend 1 | loose 1 moved [] left ["table"] # mend: 1 of 1 sets left out: mend it by hand
  [FAIL] ROOM polder_hall          2 P open 64 taken 10% uses 3 pieces 4 | mend 1 | loose 1 moved [] left ["table"] # mend: 1 of 1 sets left out: mend it by hand
  [FAIL] ROOM polder_hall          3 P open 64 taken 10% uses 3 pieces 4 | mend 1 | loose 1 moved [] left ["table"] # mend: 1 of 1 sets left out: mend it by hand
```

### test_rooms_kinds_4 on 86ae59887d
```
FAIL no such suite on this commit
```

### test_db_barrow_e2e
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [FAIL] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth
  [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, 2 pots of grave dust. / Year 100: The notches are old and somebody counted them. Wh
```

### test_rooms_kinds_4 again
```
  [FAIL] ROOM polder_hall          1 P open 64 taken 10% uses 3 pieces 4 | mend 1 | loose 1 moved [] left ["table"] # mend: 1 of 1 sets left out: mend it by hand
  [FAIL] ROOM polder_hall          2 P open 64 taken 10% uses 3 pieces 4 | mend 1 | loose 1 moved [] left ["table"] # mend: 1 of 1 sets left out: mend it by hand
  [FAIL] ROOM polder_hall          3 P open 64 taken 10% uses 3 pieces 4 | mend 1 | loose 1 moved [] left ["table"] # mend: 1 of 1 sets left out: mend it by hand
```

### test_yard_animals again
```
  [FAIL] GREET :: a dog runs up to somebody who comes quietly, wags, and stops short of him - nearest 3.05 m
```

### test_db_barrow_e2e on 86ae59887d
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
```
