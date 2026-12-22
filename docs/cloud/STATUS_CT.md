# STATUS CT: cities that work (buildings with a purpose, staff and something to do)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| town life: 37 kinds, arena, bank, brew, own, rhythm, sizes, Belorgard's seven, the city walk | `claude/cloud-ct-work` (on the tip of `cloud-z-all` 7e1c3003, with u-all, overhaul-integration, s-interiors) | `ec5d7207` | WIP (city walk being re-run) | Godot: model 19, kinds1 367, kinds2 528, kinds3 202, sizes 50, bank 94, arena 56, own 50, own_card 17, brew_live 8, **journey 19/19 driven as a player** (buttons from Title, keys through `Input.parse_input_event`, QA's run, card clicks); data CI 78 gates pass, 4 fail: datalint (510 U201), dungeon_blueprints B01, mod_lint spec cover (19 files) all inherited from `cloud-s-interiors` (fail on its own tip), input_lint fixed here; theme_lint, save_audit, l10n, input_lint --strict-raw, fork_drift clean | `docs/cloud/ct/PHOTOS.md`: Belorgard's seven business spots, times and the look wanted |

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
- 12:30 UTC: INBOX 04:30 ET orders read (AUDIT1_ORDERS.md). Journeys now driven as QA drives (`game/tests/townlife/
  town_drive.gd`); the Flagon fallback that called `action_rest_tavern` is gone (the inn's bed is used by its card).
  First-hour budget (item 7): the rhythm's bells stay silent until the player has first used a business; town life
  shows nothing else unasked (a business speaks only when walked to and E is pressed). Merged `cloud-z-all` tip
  7e1c3003 (it now tracks `.uid` files: ours committed too). No walked city exists (region on, seed 11: three
  hamlets): the 30-kind walk lays a planned city's records into the live valley through `town_life_extra_towns`
  (scaffolding, named in the test); a siege there through `town_life_crises`.
