# STATUS V (cloud lead V: the v2 world map ready to be the default)

## Now

All parts on `claude/cloud-v-work` @ d8a4f459 (stage3 032c6256 + map branch merged; `claude/overhaul-integration`
29f4c86d has not moved past stage3). chronicle/ changed: the PC rebuilds the DLLs (`chronicle/gdx/src/chronicle_gd.cpp`
gained the `road` layer; it compiles in the Linux .so build).

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 1. Cold presets keep their people | claude/cloud-v-work | 755b7046 | READY | soak run F: dark_age, frontier_colonies within every band | - |
| 2. Shattered provinces | claude/cloud-v-work | (no code: see log) | READY | run F: shattered within every band (fire and player probes) | - |
| 3. world_sites_test | claude/cloud-v-work | 3f93dc7d | READY | 0 failures, 25 checks incl. 120-world v2 sweep + 2 planted faults; CI gate (4h) | run it with `bash chronicle/tests/world_sites.sh` |
| 4. 6/6 on v2 | claude/cloud-v-work | d8a4f459 | READY: **6 of 6** | `docs/WORLD_VITALITY.md` run F (was 3 of 6 on stage3) | frontier_colonies closest to convergence (eff 1.21, top 0.90 in one seed at y100) |
| 5. The map | claude/cloud-v-map -> cloud-v-work | 5fdba83e | READY for judging | AUDIT.md numbers | `docs/prod/worldgen/pics/v2_map_layers_{before,after}.png`, `v2_map_huge_before_after.png`, `v2_map_presets_after.png`; roads run in right-angle steps (grid A*); a v2 save from before this branch reloads onto the new map |

Gates on d8a4f459 (Linux): `chronicle_ci.sh` ALL PORTABLE GATES PASS (goldens 6/6, long 18/18 unchanged, (4h) world
sites); lint ok; `data_tools_ci.sh` 70/70; `overhaul_checks_ci.sh` 69 passed, OK; input_lint --strict-raw 0; save_audit
--check OK; theme_lint 0/0 at baseline; config_reach 0 errors; fork_drift fresh; Godot (rebuilt Linux .so):
test_chronicle_sites_and_poi_events 46/46, test_config_chronicle_reach 87/87, test_hardship_imprint 15/15,
test_world_living_economy 8/8, test_world_living_politics 8/8. Not run: the Godot core profile, the multiplayer v2
soaks. Classic + living hashes byte-identical to stage3 (run E stands). `world.generator` default untouched.
No overlap with session R: `sys_politics.cpp` not edited.

## Log

### 2026-12-21
- 20:50 UTC: session start, no earlier STATUS_V. Branch `claude/cloud-v-work` from `origin/claude/duet-stage3` (032c6256).
  `chronicle_cli` builds on Linux. Baseline soak (v2 + living politics + living economy, probes) running.
- `world_sites_test` on stage3 (Linux) prints 0 failures (classic 9/9, v2 9/9). The "10 v2 failures" of
  PC_HANDOFF section 2 do not reproduce with the test as committed; widening to 6 presets x 10 seeds x years 25/100/300
  on v2 + living to find them.
- 21:00 UTC, part 3: the "10 v2 failures" are 5 classic + 5 v2 checks that fail when `world_sites_test` runs from the
  repository root (it read `../data/config` relative to the working directory; `tests/world_sites.sh` was an empty
  file). Fresh build at f3cc296d run from `chronicle/`: 0 failures; run from the root: exactly 10. Fixed in 3f93dc7d:
  the test finds data from either place or CHRONICLE_DATA, sweeps v2 over 5 landmasses x 6 presets x 2 seeds at
  y25/y100 with living models (120 worlds: wet=0, none without a dungeon), two planted faults caught, runner written,
  gate (4h) in run_m1.sh (chronicle_ci.sh runs it). A wider scratch sweep (6 presets x 10 seeds x y25/100/300, and
  3 presets x 5 landmasses x 4 sizes x 4 seeds) found no wet site and no dungeonless world either.
- Part 1 cause (755b7046, `chronicle/src/worldgen.cpp`, `sys_people.cpp`; chronicle/ changed, PC rebuilds DLLs):
  on v2 a low staple yield lowered every farmer's output, so a cold town had no size at which it fed itself (classic
  towns are held by land saturation instead); and new households chose trades by price x yield, drifting out of
  farming while the town went hungry. dark_age seed 5: 9246 -> 5048 by y300, 431 famines (classic: 243). With the
  yields lifted to classic levels the same world kept 14.7k: the yield was the cause. Fix (v2 only): a field or
  pasture under 0.9 keeps 3/4 of its shortfall as land (smaller founding towns, fewer hands it holds) and 1/4 in the
  yield; poor land draws households to food trades by 1/yield; a hungry v2 town's new households weigh the land's
  trades up to 4x. dark_age / frontier_colonies seeds 1,2,3,5,7,9: every run at or above its y10 population at y300.
  Cold towns start smaller (dark_age seed 5: 6478 people instead of 9246). Goldens 6/6 unchanged.
- Part 2: with living politics + living economy, the burnt-hamlet probe on shattered_provinces v2 moves the mean top
  share by 0.008 (stage3 binary) / 0.006 (755b7046) against a 2 SE limit of 0.045-0.061. With the old auto economy it
  misses narrowly (0.056 vs 0.055): the amplifier was burnt towns that could not rebuild, which C22's rebuild-by-hand
  (living economy) already bounds. Confirming in the full soak.
- 21:50 UTC, baseline soak (stage3 032c6256, v2 + living politics + living economy, probes): 3 of 6. dark_age misses
  event_rate, pop (seeds 5, 7); frontier_colonies misses the player probe's top share (all seeds), eff_realms, event_rate,
  pop, top_share; shattered_provinces misses the player probe's top share (all seeds; the fire probe is within band).
- Part 5 merged (bc78c543): climate axis tilted and warped, meso noise, envelope jitter, warped patch lattices; lobed
  continents/islands with bays, multi-lobe archipelago islands; roads by caravan use (`Map::road`, A*, pure view) with
  a `road` layer (chronicle/gdx/src/chronicle_gd.cpp, not compiled here: PC rebuilds DLLs); cultures homed on biomes.
  Numbers in docs/prod/worldgen/AUDIT.md: band (one-axis biome predictability) 0.41-0.47 -> 0.30-0.42, temperature
  R2 against a straight axis 0.95-0.98 -> 0.83-0.90, settlements in their culture's homeland biome 7-21% -> 44-55%.
  This changes v2 siting, so part 4's soak runs on the merged map. On it, the player probe: shattered top-share shift
  0.027 (limit 0.048), frontier 0.076 (limit 0.130).
- 22:50 UTC, part 4: soak on the merged map (v2 + living politics + living economy, probes, 10 seeds, 300 years):
  **6 of 6 within every band**. Written as run F in docs/WORLD_VITALITY.md; VISION 4.3 and PC_HANDOFF updated. Part 2
  needed no code: on the merged map the fire probe and the player probe are both within band for shattered_provinces.
