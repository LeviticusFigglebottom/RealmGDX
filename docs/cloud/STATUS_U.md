# STATUS U (cloud lead U: roads that live, rumours, the map)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| base | `claude/cloud-u-base` | `50c4306f` (on `cloud-z-all` `80a2a866`) | plan pushed (`docs/cloud/u/PLAN.md`) | toolchain OK; baseline data_tools 76/76, overhaul OK | - |
| 1 traffic | `claude/cloud-u-traffic` | `c7b5c1ad` | WIP (model, provider `roadlife`, model test, New Journey test) | not yet | - |
| 2+3 wayside, animals | `claude/cloud-u-wayside` | `a54adc46` | WIP (model, provider `wayside`, model test; journey test WIP) | not yet | - |
| 4+5 rumours, map | `claude/cloud-u-rumours` | `6b88d4ea` | WIP (RumourMill, RumourBook, MapKnowledge, provider `rumours`; journey test WIP) | not yet | - |
| 6 measured ride | `claude/cloud-u-ride` | `6c3b9088` | harness done; waits for the parts' merge | judge 10/10 planted faults; base old_empire 20 km: FAIL as expected (road 10.9/km of 4 kinds, wayside 0/km, animals 5.1 herds/km, Y encounters 1.4/km, longest empty 241 m, frame mean 16 ms p95 29 ms headless llvmpipe / NOT GPU-verified); live dead-road fault caught | - |

## Log

- **2026-12-22 ~02:05 UTC:** Session start (scheduled run). No earlier STATUS_U. Base `origin/claude/cloud-z-all`
  (`80a2a866`) per INBOX_U. Linux toolchain bootstrap running. Plan: reach audit, then parallel worktrees for
  traffic (1), wayside life + animals (2, 3), rumours + map (4, 5); the measured ride (6) on the merge.
- **2026-12-22 ~02:20 UTC:** Toolchain bootstrap OK (Godot 4.8-beta5, three .so). Baseline on base: data_tools
  76/76, overhaul_checks OK (road_vignettes PASS: 28 vignettes over 1004 m, longest bare stretch 52 m). The three
  parts started in parallel worktrees.
- **2026-12-22 ~02:40 UTC:** The container restarted mid-run. All three part branches had already pushed WIP commits;
  no work lost. Agents resumed.
- **2026-12-22 ~03:30 UTC:** Measured ride pushed (`claude/cloud-u-ride`). The "before" number for the owner's empty
  road (old_empire, seed 11, 20 km of the valley's six roads, 06:00 to about 00:30): 17.5 things met per km, of which
  10.9 road parties of only four kinds (traveller 75, hunter 54, cart 52, pilgrim 38), 0 life beside the road, 5.1
  herds or flocks, 1.4 of Y's encounters per km. INBOX_U's creative-liberty note was passed on to the traffic and
  wayside parts.
