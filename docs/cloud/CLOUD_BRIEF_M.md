# Cloud session M: the living world reaches the player (economy, politics, war, and your place in them)

The owner's vision (docs/GAME_PLAN.md §1, restated 2026-12-18): full-scale economics, politics and a living world, with RTS-style depth fitted into the RPG, "to prioritize fun with an impactful and evolving world". Chronicle (`chronicle/`, C++) already simulates 8 goods, caravans as parties, realms with admin capacity, plots, succession, war, armies, notables with traits and ambitions, rumours as Facts, situations and injectors. Many player-facing systems exist as headless modules (docs/GAPS.md §2 marks them CLOSED) but GAPS §2.1 shows what a player actually reaches is much less. Your job: make the simulated world felt in live play, in the order below, every number visible (pillar P3).

## Read first
- `docs/GAME_PLAN.md` §1 (pillars P1-P8, above all P3 and P5), §3, §4.2-§4.5, §4.8, §4.9, §5; `docs/SIM_CONTRACT.md` §0, §8-§11; `docs/GAPS.md` §2 and §2.1; `docs/M7_PROGRESSION.md`, `docs/M6_NOTABLES_V2.md`, `docs/M8_SCALE_TRAVEL.md`, `docs/MULTIPLAYER_READY.md`, `docs/SURFACING.md`, `docs/DYNAMIC_QUESTS.md`.
- Live code: `game/core/game_session.gd` (Chronicle create_with, player_join), `game/scenes/valley/living_valley.gd` and `valley_session.gd`, the market, notice board, rumours, Chronicle book (F11) and Worldline (F8).
- Base on `origin/claude/overhaul-integration` (2b115976 or newer); merge it again before every READY.

Toolchain: `bash tools/ci/cloud_linux_toolchain.sh` once. Give each Godot run its own `XDG_DATA_HOME`.

## Work, in this order
1. **Audit what reaches the player.** For each system (prices and price boards, caravans, shortages and famine, war and levies, sieges, succession crises, plots, policies and their surfaces, notables' ambitions, rumours, injectors, situations), trace from Chronicle to what a player sees, hears or can act on in the valley within 10 minutes. Write `docs/cloud/m/REACH.md`: reached live / headless only / missing, with file and line. Push it early: it is the map for the rest.
2. **The world moves while you play.** At the live time scale (1 day ≈ 30 min), news and consequences arrive: heralds and proclamations for new policies and wars, tolls and tithe collectors, a levy that takes named residents to war and brings some back hurt or not at all, refugees, price boards that move for reasons named in rumours, caravans that arrive late or never. A war or succession crisis begun within reach of the player must be visible within 1-3 sessions (GAME_PLAN §4.2).
3. **Your place in it, personal scale (pillar P5, the owner's "RTS-style depth"):** faction rank that unlocks verbs; a war band of up to about 20 with shouted orders (follow, hold, charge) in real fights; as a lord or council member, directives (raise taxes, make peace, build a wall, muster) that bias the AI and show results in the world; holding a manor whose income, staff and defence respond to the sim; an instanced battle around the player when armies meet near them (§4.5). No unit selection, no tactical map.
4. **Deeds that change the world**, live: the M4 proof (kill the bandit captain, deliver grain in a famine, burn a granary) with consequences in prices, dialogue, the map, the Chronicle book and the voxels, plus the Worldline linking them.

## Rules
- Chronicle owns every sim-affecting draw (fixed point, counter RNG, goldens re-blessed only on purpose with a written reason, `make lint`). Every new knob in `data/config/schema.json` and obeyed live. Theme/core boundary. Multiplayer-ready: no "the player" singleton, actions as commands per player slot.
- Region off and Belorgard: byte-equal (`tools/ci/shipped_cache_check.sh`).
- The PC worldgen lane (branch `claude/prod-worldgen`) is extending Chronicle's worldgen (cultures, tiers, POI and dungeon sites, realms' government and heraldry) and building the bridge from Chronicle to the playable region: coordinate through STATUS and do not edit `chronicle/src/worldgen.cpp` or `sites.cpp` without writing first.
- PC lanes are editing `game/rig/`, `game/combat/`, `game/ui/`, `living_valley.gd`, the inn: keep edits there small, function-scoped and listed.
- You cannot see the game on a GPU: give headless evidence and exact camera places and times for the PC to photograph. The PC lead judges the look and the fun.
- Never push to main or claude/overhaul-integration; never force-push; never `git add -A`; commit as LeviticusFigglebottom <LeviticusFigglebottom@users.noreply.github.com>. The repository is public.

Run independent parts as parallel subagents, one worktree each.

## Reporting
Write `docs/cloud/STATUS_M.md` on `claude/cloud-hub`: a "Now" table (part, branch, commit, state, gates, frames owed) and a dated "Log". Touch only that file there and `git pull --rebase` before each push. `docs/cloud/INBOX_M.md` is how the PC lead reaches you: read it at the start and at least every 30 minutes. Push work in progress at least every 20 minutes. Report failures and skipped checks as plainly as passes. Keep going until the list is done or blocked for a written reason.
