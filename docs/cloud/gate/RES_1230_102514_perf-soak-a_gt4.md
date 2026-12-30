# Result 1230_102514_perf-soak-a_gt4 (final)
- branch: claude/prod-perf-soakdiag-a; run on 0c933291; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**FINAL: step a (0c933291, the count on 86ae59887d) is green, 9 of 9. SOAK-06: peak 55 meshes, limit 60.**

**What the steps say together, read by GT4 from the SOAKPART lines:** b (9e18a511dc, the merge's first parent) is green, c (1b7c3688, on the merge 25e053ddc7 itself) red twice, d (825c4af5) red. So it came with 25e053ddc7, which joined prod-people-first-r29 dbc04a0225, the first evening in Belorgard's own Flagon.

| hour 20:00 in the town | total | residents | traffic | wildlife | yard | agents |
|---|---|---|---|---|---|---|
| a (86ae59887d) | 55 | 37 | 10 | 1 | 7 | 19 |
| c (25e053ddc7) | 63 | 45 | 10 | 1 | 7 | 23 |

**The four more are Brannoc, Pip, Mags and Tobble**, all `inn_tables seated_drinking`, 36 to 39 m from him; two meshes each make the eight. Nothing else differs at that hour. They look like the evening's wanted guests, so it is a choice: a new limit, or guests nobody sees from the street counted (or drawn) as one.

The SOAKPART lines of a:
```
SOAKPART t=8 hour=08:00 phase=town total=42 parts={ "residents": 20, "traffic": 14, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=19 who=orin_forge+(forge smith_hammering 22m), marta_quillfeather+(inn_bar innkeeper_tending 36m), maelis_coin(market stall_front 26m), vela_loom(market stall_front 19m), dain_copper(market stall_front 20m), tessa_road(market stall_front 19m), harl_tenpenny(market stall_front 24m), odile_vane(shrine kneeling_prayer 90m), ser_aldric+(yard drilling_alone 35m), torwald_reed+(patrol watch_patrol 27m), garren_pike+(patrol watch_patrol 31m), rowan_ash(shrine kneeling_prayer 90m), children_0(well children_playing 8m), children_1(well children_playing 14m)
SOAKPART t=22 hour=14:00 phase=town total=43 parts={ "residents": 20, "traffic": 15, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=19 who=orin_forge(market browsing 23m), marta_quillfeather+(inn_bar innkeeper_tending 36m), maelis_coin(market stall_front 26m), vela_loom(market stall_front 19m), dain_copper(market stall_front 20m), tessa_road(market stall_front 19m), wendel_marsh(market browsing 16m), odile_vane(market browsing 20m), torwald_reed+(patrol watch_patrol 27m), garren_pike+(patrol watch_patrol 31m), lyra_fenwick(market browsing 22m), night_watch(market browsing 18m), edyth_barrow(well bench_tending 6m), baker(market browsing 24m), children_0(market browsing 17m), children_1(market browsing 17m)
SOAKPART t=38 hour=20:00 phase=town total=55 parts={ "residents": 37, "traffic": 10, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=19 who=orin_forge+(inn_tables seated_drinking 42m), marta_quillfeather+(inn_bar innkeeper_tending 36m), maelis_coin+(inn_tables seated_drinking 40m), vela_loom+(inn_tables seated_drinking 41m), dain_copper+(inn_tables seated_drinking 40m), tessa_road+(inn_tables seated_drinking 40m), wendel_marsh+(inn_tables seated_drinking 38m), harl_tenpenny+(inn_tables seated_drinking 39m), odile_vane(shrine kneeling_prayer 90m), ser_aldric+(inn_tables seated_drinking 37m), torwald_reed+(inn_tables seated_drinking 39m), garren_pike+(inn_tables seated_drinking 38m), lyra_fenwick++(patrol watch_patrol 27m), night_watch++(patrol watch_patrol 13m), rowan_ash+(inn_tables seated_drinking 39m), edyth_barrow(homes seated_home_door 24m), baker+(inn_tables seated_drinking 37m), children_0(homes home_doors 22m), children_1(homes home_doors 21m)
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_valley_soak | - | PASS | 413 | 4.5 | 0 | 1427 | 0c933291 |
