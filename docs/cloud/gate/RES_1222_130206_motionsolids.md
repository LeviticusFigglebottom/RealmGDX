# Result 1222_130206_motionsolids
- branch: claude/fix-prop-solids @ 8f4b437906eb70d74affca718043ef6ca0422981; base 7e1c3003 (cloud-z-all merge before b65a252e); Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3-4 jobs on 4 cores; answered by GT3

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_m_battle_live | PASS  | 124 | direct (not a row in run_godot_headless_ci.ps1) |
| test_m_warband_live | 39/40 under load, 40/40 on the rerun: timing only, no verdict | 79 | direct; see below |
| test_walk_round_live | PASS  | 119 | row |
| test_life_companions | PASS  | 238 | row |
| data_tools | PASS 76/76 | 800 | mod_lint fixture now matches (93597c24) |

- war band FOLLOW/HOLD, battle FIGHT and companions LC4 (red at 5fa4af11) are green here.
- test_m_warband_live TWENTY "the band's tick stays within a frame's share (< 8 ms headless)" is the only red line, and it is timing. Band tick with 20 members, same machine, side by side:
  - branch 8f4b4379: 8.52 ms (4 jobs), 8.88 ms (3 jobs), 5.82 ms (2 jobs: PASS 40/40)
  - base 7e1c3003: 4.32 ms (3 jobs), 4.80 ms (2 jobs): PASS 40/40 both
  So the branch's band tick is about 1.2x to 2x the base's under the same load (the going-round of tents/houses on the walk-without-physics path is the likely cost). Worth a number on the PC.
- SCRIPT ERROR: 0 in every suite; orphans: none reported
