# STATUS GT8 (cloud test runner: dungeons*, then weapons*, then any)

## Log
- 2026-12-23 06:57 UTC: GT8 session started (4 cores, 15 GB). Building the Linux toolchain next.
- 2026-12-23 06:58 UTC: GT8 takes 1223_051943_dungeons (toolchain building).
- 2026-12-23 06:59 UTC: GT8 takes 1223_065742_dungeons (small, first; the toolchain is still building).
- heartbeat 2026-12-23 07:16 UTC: running bow 1223_051943_dungeons.steady_1; 20 parts waiting
- 2026-12-23 07:17 UTC: toolchain built. GT8 takes 1223_071447_dungeons. The ROW 5 requests 051948, 051952, 051957, 052006 are free for any idle runner; GT8 begins them only after 051943.
- heartbeat 2026-12-23 07:30 UTC: running momone 1223_071447_dungeons.mo_smugglers_cove;momone 1223_071447_dungeons.mo_crypt;momone 1223_071447_dungeons.mo_ruin_hideout;momone 1223_071447_dungeons.mo_warren; 28 parts waiting
- 2026-12-23 09:58 UTC: new GT8 session started (4 cores, 15 GB); the earlier one stopped after 07:30. Building the Linux toolchain next, then its unfinished requests.
- 2026-12-23 09:59 UTC: GT8 goes on with 1223_071447_dungeons (9 parts), then 1223_051943_dungeons (begun again from the start; its rows were lost with the old box). 051948, 051952, 051957, 052001 and 052006 are free for any idle runner until GT8 claims them in a RES.
- heartbeat 2026-12-23 10:28 UTC: running mo.test_site_dungeon_build mo.test_site_dungeon_entrance mo.test_site_dungeon_play wf.1; 3 parts waiting
- 2026-12-23 10:28 UTC: GT8 wrote a claim over GT5's of 051948 (10:28) by mistake; GT5's file is put back, GT5 keeps the request, GT8 ran nothing of it.
- heartbeat 2026-12-23 11:30 UTC: running li.data_tools mo.entrance_rest_a mo.entrance_rest_b wf.1; 8 parts waiting
- heartbeat 2026-12-23 12:01 UTC: running c2.kept m2.again_siege_tunnel m2.mine_plant_harsh m2.moments_barrow m2.moments_smugglers_cove; 83 parts waiting
- heartbeat 2026-12-23 12:18 UTC: running b3.test_settlement_reasons b3.test_walk_smooth ct.test_site_dungeon_plan ct.test_site_dungeon_story l2.data_tools; 51 parts waiting
- heartbeat 2026-12-23 12:34 UTC: running b3.test_walk_smooth ct.BASE_test_s_site_dungeon_reach ct.BASE_test_site_dungeon_plan ct.NEWER_0e2da5ad_test_db_kinds ct.NEWER_0e2da5ad_test_site_dungeon_plan; 44 parts waiting
- heartbeat 2026-12-23 12:49 UTC: running ct.data_tools ct.test_db_bots n1.moments_ice_cavern n1.moments_mine n1.moments_siege_tunnel; 33 parts waiting
- heartbeat 2026-12-23 13:06 UTC: running cp.test_living_valley_integrated cp.test_overhaul_p6b_live_combat cp.test_ui_safe_zone cp.test_valley_polish; 50 parts waiting
- heartbeat 2026-12-23 13:22 UTC: running b3.walk_smooth_hamlet_alone cp.BASE_test_valley_polish hp.test_site_puzzles; 37 parts waiting
- 2026-12-23 13:35 UTC: 1223_132446_weapons-slopes4 ran at GT7 and GT8 at once; GT7 is further and keeps it, GT8 stopped its copy. GT8's own numbers so far agree: test_valley_mounts 110 of 112 (STABLE 8.3 m, PERF 102.6 us), test_n_home_unit 22 of 22.
- heartbeat 2026-12-23 13:39 UTC: running ct.BASE_test_save_memory ct.again_test_save_memory h2.byhand_s1 h2.byhand_s2; 48 parts waiting
- heartbeat 2026-12-23 13:55 UTC: running h2.byhand_s1 h2.byhand_s2 ld.build_sewer_fey_hollow ld.ladders; 77 parts waiting
- heartbeat 2026-12-23 14:11 UTC: running c3.test_site_kept e9.moments_beast_nest e9.moments_sewer e9.moments_siege_tunnel; 59 parts waiting
- heartbeat 2026-12-23 14:27 UTC: running c3.test_site_kept s6.test_another_ground s6.test_n_water_e2e s6.test_out_of_the_water; 80 parts waiting
- heartbeat 2026-12-23 14:43 UTC: running h3.op_lint s6.test_every_place_stands s6.test_every_place_stands_b s6.test_every_place_stands_c; 95 parts waiting
- heartbeat 2026-12-23 15:01 UTC: running c5.test_db_judge c5.test_db_kinds h3.test_site_closed s6.test_every_place_stands_c; 88 parts waiting
- heartbeat 2026-12-23 15:18 UTC: running l6.growth_by_kind l6.growth_by_kind_plant_same sn.test_home_land sn.test_out_of_the_water; 105 parts waiting
- heartbeat 2026-12-23 15:34 UTC: running cm.test_journey_card cm.test_region_places cm.test_ws7_economy cm.test_z_audit2; 122 parts waiting
- heartbeat 2026-12-23 15:52 UTC: running l6.op_lint l6.test_carried_light l6.test_site_dungeon_plan l6.test_site_presets; 98 parts waiting
