# STATUS U (cloud lead U: roads that live, rumours, the map)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| base | `claude/cloud-u-base` | `50c4306f` (on `cloud-z-all` `80a2a866`) | plan pushed (`docs/cloud/u/PLAN.md`) | toolchain OK; baseline data_tools 76/76, overhaul OK | - |
| 1 traffic | `claude/cloud-u-traffic` | `c7b5c1ad` | WIP (model, provider `roadlife`, model test, New Journey test) | not yet | - |
| 2+3 wayside, animals | `claude/cloud-u-wayside` | `a54adc46` | WIP (model, provider `wayside`, model test; journey test WIP) | not yet | - |
| 4+5 rumours, map | `claude/cloud-u-rumours` | `6b88d4ea` | WIP (RumourMill, RumourBook, MapKnowledge, provider `rumours`; journey test WIP) | not yet | - |
| 6 measured ride | `claude/cloud-u-base` | - | prototype: headless valley about 17 ms/frame with 3 lanes on 4 cores; the six valley roads total 1.2 km, so a 20 km ride is repeated out-and-back legs | - | - |

## Log

- **2026-12-22 ~02:05 UTC:** Session start (scheduled run). No earlier STATUS_U. Base `origin/claude/cloud-z-all`
  (`80a2a866`) per INBOX_U. Linux toolchain bootstrap running. Plan: reach audit, then parallel worktrees for
  traffic (1), wayside life + animals (2, 3), rumours + map (4, 5); the measured ride (6) on the merge.
- **2026-12-22 ~02:20 UTC:** Toolchain bootstrap OK (Godot 4.8-beta5, three .so). Baseline on base: data_tools
  76/76, overhaul_checks OK (road_vignettes PASS: 28 vignettes over 1004 m, longest bare stretch 52 m). The three
  parts started in parallel worktrees.
- **2026-12-22 ~02:40 UTC:** The container restarted mid-run. All three part branches had already pushed WIP commits;
  no work lost. Agents resumed.
