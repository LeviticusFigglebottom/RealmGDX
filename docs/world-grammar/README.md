# Roadside plan for the valley (generated)

Made by `tools/world_grammar/plan_vignettes.py` from `data/world/roadside_vignettes.json` and the roads in
`game/scenes/valley/valley_landscape_builder.gd`. Regenerate with the commands in `tools/world_grammar/README.md`;
the tests fail when these files are stale.

- `valley_plan_seed1.json`: the golden plan for seed 1. The GDScript grammar must place the same types on the same
  roads at the same `s` and side for seed 1.
- `valley_layout_seed1.json`: the same plan plus existing landmarks, in the `--layout` format of
  `tools/overhaul_checks/road_vignettes.py` (PR #30).
- `rng_golden.json`: RealmRng test vectors (`draw_u64` hex, `draw_f01`, `pick_weighted`, `hash_string`), for a
  GDScript test of `game/core/rng.gd` and for checking the Python mirror.
- `valley_plan_seed1.png`: the plan on a map. Squares are new scenes coloured by register, rings are existing
  landmarks, numbers are catalogue numbers.

![plan](valley_plan_seed1.png)
