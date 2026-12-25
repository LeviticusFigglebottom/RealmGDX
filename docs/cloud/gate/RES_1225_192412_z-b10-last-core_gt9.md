# Result 1225_192412_z-b10-last-core_gt9 (part, 5 to come, by GT9)
- branch: claude/cloud-z-batch10 @ 26718368; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 3 red, 5 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 9

The core list on batch 10's last head, the part that was GT9's in 1225_111441_z-b9-core and that nobody had answered: test_ws9_prop_baker to the suite before test_db_secret_search, 96 suites. I name them a handful at a time, as I begin them; asked requests go before them.

**Taken by GT9, 20:21 UTC: test_ws9_prop_baker, test_ws9_census_dungeon, test_ws9_census_inn, test_ws9_census_valley, test_ws9_census_hamlet, test_waystone_stones, test_w_craft_live, test_w_forge_game_live, test_w_smith_order_live, test_w_crafts_two_live, test_w_crafts_two_pays, test_w_table_live, test_w_mend_live, test_w_ledger_goods.** What is not named here is free.

**test_ws9_census_inn is no news of batch 10's:** the same numbers (176 draws of 170, 17 materials of 15) as on d7bfed25, there with the country off as well (GT7, SWITCH.md).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ws9_prop_baker | 26718368 | pass | 2 | 0.0 | 0 |
| test_ws9_census_dungeon | 26718368 | pass | 66 | 4.8 | 0 |
| test_ws9_census_inn | 26718368 | **FAIL** rc=1 | 80 | 4.9 | 0 |
| test_ws9_census_valley | 26718368 | **FAIL** rc=1 | 193 | 4.5 | 0 |
| test_waystone_stones | 26718368 | pass | 191 | 4.4 | 0 |
| test_w_craft_live | 26718368 | pass | 223 | 4.7 | 0 |
| test_w_forge_game_live | 26718368 | pass | 365 | 5.1 | 0 |
| test_w_smith_order_live | 26718368 | pass | 301 | 4.8 | 0 |
| test_w_ledger_goods | 26718368 | pass | 44 | 3.2 | 0 |
| test_ws9_census_valley (base) | 7952693a | **FAIL** rc=1 | 116 | 4.4 | 0 |

**test_ws9_census_inn** @ 26718368 (rc=1, 80 s)
```
  [FAIL][estimate_in_play] estimate_in_play = 176 (budget 170)
  [FAIL][estimate_in_play] estimate_in_play = 176 (budget 170)
  [FAIL][materials] materials = 17 (budget 15)
  [FAIL][materials] materials = 17 (budget 15)
```

**test_ws9_census_valley** @ 26718368 (rc=1, 193 s)
```
  [FAIL][estimate_start_view] estimate_start_view = 126 (budget 35)
  [FAIL][estimate_start_view] estimate_start_view = 126 (budget 35)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 144 (budget 48)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 144 (budget 48)
  [FAIL][geometry] geometry = 74 (budget 49)
  [FAIL][geometry] geometry = 74 (budget 49)
  [FAIL][mesh_surfaces] mesh_surfaces = 75 (budget 50)
  [FAIL][mesh_surfaces] mesh_surfaces = 75 (budget 50)
```

**test_ws9_census_valley (base)** @ 7952693a (rc=1, 116 s)
```
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_start_view] estimate_start_view = 66 (budget 35)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][estimate_worst_heading] estimate_worst_heading = 81 (budget 48)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][geometry] geometry = 72 (budget 49)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
  [FAIL][mesh_surfaces] mesh_surfaces = 73 (budget 50)
```
