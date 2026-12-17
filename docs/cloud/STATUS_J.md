# Cloud J status (Dec 17 afternoon, while the lead was paused)

Branch: `claude/project-thread-4vobnw`, on integration `292dada3`. Nothing was pushed to main, integration, a lane
or `claude/cloud-hub`. No visual changes, so nothing needs a look on the PC.

## Commits on this branch (merge in this order)

1. `15c926de` integration checks fix. Merge first.
   - datalint R101 skipped `world/region_rules.json` `$.biomes`, which holds the region planner's tunables
     (auto_count, min_share, ...), not biome ids. Biome ids in `data/biomes` and `world/region_country.json` are still
     checked. Two new R101 cases.
   - `docs/SAVES.md` row for `game/tools/perf/draw_call_report.gd` (`none:tooling`).
   - On GitHub: datalint, data_tools and overhaul_checks all green on this commit (integration `292dada3` fails
     datalint with 13 x R101 and data_tools on the unmapped draw-call report).
   - Local: datalint on `data` 0 errors; datalint tests 126/126; save_audit tests 47 passed, 1 skipped; `--check` OK.
2. `7c78c47a` HamletPeople name rules.
   - `game/people/hamlet_people.gd` `_expand`: a rule may be a single string (docs/CULTURES.md "Grammar"), read as one
     option of weight 1. Before, such a rule raised "assign String to Array" and the name came out wrong.
   - New test `game/people/tests/test_hamlet_people_names.gd` (was 3/8 before the fix, 8/8 after). It is not in a CI
     table yet.
   - Neighbours run headless, 0 script errors: test_ws3_hamlet_talk_live, test_ws3_talk, test_talk_face_hamlet,
     test_wave7_hamlet_stations.
   - Cloud F's SettlementPeople workaround for this bug can go once this lands.

## For the perf lane (not pushed: lanes are not mine to push)

`claude/prod-perf` (`4e13b6f0`) fails data_tools: save_audit UNMAPPED
`voxel_overworld.gd::_start_terrain_write`. Add this row to `docs/SAVES.md` after the `voxel_terrain_field.gd` row,
on the perf lane only (on integration it would be a STALE row):

| `game/world/grammar/voxel_overworld.gd` | `none:cache` | - | P1 perf: finished valley terrain meshes (`user://cache/voxel_terrain_<key>.bin`, zstd), keyed by the field's source key, the mesher script and the engine version; written on a worker and renamed into place, rebuilt when missing |

Tested on a perf-lane worktree: save_audit 47 passed, 1 skipped; `--check` OK.

## Lane and cloud branch checks (GitHub, at the time of writing)

- Green: prod-first-look, prod-people, prod-weapons, prod-combat-anim, prod-combat-feel, prod-scenes, prod-creatures.
- prod-perf: data_tools only (row above).
- Cloud C/D/F branches (c-integ-fix, c-theme, c-packs, c-verify, c-region, d-country, d-sitecost, d-shape,
  f-settlements) fail mostly on the same two integration issues; they clear once `15c926de` is in and they merge it.
  D and F branches also have an UNMAPPED `game/tools/perf/visual_digest_probe.gd::_run` and a stale FORK_DRIFT.md
  summary: D's to fix.

## Looked at, left for a design call

B1 audit, L-CONSEQUENCE: "a NoticeFeed / map marker for the captain kill". The obvious hook (map
`kill_bandit_captain` to `SiteCleared` in `valley_session.gd` next to BuildingBurned/CaravanLost/Rebuilt) does nothing:
`event.SiteCleared` is `urgency: background` in `data/surfacing/channels.json`, and NoticeFeed drops background
entries. Making it surface needs either SiteCleared at `next_visit` (also changes boss, fauna and road clears) or a new
entry for the captain kill. That is the lead's or L-CONSEQUENCE's call, so I left it.
