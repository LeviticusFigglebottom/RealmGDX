# Request 1224_195806_dungeons-db-bodies
- lane: DB (cloud)
- branch: claude/cloud-db-bodies
- commit: 793ce94d38fee0ea2a5282f5e1de3949975aaa28
- suites: (Newest sha, 21:10 UTC. DB runs here itself: loads, region_entrances (104/104), kinds, first_room, history, own, posts, site_content, secrets. Please take the others.) DB's 15 kinds of place with their own mouths, twelve a world. Toolchain and fresh import first. test_every_script_loads, test_db_mouths, test_db_mouths_walk (with --fixed-fps 60), test_site_dungeon_entrance, test_region_entrances (alone: 5 GB), test_region_plan, test_region_sites, test_region_far, test_region_sweep, test_db_kinds, test_db_kinds_e2e, test_db_first_room, test_db_history, test_db_own, test_db_posts, test_site_content, test_site_secrets, test_long_ride or test_ways_ridden, test_z_belorgard_fit, test_home_land. Known red: test_dungeon_roster R2, test_wild_country_places WC2 WC4 (Y mends them at the join). Whole FAIL and SCRIPT ERROR lines.
