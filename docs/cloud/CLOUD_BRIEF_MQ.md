# Cloud session MQ: major quest lines

## The bar for this lane: live-playable only counts
Much of this exists as tested headless simulation that a player never meets. For each item: (a) trace the player's path from Title, New Journey, into the world, by real input and prompts, to the system; write what is reachable, what is only a panel, and what is missing, in `docs/cloud/mq/REACH.md`; (b) close the gap in the real world scene: a station, person, place or prompt that offers it, its costs and consequences, saves, the living world answering; (c) prove it with an end-to-end headless test that starts from New Journey and uses player commands only. Keep every system regulated, disruptable and bounded (VISION 2.1), fun first, simple by default and deep on request. The PC judges the look: list exact places, times and steps to photograph. PC lanes are editing `game/rig/`, `game/ui/`, menu scenes, `game/world/settlement/`, `game/world/region/`, the dungeon scenes and spell visuals: keep edits there small, function-scoped and listed in STATUS.

## What the owner wants from it
"Every element should be entirely robust and production grade quality ... gameplay enjoyment is prioritized ... the game feels alive but not overwhelming, a true fun, immersive and impactful RPG in a lived-in and dynamic world." So: fewer things that work completely beat many that half work. Each thing must be easy to find, clear in one look, satisfying to do, fail in an interesting way, and leave a mark. Voxels are the base, not a limit: describe the look you want for the PC lanes. Base your branch on `origin/claude/cloud-u-all` (every finished lane) and merge `claude/cloud-z-all` and `claude/overhaul-integration` when they move. Read `docs/cloud/z/OWNERS.md` first: one owner per system, one purse, one `ItemLedger`.

## Work, in this order
Radiant quests, situations and encounters exist (`docs/QUESTS.md`, `docs/DYNAMIC_QUESTS.md`, `data/quests`); so do plots (R), war bands and sieges (W), villains (Y), rumours (U). Missing: stories worth remembering.
1. **The frame**: a story engine for long lines with acts, branches, clocks, failure that goes on, and casting from the living world: real rulers, towns, realms, notables, ruins of this generated history. If a cast member dies, a town falls or peace breaks out, the story adapts by rule. Works in every preset and any generated world, saves and reloads anywhere, several lines at once.
2. **At least seven lines** of 8 to 12 stages with 3 or more endings that change the world for good:
   - **The war**: enlist as a common soldier, camp life, marches, field battles, a siege from both sides of a wall, promotion, orders you may refuse, desertion, treason, a peace you can make or wreck.
   - **The crown**: a claimant, a tyrant and a weak good king; no clean side.
   - **The thing below**: an old danger, told in fragments by people who disagree about it, ending in the deepest place of the region.
   - **The faith**: a miracle, a cult and a hungry town.
   - **The guilds and the knife**: money, crime and who really runs the city.
   - **The wild**: the land's own side against the axe and the plough.
   - **Your own past**: from the life chosen in the creator, or the person you took over.
3. **Moral weight**: every big choice has honest reasons on both sides, costs you can see coming if you look, and results you meet later in faces, prices, ruins and songs. Never a good/evil meter; never a lecture.
4. **Writing** of a high standard: short, spoken, distinct voices, humour where it fits, dark where it fits; localisation keys; both themes where possible.
5. **Not overwhelming**: a line starts because you met somebody, not from a list; one gentle lead at a time, a readable journal with who, where and why, nothing that nags; any line may be left or refused.
6. **Set pieces** the PC should stage: list each with place, cast, camera, light, music.
7. Proof: bots play every branch to its end in three presets with saves, deaths of the cast and wars in between; report length, choices, and what the world looks like a year later.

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
Push work in progress to `claude/cloud-mq-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_MQ.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must look at; then a dated log); touch only that file there and pull with rebase before each push. Read `docs/cloud/INBOX_MQ.md` at the start and at least every 30 minutes. Report failures and skipped checks as they are. Mark a part READY only with its gates green on a fresh merge.
