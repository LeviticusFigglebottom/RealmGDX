# Cloud session AU: sound and music: a world one could walk with closed eyes

Slice row 15. The bar: "Whimsical, but never cartoony. Serious and dark fantasy in some places, beautiful and regal in others." And "the game feels alive but not overwhelming": silence is part of it.

## Work, in this order
1. **What a player hears today** (`docs/cloud/au/HEARD.md`): start with `docs/AUDIO_COVERAGE.md`, `game/audio`, SoundBank and the buses. From New Journey through a day, a night, the inn, the forge, the barrow, the Vault, the ride, a fight, a siege, rain and storm, each biome: which sound plays, from what file, how loud, how often, and where there is nothing. A gauge that logs every sound a real session plays, with place and time.
2. **Places:** each biome its own bed by hour, season and weather; water, wind in the trees, birds that stop when something hunts; a town that wakes, works, trades and sleeps; inside and outside; caves and halls with their own echo; the dungeon kinds told apart by ear.
3. **People and events:** steps by ground and by weight, doors, tools in the rhythm of the hands that use them, crowds by number, bells for hours, alarm, wedding, death and siege; horns of a host heard before it is seen. A blow is heard as what it struck.
4. **Music:** motifs by people, by place and by what is happening (home, road, dread, council, war, a death), changing at bar lines, long pauses between; never two at once; a tavern's music comes from its players. Written as data (score and instruments), rendered by our own tools, the same for the same seed.
5. **Mix:** speech first, danger second; how many voices at once; ducking; no clipping, no clicks, no loop anybody can hear; near and far; the settings' sliders and captions for what matters to those who do not hear it.
6. **Cost:** measured memory and time per frame; nothing loaded on the main thread at a door.

## Hard limits
- Only sound made by us: synthesised by scripts in the repository, or derived from files already in it whose licence note allows it. **Download nothing and accept no terms.** If something can only be had from outside, write it in STATUS_AU.md under "The owner decides".
- The files in the owner's held folders, which `public_lint` names as not judged, and the 71 sounds put aside for the owner's decision stay untouched: not changed, moved, replaced or copied. If a place needs one of them, make a new one beside it and say so.
- You cannot hear. For each group give the lead a two-minute listening sheet: a rendered `.wav` or `.ogg` (outside the shipped data) with a list of what is to be heard at which second, and spectrum, loudness and peak as numbers. Never call a sound good; call it measured.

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
Push work in progress to `claude/cloud-au-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_AU.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must hear or look at; then a dated log); touch only the files there that this brief gives you, and pull before each push. Read `docs/cloud/INBOX_AU.md` at the start and at least every 30 minutes. READY means: on `claude/one`'s newest commit, gates named, the not-proved named. Merges go to Z (feeder `claude/cloud-z-one`).
