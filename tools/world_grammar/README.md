# World grammar: roadside vignette planner

Reference implementation of `docs/VOXEL_WORLD_OVERHAUL_SPEC.md` section 5 (world grammar outside towns), in
Python, so the GDScript world grammar (`game/world/grammar/world_grammar.gd`, not written yet) has a known-good
answer to match.

| File | What it is |
|---|---|
| `../../data/world/roadside_vignettes.json` | The 27-type catalogue (footprint, register, builder refs, hooks, AI type, zone weights, needs) and the placement numbers. Game code does not read it yet; the GDScript grammar should. |
| `realm_rng.py` | Bit-exact mirror of `RealmRng.draw_u64`, `draw_f01`, `draw_chance`, `pick_weighted(_index)` and `hash_string` from `game/core/rng.gd`. |
| `valley.json` | Valley inputs the builder source does not state: settlement circle, landmark to type map, keep-clear circles, zone boxes. |
| `plan_vignettes.py` | Reads roads, river and landmarks from `valley_landscape_builder.gd`, runs the spec's `place_along_road` and gap post-pass, checks rules 1, 2, 4 and 5, writes the plan, a layout for PR #30's checker, and a map. |
| `tests/` | RNG reference vectors, catalogue shape, determinism, golden plan, rules on 8 seeds. |

```
python3 tools/world_grammar/plan_vignettes.py check --seed 1
python3 tools/world_grammar/plan_vignettes.py plan --seed 1 --out docs/world-grammar/valley_plan_seed1.json \
    --layout docs/world-grammar/valley_layout_seed1.json --png docs/world-grammar/valley_plan_seed1.png
python3 tools/world_grammar/plan_vignettes.py golden --out docs/world-grammar/rng_golden.json
python3 -m pytest -q tools/world_grammar/tests
```

## How the walk works (spec 5.2, with the choices the spec leaves open)

- Roads are walked in id order (sorted), so a type placed on an earlier road blocks a repeat on a later one.
- `entity_id` is `RealmRng.hash_string(road_id)`, `stream` is `STREAM_WG_POI`, `key` is the slot index.
  Draw `n = 0` is the step, `n = 1` the side, `n = 2 + retry` the type pick, as in the spec sketch.
- The walk starts 6 m after the road leaves the settlement circle. A slot past the road end is not placed.
- Weights: the type's weight for the zone at the road point, set to 0 when its need is not met (`junction`,
  `water`, `near_bridge`, or a crossing type, which the crossing pass places instead). Dark types are 0 when the
  window already has one, within 200 m of a settlement edge, or with dark places off. A register the 600 m window
  still lacks (regal, serious) gets its weights multiplied by 3 (inferred).
- Spacing floor: a slot is skipped when it would sit closer than 25 m (near a settlement) or 45 m (open country)
  along any road to a site already counted there, the low ends of the spec's target spacing.
- Fit: inside the world, outside settlements, rivers, other roads, keep-clear circles, 12 m from landmarks, 3 m
  from other vignettes. Slope and height are not checked here; the GDScript `fits_terrain` must add them.
- Gap post-pass: gaps are measured from where the road leaves the settlement to its end, counting existing
  landmarks within 25 m. A gap over 75 m gets a filler (`key = 1000 + k`), first by weighted pick, then milestone
  or well, both still under the 150 m repeat rule.

Rule 3 (no bare 50 m cells) is not covered: it needs the flora and ground cover pass.

## Findings on the current valley

- `sunken_barrow` is dark and sits 83 m from Belorgard's edge; rule 4 keeps new dark scenes 200 m clear.
  Reported as a warning, since it is an existing landmark.
- Every valley road is within 300 m of Belorgard, so the spec's near-settlement spacing (25-45 m) applies to the
  whole valley. The planner keeps a floor of 25 m near settlements and 45 m in open country between any two sites
  counted on a road. PR #30's `road_vignettes.py` as opened uses `min_gap_m` 45 and a 20 m corridor everywhere, so
  it fails this plan on short gaps only; with a near-settlement floor of 25 m and the spec's 25 m corridor it
  passes 6 of 6 roads (patch in the PR description).
- The existing `stone_bridge` and `fishing_jetty` are 2 m apart along the west road (a warning; the checker merges
  sites within 10 m).
- The valley has 1 km of road outside the village, so the plan places about 20 scenes per seed. Over 600 m the
  register window only fully applies on longer roads in the wider world.
