# Cloud session P: the walked town says what it feels, and stays alive over a long play

Two open gaps (`docs/PC_HANDOFF.md` section 5). GDScript and data only; do not change `chronicle/`.

## Work, in this order
1. **Barks and dialogue that name the crisis.** The town already feels sieges, fires, ruins, famine, war, hunger, unrest and plenty (`TownPressure`, `PersonStore.town_reasons`, worst first), but nobody says so. Give passers-by barks, talk topics, greetings, shopkeepers' price talk, the notice board and the guard's lines the words for each reason and each stage (it is coming, it is here, it is easing, it is over), chosen by the speaker's traits, role, losses and opinion of the player, and naming the real place, person, building or realm from the Chronicle. Say it the way a person would, never a status code. Lines live in theme data with localisation keys, for both `fantasy` and `prehistoric`; no repeats within a short memory; quiet times have their own talk. What the player did about it (brought grain, fought the fire, fled) is remarked on.
2. **People act on it too**: during a siege people hoard and stay in, after a fire they gather at the ruin and help rebuild, in a famine they queue and quarrel, in plenty they feast. Small changes to schedules and spots, within the existing activity scoring.
3. **A long-play soak of the walked valley's own layer** (pillars P9 and P10): a year of the walked town at the live time scale compressed headless, with and without a player who lives there (trades, helps, steals, takes office), measuring moods, prices, the player's standing, relationships, rumours, deaths and births, memory use and save size. Write bands in the shape of VISION 4.2 (regulated, disruptable, bounded) with the reasons, find what converges, stalls or blows up, and fix it. Report in `docs/WORLD_VITALITY.md`, a new section.
4. The two older failures nobody owns: `people/tests/test_crime_chain.gd` (4 checks: a witness by sight line, a rumour to Rusk) and `slice_ws2 test_first_ten_minutes` TM04 (gallows line of sight). Find the cause of each and fix the game or, with a written reason, the test.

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
Push work in progress to `claude/cloud-p-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_P.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must look at; then a dated log); touch only that file there and pull with rebase before each push. Read `docs/cloud/INBOX_P.md` at the start and at least every 30 minutes. Report failures and skipped checks as they are. Mark a part READY only with its gates green on a fresh merge.
