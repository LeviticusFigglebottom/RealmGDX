# Result 1222_170355_creatures
- branch: claude/prod-creatures-2 @ 85b04ad6fa403478130466d47c64949be3e41204; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME
- your REQ_1222_175103_creatures (e0dce361) is queued

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_wild_monsters | PASS | 18 | direct |
| test_vault_warden_body | PASS | 6 | direct |
| test_creatures | PASS 911/911 | 105 | direct |
| data_tools | **FAIL 68/74** | 932 | 6 gates, below |

```
raw_rng_lint check + determinism_lint tests   ERROR R01 game/rig/figure/tools/bench_crowd.gd: 1 global RNG uses, baseline 0; use RealmRng
op_lint check                                 85 worker entries, 3821 functions reached, 105 open operators in 61 of them -> FAIL ("give the value a type before computing with it")
save_audit tests + mapping                    UNMAPPED game/rig/figure/tools/face_dump.gd::_run (line 115), UNMAPPED game/world/region/tools/region_tour.gd::_live_loop (line 247),
                                              STALE row (line 454) game/rig/figure/tools/head_stage.gd
world_grammar tests                           test_plan_is_deterministic_and_matches_golden (golden plan differs)
```
- none of these are in creature code: bench_crowd.gd / face_dump.gd are rig tools, op_lint is the new worker-typing gate, world_grammar and region_tour are worldgen's. They come with the line this branch merged; the lead's trial-stage3 core run will show which are already red there.
- SCRIPT ERROR: 0; engine orphans: none reported

## Restored (GT, 20:20 UTC): the earlier answer below was overwritten by GT's commit ad2436eef by mistake (GT did not see that GT2-GT4 had taken this request). It is put back here as it was:

### Result 1222_170355_creatures (final)
- branch: claude/prod-creatures-2 @ 85b04ad6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside
- **Nothing red is the lane's own.** The base trial/s4b 998b5c49 (merged here in e371c4b6) fails the same checks; they were run on it too.

| suite | verdict | seconds |
|---|---|---|
| test_creatures | PASS | 118 |
| test_wild_monsters | PASS | 18 |
| test_vault_warden_body | PASS | 6 |
| data_tools | **FAIL, 6 gates, all inherited** | 672 |

| data_tools gate | what | trial/s4b 998b5c49 | trial-stage3 4822f529 |
|---|---|---|---|
| op_lint check | 105 open operators in 61 functions that worker threads reach, list below | the same 61 | no such tool yet |
| raw_rng_lint check, determinism_lint tests | `R01 game/rig/figure/tools/bench_crowd.gd: 1 global RNG uses, baseline 0` | the same | green |
| save_audit tests, mapping | UNMAPPED `game/rig/figure/tools/face_dump.gd::_run`, `game/world/region/tools/region_tour.gd::_live_loop`; STALE row `head_stage.gd` | the same 3 | the same 3 |
| world_grammar tests | `test_plan_is_deterministic_and_matches_golden`: the golden plan is stale | the same | the same |

- SCRIPT ERROR 0; no orphans or leaks reported.
- For the lead: op_lint is the gate against the engine's operator race. The typed line (a15658ca) was clean for its own tree; what the batch merged beside it is not typed. The functions, with the number of open operators each:
```
ai/ai_data.gd::load_doc: 1, was 0
core/data_root.gd::_with_country: 1, was 0
core/journey_knobs.gd::overrides_of: 4, was 0
dialogue/bark_director.gd::_init: 1, was 0
dialogue/dialogue_service.gd::_init: 2, was 0
dialogue/text_grammar.gd::shared: 1, was 0
magic/m9_alchemy_forge.gd::register_slot: 1, was 0
magic/valley_m9_spell_bridge.gd::ensure_slot: 1, was 0
people/deed_judge.gd::_flip_class: 1, was 0
people/deed_judge.gd::row: 1, was 0
people/people_data.gd::data: 1, was 0
people/people_data.gd::load_path: 2, was 0
people/people_enums.gd::pole: 2, was 0
people/people_sim.gd::_apply_sched: 1, was 0
people/people_sim.gd::_guard_intent: 2, was 0
people/people_sim.gd::_is_crime_event: 1, was 0
people/people_sim.gd::_is_guard: 1, was 0
people/people_sim.gd::_needs_and_mood: 1, was 0
people/people_sim.gd::_schedule_intent: 2, was 0
people/people_sim.gd::_sort_apply: 3, was 0
people/people_sim.gd::_tell_intent: 2, was 0
people/person_store.gd::knob: 1, was 0
people/valley_people.gd::build: 2, was 0
progression/rank_privileges.gd::knob: 2, was 0
quests/dynamic/quest_world_facts.gd::_norm: 1, was 0
scenes/valley/valley_deeds.gd::chronicle_tick: 2, was 0
scenes/valley/valley_deeds.gd::ensure: 2, was 0
scenes/valley/valley_deeds.gd::update_town_pressure: 3, was 0
themes/theme_data.gd::load_json: 2, was 0
ui/kit/our_world_names.gd::ensure: 2, was 0
ui/models/spell_composer_model.gd::commit: 1, was 0
ui/strings/ui_strings.gd::format_template_checked: 1, was 0
world/fauna/region_fauna.gd::mix_at: 1, was 0
world/fauna/region_fauna_view.gd::setup:lambda: 1, was 0
world/foliage/biome_flora_forms.gd::_graves: 2, was 0
world/foliage/biome_flora_forms.gd::_palm: 5, was 0
world/foliage/biome_flora_forms.gd::_tree_fern: 4, was 0
world/grammar/cottage_grammar.gd::plan_for: 2, was 0
world/grammar/voxel_overworld.gd::_scatter_flora:lambda: 2, was 0
world/grammar/voxel_overworld.gd::_start_far_rows:lambda: 1, was 0
world/grammar/voxel_overworld.gd::setup_page: 1, was 0
world/grammar/voxel_overworld.gd::tree_material: 2, was 0
world/look_knobs.gd::of_design: 1, was 0
world/pois/setpieces/poi_setpiece_grammar.gd::_symbols: 1, was 0
world/pois/setpieces/poi_setpiece_grammar.gd::grow: 1, was 0
world/pois/setpieces/poi_style.gd::group_hexes: 1, was 0
world/region/region_design.gd::design_heights: 1, was 0
world/region/region_design.gd::water_at: 1, was 0
world/region/region_pager.gd::_block_task: 5, was 0
world/region/region_pager.gd::_flora: 1, was 0
world/region/region_pager.gd::_ground_meshes: 1, was 0
world/region/region_pager.gd::_quad_task: 5, was 0
world/region/region_pager.gd::_roadside: 1, was 0
world/region/region_pager.gd::far_ground_arrays: 3, was 0
world/roadside/region_roadside.gd::build_block: 2, was 0
world/roadside/roadside_props.gd::_init: 1, was 0
world/settlement/settlement_reasons.gd::hour_of: 1, was 0
world/water/water_flow.gd::at: 1, was 0
world/water/water_flow.gd::beach_at: 1, was 0
world/water/water_surface.gd::mesh: 2, was 0
world/water/water_surface.gd::mesh:lambda: 3, was 0
```
