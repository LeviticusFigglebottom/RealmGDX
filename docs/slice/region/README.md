# Lane c-region: the region plan for the 2 x 2 km Living Valley

Branch `claude/cloud-c-region` (from `claude/overhaul-integration` @ `3dd7b6eb`). Milestone B1.

## State

Step 1 of 4 pushed: the plan format (`PLAN_FORMAT.md`, version 1), the version constant, a skeleton planner that
makes a valid minimal plan (bounds, basin copy, river, design elevation, one biome, hub only), the validator.
Steps 2 to 4 (biome field, hamlets, roads and bridges, dungeon sites, PNG tool, tests, gates) follow on this branch.

## Files

- `docs/slice/region/PLAN_FORMAT.md`: the format. Later lanes build to it.
- `game/world/region/region_plan.gd`: `FORMAT`, `VERSION`, sampling functions, digest, JSON codec.
- `game/world/region/region_planner.gd`: `plan(inputs)`.
- `game/world/region/region_plan_inputs.gd`: `build(seed, settlements, focus_settlement_id, overrides)`.
- `game/world/region/region_plan_validator.gd`: `validate(plan, inputs, opts)`.
- `data/world/region_rules.json`: every tunable and every kind name the planner writes.
- `data/world/region_basin.json`: the Belorgard basin's control points and exits.
- `game/world/region/tests/test_region_plan.gd`: the test.
