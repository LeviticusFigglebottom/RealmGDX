# Cloud session DG: the player's hand in the ground: digging, building, a homestead that becomes a hamlet

Binding by `docs/GAME_PLAN.md` section 8 row 9 (the owner's answer) and laid out in `docs/GAPS.md` G-1 and G-2. Spec ledger rows A01, G104, G149, P131, A03; it belongs to the slice.
The bar: "Whimsical, but never cartoony. Serious and dark fantasy in some places, beautiful and regal in others." Every row of this brief must be reachable from New Journey with the player's own keys, hold under save and load, cost no hitch, and be worth doing.

## Work, in this order
1. **What is there** (`docs/cloud/dg/REACH.md`, short): `game/gather/dig_mine.gd`, `game/world/land_plan`, the quarry card in `game/scenes/valley/n/valley_land.gd`, VOXD deltas in `docs/SIM_CONTRACT.md`, the field and its remeshing, how a cottage burns. Say what can be used as it stands.
2. **Digging.** A held pick or spade takes ground away stroke by stroke, at a pace of hardness and tool, with its own swing, dust and sound; goods drop by what was dug; ore shows as a seam and can be followed. The hole stays after save, load and a day away, and people, beasts, water and shots treat it as ground. No collapse in the first version. Remeshing on workers only, never a hitch. Saves stay small: measure ten thousand cells.
3. **Where one may not.** Buildings, roads, graves and other people's land are protected, or it is a deed with a witness and a price. Nobody can dig himself or others into a place without a way out; the story's sites cannot be destroyed.
4. **Ways it matters:** out of a cell, under a palisade in a siege, a cave-in cleared in a dungeon, a ditch that keeps a fire or a flood away, a grave, a cellar with something in it. At least four of them live.
5. **Building.** By plan, not by free blocks: wall bay, door bay, roof span, hearth, fence, through the same builders as the towns, so that a player's house meets `STYLE_RULES`; plus one simple block of earth, wood or stone to fill a hole or bar a passage. Shown before it is set, paid in goods, taken down again with part of the goods back.
6. **Homestead to hamlet.** Three buildings and a hearth make a place with a name; settlers come if it is safe, fed and near a road; it is taxed, raided, helped and remembered like any other. Lane N has the bought house and PR the settling peoples: agree with them in `INBOX_N.md` and `INBOX_PR.md` before you write a second system beside theirs.
7. **A bot plays it** from New Journey with keys: digs out ore and sells it, digs a way out of the gaol, builds a hut, sleeps in it, comes back after a season.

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
Push work in progress to `claude/cloud-dg-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_DG.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must look at; then a dated log); touch only the files there that this brief gives you, and pull before each push. Read `docs/cloud/INBOX_DG.md` at the start and at least every 30 minutes. READY means: on `claude/one`'s newest commit, gates named, the not-proved named. Merges go to Z (feeder `claude/cloud-z-one`).
