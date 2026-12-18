# Cloud session L: biomes and places of interest that feel grown, not stamped (Phase B, B1, B3, B7, lane L-LANDS)

Today the valley shows a few biomes with shared props, and places of interest come from `game/world/pois/` (`poi_registry.gd`, `backlog_pois_builder.gd`) and the region's sites. Your job: every biome looks and sounds like its own land, and every POI is a small story you find on the road.

## Read first
- `git show origin/claude/overhaul-integration:docs/CLAUDE_RESUME_HANDOFF.md` sections 1, 2, 6 (B1, B3, B7) and 7 (guardrails).
- `docs/GAME_PLAN.md`, `docs/BIOMES.md`, `docs/CULTURES.md`, `docs/STRUCTURES.md`, `docs/M8_SCALE_TRAVEL.md`, `data/themes/fantasy/cultures/*.json`.
- The world atlas lane (PC, branch `claude/prod-worldgen`, `game/world/atlas/`) generates the continent: kingdoms, biomes by climate, a settlement hierarchy from farmstead to capital city, roads, and the sites of POIs and dungeons with a kind and a depth tier. You build what those sites contain. Read its record format from its branch as soon as it pushes; until then read `game/world/region/region_sites.gd` and `game/world/dungeons/dungeon_roster.gd` (the region plan already gives sites).
- Base your branches on `origin/claude/overhaul-integration` (de96c99c or newer) and merge it again before every READY.

Toolchain: `bash tools/ci/cloud_linux_toolchain.sh` once (`docs/slice/toolchain/README.md`). Give each Godot run its own `XDG_DATA_HOME`.

## The owner's bar
In the owner's words: procedurally generated towns, POIs, biomes, dungeons and kingdoms must "feel truly distinct and organic", and this "shouldn't be half-assed". Two seeds must never give the same thing twice in a row; a place must look like it grew there, with the culture, biome, history and use that made it. Tone: whimsical but never cartoony; serious and dark fantasy in some places, beautiful and regal in others. Voxels are a base, not a limit.

## Rules
- Region off by default, and with it off the game is byte-equal (`tools/ci/shipped_cache_check.sh` PASS). The Hollowbone Barrow and Belorgard digests must not change.
- Every RNG through the project's seeded streams (`raw_rng_lint` 0); every rule and count is data in `data/` and every New Journey knob in `data/config/schema.json` is obeyed live with a test that changes it (adding knobs: `gen_knob_ids.py`, `config_docs.py`, counts in `test_m6_integrated.gd`; the DLL rebuild is the PC's, ask in STATUS).
- Theme/core boundary: no fantasy names, cultures or monsters in core code; they come from `data/themes/fantasy/`. Multiplayer-ready: no "the player", no one camera.
- Budgets: 350 draw calls in view, 60 fps, no main-thread step that grows with size, no hitch over 100 ms. Build heavy content on the worker as the craft job does.
- You cannot see the game on a GPU. Render top-down plan pictures and headless frames, judge them as a level designer, and list exact camera places for the PC to photograph. The PC lead judges the look.
- Never push to main or claude/overhaul-integration; never force-push; never `git add -A`; commit as LeviticusFigglebottom <LeviticusFigglebottom@users.noreply.github.com>. The repository is public: commit nothing private.
- PC lanes are editing `game/rig/`, `game/combat/`, `game/ui/`, `living_valley.gd`, the inn, `game/world/settlement/` (cloud F) and the region pager (cloud D): keep edits there small, function-scoped and listed, and ask the owner in STATUS first.

Run independent parts as parallel subagents, one worktree each.

## Work, in this order
1. Biome identity for at least 12 biomes (temperate forest, birch and pine taiga, meadow and farmland, moor and heath, marsh and fen, coastal cliffs and dunes, alpine and snow, dry steppe, desert, badlands, volcanic, jungle or rainforest, dark or blighted wood): ground palette and noise, trees and shrubs with distinct silhouettes, rocks, water colour, fog and sky tint, weather odds, ambient sound set, fauna list, and transitions between neighbours that blend over tens of metres, not a seam. All data in `data/themes/fantasy/` (BIOMES.md is the catalogue).
2. Macro landforms by biome: mesas and canyons in badlands, dunes, fjord-like inlets, crags, river valleys, lakes, waterfalls where rivers drop, caves on cliffs, so terrain itself differs and not only colour.
3. POI kinds as generated, varied set pieces (each with several layouts and a state: intact, ruined, occupied, abandoned): ruined watchtower, roadside shrine, standing stones, battlefield with graves, abandoned farm, woodcutter or charcoal camp, hunting lodge, bandit camp, mine entrance, hermit's hut, wizard's ruin, shipwreck on a coast, monster nest, old bridge, a kingdom's border fort or toll gate. Each reads its culture, biome and history from the atlas, has loot or a person or a clue, and may lead to a dungeon (cloud K) or a quest.
4. Roadside life between places: milestones by kingdom, signposts naming the next places, wayside graves, carts, travellers.

Gates: determinism, placement rules (no POI in water, on cliffs or in roads unless meant), biome transition tests, draw calls per view under 350 for the busiest biome, budgets for POI build time. Pictures: per biome a sheet of 6 headless views; per POI kind 6 seeds side by side; list camera places for the PC.

## Reporting
Write `docs/cloud/STATUS_L.md` on `claude/cloud-hub`: a "Now" table (part, branch, commit, state, gates, frames owed) and a dated "Log". Touch only that file there and `git pull --rebase` before each push. `docs/cloud/INBOX_L.md` there is how the PC lead reaches you: read it at the start and at least every 30 minutes. Push work in progress at least every 20 minutes: sessions can end without warning. Report failures and skipped checks as plainly as passes. Keep going until the list is done or blocked for a written reason.
