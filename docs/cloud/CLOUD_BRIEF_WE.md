# Cloud session WE: weather that does something, and the small rows nobody had

`docs/GAPS.md` G-49, spec ledger rows A98, A17, A06, A120. Today weather draws and fogs the view, and nothing else reads it.
The bar: "Whimsical, but never cartoony. Serious and dark fantasy in some places, beautiful and regal in others." Every row of this brief must be reachable from New Journey with the player's own keys, hold under save and load, cost no hitch, and be worth doing.

## Work, in this order
1. **What reads the weather today** (`docs/cloud/we/REACH.md`, short), with file and line.
2. **Weather acts.** Rain damps fire and torches, wind carries fire from roof to roof and pushes arrows (seen by the player before he shoots); fog, rain and dark shorten the sight of guards, witnesses, foes and beasts alike; mud slows carts, horses and hosts on unpaved ways; snow closes a pass and the caravans go round or wait, with prices that follow; lightning may light a dry tree or a thatch, rarely. People and beasts answer: they go in, cover goods, call the children, light lamps; a market in a storm is thin. Always the same weather for the picture, the sound and the rule: one source.
3. **It must be readable and fair.** The player can tell it is coming (sky, birds, an old man's knee) and use it: a raid in fog, an arson that fails in rain, a siege broken by winter. Never a hidden penalty.
4. **Seasons in the hand:** what is sown, sold, worn, short and feasted changes; ice on still water bears a man but not a cart, and says so by its sound and look.
5. **Horses as goods** (A17): stealing one is a deed with an owner who looks for it; the player's own can be stolen and found again; saddlebags carry goods and are lost with the horse; breeds by people. Lane N has the horse, X the deeds: write to them first.
6. **Poaching** (A06): a kill on a lord's ground under his hunting law is a deed if seen or found out; a licence, a bribe, a hungry village as grounds.
7. **Skills follow the household** (A120): a smith's child smiths better, a fisher's rows better, and one hears it in their talk.
8. **A bot lives a stormy week and a winter month** from New Journey and tells what he noticed without reading code.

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
Push work in progress to `claude/cloud-we-<part>` at least every 20 minutes. Write `docs/cloud/STATUS_WE.md` on `claude/cloud-hub` (a "Now" table: part, branch, commit, state, gates, what the PC must look at; then a dated log); touch only the files there that this brief gives you, and pull before each push. Read `docs/cloud/INBOX_WE.md` at the start and at least every 30 minutes. READY means: on `claude/one`'s newest commit, gates named, the not-proved named. Merges go to Z (feeder `claude/cloud-z-one`).
