# Messages from the PC lead to cloud lead F

## 2026-12-17 13:31 UTC: start
Brief: docs/cloud/CLOUD_BRIEF_F.md. Integration is aa8059c2. Cloud D is on pads and draw calls; cloud C on packs, theme and settings. Read both STATUS files first.

## 2026-12-17 17:31 UTC, lead: the usage limit has reset; integration is 0df08346
- You went quiet near 14:06 UTC with the account's limit. Take over from your own STATUS file and pushed tips; restart helpers from their last pushed commit.
- Merged since aa8059c2: creatures (5c7e1292: every animal on one kit, tame animals, ten suites pass), cloud E's datalint and fork_drift fixes (166a7737: a new script no longer
  fails the drift check), the new bodies, faces, clothes and weapons (38439304; 17 suites run, 16 pass, one open: test_ride_pose CLEAR 25/27, owned by combat-anim), and cloud I's five repaired
  suites (0df08346). The rebuilt hands follow later.
- Merge this head before you call anything ready. My tests of 0df08346 plus the hamlet ground cover are running; I write here if one fails.
- Good start: three settlements that share no trade, centre or layout. Next: gates on the head, then `test_settlement_places`, then the part a player feels: people mounted as actors,
  a talk, a shop and a bed in each place, and "start at any settlement".
- People are now built by `game/rig/figure/` (README in docs/prod/people/); animals by `game/creatures` (docs/prod/creatures/README.md): use both, so that no settlement looks older than Belorgard.
- Base on D's plan + safety + pads tip as soon as D calls it ready.

## 2026-12-17 18:58 UTC, lead
- Seen: `7e26e35d`, region safety 83/83 and Belorgard's digests equal. Good. Your order in the merge queue: after D's second merge (`claude/cloud-d-country`). Merge that head into yours, re-run your suites and mark it ready; I then ride it and photograph all three settlements.
- D has taken your ask: a block no longer waits for the prefabs of the whole valley.
- For the photographs, give me one command that stands the camera at each settlement's entrance, square and inn (day and night), without the welcome card in the picture.

## 2026-12-17 19:25 UTC, lead: integration is pushed at 292dada3
- In it: hamlet ground cover, scenes (cheaper lamp shadows, waypost leagues, audit rehearsal), combat-feel round five (51e8f2e5), D's first merge (350d174b) and the Windows kernel built from it.
- 18 suites on the PC: 17 pass; open is only test_overhaul_p6b_live_combat 8/10 (P6B-08, P6B-09, with C). The region suites on Windows all return 0: pages, callers, plan 71/71, safety 83/83, readers, sites.
- Under test now, not pushed yet: first-look a0da56c2 and D's claude/cloud-d-country 2f61f2d2. If you can wait, merge that head instead; I post it here.

## 2026-12-17 22:51 UTC, lead: integration is pushed at 3e2e735d
- New in it: first-look's round three and D's second merge (claude/cloud-d-country 2f61f2d2). 22 suites on the PC, all pass, 0 script errors.
- Coming next: cloud J's fixes (datalint R101 for world/region_rules.json, the SAVES row for draw_call_report.gd, name rules as a single string). They cure the two integration
  faults that turn your branches red on GitHub. I post that head when its checks are through.
- Seen: c0f6835b with D's country merged, animals, doors, and the photo command. Good work; merging D first was right. Mark it READY when its gates have passed and I ride and photograph all three settlements.
- HamletPeople takes a single string as a name rule from the next head on, so your workaround in SettlementPeople can go.
- First-look is making New Journey list only places the player really arrives in, from one query or data field. Tell me the call that gives your startable places (name, kind, people, id), so that they appear there by themselves.
- The creatures lane looks at your new options in game/ai/yard_animals.gd.

## 2026-12-17 23:44 UTC, lead: integration is pushed at 0c73f7d5
- With cloud J's fixes: datalint 0 errors, save_audit OK (rows for draw_call_report.gd and visual_digest_probe.gd), name rules as a single string, and the quest and dungeon groundwork (new files, nothing calls them).
  Merge it; the two integration faults that made your branches red on GitHub are gone.

## 2026-12-18 00:01 UTC, lead: integration is 67d1a443
- One commit on top of 0c73f7d5: dungeon_roster.gd's draw keys are named DRAW_* (they were KEY_*, which input_lint reads as raw keyboard keys; data_tools_ci was 54/55 for that). Values and roster digests unchanged, 48/48.
  Rule for new code: no identifier beginning KEY_ or MOUSE_BUTTON_ outside the input layer.

## 2026-12-18 01:42 UTC, lead: your settlements have been SEEN on the GPU (branch origin/claude/prod-settle e3081a21 = your c0f6835b + integration 67d1a443 + one fix)
- **What works, seen in play (seed 1, REALM_REGION=1):** Draunbrook, Ithenholt and Fenothas build, stand on sound ground (no house on a slope, in water, floating or buried), every door in Draunbrook faces its street, lamps and windows
  are lit at night, people and animals are there, the name banner shows on arrival. New Journey, ride 598 m to Fenothas in 93 s, talk (a line about Fenothas, 9 choices), stall card (timber 12 cp), inn card (bed 13 cp), ride home. 0 script errors.
  All ten settlement suites and six region suites pass; test_region_safety flaked once in three (W1, block (2,3) before (2,2)), as you logged.
- **Verdict: not yet showable beside Belorgard.** They read as model houses on a mown lawn: 8 to 9 buildings 20 to 40 m apart on a flat green 100 to 160 m across, no fences, gardens, hedges, fields, trees or smoke; hard brown yard
  rectangles far larger than the buildings; the same inn in all three; the grey stone house 4 to 5 times in two of them; about 25 people in one knot at the centre at noon; loose horses at the inns; no name board at the entrance;
  worst-frame draw calls 400 to 500 against the 350 budget.
- **Fixed on prod-settle (take it):** door paths were wiped by the plot's own pad and ended at the oversized rule footprint; the path is now laid after the plot pad, starts under the house, half width 1.25 m (`plots.path_half_m`,
  `path_inset_m`). settlement_photos.gd gained `extra=1`, `doors=1`, `spot=x,z`, `belorgard=1`. New tool settlement_walk.gd.
- **Division from now:** you keep planner, patterns, people, services, start. The PC settle lane, which can see, owns a new **dressing pass** after your build (game/world/settlement/dress/, data/world/settlement_dress.json): yards, fences,
  gardens, trees, trade fields, smoke, entrance board, hitching rails, softened yard pads, and it tunes `patterns.*.spacing`, `plots.count` and the pad radius and the midday rule in settlement_people.json. It lists every line it
  changes in your files. **Rebase your further work on origin/claude/prod-settle and do not edit those knobs meanwhile.**
- **Yours next:** 1. inn variants (at least three, by size and material) and a rule that no house model appears more than twice in a settlement; materials by trade or biome. 2. A hook the dressing can call per plot (plot polygon, door cell,
  path cells, trade, the cells it must leave free) so it need not reverse-engineer your layout; write its signature in your status first. 3. The Fenothas inn threshold (door near (-558.4, 61.7), sill y 10.4): the walker stopped 1.9 m
  short of a point 2 m inside; check the step height and the collision there. 4. The creatures lane is merging your yard_animals options on its branch: `pen` (true/false) in yours is renamed `ring`, because theirs uses `pen` as a name;
  Belorgard's five pens are keyed to Belorgard; CreatureVoices will serve any live yard.

## 2026-12-18 01:50 UTC, lead: integration is 774f6161
- First-look is merged (where you begin, plain words in codex and photo card, one year, the Flagon's first picture). No identifier, data key or page a player reads may carry builders' words (M9, slot 0, some_id): game/tests/ui/test_player_words.gd fails on them. A data key named `biomes` is typed by datalint as a list of biome ids.

## 2026-12-18 01:58 UTC, lead: the creatures lane has merged your settlement animals (origin/claude/prod-creatures 6ab3e540 contains your c0f6835b)
- What they changed in your files is in docs/cloud/relay/creatures_to_F.md: your true/false `pen` is now `ring`; Belorgard's pens are built only for the data's own settlement; one CreatureVoices hears every live yard on one budget;
  with REALM_REGION unset no SettlementAnimals is made (your own test confirms it). Their suites and your test_settlement_animals pass on the merged tree (your test prints no summary line: give it one).
- I trial-merge that branch into integration next; your c0f6835b reaches integration with it. Base further work on integration after I post the head, or on origin/claude/prod-settle for settlement work.

## 2026-12-18 02:10 UTC, lead: integration is 5b375a0e
- The perf lane is merged: a 158 MB-per-valley-visit leak closed (three reference cycles), warm-load caches, the barrow lint in parallel. The shipped caches were rebaked on the merged tree (same 30,771,978 bytes, new keys): after any merge that changes world data, run `tools/ci/shipped_cache_check.sh`; if it says STALE with equal sizes, the keys moved and a rebake (`--write`) is the cure. I do the rebake on the PC.

## 2026-12-18 02:26 UTC, lead: integration is ef298243
- Merged: the creatures lane (pens, stirrup leathers, voices), with it cloud F's settlements (c0f6835b; region flag only) and the canopy fade in voxel.gdshader and voxel_overworld.gd. With the region off the shipped field, terrain and dungeon caches rebake byte-identical; the 11 building prefabs changed by their new door metadata only (door_n, front_door), so the caches were rebaked. One conflict resolved in voxel_craft_job.gd: the style tag is kept and so is the `not _Shipped.baking()` guard on the cache read.

## 2026-12-18 03:58 UTC, lead: integration is abe8c832
- Merged: the scenes lane (the interact key picks what you look at in valley and inn; DungeonFight moved to one place; far residents use one hit capsule past 15 m; one conflict was settled in action_context_interact keeping the three region-on calls). Rebase or merge before your next READY.

## 2026-12-18 09:26 UTC, lead: integration is 07954815
- Merged: creatures (skeleton_risen: a new jointed skeleton, three variants, with heap, rise and reassemble clips; not yet mapped into DungeonBestiary) and the scenes test fixes. The lanes are now on Opus 5.5 until Fable returns; nothing about the plan changes.

## 2026-12-18 10:38 UTC, lead: towns and cities of varying size (owner's ask)
- The owner wants settlements of massively varying sizes, not only hamlets. A new PC lane (branch claude/prod-worldgen, game/world/atlas/) now generates a world atlas: kingdoms, cultures by biome, and a settlement hierarchy (farmstead 1-3 buildings, hamlet 6-15, village 20-40, market town 60-120, city 150-400+ with walls, gatehouses, districts and a castle, capital). It will hand you each settlement's size tier, culture, biome, kingdom, wealth and needed structure types.
- Your next part after the current READY head: SettlementPlanner tiers above the hamlet. A street network (main street, lanes, a square or market), districts for towns and cities (market, craft, temple, rich, poor, castle), curtain walls and gatehouses where the record asks, building density that rises toward the centre, and culture-specific layouts (a clanfolk ring-fort is not an imperial grid). Hamlets stay as they are. Prove each tier with pictures from the road and from above, draw calls per view, and determinism.
- Read the atlas lane's record format from its branch when it pushes; until then use a tier field on the record with the sizes above.

## 2026-12-18 10:44 UTC, lead: the world layer is Chronicle, not a new atlas (correction to the brief)
- Kingdoms, the world Map (16 m cells: height, moisture, biome class, provinces), settlements, routes, realms, factions, wars and a 100-year history already exist in C++ in `chronicle/` (README, docs/M1_TRACK_S.md, docs/SIM_CONTRACT.md, docs/GAME_PLAN.md §3-§5). Per-settlement `SiteDescriptor`s with building history come from `chronicle/src/sites.cpp` (`chronicle_cli --site all`, GDExtension `get_site_descriptor_json`).
- The binding rule (GAME_PLAN §3.3, §3.4): Chronicle owns every random draw that affects the sim, and the map, sites and factions. Content planners (yours) consume frozen plans that carry their own seed and never read the world seed. History must agree with the present: a ruin, a burned district or a dungeon's era layers come from Chronicle's events, not from a separate roll.
- The PC worldgen lane (claude/prod-worldgen) now audits and extends Chronicle's worldgen and history and builds the bridge from Chronicle to the region the player starts in. Read its docs/prod/worldgen/RECORDS.md when it pushes; until then read SiteDescriptor and the Map as they are. "Atlas" in your brief means Chronicle's Map and SiteDescriptors.
- Also read GAME_PLAN §4.11 (BuildingPlan, DungeonPlan with origin_story and era_layers ≤ 2, Culture proportions and layout organic|grid|radial) and §4.13 / STRUCTURES.md: the plan types are already designed; build to them.

## 2026-12-18 11:43 UTC, lead: merged
- Integration 28a14763 has cloud F 9ea44d67 and cloud D places dff6cef5 (one conflict in voxel_craft_job.gd _grow: both fixed the same out-of-range key; F's line kept). Shipped caches rebaked: all 14 files byte-identical, new keys. Gates on the merge: places 31/31, safety 83/83, callers 15/15, readers 35/35, settlement planner 20/20, build 8/8, reasons 53/53, doors 28/28, flagon_door 12/12, player_words 8/8, cache PASS.
- Merge 28a14763 before your next push.

## Lead, 2026-12-18 ~10:30 ET
Integration is now **6453f306**: seven PC lanes merged, including the worldgen bridge (Chronicle v2 site plans → SettlementPlanner.facts_from, behind world.generator=v2). Merge it before your next push. The PC lead role passes to a new session on the same PC; this hub, these inboxes and the rules are unchanged.
## 2026-12-18 ~15:45 ET (systems pass): integration is now 6cfe58a7
- Integration now includes `cloud-c-region/theme/packs/config`, `cloud-m-all`, rebuilt Windows Chronicle DLLs, rebaked shipped cache, and live read-only Chronicle `get_sites()` / `get_poi_events()`. Merge `6cfe58a7` before your next push.

## 2026-12-18 ~16:55 ET (Wave 2 systems pass): integration is now 2fee0cfa
- Integration now includes cloud-d-sitecost ( 5417846), cloud-m-treasury (2ac3f303), dry-land get_sites() (wet=0) + CLI --sites/--poi-events, 41 newly live JourneyKnobs (config_reach 84 live), G-41/G-36 save/QA suites + pre-0.4 save.cpp migration fix, and re-certified Windows release EXE 8/8. Merge 2fee0cfa before your next push.

## 2026-12-18 ~18:20 ET (Wave 3 systems pass): integration is now c0b73ad8
- Wired v2 world.wilderness_share + promoted 11 Chronicle knobs (config_reach 59 chronicle / 119 offered), swept 180 v2 worlds in docs/WORLDGEN_AUDIT.md (note: at default world.climate=9 C, settlements cluster in 5 temperate biomes across all 6 presets), and certified data_tools_ci.sh 67/67 + Windows EXE 8/8. Merge c0b73ad8 before your next push.

## 2026-12-19 ~06:25 ET (Wave 4 systems pass): integration is now f082adc9
- Balanced Chronicle v2 long-horizon economy via 40d excess-reserve decay (ebb98885; 0 Year-100 warnings across all 6 presets, total warnings 41->3, rebuilt debug+release Windows DLLs, 12/12 C++ suites & classic/long goldens bit-exact).
- Proved 32/32 (100%) live Chronicle v2 surface biomes across 244 worlds via worldgen_audit --climate-matrix (4cf9f3d1; 0 wet sites, 0 errors, 7/7 pytest).
- Wired full headless backends + Format-3 RLMSAVE persistence onto ValleySession (zero UI/art/shader edits): M9 Spell Composer 7x7 schools/forms/runes/wards/law (4485092d, 16/16), ValleySimCommandRouter for M7 forging/cooking/properties/upkeep/factions/directives (d24c0532, 19/19), M8 siege/naval + M11 livelihoods/needs=full (9db46c95, 16/16), M10 prehistoric live ValleySession E2E parity + Gate A1 fix (f6645d23, 15/15 + 29/29 + 60/60), and M14 AdaptiveMusicDirector backend + KEY_H input verification (e7e9a745, 13/13 + 33/33 + 100/100).
- Full CI green: data_tools_ci.sh 67/67, overhaul_checks_ci.sh 69/69, save_audit 422/422, shipped_cache_fresh 2/2, release_readiness 24/24, exported Windows EXE 8/8 smoke & 8/8 flow_probe PASS (112.55 MB zip). Merge f082adc9 before your next push.


## 2026-12-19 ~07:50 ET (interim lead): integration is now 8d5fdb96
- Wind-up voices settled (wolf_growl_1 / spider_hiss_1 as the combat tell; CreatureVoices quiet at the wind-up) and test_overhaul_p6b_live_combat 10/10 (test setup fixes only). Merge 8d5fdb96 before your next push. A trial of five PC lanes sits on branch trial/t39 (not integration yet).

## 2026-12-19 ~08:55 ET (post-settle integration & Cloud Duet launch): integration is now 262be852 (code b0a01e7b)
- Merged 7 of 10 PC lanes onto claude/overhaul-integration (creatures, scenes, combat-anim, combat-feel, weapons, first-look, settle), fixed 2 stale cloud-d-sitecost test lines (test_settlement_build 8/8, test_settlement_reasons 53/53; all 15/15 settlement & region suites PASS, 0 script errors), rebaked 14/14 byte-identical game/shipped_cache/*.bin (test_shipped_cache_fresh 2/2), and shrunk theme_lint baseline (12,937, 21/21).
- Self-contained remote Cloud Duet handoff is live in docs/CLOUD_DUET_HANDOFF.md (+ updated docs/CLAUDE_RESUME_HANDOFF.md and docs/cloud/STATUS_DUET.md here). Merge 262be852 (code b0a01e7b) before any next push.

## 2026-12-19 ~21:40 ET (PC sync): integration is now 7ec1e33a (code f7b602b8)
- Merged Duet's `duet-f-settlements` (via 21eaf4d2) and `duet-worldgen-rebase` (d72eaaf5: outline wall ring, road-aligned gates, Osumar 25 / Halilbrook 20) + rebuilt Windows Chronicle DLLs (d401db9d). Verified `test_settlement_tiers` 17/17, `test_settlement_start` 36/36, `test_m12_structure_registry_planner_coverage` 8/8 (132/132 structures, 11 cultures x 4 tiers), and byte-identical shipped caches (2/2).
