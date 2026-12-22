# Cloud session SK: skill trees in the style of Bannerlord

## The bar for this lane: live-playable only counts
Much of this exists as tested headless simulation that a player never meets. For each item: (a) trace the player's path from Title, New Journey, into the world, by real input and prompts, to the system; write what is reachable, what is only a panel, and what is missing, in `docs/cloud/sk/REACH.md`; (b) close the gap in the real world scene: a station, person, place or prompt that offers it, its costs and consequences, saves, the living world answering; (c) prove it with an end-to-end headless test that starts from New Journey and uses player commands only. Keep every system regulated, disruptable and bounded (VISION 2.1), fun first, simple by default and deep on request. The PC judges the look: list exact places, times and steps to photograph. PC lanes are editing `game/rig/`, `game/ui/`, menu scenes, `game/world/settlement/`, `game/world/region/`, the dungeon scenes and spell visuals: keep edits there small, function-scoped and listed in STATUS.

## What the owner wants from it
"Every element should be entirely robust and production grade quality ... gameplay enjoyment is prioritized ... the game feels alive but not overwhelming, a true fun, immersive and impactful RPG in a lived-in and dynamic world." So: fewer things that work completely beat many that half work. Each thing must be easy to find, clear in one look, satisfying to do, fail in an interesting way, and leave a mark. Voxels are the base, not a limit: describe the look you want for the PC lanes. Base your branch on `origin/claude/cloud-u-all` (every finished lane) and merge `claude/cloud-z-all` and `claude/overhaul-integration` when they move. Read `docs/cloud/z/OWNERS.md` first: one owner per system, one purse, one `ItemLedger`.

## Work, in this order
Today: use-based skills (session X, `docs/cloud/sk/skills.md`), 32 weapon perks, `docs/M7_PROGRESSION.md`. The owner asks for Bannerlord's shape. Take its idea, not its names or text.
1. **Structure**: six attributes, each over three or four skills (about 20: weapon families, bow, riding, athletics, craft, trade, leadership, tactics, roguery, charm, stewardship, medicine, scouting, engineering, and one per group of magic schools). You learn by doing; attribute and focus points set how fast and how far; the learning limit is visible.
2. **Perks**: every 25 levels a choice between two that change how you play (about 10 choices a skill), never "+2%". Each perk is wired, does what it says and has a test with a planted fault. Personal and leader's versions where that makes sense (what it does for you, for your companions, your war band, your town).
3. **Paths, not chores**: a warrior, a thief, a merchant, a healer, a mage, a lord and a crafter each reach their fun within the first hours and still have goals after thirty. No skill that must be ground; no perk that is always right. Classes, ready-made characters and taken-over people start with fitting trees; companions and notables have them too, cheaply (rule P8).
4. **Teachers, books, training and rivals** as other ways to learn; changing your mind costs something but is possible.
5. **Everything in data**, in both themes, open to mods, with settings for speed and caps, and old saves carried over.
6. The screen's model (`UiPanelModel`): tree, limits, next choice, what changed and why; the PC draws it. Level-ups are told once and quietly.
7. Proof: seven bots, one a path, play 30 days; compare power, variety and pace; publish the curves and fix the outliers.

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
Push work in progress to `claude/cloud-sk-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_SK.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must look at; then a dated log); touch only that file there and pull with rebase before each push. Read `docs/cloud/INBOX_SK.md` at the start and at least every 30 minutes. Report failures and skipped checks as they are. Mark a part READY only with its gates green on a fresh merge.
