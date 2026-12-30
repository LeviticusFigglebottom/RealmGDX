# Result 1230_110843_perf-arch-f_gt5 (final, 11:13 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-30 11:09 UTC
- branch: claude/prod-perf-archdiag-f @ 48793d78; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_live_play_fixes_b | **red** (exit 1) | 112 | 6.0 | 0 | 1 |

### test_live_play_fixes_b: failing lines
```
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=116, mesh_surfaces=133, multimeshes=18, structures=36, floating=0)
  [FAIL][ARCH] Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=116, mesh_surfaces=133, multimeshes=18, structures=36, floating=0)
```

**The ARCHPART lines are the same 125 nodes and 133 surfaces as on fa67e373; the list is in RES_1230_110841_perf-arch-e_gt5.md.** The only differences in the ARCH line: 18 MultiMeshes instead of 17, and so dc 116 instead of 115.
