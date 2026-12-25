# Request

- lane: worldgen
- branch: claude/prod-worldgen-shapes-ten
- commit: 455075e3464ec724dcbde3d21bfe9c0f9f70548a
- suites: test_every_script_loads test_quarters test_settlement_doors test_quarter_edge test_quarter_edge_places test_post_rail test_settlement_planner test_settlement_audit test_settlement_dress test_settlement_city test_hamlets_whole test_region_plan test_country_kept test_overworld_nav
- note: work branch, NOT READY; hamlets as quarters, merged with the slopes' edges. test_quarters with `-- seeds=1,2,3,4,5,6,8,9,10,11,12,13,14,15,16,17,18,19,20` in parts if one run is too long: every landing's row ("the landing does not reach its water", "has no jetty", "foot stands off its bank") for each seed, please print them all. test_settlement_doors: seed 1 was 52 of 53 on 992b54be9; name the door that fails. A suite that does not exist under this name: leave it out and say so. Three goldens of test_region_plan are known to be renewed (seed1_default, seed7_default, seed424242_tiny_cold).
