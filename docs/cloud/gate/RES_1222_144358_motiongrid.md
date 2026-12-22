# Result 1222_144358_motiongrid
- branch: claude/fix-prop-solids @ 1418de3a78cbfc29252c68f69d1cf8ee39afcde2; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3 jobs on 4 cores; answered by GT3

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_m_warband_live | 39/40 in the job, 40/40 twice after: timing only, no verdict | 85 | direct; see below |
| test_m_battle_live | PASS 29/29 | 95 | direct |
| test_walk_round_live | PASS 14/14 | 94 | row |
| test_ws5b_watch_pursuit | PASS 14 checks, 0 failed | 64 | row |
| test_valley_life | PASS 17/17 | 118 | row |
| test_wild_monsters | PASS 12/12 | 9 | direct |

- test_m_warband_live TWENTY "< 8 ms headless": 8.51 ms in the job (3 jobs on 4 cores). Then branch and base 7e1c3003 back to back, same load (load average 3.2-4.9):
  - 1418de3a: 7.66 ms, 5.34 ms (PASS both)
  - base 7e1c3003: 7.98 ms, 4.22 ms (PASS both)
  So on this box the band tick swings 4-9 ms with load, on the base too; the grid lookup is not measurably slower or faster here. The 8 ms bar is load-flaky on a shared 4-core machine: judge it on the PC.
- SCRIPT ERROR: 0 in every suite; orphans: none reported.
