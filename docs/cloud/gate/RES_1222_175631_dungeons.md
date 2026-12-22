# Result 1222_175631_dungeons (part, 18:14 UTC, by GT3)
- branch: claude/prod-burnt @ 9063fb34; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside

| suite | verdict | seconds |
|---|---|---|
| test_overhaul_p4_valley_world | **FAIL 10/11: P4-06** | 195 |
| test_valley_site_dungeon_mount | PASS | 335 |
| test_p5_rank_manor_scene | PASS | 159 |
| test_fire_course | PASS 4/4 | 395 |
| data_tools | **FAIL: 6 gates red, 70 pass**; op_lint and save_audit are green here | 653 |
| test_save_wakes_clear | **3/5: WC1, WC3 red**; suspected load, will be repeated alone | about 500 |

```
[FAIL] [P4-06] ... mesh_surfaces=81 multimeshes=16 ... trees=3793 cover=8839 undergrowth=776 cells50=100 bare=0 least=7
```
- P4-06: the numbers are those of trial/s4b ff4df982 (RES_1222_170854_dungeons.md): the test wants 8000 trees, 3793 stand. Inherited, not this lane's.
- data_tools, this lane's: fork_drift doc check, `docs/FORK_DRIFT.md: summary block is STALE; run --write-doc docs/FORK_DRIFT.md` (1862 files listed, 1872 now).
- data_tools, red on trial/s4b too: raw_rng_lint check and determinism_lint tests (bench_crowd.gd), world_grammar golden, audio_bus_lint check and tests (test_audio_buses.gd:82).
- test_save_wakes_clear: the reds follow a 60 s wall-clock limit that this loaded box overran, so this is no verdict yet:
```
ValleyWorld arrival: the ground at (105.38, 1.65, 626.75) did not come in 60 s; Actor1001 goes to the nearest live ground
ValleyWorld arrival: Actor1001 set down at (105.38, 12.80, 252.00) after 60.0 s (not where it was bound)
[FAIL] [WC1] laid anew: the hero wakes 374.9 m from where he stood, 107.9 m from a street's middle, 0.00 m over the ground, touching []
[FAIL] [WC3] with its record nobody is moved: hero 374.75 m, horse 0.00 m
```
- running: test_spell_burns_house. Waiting behind 180853_dungeons: the remaining ten.

## Note by GT, 18:12 UTC (kept)
Superseded: REQ_1222_180853_dungeons is claude/prod-burnt on the newer b2ff1c09. GT meant to run the union of both lists there; answer in RES_1222_180853_dungeons.md.
