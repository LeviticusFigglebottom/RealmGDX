# Cloud K status (elaborate, distinct dungeons; lane L-DUNGEONS)

Brief: `docs/cloud/CLOUD_BRIEF_K.md`. Inbox read 11:18 UTC (Chronicle is the world layer; build to GAME_PLAN 4.11 DungeonPlan, era_layers <= 2, plans carry their own seed; history from Chronicle events).

## Now

| part | branch | commit | state | gates | frames owed |
|---|---|---|---|---|---|
| 1. roster groundwork | claude/overhaul-integration | 8e3fa45a | adopted as the slot/spec layer | test_dungeon_roster 48/48 | - |
| 2-3. site dungeon planner: 13 kinds, 12 styles, tiers 1-6, mission spine | claude/cloud-k-dungeons | 19590daa | done; layout variety + room scale pass running (claude/cloud-k-layouts, subagent): barrow/hold plans repeat a cross template across seeds, rooms ~half the barrow's size | test_site_dungeon_plan 48/48 | plan sheets in docs/slice/site-dungeons/plans/ (redo after the variety pass) |
| 2-4. voxel realizer + capsule walk + occupants | claude/cloud-k-dungeons (realizer merged) | 19590daa | done; SiteDungeonOccupants new (every pack in its planned room, spill/trim in tight rooms) | test_site_dungeon_build --seeds 12: walk 13/13 kinds, occupants 13/13, determinism 13/13, cross-check vs DungeonWalkability 13/13 (6 seeds). 200 seeds per kind: to run after the variety pass | room frames (CPU raycaster) in progress; GPU: site_dungeon_viewer.gd --shots |
| budgets | claude/cloud-k-dungeons | 19590daa | SiteDungeonLights + viewer --budget: per level <= 4 surfaces, <= 2.7 M verts, <= 48 lights, <= 12 lights within 8 m of a room (the barrow measures 2.64 M merged verts, 27 torches, 11 near a room) | 13 kinds x all levels (seed 4242 tier 4): 0 over | - |
| 4. entrances in the world | claude/cloud-k-dungeons (merged) | 0b38e29b | done | test_site_dungeon_entrance 68/68 | entrance pictures in docs/slice/site-dungeons/entrances/ |
| 5-6. story, notices/journal hooks, saves, adapters | claude/cloud-k-dungeons (merged) | 10e29f06 | done; SAVES.md rows added (save_audit 47 passed) | test_site_dungeon_story | - |
| runtime mechanics (keys, locks, levers, secret walls, one-way doors) + voxel playthrough gate | claude/cloud-k-dungeons | 78ec5899 | SiteDungeonPlay done (rules on SiteDungeonSave; open/closed blockers for build and load) | test_site_dungeon_play --seeds 12: 15/15 (156 plans, 518 s: every level entered, every lock opened, boss reached, every non-secret room without secrets, every room with them, refusals, save round trip). Stricter check (each opened lock had shut its deeper room off) at 6 seeds: **2 FAIL** (cave and warren seed 29028 tier 5: two corridors overlap in the voxels, so a lock can be walked round). Fix belongs in SiteLayouts + plan lint: handed to the layout subagent | - |

## What exists (claude/cloud-k-dungeons)

- `docs/slice/site-dungeons/PLAN_FORMAT.md`: the plan contract (levels, rooms, edges with corridor paths, links, mission records, invariants).
- `data/dungeons/site_rules.json` (core: tiers 1-6 sizes 5..80 rooms, styles, ambience by biome family, geometry) and `data/themes/fantasy/dungeons/kinds.json` (13 kinds: barrow, catacomb, cave, mine, ruin_hideout, sunken_temple, delve_hold, spire, sewer, warren, flooded_depth, lava_depth, lair; each its own style, sizes, purposes, shapes, features, mechanics, traps, factions with species from data/monsters, reasons, rewards; POI and origin to kind, biome-family bias, breach-era kinds).
- `game/world/dungeons/site/`: SiteRng (counter draws on the plan's own seed), SiteDungeonRecord (normalised site row), SiteLayouts (12 styles: axial processional, catacomb lattice, organic caverns, mine drift + cross-cuts + return airway, ruined compound round a yard, temple cloister ring round a sunken sanctum, hold great hall with chasm bridge, tower storeys round a spiral well, sewer channel grid, goblin warren burrows, lake/magma hub with ledges on falling tiers, lair of huge chambers), SiteMission (spine locks: key/lever/valve/seal, keys before locks, loops that skip a lock become one-way doors from the deep side, shortcut out, secrets, rewards, set pieces, traps, collapse-floor drops, water levels), SiteDungeonLint, SiteDungeonPlanner, SitePlanPicture.
- Era layers: builder (culture) + breach (delving / collapse / flood / rebuild); a breach turns one middle level into the breaching kind's structure (mine drifts under a barrow, natural cave where a hold fell in).

## Shared-file edits (listed per the brief)

- `game/core/shipped_cache.gd` (96011ceb): `DATA_SKIP = ["themes/fantasy/dungeons"]` left out of the data key, because the shipped generators never read site-dungeon data and adding it renamed every baked file. `tools/ci/shipped_cache_check.sh`: **PASS** on Linux after the change (base 2b115976 also PASS; before the change my branch FAILED with every file renamed). Lead: say if you prefer a different fix (e.g. a rebake + CONTENT_VERSION bump).

## Asks

- **Worldgen / Chronicle (PC):** for each dungeon site please export, next to its seed: builder culture and era (years ago), up to one breach event (cause delving|collapse|flood|rebuild, culture, years ago), and the faction living there now. `SiteDungeonRecord.from_dict` takes `era_layers` and `faction` as given and then rolls nothing for them; today, with no history in the record, it derives them from the site seed and marks the plan `history_source: derived` (to be retired when Chronicle sends them).
- No new knobs: the six `dungeon.*` knobs are obeyed by the planner (no DLL rebuild needed).

## Log

- 2026-12-18 10:50 UTC: started; toolchain built (Linux, cached).
- 11:00: roster test 48/48 PASS on Linux.
- 11:20: merged integration 502242af into claude/cloud-k-dungeons. raw_rng_lint 0, datalint 0/0/0.
- 11:25: shipped_cache_check fixed (see above).
- 11:05-11:18: plan format, kinds data, planner, mission layer, lint, plan pictures; 200 seeds per kind x tiers 1-6 lint-clean; knobs tested. Subagents started for the voxel realizer, entrances, story/saves/adapters.
- 11:33: story/roster/saves branch claude/cloud-k-story pushed (10e29f06); merged into claude/cloud-k-dungeons.
- 12:47: entrances branch claude/cloud-k-entrances (0b38e29b, 68/68 entrance gates, 802 s) merged into claude/cloud-k-dungeons (a75a3303).
- 14:05: session resumed by the 14:02 scheduled run (previous session ended after 12:47). Inbox re-read (no new entry since 10:44). Merging claude/cloud-k-realizer (b2652d47) and integration 4881c47a into claude/cloud-k-dungeons; toolchain rebuilding in this container; then the voxel walk gates per kind, room frames and CAMERAS.md.
- 14:05-15:00: realizer merged (e9d40609) and integration 4881c47a (d041701d). Linux toolchain rebuilt here (realm_voxel 181 s, chronicle 198 s). test_site_dungeon_build --seeds 6: 51/52 (spire occupants crowded) -> SiteDungeonOccupants (941a1ecf); --seeds 12 all occupants PASS. Ossuary walls de-tiled (frames showed a black/white checkerboard). SAVES.md rows (save_audit was failing on the frames tool's cameras.json: fixed). SiteDungeonLights + viewer/photographer tool + budget pass (19590daa). raw_rng_lint check: 0. Inbox: nothing new since 10:44.
- 15:00-16:00: SiteDungeonPlay + walk lint with shut blockers + voxel playthrough test (884f179e, 78ec5899); fixed lock stand points (they were on the far side of the door). Inbox read 16:00: integration 6453f306 merged into claude/cloud-k-dungeons; after the merge test_site_dungeon_plan 48/48; test_site_dungeon_story 71/72 (C4 live Chronicle: the cached chronicle .so predates the merge's world.generator knob; rebuilding the toolchain, then rerun). RECORDS.md section 4 read: `get_sites()` rows (plan_seed, depth_tier, history, occupant, near) are what SiteDungeonRoster.from_chronicle_sites already takes; `get_sites` is not bound in chronicle_gd.cpp yet (only get_site_plan_json), so dungeons still use derived history until it lands.
- 16:00-16:40: after the 6453f306 merge: toolchain rebuilt (chronicle .so), test_site_dungeon_story 72/72, test_barrow_halls 10/10 (barrow unchanged), shipped_cache_check PASS, datalint 0/0/0. WIRING.md item 6 (how to build, light, fill and play a site level in the valley; a proposal, valley_world.gd untouched). Biome pass: caves and mines in desert, glacier, fen and ash lands looked the same in frames; natural rock, floor earth and old timber now coloured by biome family (data/dungeons/site_tints.json, colours only, voxel_hash unchanged) (6a158ac1). Layout subagent WIP on claude/cloud-k-layouts (5a57d725): structural variants per style, rooms 1.5x, corridor spacing + plan lint CORRIDORS_TOO_CLOSE.
