# STATUS CT: cities that work (buildings with a purpose, staff and something to do)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| all parts merged: 37 kinds, arena, bank, brew, own, rhythm, sizes | `claude/cloud-ct-work` | `f99a8bcf` | WIP (journey test being finished) | town_lint 37 kinds 0 findings (C01-C13, floor 30 in data CI); model 19/19, kinds1 367, kinds2 528, kinds3 202, sizes 49, bank 94, arena 56, own 50, own_card 17: all pass; theme_lint, save_audit, l10n, input_lint, fork_drift clean; datalint: 510 U201 inherited from `cloud-s-interiors` (dungeon blueprints, clean on u-all and overhaul-integration) | Belorgard's seven business spots (section below, once the journey is green) |
| kinds batch 1 (14), 2 (10), 3 (9); bank+changer (2); arena (1); +general shop | `claude/cloud-ct-kinds1/2/3`, `-bank`, `-arena` | merged | done | as above | - |
| rhythm and sizes; own a business | `claude/cloud-ct-rhythm`, `-own` | merged | done | as above | - |

## Log

### 2026-12-22
- 07:30 UTC: session started (no earlier STATUS_CT). Base `claude/cloud-ct-work` = `origin/claude/cloud-u-all` with
  `cloud-z-all`, `overhaul-integration` and `cloud-s-interiors` merged (all clean, no conflicts). Linux toolchain
  bootstrap running. Reach audit of the town's buildings under way (`docs/cloud/ct/REACH.md`).
- 08:40 UTC: skeleton pushed (`docs/cloud/ct/TOWN_LIFE.md` is the contract): one data file per kind under
  `data/themes/fantasy/towns/kinds/`, pure `TownModel`, provider `townlife` in `ValleyLife`, per-slot PLYR `town_life`.
  New RNG streams `STREAM_TWN_LIFE/ACT/ARENA` 0x1001-0x1003 (row in docs/SIM_CONTRACT.md). New data CI gate (26)
  town_life. Six subagents on kinds, bank, arena, rhythm, ownership. `chronicle/` unchanged. Linux toolchain OK.
- 09:00 UTC: kinds batch 3 merged (9 kinds). Its notes, taken: deed names must be the game's (`Theft`, not `theft`):
  lint rule C13 added in Python and GDScript; town records carry no Chronicle facts yet (coast/river) - next.
- 10:40 UTC: all six subagent parts merged into `claude/cloud-ct-work`. 37 kinds of business in data; core fixes
  from their reports: the inn's bed goes through the one rest path with a lease; "today" from the Chronicle's tick
  (the AI clock's day did not advance across a sleep headless); rarity draws mixed per kind (neighbouring settlement
  ids drew close numbers on the raw RealmRng entity: worth a look by whoever owns `RealmRng`); a building goes first
  to the kind it was built for; region towns now take the world's facts (water, coast, walls, war) through
  `TownSizes`. Found and NOT fixed (other lanes): `datalint` 510 U201 errors on `origin/claude/cloud-s-interiors`
  dungeon blueprint props (lane S).
