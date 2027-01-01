# Request 0101_132555_dungeons-moments4
- lane: dungeons-moments4
- branch: claude/prod-dungeons-lords
- commit: 3f15a77efc06e42b6f89c81c0298c5f5d27385d5
- suites: test_every_script_loads test_site_moments test_site_moments_played__kinds_graves test_site_moments_played__kinds_gallery test_site_moments_played__kinds_water test_db_posts test_db_loot_rules test_db_loot_ten test_site_deal test_db_bosses_unit places_table

Takes the place of 0101_132037_dungeons-moments3, whose sha f0941be5ac DOES NOT COMPILE (site_posts_live.gd:81, my fault): please stop anything of it, and of 322cd42e94. Before all of it, please: 0101_131224_dungeons-truth-alone2 and 0101_131625_dungeons-truth-alone3, one step waits for them alone. places_table: six worlds, seeds 1 and 2, as on 4de8439222, which need not be run there any more. The played test takes '-- kinds=graves', '-- kinds=gallery', '-- kinds=water': three runs.
