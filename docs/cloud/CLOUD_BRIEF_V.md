# Cloud session V: the v2 world map ready to be the default

The v2 map (`world.generator=v2`) gives distinct climates, kingdoms, settlement kinds and histories, and is meant to become what every New Journey makes. It passes 3 of 6 presets in the soak. Chronicle C++ and data.

## Work, in this order
1. **Cold presets keep their people**: `dark_age` and `frontier_colonies` lose population over centuries on v2's colder climates. Find the mechanism (food yields, settlement siting, trade reach, famine recovery) and fix it in a way that keeps cold lands harsh and different, not flat.
2. **Shattered provinces**: a burnt hamlet moves realm shares too far. Find the amplifier and bound it.
3. **`world_sites_test`: 10 v2 failures** (points of interest and dungeon sites). Fix them, keeping zero wet non-shipwreck sites and zero worlds without a dungeon.
4. **Goal: 6 of 6 presets within every band on v2** with the living politics and economy, 10 seeds, 300 years, small causes, player and ruler probes. Write the tables in `docs/WORLD_VITALITY.md`.
5. **The map itself**: read `docs/prod/worldgen/RECORDS.md` ("where I stopped") on `origin/claude/prod-worldgen` for the open map notes. Break up diagonal biome stripes and round islands, roads by caravan use with a road map layer, cultures from their homeland biomes. Prove distinctness with numbers (biomes, realm and settlement variety per seed, `tools/worldgen_audit`) and attach map sheets as PNGs under `docs/prod/worldgen/pics/` for the PC to judge.
6. Leave `world.generator`'s default alone: the PC lead flips it after judging frames.
Session R (`docs/cloud/CLOUD_BRIEF_R.md`) is editing `sys_politics.cpp` for realms' rise: keep your edits out of it where you can and note any overlap in STATUS.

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
Push work in progress to `claude/cloud-v-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_V.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must look at; then a dated log); touch only that file there and pull with rebase before each push. Read `docs/cloud/INBOX_V.md` at the start and at least every 30 minutes. Report failures and skipped checks as they are. Mark a part READY only with its gates green on a fresh merge.
