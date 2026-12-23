# Request 1223_053021_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-near
- commit: bda6c70a6097607d259f3f798dd144715b89e580
- suites: Takes the place of 1223_035112 and 1223_021443 where they are not begun (parts already done need not run again, but test_country_holds must be on THIS commit): test_country_holds cold=1 then warm (its own cache folder kept between the two); test_region_far; test_town_variants; test_region_safety; memory_walk home, village, town, city (as in 1223_015353); test_settlement_build; test_finished_houses; test_region_sites; test_region_sweep; and game/world/region/tools/late_ground.gd with REALM_REGION=1 and an EMPTY user cache each time, args: seed=0 'set=biomes.enabled=["temperate_meadow","mixed_forest","pine_upland","lakeland","birch_hills","deepwood"]' at=-72,858 at=287,-610 at=252,-252, once with held=1 and once without: print its lines that begin with G. Count the SCRIPT ERRORs of each: none is expected.
