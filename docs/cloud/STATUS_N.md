# STATUS N: livelihoods, home and family (B6, B8 parts)

Base: `origin/claude/trial-stage3` (`c416fbbc`). Linux headless only; any render is `llvmpipe / NOT GPU-verified`.

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| reach audit | `claude/cloud-n-reach` | - | in progress (subagent) | - | - |
| 1 land (farm, livestock, hunt, fish, mine) | `claude/cloud-n-land` | `f68b2893` | WIP pushed | - | - |
| 2 needs (off/light/full) | `claude/cloud-n-needs` | `4e3c5a30` | WIP pushed | - | - |
| 3 home (build on own land, furnish, business) | `claude/cloud-n-home` | `f9acb29c` | WIP pushed | - | - |
| 4 family, pets, tavern games | `claude/cloud-n-family` | `fe034cf8` | WIP pushed | - | - |
| 5 water and saddle (rowboat, swim, sailing, mounted rules) | `claude/cloud-n-water` | `43ec54b7` | WIP pushed | - | - |

Overlap note: lane X (B2) owns buying/inheriting a town house, rest and decoration. Part 3 here keeps to a homestead
built from plans on the player's own land outside town and reuses whatever X lands for property.

## Log

### 2026-12-21
- 20:50 UTC session start. No earlier STATUS_N. Branch base `origin/claude/trial-stage3` per INBOX_N.
  Toolchain bootstrap (`tools/ci/cloud_linux_toolchain.sh`) running.
- Survey: `game/livelihoods/` (farming_fishing, full_needs_disease, homestead_business, family_heir_pets,
  rowboat_sim, livelihoods_session), `game/depth/` (sailing_naval, mounted_combat), `game/gather/` (dig_mine,
  forage_hunt) are tested simulation reached by tests through `ValleySession.submit_sim_command` and by HUD panels;
  the walked valley has no station, person or place offering them yet (details to `docs/cloud/n/REACH.md`).
  Template for closing the gap: `ValleyMounts` (node built from `ValleyEconomyBinding.after_world_ready`, own
  interact pick, prompt, save section).
- 21:10 UTC toolchain OK (godot 4.8-beta5 linux, 3 .so built, import exit 0, native smoke OK). Five part agents
  started in separate worktrees (`claude/cloud-n-{land,needs,home,family,water}`), each writing
  `docs/cloud/n/reach/<part>.md` and an e2e test from New Journey under `game/scenes/valley/n/tests/`.
  Baseline `data_tools_ci.sh` and `overhaul_checks_ci.sh` running on the base to separate pre-existing failures.
- 21:35 UTC baseline on `c416fbbc`: `data_tools_ci.sh` 70/70, `overhaul_checks_ci.sh` OK (report-only). INBOX_N unchanged.
  All five parts have pushed work in progress (commits in the table).
