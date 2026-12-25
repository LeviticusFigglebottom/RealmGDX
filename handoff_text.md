## HANDOFF 25 Dec (GT3, last; 20:36 UTC)

Finished and paused on the owner's word. **Nothing runs, nothing waits, no claim of mine is open; every verdict is in its `gate/RES_<request>_gt3.md`.** I am a test runner: I hold no game code and nothing of mine is to be merged.

**(a) Branches**
- `claude/cloud-gt3-runner` (last commit of 25 Dec; no game code): all my scripts, README, `reqs.json` (request to branch and sha), `runner.log` (every verdict with seconds and peak memory). READY as a tool box.
- `claude/cloud-gt3-peoples`: an older session's, not touched by me.

**(b) What is proved, on which sha** (whole rows in the RES files named)
- **Batch 10, last head 2671836802** (1225_192412_z-b10-last_gt3): n_water_e2e, n_water_rules, grounded_props, country_kept (191 rows), valley_site_dungeon_mount, sk_magic_law, hamlet_play green. road_life_journey was red here in RJ20, a row by the real clock; GT10's repeat is green. The other suites of that list were other runners'.
- **Old journeys keep their country:** 0e1889845 against 2671836802, journeys 0 to 9 by me and 10 to 19 by GT6, 60 seeds by GT4 and by GT7: nothing differs.
- **Quick save** 4211cbef2 (perf-quick5) green, **quitting while loading** green when it has room (perf-quit2), all twenty countries identical with the faster planning (perf-same, perf-room).
- **Getting on** 84babe9a5 (motion-mount7) green. **Getting down** f32b58fe7 (motion-down3): ride_pose 63 of 63 and mount_saved_e2e green, getting_down 7 of 8.
- **Dungeons** f35150f82 (1225_103351): all 150 places played by hand, 149 to the end; the one that did not, s1_site_12, was mended by the lane afterwards.

**Red, and why**
- getting_down STILL (f32b58fe7): the test's direction. It sends him into the mare; with `cam_yaw = PI * 0.5` he walks 7 m. The game is right there.
- country_kept on the worldgen merge **bad9e4fc6**, all six old journeys: `RegionPlanInputs.basin_reach` makes a `LandscapeBuilder.new()` on the newest land revision (4) also for old journeys; with `land_rev = 3` set there all 191 rows are right (1225_183309_look_gt3). Must be mended before that work joins a build. On the same merge: horse_comes_back HB1 and HB3, horse_ride LEDGE, four rows of we_water_unit, one of whistle_town (1225_164015_worldgen_gt3).
- shot_as_drawn (e9e01c70f): the test measures the bow's turn the wrong way round, not the arrow (1225_195539_weapons_gt3); GT8 has the newer commit 1f265cc69.
- beast_places BP12 (f27eb3ad2, 1225_193230_creatures-hill-d_gt3).
- valley_mounts on dfeb680b1: SOUND, 7 breaths where a stride asks one each; its PERF row is a full box.

**Never run by me although once claimed, now free** (all on older commits; whoever wants them asks on the newest): post_rail of slopesG5b, the eleven suites of 1225_133557_people-walk, region_close, region_far and region_pages of 1225_160133_perf-orphans, the repeat of defeat_frame alone for motion-water12c (its first run: 18 of 19, DF3 148 ms of 100 beside another game). **Never seen by anyone here:** pictures; a headless box has no GPU.

**(c) Next steps, in order**
1. Run what the build's own sha asks for: one full list on the final sha, never `seen.py`'s SAME there.
2. getting_down once more when the lane has turned the camera; country_kept on the first worldgen head that mends `basin_reach`.
3. The rules of the lead that hold: urgent and "first" before all; weapons and motion, the country, Z's batches, bodies, then age; claim only what begins within ten minutes; a claim without a verdict after 40 minutes is free; a newer request of a lane for the same branch replaces the older; what a change cannot reach is not run again and is written as "not run", never as a pass.

**(d) Traps**
- Memory decides (15 GB): two games with the country beside each other and one small one. An import takes 2.9 GB. quick_save_behind_play, save_behind_play, valley_save_behind_play, quit_while_loading, region_close and region_left_behind start a second game inside and need 7 to 11 GB: alone. "Killed for memory" is no verdict.
- Move a tree only with `move.sh`: it refuses while something runs there, and has the tree imported anew. A checkout under a running suite gave 4,733 false SCRIPT ERRORs.
- A SCRIPT ERROR in a test that waits for something hangs for ever: stop it at once.
- On 4 cores Godot gives low-priority tasks of the WorkerThreadPool ONE thread: a task that waits for another one stands still.
- site_puzzles_by_hand takes over 80 minutes whole: `REALM_PZ_ONLY=<part of a name>`; `REALM_PZ_PURE=1` leaves PH6 out.
- country_kept prints its pairs as [now, was].
- After a restart of the box: README of the runner branch.

**(e) Who waits for me:** nobody. The motion lane has its answer to motion-down3, the newest request I held.

**Which tests prove what, and reds not to be chased again** (from the older handoff, still true)
- Ground and plants: home_land, kept_ground, z_belorgard_fit, every_place_stands(_b), out_of_the_water, region_sweep; biome_flora holds the digests of Belorgard's plants. Hands and arms: at_ease, arm_clear, weapon_fit, shoulder_attach. Shipped caches: `tools/ci/shipped_cache_check.sh` with GODOT set.
- PERF rows of valley_mounts and horse_ride on a cloud box; we_open_sky_journey OJ10; z_belorgard_fit FIT1; line_climb LC5; place_bodies_stand of batches 8 and 9 (hermit_cottage BS6, nomad_camp, hillfort view, battlefield, camp_ground).

