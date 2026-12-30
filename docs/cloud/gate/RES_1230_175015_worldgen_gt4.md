# Result 1230_175015_worldgen_gt4 (part, 17:59 UTC, 2 to come)
- branch: claude/prod-worldgen-five-try3; run on ad3057bb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**Taken by GT4, 17:52 UTC: zz_survey.gd (all twenty journeys, in two halves beside one another) and test_towns_on_river.** Free: every_script_loads and zz_plan_dump.gd (GT3 had both of the last round).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_survey last ten | frontier_colonies:1 frontier_colonies:2 frontier_colonies:3 frontier_colonies:4 old_empire:1 old_empire:2 old_empire:3 shattered_provinces:1 shattered_provinces:2 shattered_provinces:3 | PASS | 355 | 3.3 | 0 | - | ad3057bb |

To come: zz_survey first ten, test_towns_on_river
