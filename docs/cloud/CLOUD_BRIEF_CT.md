# Cloud session CT: cities that work: buildings with a purpose, staff and something to do

## The bar for this lane: live-playable only counts
Much of this exists as tested headless simulation that a player never meets. For each item: (a) trace the player's path from Title, New Journey, into the world, by real input and prompts, to the system; write what is reachable, what is only a panel, and what is missing, in `docs/cloud/ct/REACH.md`; (b) close the gap in the real world scene: a station, person, place or prompt that offers it, its costs and consequences, saves, the living world answering; (c) prove it with an end-to-end headless test that starts from New Journey and uses player commands only. Keep every system regulated, disruptable and bounded (VISION 2.1), fun first, simple by default and deep on request. The PC judges the look: list exact places, times and steps to photograph. PC lanes are editing `game/rig/`, `game/ui/`, menu scenes, `game/world/settlement/`, `game/world/region/`, the dungeon scenes and spell visuals: keep edits there small, function-scoped and listed in STATUS.

## What the owner wants from it
"Every element should be entirely robust and production grade quality ... gameplay enjoyment is prioritized ... the game feels alive but not overwhelming, a true fun, immersive and impactful RPG in a lived-in and dynamic world." So: fewer things that work completely beat many that half work. Each thing must be easy to find, clear in one look, satisfying to do, fail in an interesting way, and leave a mark. Voxels are the base, not a limit: describe the look you want for the PC lanes. Base your branch on `origin/claude/cloud-u-all` (every finished lane) and merge `claude/cloud-z-all` and `claude/overhaul-integration` when they move. Read `docs/cloud/z/OWNERS.md` first: one owner per system, one purse, one `ItemLedger`.

## Work, in this order
`data/structures/_index.json` names 132 building types; few do anything. The PC towns lane (`claude/prod-worldgen2`) owns streets, plots and outsides; session S wrote interiors (`claude/cloud-s-interiors`, INTERIORS.md). You own what happens inside.
1. **At least 30 kinds that fully work**, in order of what a player would look for: general shop, smith, armourer, bowyer, tailor, apothecary and alchemist (with a station to brew at), inn, tavern, restaurant or cookshop, bakery, brewery, bank and money changer (deposit, loan, letter of credit, robbery risk), pawnbroker, market hall, guildhall, stable, arena, theatre, bathhouse, gaming house, library, academy, temple, hospital, courthouse, gaol, barracks, guard tower and gatehouse, town hall, warehouse and wharf, shipyard, noble's house, slum lodging. For each: who works there and when, what is sold or done with real stock and prices, two or three things to do that are fun by themselves, what it is like by culture and wealth, what a crisis does to it, and what a thief, a lord or a friend of the owner can do there.
2. **Arenas**: bouts by class, betting, team fights, beasts, a champion with a name, crowd favour, unarmed nights, and prizes that matter.
3. **A town has a rhythm**: opening hours, market days, feasts, curfew, watch on the towers and walls, bells, shift changes.
4. **By size**: a hamlet has three of these, a city thirty or more, with districts. Nothing is in every town; reasons come from the Chronicle (goods, wealth, culture, history).
5. **Own one**: buy or found a business, hire staff, rivals, taxes; light by default.
6. Proof: walk a city from New Journey by player commands, enter and use 30 kinds, save inside, come back after a siege; no two shops of a kind feel alike in ten.

## Read first
`docs/PC_HANDOFF.md` sections 1, 5 and 6; `docs/VISION.md` sections 2, 2.1 and 4 (binding design rules and the measured bands); `docs/WORLD_VITALITY.md`; `docs/CLAUDE_RESUME_HANDOFF.md` sections 2 and 7; `docs/CLOUD_DUET_HANDOFF.md` section 3 (Linux bootstrap and verification commands). Base your branch on `origin/claude/duet-stage3` or, once it contains it, `origin/claude/overhaul-integration`; merge the newer one again before every READY.

## Rules
- Headless Linux only: no GPU, no Windows DLLs, never commit a `.dll`. Label any software render `llvmpipe / NOT GPU-verified`. If `chronicle/` changes, say so in STATUS: the PC rebuilds the DLLs.
- Goldens (6/6 and 18/18) stay unchanged unless you bless them on purpose with the reason in `chronicle/tests/goldens/CHANGELOG.md`. New behaviour sits behind the living models or a schema knob appended at the end (regenerate knob ids, docs and count pins). `make lint` clean, no theme nouns in core.
- Invariants of PC_HANDOFF section 6: per player slot, `raw_rng_lint` 0, `theme_lint` 0 at baseline, `l10n_lint --strict` 0/0, `input_lint --strict-raw` 0, 0 SCRIPT ERROR, 0 orphans, `data_tools_ci.sh` and `overhaul_checks_ci.sh` green, new tests registered in CI, `docs/SAVES.md` rows, `docs/FORK_DRIFT.md` refreshed.
- Every new check carries a planted fault that it catches. Never turn a red check green by loosening it without a written reason.
- The repository is public: no secrets, personal data or local paths. Commit as LeviticusFigglebottom <LeviticusFigglebottom@users.noreply.github.com>, stage files by name, never `git add -A`, never force-push, no `git stash`. Never push to main or claude/overhaul-integration. Never touch `reference/`, `analysis/ghidra` or `docs/OFFLOAD_JOBS.md`.
- Run independent parts as parallel subagents, one worktree each.

## Reporting
Push work in progress to `claude/cloud-ct-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_CT.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must look at; then a dated log); touch only that file there and pull with rebase before each push. Read `docs/cloud/INBOX_CT.md` at the start and at least every 30 minutes. Report failures and skipped checks as they are. Mark a part READY only with its gates green on a fresh merge.
