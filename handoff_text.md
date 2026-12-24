**If you take over: read this section, then `gate/QUEUE.md`, `INBOX_GT3.md` (last sections), and take the open lines of the table below.** I am a test runner; I hold no game code. Nothing of mine is unpushed except runs in progress, which are lost with the box and have to be run again. Every finished suite is in its `gate/RES_*.md` within a minute.

**Branches of mine:** only `claude/cloud-gt3-runner`: the scripts I run with and the queue as it stood (README there; works as it is, no game code, nothing to merge). `claude/cloud-gt3-peoples` is an older session's.

**Session of 24 December (since 00:20 UTC; runs in a fresh box, the only runner alive at its start). Next steps, in the lead's order (INBOX 23 Dec 19:20 ET):**
1. New requests on claude/prod-motion-shoulders, claude/prod-weapons-aim, claude/prod-ui-player-words, claude/pc-playtest3 go first, whenever they come.
2. test_region_pages on the trunk 5db69a54 (closes 1223_194009_worldgen); the 17 open rows of 1223_155637_one-playtest3_b on 5ab9c11bf; the open rows of 1223_182700_motion-swim (78f6c796) and 1223_191548_creatures (999af14f).
3. 1224_001704_nature with 1223_195237_nature (2f2e7c5a), then the older leftovers in the table.
Each RES file continued today has today's rows on top and the rows of the session before under a heading of their own.

**Which tests prove what**
- Ground and plants: home_land, kept_ground, z_belorgard_fit, every_place_stands(_b), out_of_the_water, region_sweep; biome_flora holds the digests of Belorgard's plants (646e12a8.../11263 and f01f36db.../6244 since the slopes join; the proof that only one birch and one hazel moved is RES_1223_plants_worldgen.md).
- Hands and arms: at_ease (1/60 s steps of its own, so load does not matter; plant=3 must fail), arm_clear, weapon_fit, shoulder_attach.
- Shipped caches: `tools/ci/shipped_cache_check.sh` with GODOT set.

**Known reds, not to be chased again**
- test_at_ease, one crossbow row: small, drawing, 14.9 cm on f68ea6ab, 78f6c796 and the frozen playtest; mended on 6ad0a66d, which has robe, putting away, 14.7 instead (trace in RES_1223_185257). With motion.
- test_n_water_e2e SADDLE on prod-motion-swim-one d5905cf0: a wall at x -19 stops the horse, the lane check looks only near the man (RES_1223_165221). Not run yet on 78f6c796.
- (mended) test_big_foe_camera BC1 was red on creatures 2a274c78, green on 999af14f.
- test_region_sweep on branches without perf's keep 3bc13753; green with it.
- n_audit2_e2e BARREL_E, n_band_e2e PLACES (2), n_rv_words_e2e ASSIZE on the playtest line: explained in RES_1223_155637_one-playtest3_b.md.

**Decisions and traps**
- prod-worldgen-shapes a053633a did not compile (VillageShape); the file came with 0e7f9eb1, no new request yet.
- test_lord_fights lives on claude/prod-lord-probe only; on the creatures' branch it fights nobody and says nothing.
- Memory is the limit: at most 13 GB reckoned by known peaks, imports one at a time. Run nothing past the runner: my one check beside it cost a home_land run of 13 minutes.
- "0 SCRIPT ERROR" in a suite's own green row is no error: count only lines that begin with `SCRIPT ERROR:`.
- Many suites name --fixed-fps 60 in their header; the CI script does not use it and neither do I, unless the request says so (weapons' lanes do). A suite that steps by itself does not care.

**What I wait for:** motion (the robe's crossbow row), worldgen (a new request for prod-worldgen-shapes). Requests that fit no runner's group (ui, key-looks, chart-survey ...) are taken by whoever has room: look whether a RES file is there. `1223_193617_chart-survey` had none at 19:38 UTC.
