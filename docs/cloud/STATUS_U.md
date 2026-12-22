# STATUS U (cloud lead U: roads that live, rumours, the map)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| all (merge of 1-6) | `claude/cloud-u-all` | `5ed819da` (on `cloud-z-all` `160c803b`) | gates green on the merge; measured ride running | U suites on the merge: road_life_model 37/37, wayside_model 30/30, rumours_model 24/24, rumours_journey 12/12, wayside_journey 25/25 (after a test fix, below), road_life_journey 23/23; neighbours wild_director 35/35, valley_life_hook 5/5, wild_encounters_journey 22/22; 0 SCRIPT ERROR. data_tools 76/76, overhaul OK, datalint 0, input strict 0, save_audit OK, theme_lint 0 T01 (12970 = baseline), l10n strict 0/0, raw_rng 0, config_reach 0 errors, fork_drift fresh. No Makefile (no `make lint`) | `chronicle/` unchanged by U (the base's own chronicle change came from z-all). Photo lists: `docs/cloud/u/TRAFFIC.md`, `WAYSIDE.md`, `RUMOURS.md` (llvmpipe / NOT GPU-verified: no frames taken). Look specs for parties, scenes and animals in TRAFFIC.md and WAYSIDE.md |
| 1 traffic | `claude/cloud-u-traffic` | `baa42fba` | done | model 37/37, journey 23/23 | 13 kinds of party; `road_life_view.gd` draws with the shared rig factory and CreatureCrowd. Knob `travel.traffic_density` is a data value (schema knob needs `knob_ids.h`: request in TRAFFIC.md) |
| 2+3 wayside, animals | `claude/cloud-u-wayside` | `d5d3c475` | done | model 30/30, journey 25/25 | knobs `travel.wayside_life`, `travel.wildlife` are data values (schema request in WAYSIDE.md); `game/ai/wildlife_herds.gd` +4 public functions |
| 4+5 rumours, map | `claude/cloud-u-rumours` | `d2f03574` | done | model 24/24, journey 12/12 | `living_valley.gd` 3 lines (map pins fed with the region off too, plus the map-knowledge marks); `valley_talk.gd` 2 lines. The PC draws the fog, roads by class, mark states and filters from `MapKnowledge.snapshot`; which screen (MapScreen or the Atlas overlay) is a UI-lane call |
| 6 measured ride | `claude/cloud-u-ride` | `ff866019` | harness done; full ride on the merge running | judge 12/12 planted faults; base fails as expected | - |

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
- **2026-12-22 ~05:40 UTC:** All three parts done and merged on `claude/cloud-u-all` with the newer z-all
  (`160c803b`, which carries a `chronicle/` change of its own). Toolchain rebuilt on the merge. Merge conflicts were
  only side-by-side registrations (`valley_session.gd`, `valley_life.gd`, `SAVES.md`, the CI list, `registries.json`).
  On the merge, `test_wayside_journey` first failed 21/25. The cause: the merged valley's frames are slower, so the sky
  clock passed 20:00 during the test's walk, and the scene it picked ended its two-hour spell before the player got
  there. The test now walks once more, to the nearest scene, when that happens: 25/25. A scene can still change in view
  at a spell's edge; that is listed in WAYSIDE.md's limits. Full measured ride started.
