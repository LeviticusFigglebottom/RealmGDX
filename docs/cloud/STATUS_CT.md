# STATUS CT: cities that work (buildings with a purpose, staff and something to do)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| core: catalogue, model, provider `townlife`, save `town_life` | `claude/cloud-ct-work` | `efb91125` | WIP | model test 19/19; town_lint 0 findings (C01-C13, 14 pytest); journey test in progress | - |
| kinds batch 3: courthouse, gaol, barracks, guard tower, gatehouse, town hall, warehouse, wharf, shipyard | `claude/cloud-ct-kinds3` | `dcc02a5b` | merged into work | lint 0; own test 202 PASS | - |
| kinds batch 1 (trade, craft, inn, alchemist's bench) | `claude/cloud-ct-kinds1` | - | subagent running | - | - |
| kinds batch 2 (temple, care, learning, leisure, homes) | `claude/cloud-ct-kinds2` | - | subagent running | - | - |
| bank and money changer | `claude/cloud-ct-bank` | - | subagent running | - | - |
| arena | `claude/cloud-ct-arena` | - | subagent running | - | - |
| rhythm and towns by size | `claude/cloud-ct-rhythm` | - | subagent running | - | - |
| own a business | `claude/cloud-ct-own` | - | subagent running | - | - |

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
