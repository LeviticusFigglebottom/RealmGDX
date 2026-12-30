# Result 1230_102518_perf-soak-b_gt11b (whole, 11:21 UTC, by GT11's second session)
- branch: claude/prod-perf-soakdiag-b @ 9e18a511dc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 10:28 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_valley_soak | 9e18a511dc | pass | 209 | 4.6 | 0 | 3 | 2 |

### test_valley_soak, run 1: the lines asked for (3)
```
SOAKPART t=8 hour=08:00 phase=town total=42 parts={ "residents": 20, "traffic": 14, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=19 who=orin_forge+(forge smith_hammering 22m), marta_quillfeather+(inn_bar innkeeper_tending 36m), maelis_coin(market stall_front 26m), vela_loom(market stall_front 19m), dain_copper(market stall_front 20m), tessa_road(market stall_front 19m), harl_tenpenny(market stall_front 24m), odile_vane(shrine kneeling_prayer 90m), ser_aldric+(yard drilling_alone 35m), torwald_reed+(patrol watch_patrol
SOAKPART t=22 hour=14:00 phase=town total=43 parts={ "residents": 20, "traffic": 15, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=19 who=orin_forge(market browsing 23m), marta_quillfeather+(inn_bar innkeeper_tending 36m), maelis_coin(market stall_front 26m), vela_loom(market stall_front 19m), dain_copper(market stall_front 20m), tessa_road(market stall_front 19m), wendel_marsh(market browsing 16m), odile_vane(market browsing 20m), torwald_reed+(patrol watch_patrol 27m), garren_pike+(patrol watch_patrol 31m), lyra_fenw
SOAKPART t=37 hour=20:00 phase=town total=55 parts={ "residents": 37, "traffic": 10, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=19 who=orin_forge+(inn_tables seated_drinking 42m), marta_quillfeather+(inn_bar innkeeper_tending 36m), maelis_coin+(inn_tables seated_drinking 40m), vela_loom+(inn_tables seated_drinking 41m), dain_copper+(inn_tables seated_drinking 40m), tessa_road+(inn_tables seated_drinking 40m), wendel_marsh+(inn_tables seated_drinking 38m), harl_tenpenny+(inn_tables seated_drinking 39m), odile_vane(sh
```
