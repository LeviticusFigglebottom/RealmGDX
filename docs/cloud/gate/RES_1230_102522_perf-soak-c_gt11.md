# Result 1230_102522_perf-soak-c_gt11 (final, 10:59 UTC, by GT11)
- branch: claude/prod-perf-soakdiag-c @ 1b7c3688; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 10:28 UTC: test_valley_soak.**

**Where the 63 come from:** at 20:00 in town: 45 residents, 10 traffic, 1 wildlife, 7 yard; the same on c (1b7c3688, two runs) and d (825c4af5). By day it is 42 to 50, with 20 to 27 of the residents. So it is the evening: the residents who then sit at the inn with something in each hand (a "+" in the list is a thing held).

The lines the diagnosis prints, whole:
```
SOAKPART t=8 hour=08:00 phase=town total=43 parts={ "residents": 22, "traffic": 13, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=23 who=orin_forge+(forge smith_hammering 22m), marta_quillfeather+(inn_bar innkeeper_tending 35m), maelis_coin(market stall_front 26m), vela_loom(market stall_front 19m), dain_copper(market stall_front 20m), tessa_road(market stall_front 19m), harl_tenpenny(market stall_front 24m), odile_vane(shrine kneeling_prayer 90m), ser_aldric+(yard drilling_alone 35m), torwald_reed+(patrol watch_patrol 27m), garren_pike+(patrol watch_patrol 31m), rowan_ash(shrine kneeling_prayer 90m), children_0(well children_playing 8m), children_1(well children_playing 14m), brannoc+(granary tallying 35m)
SOAKPART t=15 hour=10:00 phase=town total=45 parts={ "residents": 20, "traffic": 17, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=23 who=orin_forge+(forge smith_hammering 22m), marta_quillfeather(market browsing 18m), maelis_coin(market stall_front 26m), vela_loom(market stall_front 19m), dain_copper(market stall_front 20m), tessa_road(market stall_front 19m), odile_vane(shrine tending_shrine 92m), ser_aldric(yard drilling_recruits 37m), torwald_reed+(patrol watch_patrol 28m), garren_pike+(patrol watch_patrol 27m), rowan_ash(shrine kneeling_prayer 90m), edyth_barrow(shrine tending_shrine 89m), children_0(well children_playing 14m), children_1(well children_playing 8m), tobble+(granary loading_cart 36m)
SOAKPART t=22 hour=14:00 phase=town total=47 parts={ "residents": 24, "traffic": 15, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=23 who=orin_forge(market browsing 23m), marta_quillfeather+(inn_bar innkeeper_tending 35m), maelis_coin(market stall_front 26m), vela_loom(market stall_front 19m), dain_copper(market stall_front 20m), tessa_road(market stall_front 19m), wendel_marsh(market browsing 16m), odile_vane(market browsing 20m), torwald_reed+(patrol watch_patrol 27m), garren_pike+(patrol watch_patrol 31m), lyra_fenwick(market browsing 22m), night_watch(market browsing 18m), edyth_barrow(well bench_tending 6m), baker(market browsing 24m), children_0(market browsing 17m), children_1(market browsing 17m), brannoc(market browsing 16m), pip(market browsing 24m), tobble+(inn_tables seated_drinking 42m)
SOAKPART t=30 hour=16:00 phase=town total=50 parts={ "residents": 27, "traffic": 15, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=23 who=orin_forge+(forge smith_hammering 22m), marta_quillfeather+(inn_bar innkeeper_tending 35m), maelis_coin(market stall_front 26m), vela_loom(market stall_front 19m), dain_copper(market stall_front 20m), tessa_road(market stall_front 19m), odile_vane(shrine tending_shrine 92m), torwald_reed+(patrol watch_patrol 28m), garren_pike+(patrol watch_patrol 27m), lyra_fenwick+(yard drilling 37m), night_watch+(yard drilling 35m), edyth_barrow(shrine tending_shrine 89m), children_0(well children_playing 14m), children_1(well children_playing 18m), brannoc+(inn_tables seated_drinking 42m), pip+(inn_tables seated_drinking 41m), tobble+(inn_tables seated_drinking 41m)
SOAKPART t=36 hour=20:00 phase=town total=63 parts={ "residents": 45, "traffic": 10, "wildlife": 1, "yard": 7, "settlements": 0, "settlement_animals": 0, "roadside_travellers": 0, "region_fauna": 0 } agents=23 who=orin_forge+(inn_tables seated_drinking 42m), marta_quillfeather+(inn_bar innkeeper_tending 35m), maelis_coin+(inn_tables seated_drinking 41m), vela_loom+(inn_tables seated_drinking 41m), dain_copper+(inn_tables seated_drinking 40m), tessa_road+(inn_tables seated_drinking 40m), wendel_marsh+(inn_tables seated_drinking 39m), harl_tenpenny+(inn_tables seated_drinking 39m), odile_vane(shrine kneeling_prayer 90m), ser_aldric+(inn_tables seated_drinking 38m), torwald_reed+(inn_tables seated_drinking 40m), garren_pike+(inn_tables seated_drinking 39m), lyra_fenwick++(patrol watch_patrol 27m), night_watch++(patrol watch_patrol 15m), rowan_ash+(inn_tables seated_drinking 39m), edyth_barrow(homes seated_home_door 24m), baker+(inn_tables seated_drinking 38m), children_0(homes home_doors 22m), children_1(homes home_doors 21m), brannoc+(inn_tables seated_drinking 39m), pip+(inn_tables seated_drinking 38m), mags+(inn_tables seated_drinking 36m), tobble+(inn_tables seated_drinking 37m)
  [PASS] [SOAK-01] The valley ran its own frame loop for five minutes of play -- seconds=300 frames=1671 mode=headless x5 hours_set=12
  [FAIL] [SOAK-02] The run includes a fight: bandits and wolves attack and the hero swings back -- in_combat=94 s enemy_windups=20 by=3 enemies hero_swings=41 enemy_blows={ "hit": 4, "blocked": 1 }
  [PASS] [SOAK-03] Every telegraph in that fight lasted at least 0.40 s and no two bandits swung at once -- shortest_windup=0.60 s peak_bandits_swinging=1
  [PASS] [SOAK-04] Running 80 m from the den ends combat -- in_combat_after_leash=false
  [PASS] [SOAK-05] Never more than one caption on screen in any frame -- peak=1 shown=7 dropped=9 caption_strip=present
  [PASS] [SOAK-08] The hero's own block, parry and dodge answered swept enemy swings (counted only: timing needs real speed) -- blocked=1 (guard broken 0) parried=0 dodged=0 hit=4 swept_blows=5 dodges_started=3
  [FAIL] [SOAK-06] Residents walked their routines and the AI drew at most 60 meshes -- walking_samples=197 peak_drawn_meshes=63
  [PASS] [SOAK-09] No frame spent more than 33 ms in the AI director (counted only: headless ticks run 5x) -- ticks=1671 worst=80.0 ms { "residents.valley": 17.34, "residents.settlements": 0.03, "residents.roadside": 0.56, "residents.places": 0.04, "residents": 17.97, "traffic": 54.87, "wildlife": 6.11, "voices": 0.88, "barks": 0.13 } over_8ms=869 over_16ms=240 rigs_built=54 slow=["53.0 ms at tick 1: residents.valley 14.4, residents.settlements 0.0, residents.roadside 0.4, residents.places 0.1, residents 14.8, traffic 0.5, wildlife 37.5, voices 0.0, barks 0.2; residents{build 1 build_us 5.9ms 
  [PASS] [SOAK-07] Zero script errors in the five minutes and zero orphan nodes after teardown -- errors=0 (during the run 0) orphans=0 
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_valley_soak | 1b7c3688 | **FAIL** rc=1 | 183 | 4.5 | 0 | 2 | 0 |
| test_valley_soak (again, alone) | 1b7c3688 | **FAIL** rc=1 | 145 | 4.5 | 0 | 2 | 0 |

**test_valley_soak** @ 1b7c3688 (rc=1, 183 s)
```
  [FAIL] [SOAK-02] The run includes a fight: bandits and wolves attack and the hero swings back -- in_combat=94 s enemy_windups=20 by=3 enemies hero_swings=41 enemy_blows={ "hit": 4, "blocked": 1 }
  [FAIL] [SOAK-06] Residents walked their routines and the AI drew at most 60 meshes -- walking_samples=197 peak_drawn_meshes=63
```

**test_valley_soak (again, alone)** @ 1b7c3688 (rc=1, 145 s)
```
  [FAIL] [SOAK-02] The run includes a fight: bandits and wolves attack and the hero swings back -- in_combat=90 s enemy_windups=25 by=3 enemies hero_swings=37 enemy_blows={ "hit": 6, "blocked": 1, "dodged": 1 }
  [FAIL] [SOAK-06] Residents walked their routines and the AI drew at most 60 meshes -- walking_samples=229 peak_drawn_meshes=63
```
