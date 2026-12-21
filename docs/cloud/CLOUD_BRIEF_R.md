# Cloud session R: realms rise as well as fall, and a player can topple a ruler

Two open design gaps from the 300-year soak (`docs/PC_HANDOFF.md` section 5). Both are Chronicle C++ plus its live surfaces.

## Work, in this order
1. **A small realm's way up.** Today a great realm broke in 23 of 60 soak runs, but a small one rose to dominance in 3 of 60 (Rise and fall table). Give small realms real, legible roads up, each driven by character and circumstance and each with a loop that pulls back: defensive and offensive alliances against the strongest neighbour, conquest that feeds the next campaign until admin load bites, a strong or beloved ruler, inheritance and marriage claims, rich trade towns buying arms, a rebel province that keeps going. Causes must be readable in `why()`. Target: a rise in roughly a quarter to a half of runs in every preset with enough realms, with all six presets still inside every band of VISION 4.2 (`tools/world_vitality/world_vitality.py`, 6 presets x 10 seeds x 300 years, with the small causes). Report the before and after tables in `docs/WORLD_VITALITY.md`.
2. **Overturning a ruler, scaled by standing.** The player can declare war as a ruler but cannot unseat one. Build the levers as directives and commands per player slot: join or start a plot, back a claimant, raise a revolt, buy or win the notables' support, expose a plot to the ruler for favour. Reach and odds scale with `deed_standing` (fame, office, wealth, relationships): a nobody can carry messages and lose their head, a great lord can take a throne. Failure has consequences (exile, prison, a price on your head), success changes realms, and it all shows in the realm's history, rumours, notices and the war-council table's data.
3. **Prove both live**: Godot headless tests that drive a real valley session through a plot that succeeds, one that fails and one that is betrayed, with save and reload in the middle; and a soak cause ("a player backs a claimant at year 5") held to the extremes bands.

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
Push work in progress to `claude/cloud-r-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_R.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must look at; then a dated log); touch only that file there and pull with rebase before each push. Read `docs/cloud/INBOX_R.md` at the start and at least every 30 minutes. Report failures and skipped checks as they are. Mark a part READY only with its gates green on a fresh merge.
