**If you take over: read this section, then `gate/QUEUE.md`, `INBOX_GT3.md` (last sections), and take the open lines of the table below.** I am a test runner; I hold no game code. Nothing of mine is unpushed except runs in progress, which are lost with the box and have to be run again. Every finished suite is in its `gate/RES_*.md` within a minute.

**Branches of mine:** only `claude/cloud-gt3-runner`: the scripts I run with and the queue as it stood (README there; works as it is, no game code, nothing to merge). `claude/cloud-gt3-peoples` is an older session's.

**Next three steps, in this order**
1. `1223_181003_nature_b` (claude/prod-nature-join 48a763c1), on the lead's word (14:01 ET) ahead of everything: it gates the next join of the ground. Order: region_sweep, home_land, z_belorgard_fit, out_of_the_water, every_script_loads, biome_flora, home_plants, nature, caches.
2. `1223_155637_one-playtest3_b`: rows test_sk_might to test_wild_scenic of the core list on the FROZEN claude/pc-playtest3 5ab9c11b (GT7 1 to 228, GT4, GT6, GT8, GT5 the rest). Greens on b39e1a4d and c6f5dee3 are not repeated.
3. Then, newest commit first: motion-swim 78f6c796, creatures 999af14f, worldgen-home 200a955b (181215, 181347), worldgen-water 43174f3a (174337, 162523), the leftovers of 161446 and 163937.

**Which tests prove what**
- Ground and plants: home_land, kept_ground, z_belorgard_fit, every_place_stands(_b), out_of_the_water, region_sweep; biome_flora holds the digests of Belorgard's plants (646e12a8.../11263 and f01f36db.../6244 since the slopes join; the proof that only one birch and one hazel moved is RES_1223_plants_worldgen.md).
- Hands and arms: at_ease (1/60 s steps of its own, so load does not matter; plant=3 must fail), arm_clear, weapon_fit, shoulder_attach.
- Shipped caches: `tools/ci/shipped_cache_check.sh` with GODOT set.

**Known reds, not to be chased again**
- test_at_ease, one crossbow row: small, drawing, 14.9 cm on f68ea6ab, 78f6c796 and the frozen playtest; mended on 6ad0a66d, which has robe, putting away, 14.7 instead (trace in RES_1223_185257). With motion.
- test_n_water_e2e SADDLE on prod-motion-swim-one d5905cf0: a wall at x -19 stops the horse, the lane check looks only near the man (RES_1223_165221). Not run yet on 78f6c796.
- test_big_foe_camera BC1 (den mother, ember wyrm) on creatures 2a274c78, which lacks weapons' lens 07e01744. Not run yet on 999af14f.
- test_region_sweep on branches without perf's keep 3bc13753; green with it.
- n_audit2_e2e BARREL_E, n_band_e2e PLACES (2), n_rv_words_e2e ASSIZE on the playtest line: explained in RES_1223_155637_one-playtest3_b.md.

**Decisions and traps**
- prod-worldgen-shapes a053633a does not compile (the file declaring VillageShape was never added): answered, waits for worldgen's new commit.
- test_lord_fights lives on claude/prod-lord-probe only; on the creatures' branch it fights nobody and says nothing.
- Memory is the limit: at most 13 GB reckoned by known peaks, imports one at a time. Run nothing past the runner: my one check beside it cost a home_land run of 13 minutes.
- "0 SCRIPT ERROR" in a suite's own green row is no error: count only lines that begin with `SCRIPT ERROR:`.
- Many suites name --fixed-fps 60 in their header; the CI script does not use it and neither do I, unless the request says so (weapons' lanes do). A suite that steps by itself does not care.

**What I wait for:** motion (the robe's crossbow row), worldgen (VillageShape). `1223_182359_first-morning` and `1223_185811_key-looks` belong to no runner's group and had no taker when I last looked; the first is mostly in the frozen playtest round.
