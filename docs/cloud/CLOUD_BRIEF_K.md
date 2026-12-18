# Cloud session K: elaborate, distinct dungeons (Phase B, B1 then B3 and B8, lane L-DUNGEONS)

Today the game has one hand-tuned dungeon (the Hollowbone Barrow, `game/world/dungeons/barrow_halls.gd`) plus groundwork: `dungeon_grammar.gd`, `mission_graph.gd`, `mission_dungeon_builder.gd`, `dungeon_occupants.gd`, `dungeon_bestiary.gd`, `dungeon_mechanics.gd`, and `DungeonRoster` (one spec per region site, `data/dungeons/site_kinds.json`, proposal in `docs/slice/dungeon-roster/PROPOSAL.md`, branch `claude/project-thread-sw1krx`). Your job: every dungeon site in the world becomes a real, different place to explore.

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
1. Merge or rebase the roster groundwork onto integration and run its test in Godot; adopt it or replace it with written reasons.
2. Dungeon kinds that differ in structure, not only in skin: barrow and crypt, natural cave and mine, bandit hideout in a ruin, sunken temple, dwarf-hold or forge-hall, wizard tower (vertical), sewer under a city, goblin warren, flooded or lava depth, monster lair. Each kind has its own generator rules (room shapes, connections, verticality, loops and shortcuts, chokepoints, secrets) on the mission graph: a lock-and-key or puzzle spine, side branches with rewards, an optional secret, a boss or set-piece room, and a way back out (shortcut opening back to the entrance).
3. Depth tiers from the atlas (1 to 5): size from a 5-room den to a multi-level complex of 60+ rooms; deeper tiers add levels, harder occupants, traps and mechanics (levers, bridges, collapsing floors, water levels) from `dungeon_mechanics.gd`.
4. Culture, biome and history shape it: who built it (culture of the region's past, from the atlas history), who lives there now (bandits, cultists, undead, beasts, goblins: occupants with bodies from the creatures lane), and the biome's stone, moisture and light. Entrances that read in the world: a barrow mound, a cave mouth, a ruined tower stair, a sewer grate.
5. Story: each dungeon carries a reason (from the region's history and nearby settlements' rumours: `settlement_reasons.gd`) and a reward that matters; notice and journal hooks exist (NoticeFeed, Chronicle).
6. Walkability and navigation proven with `dungeon_walkability.gd` on every generated layout; saves per slot (`docs/SAVES.md` rows).

Gates: determinism, walkability for 200 seeds per kind, mission-graph lint, occupants placed reachable, no softlock (every key reachable before its lock), budgets per room, the barrow unchanged. Pictures: per kind, a top-down layout sheet for 6 seeds and 3 tiers, plus headless frames of 4 rooms each; list camera places for the PC.

## Reporting
Write `docs/cloud/STATUS_K.md` on `claude/cloud-hub`: a "Now" table (part, branch, commit, state, gates, frames owed) and a dated "Log". Touch only that file there and `git pull --rebase` before each push. `docs/cloud/INBOX_K.md` there is how the PC lead reaches you: read it at the start and at least every 30 minutes. Push work in progress at least every 20 minutes: sessions can end without warning. Report failures and skipped checks as plainly as passes. Keep going until the list is done or blocked for a written reason.
