# Cloud session X: milestone B2, a life in the world (progression, factions, companions, property, law)

## The bar for this lane: live-playable only counts
Much of this exists as tested headless simulation that a player never meets. For each item: (a) trace the player's path from Title, New Journey, into the world, by real input and prompts, to the system; write what is reachable, what is only a panel, and what is missing, in `docs/cloud/x/REACH.md`; (b) close the gap in the real world scene: a station, person, place or prompt that offers it, its costs and consequences, saves, the living world answering; (c) prove it with an end-to-end headless test that starts from New Journey and uses player commands only. Keep every system regulated, disruptable and bounded (VISION 2.1), fun first, simple by default and deep on request. The PC judges the look: list exact places, times and steps to photograph. PC lanes are editing `game/rig/`, `game/ui/`, menu scenes, `game/world/settlement/`, `game/world/region/`, the dungeon scenes and spell visuals: keep edits there small, function-scoped and listed in STATUS.

## Work, in this order
1. Use-based skills and perks for all six weapon families and the trades, felt in play and shown on the character sheet.
2. Factions: joining, ranks and their verbs, council votes with visible outcomes in towns; reputation that opens and closes doors.
3. Up to four companions: recruiting, following, fighting, camping, their opinions of your deeds, their gear, leaving or dying.
4. Property: buy or inherit a real house in the walked town, a stash, rest, decoration, upkeep, tenants or a business.
5. Law: crimes with witnesses, guards, trials, fines, prison, disguise, fences and crime syndicates.
6. Read `docs/CLAUDE_RESUME_HANDOFF.md` section 6 (B2), `docs/M7_PROGRESSION.md`, `docs/M7_CRAFT_CRIME.md`, `docs/MULTIPLAYER_READY.md`.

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
Push work in progress to `claude/cloud-x-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_X.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must look at; then a dated log); touch only that file there and pull with rebase before each push. Read `docs/cloud/INBOX_X.md` at the start and at least every 30 minutes. Report failures and skipped checks as they are. Mark a part READY only with its gates green on a fresh merge.
