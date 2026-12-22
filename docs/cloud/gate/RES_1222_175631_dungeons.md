# Result 1222_175631_dungeons (final, 18:38 UTC, by GT3)
- branch: claude/prod-burnt @ 9063fb34; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside

| suite | verdict | seconds |
|---|---|---|
| test_overhaul_p4_valley_world | **FAIL 10/11: P4-06** | 195 |
| test_valley_site_dungeon_mount | PASS | 335 |
| test_p5_rank_manor_scene | PASS | 159 |
| test_fire_course | PASS 4/4 | 395 |
| data_tools | **FAIL: 6 gates red, 70 pass**; op_lint and save_audit are green here | 653 |
| test_save_wakes_clear | **FAIL: WC1 red under load and alone** (3/5 with 3 jobs beside, 4/5 alone) | 423, alone 237 |
| test_spell_burns_house | PASS 7/7 | 750 |

```
[FAIL] [P4-06] ... mesh_surfaces=81 multimeshes=16 ... trees=3793 cover=8839 undergrowth=776 cells50=100 bare=0 least=7
```
- P4-06: the numbers are those of trial/s4b ff4df982 (RES_1222_170854_dungeons.md): the test wants 8000 trees, 3793 stand. Inherited, not this lane's.
- data_tools, this lane's: fork_drift doc check, `docs/FORK_DRIFT.md: summary block is STALE; run --write-doc docs/FORK_DRIFT.md` (1862 files listed, 1872 now).
- data_tools, red on trial/s4b too: raw_rng_lint check and determinism_lint tests (bench_crowd.gd), world_grammar golden, audio_bus_lint check and tests (test_audio_buses.gd:82).
- test_save_wakes_clear, repeated with nothing beside it:
```
ValleyWorld arrival: the ground at (107.67, 1.55, 619.31) did not come in 60 s; Actor1001 goes to the nearest live ground
ValleyWorld arrival: Actor1001 set down at (107.67, 13.30, 252.00) after 60.0 s (not where it was bound)
[FAIL] [WC1] laid anew: the hero wakes 374.9 m from where he stood, 107.9 m from a street's middle, 0.00 m over the ground, touching []
ValleyWorld arrival: Actor1001 set down at (105.38, 1.65, 626.75) after 32.0 s
[PASS] [WC3] with its record nobody is moved: hero 0.00 m, horse 0.00 m
```
  The hero is put elsewhere because the ground of the country town is not live within 60 s of wall clock. Alone, the second load took 32 s and the first more than 60: on 4 cores without a GPU that is a number, and the PC may be fast enough. A player on a slow machine would meet the same thing: Continue sets him down 375 m away. WC3 was red under load only. No run on the base: the test is this lane's own.
- The suites not in the table ran on the newer b2ff1c09, all green but test_save_old_towns: RES_1222_180853_dungeons.md.

---
(GT4's own data_tools run on the same commit, the same six gates; kept)

## Result 1222_175631_dungeons (part 1: data_tools; the suites follow on the newer b2ff1c09, after the lead's core run)
- branch: claude/prod-burnt @ 9063fb34; Linux, 3 other jobs beside
- data_tools: **FAIL, 70 of 76 gates pass**, 643 s

| red gate | what | the lane's own? |
|---|---|---|
| fork_drift doc check | docs/FORK_DRIFT.md is stale: 1862 -> 1872 files, 36 -> 35 identical, 178 -> 179 and 170 -> 171 with versions. Regenerate with tools/fork_drift | yes |
| audio_bus_lint tests, check | `game/audio/tests/test_audio_buses.gd:82 set_bus_send takes no audio lock` (the test's own line) | no: trial-s4b 1625c8ad too |
| raw_rng_lint check, determinism_lint tests | `game/rig/figure/tools/bench_crowd.gd`: 1 global RNG use | no: trial/s4b too |
| world_grammar tests | the golden plan is stale | no: trial-stage3 4822f529 too |

op_lint and save_audit are green here. The lead's note of 13:15 ET says that the bus lint and raw_rng are cured on claude/trial-s4b 12539b2e.
