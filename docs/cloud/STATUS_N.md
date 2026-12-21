# STATUS N: livelihoods, home and family (B6, B8 parts)

Base: `origin/claude/trial-stage3` (`c416fbbc`). Linux headless only; any render is `llvmpipe / NOT GPU-verified`.

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| reach audit | `claude/cloud-n-reach` | - | starting | - | - |
| 1 land (farm, livestock, hunt, fish, mine) | `claude/cloud-n-land` | - | starting | - | - |
| 2 needs (off/light/full) | `claude/cloud-n-needs` | - | starting | - | - |
| 3 home (build on own land, furnish, business) | `claude/cloud-n-home` | - | starting | - | - |
| 4 family, pets, tavern games | `claude/cloud-n-family` | - | starting | - | - |
| 5 water and saddle (rowboat, swim, sailing, mounted rules) | `claude/cloud-n-water` | - | starting | - | - |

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
