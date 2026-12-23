# Cloud session SP: the spec ledger: is everything the owner asked for there, whole, deep and fun?

The owner, 23 December: "Ensure everything is running at full capacity to fulfil every metric of the spec before applying all polish and addressing any gaps and QA/breadth/depth audits and gauges for fun, complex, deterministic systems, worlds, preset and procedural quests, world events (wars, sieges, etc), dungeons, settlements, affairs, and more as planned."

QA plays and judges. You keep the count: one page on which nobody can overlook a thing that is missing, and gauges anybody can run again.

## Work, in this order
1. **`docs/cloud/SPEC_LEDGER.md`** on `claude/cloud-hub`. Every demand that can be checked, one row each, from: `docs/VISION.md` (pillars, 2.1, 4.2), `docs/GAME_PLAN.md` (sections 4, 5, 8), `docs/SPEC.md`, `docs/GAPS.md`, `docs/WORLD_VITALITY.md`, the owner's words quoted in the briefs, and the 15 rows of `docs/cloud/SLICE_PLAN.md`. Columns: number, demand (in the source's words, with file and line), target, measured now on `claude/one` (commit), evidence (command, test or audit row), state (**met and seen by a player** / **built, not reached** / **partial** / **missing** / **not measured**), slice row, owner lane, next step. "Built" is never "met". Where two sources differ, the newer owner word holds; list the difference. Group by slice row, with a count per state on top.
   First version within 90 minutes, coarse and honest; then fill in.
2. **Orders out of the ledger.** Each missing or partial row without a lane at work on it goes into that lane's `INBOX_<L>.md`, short, with the row number, what is wanted and how it will be measured. Not more than three open orders of yours per lane at a time, most player-visible first. A row without any lane goes to me in STATUS_SP.md under "Nobody".
3. **Gauges**, each one command, headless, with a table as output and a planted fault it catches. Reuse what exists (soak, bands, bots, probes) before writing new:
   - **Breadth:** what a seed really puts within a player's reach in each of the six presets: quest kinds and lines, world events, dungeon kinds and sizes, settlement kinds and peoples, offices, crimes, trades, spells, foes, bosses. Counted in the world that runs, never from data files alone; and how different ten seeds are from each other.
   - **Depth:** for every system the number of real decisions, how many of them change something a week later, how many other systems it touches, how it is interrupted and how it is put right (VISION 2.1).
   - **World events:** wars, sieges, sacks, famines, plagues, successions, plots, feuds, festivals, raids: how often over 30, 100 and 300 years, how they begin and end, what a bystander, a servant and a lord can do in each, and what is still seen of them afterwards.
   - **Fun, as far as numbers carry:** minutes until the first real choice, the first danger, the first reward and the first surprise; longest empty stretch; share of time walking, reading, waiting, acting; repeated lines and repeated errands per hour; failures that lead on instead of ending; notices per ten minutes. Set beside QA's judgement; where they differ, say so.
   - **Determinism:** same seed and same deeds give the same history: twice in one process, in two processes, after save and load, with one worker and with many, at two frame rates. Name the first difference by system and day.
4. **Repeat** at every new `claude/one` that moves a row, and write in STATUS_SP.md what went up and what went down since the last one. A row that falls back goes to its lane at once.
5. Every six hours a page for the owner, `docs/cloud/SPEC_REPORT.md`: one table of the 15 rows (met / partial / missing, in numbers), the ten widest gaps, what nobody has measured. Plain words, no lane letters without their meaning.

You build no features. What you cannot see or hear (pictures, sound, frame time) is "not measured here" and goes on a list for the PC lead.

## Rules
- Headless Linux only: no GPU, no Windows DLLs, never commit a `.dll`. Label any software render `llvmpipe / NOT GPU-verified`. If `chronicle/` changes, say so in STATUS: the PC rebuilds the DLLs.
- Goldens (6/6 and 18/18) stay unchanged unless you bless them on purpose with the reason in `chronicle/tests/goldens/CHANGELOG.md`. New behaviour sits behind the living models or a schema knob appended at the end (regenerate knob ids, docs and count pins). `make lint` clean, no theme nouns in core.
- Invariants of PC_HANDOFF section 6: per player slot, `raw_rng_lint` 0, `theme_lint` 0 at baseline, `l10n_lint --strict` 0/0, `input_lint --strict-raw` 0, 0 SCRIPT ERROR, 0 orphans, `data_tools_ci.sh` and `overhaul_checks_ci.sh` green, new tests registered in CI, `docs/SAVES.md` rows, `docs/FORK_DRIFT.md` refreshed.
- Every new check carries a planted fault that it catches. Never turn a red check green by loosening it without a written reason.
- The repository is public: no secrets, personal data or local paths. Commit as LeviticusFigglebottom <LeviticusFigglebottom@users.noreply.github.com>, stage files by name, never `git add -A`, never force-push, no `git stash`. Never push to main or claude/overhaul-integration. Never touch `reference/`, `analysis/ghidra` or `docs/OFFLOAD_JOBS.md`.
- Run independent parts as parallel subagents, one worktree each.
- Code rules of the trial line: no `set_bus_send`, `add_bus` or `move_bus` while the game runs; code that workers run is typed and never reads a mesh back; no unlocked static filled by a worker; no stored lambda that captures `self`; op_lint, signal_fit and public_lint clean before every push. Never read back or loosen a changed test without saying so.
- Before you wait on anything, start the next independent part. A session with nothing running and work left is a fault.

## Reporting
Push work in progress to `claude/cloud-sp-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_SP.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must hear or look at; then a dated log); touch only the files there that this brief gives you, and pull before each push. Read `docs/cloud/INBOX_SP.md` at the start and at least every 30 minutes. READY means: on `claude/one`'s newest commit, gates named, the not-proved named. Merges go to Z (feeder `claude/cloud-z-one`).
