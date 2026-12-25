# Result 1225_192412_z-b10-last-core_gt9 (complete, by GT9)
- branch: claude/cloud-z-batch10 @ 26718368; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 11

The core list on batch 10's last head, the part that was GT9's in 1225_111441_z-b9-core and that nobody had answered: test_ws9_prop_baker to the suite before test_db_secret_search, 96 suites. I name them a handful at a time, as I begin them; asked requests go before them.

**Taken by GT9, 20:21 UTC: test_ws9_prop_baker, test_ws9_census_dungeon, test_ws9_census_inn, test_ws9_census_valley, test_ws9_census_hamlet, test_waystone_stones, test_w_craft_live, test_w_forge_game_live, test_w_smith_order_live, test_w_crafts_two_live, test_w_ledger_goods.** What is not named here is free.

**test_ws9_census_inn is no news of batch 10's:** the same numbers (176 draws of 170, 17 materials of 15) as on d7bfed25, there with the country off as well (GT7, SWITCH.md).


**20:40 UTC: stopped here by the owner's word (finish and pause).** What has no row below was not run by me on batch 10: from the last ones named above, and the 82 suites behind them in the list (test_w_item_caps to test_db_barrow_traps_e2e). They are free; at 20:21 UTC no result of batch 9 or 10 had a row for most of them.

**test_ws9_census_valley: the budget is an old red, but its number has doubled with batch 10, and the doubling is a false count.** Start view 126 of 35 on 26718368, 66 on the base 7952693a (as since batch 7); worst heading 144 against 81. Only one more thing casts a shadow (61 against 60). `estimate()` in game/tools/visual_audit/scene_census.gd counts every caster once more for each directional light with a shadow (lines 124 to 133), whatever world the light is in, and it finds a second one now: `.../InventoryScreen/.../PaperDoll/PreviewViewport/Key`, the key light of the pack's doll (hero_preview.gd:67). That viewport has `own_world_3d` and is drawn only when seen, so it lights nothing of the valley. On the base it was not counted at that moment; why it is there sooner now I did not look into. Cure, for perf: leave out lights below a SubViewport with a world of its own. Not mended here (named by a probe in my own tree, not pushed).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ws9_prop_baker | 26718368 | pass | 2 | 0.0 | 0 |
| test_ws9_census_dungeon | 26718368 | pass | 66 | 4.8 | 0 |
| test_ws9_census_inn | 26718368 | **FAIL** rc=1 | 80 | 4.9 | 0 |
| test_ws9_census_valley | 26718368 | **FAIL** rc=1 | 193 | 4.5 | 0 |
| test_ws9_census_hamlet | 26718368 | **FAIL** rc=1 | 148 | 6.5 | 0 |
| test_waystone_stones | 26718368 | pass | 191 | 4.4 | 0 |
| test_w_craft_live | 26718368 | pass | 223 | 4.7 | 0 |
| test_w_forge_game_live | 26718368 | pass | 365 | 5.1 | 0 |
| test_w_smith_order_live | 26718368 | pass | 301 | 4.8 | 0 |
| test_w_crafts_two_live | 26718368 | pass | 315 | 5.1 | 0 |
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

**test_ws9_census_hamlet** @ 26718368 (rc=1, 148 s)
```
  [FAIL][materials] materials = 10 (budget 9)
  [FAIL][materials] materials = 10 (budget 9)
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
