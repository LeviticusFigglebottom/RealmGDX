# Cloud session QA: the auditor: does it hold together, and is it fun?

## The bar for this lane: live-playable only counts
Much of this exists as tested headless simulation that a player never meets. For each item: (a) trace the player's path from Title, New Journey, into the world, by real input and prompts, to the system; write what is reachable, what is only a panel, and what is missing, in `docs/cloud/qa/REACH.md`; (b) close the gap in the real world scene: a station, person, place or prompt that offers it, its costs and consequences, saves, the living world answering; (c) prove it with an end-to-end headless test that starts from New Journey and uses player commands only. Keep every system regulated, disruptable and bounded (VISION 2.1), fun first, simple by default and deep on request. The PC judges the look: list exact places, times and steps to photograph. PC lanes are editing `game/rig/`, `game/ui/`, menu scenes, `game/world/settlement/`, `game/world/region/`, the dungeon scenes and spell visuals: keep edits there small, function-scoped and listed in STATUS.

## What the owner wants from it
"Every element should be entirely robust and production grade quality ... gameplay enjoyment is prioritized ... the game feels alive but not overwhelming, a true fun, immersive and impactful RPG in a lived-in and dynamic world." So: fewer things that work completely beat many that half work. Each thing must be easy to find, clear in one look, satisfying to do, fail in an interesting way, and leave a mark. Voxels are the base, not a limit: describe the look you want for the PC lanes. Base your branch on `origin/claude/cloud-u-all` (every finished lane) and merge `claude/cloud-z-all` and `claude/overhaul-integration` when they move. Read `docs/cloud/z/OWNERS.md` first: one owner per system, one purse, one `ItemLedger`.

## Work, in this order
You are independent: you do not build features. You judge, with evidence, and you are read by the owner. Repeat the round whenever `claude/cloud-z-all` or `claude/overhaul-integration` moves by much, at most every four hours.
1. **Map the whole game**: every system from `docs/VISION.md`, the owner's words quoted in the briefs, `docs/GAPS.md` and the lanes' REACH pages, with one of: a player meets it and it is good; meets it, needs work; built but unreachable; missing. Reach means from New Journey by player commands, not a unit test.
2. **Play it headless** as six people (a first-timer who reads nothing, an explorer, a fighter, a trader, a lord, a chaos-maker) for 1, 5 and 30 hours of game time. Record what they did each ten minutes, waiting, dead ends, repeated lines, choices with no effect, exploits, runaway money or power, crashes.
3. **Too much or too little**: count toasts, markers, prompts, open quests, new words, keys and panels per ten minutes; empty stretches; the first hour in detail. Give limits and name the offenders. The owner fears an overwhelming game as much as an empty one.
4. **Quality**: writing, names, consistency between systems, saves in the middle of everything, difficulty, accessibility, both themes, hygiene of a public repository.
5. **Progress**: which lanes are stuck, idle, overlapping or polishing what nobody will see; what should be cut.
6. Write `docs/cloud/qa/AUDIT_<n>.md`: a one-page verdict with grades and the ten things that would improve the game most, in order, each with its evidence and the lane that should do it; then the detail. Copy each finding to that lane's `INBOX_<L>.md`. Never soften a finding because a gate is green, and never call something fine that you did not reach.
You cannot see pictures: say what the PC must look at.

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
Push work in progress to `claude/cloud-qa-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_QA.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must look at; then a dated log); touch only that file there and pull with rebase before each push. Read `docs/cloud/INBOX_QA.md` at the start and at least every 30 minutes. Report failures and skipped checks as they are. Mark a part READY only with its gates green on a fresh merge.
