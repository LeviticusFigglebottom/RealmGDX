# Cloud K status (elaborate, distinct dungeons; lane L-DUNGEONS)

Brief: `docs/cloud/CLOUD_BRIEF_K.md`. Inbox read 11:18 UTC (Chronicle is the world layer; build to GAME_PLAN 4.11 DungeonPlan, era_layers <= 2, plans carry their own seed; history from Chronicle events).

## Now

| part | branch | commit | state | gates | frames owed |
|---|---|---|---|---|---|
| 1. roster groundwork | claude/overhaul-integration | 8e3fa45a | already in integration; ran on Linux: **48/48 PASS** (180 s). Adopted as the slot/spec layer; site plans are built on top of its specs (`SiteDungeonRecord.from_roster_spec`) | test_dungeon_roster 48/48 | - |
| 2-3. site dungeon planner: 13 kinds, 12 layout styles, tiers 1-6, mission spine | claude/cloud-k-dungeons | b32a7951 | plan layer done | test_site_dungeon_plan **48/48** (13 kinds x 200 seeds x tiers 1-6: solvable, no softlock, all rooms reached, boss behind every spine lock, secrets hidden, shortcut out, geometry clear; determinism; 6 dungeon.* knobs each changed in a test) | plan sheets in `docs/slice/site-dungeons/plans/` (6 seeds x tiers 1/3/5 per kind) |
| 2-4. voxel realizer + walk lint + room frames | claude/cloud-k-realizer (subagent) | - | in progress | walk per kind: pending | headless frames + CAMERAS.md pending |
| 4. entrances in the world (mound, cave mouth, adit, tower stair, grate, ...) | claude/cloud-k-entrances (subagent) | - | in progress | - | entrance frames pending |
| 5-6. story text, notice/journal hooks, saves per slot, roster/atlas/Chronicle adapters | claude/cloud-k-story (subagent) | - | in progress | - | - |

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
