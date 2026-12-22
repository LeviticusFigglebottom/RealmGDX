# Result 1222_175631_dungeons (part, 18:07 UTC, by GT3)
- branch: claude/prod-burnt @ 9063fb34; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside

| suite | verdict | seconds |
|---|---|---|
| test_overhaul_p4_valley_world | **FAIL 10/11: P4-06** | 195 |
| test_valley_site_dungeon_mount | PASS | 335 |
| test_p5_rank_manor_scene | PASS | 159 |

```
[FAIL] [P4-06] ... mesh_surfaces=81 multimeshes=16 ... trees=3793 cover=8839 undergrowth=776 cells50=100 bare=0 least=7
```
- P4-06: the numbers are those of trial/s4b ff4df982 (RES_1222_170854_dungeons.md): the test wants 8000 trees, 3793 stand. Inherited, not this lane's.
- data_tools still runs; red so far: fork_drift doc check, `docs/FORK_DRIFT.md: summary block is STALE; run --write-doc docs/FORK_DRIFT.md` (1862 files listed, 1872 now). The other suites follow.
