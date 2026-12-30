# Result 1230_134010_worldgen_gt9 (complete, by GT9)
- branch: claude/prod-country-b11-mend @ 5877ce1b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**POINTS 1 AND 2: ALL NINE GREEN on 5877ce1b9c.**

**Points 1 and 2, taken by GT9, 13:42 UTC: test_place_room, test_place_ground, test_every_script_loads, test_old_fences, test_no_lawn, test_post_rail, test_yard_animals, test_region_switch, test_quarter_edge_places.** Points 3 and 5 are free as far as this page knows.
- **Point 1, test_place_room: GREEN (863 s). The hillfort of seed 13 is right: 0 faults.** Met were **543 places of 86 kinds** in 40 countries (before, on 7d0542febb and d04094e8: 545 of 86); never met are toll_bridge and troll_bridge, as before. So two places fewer and no kind gone. Counted by kind with a copy of the test, both commits (7d0542febb, then yours):
  - **hillfort 10, then 9; fairy_ring 8, then 7; all other 84 kinds alike.** No kind has become rare by it.
  - The red place of seed 13, `hillfort:-526_-341`, was not raised: it is not laid any more. In its country a tor has moved with it (704, -385 to -367, -422).
  - Seed 3 has lost its fairy_ring (112, -762) without another place in its stead; whether that is meant is yours to say.
  - Seed 39's hillfort has moved by 31 m.
  - Rare before and after: kurgan, lighthouse and wreckers_light once each in the 40 countries, salt_pans twice.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_room | 5877ce1b | pass | 863 | 4.2 | 0 |
| test_place_ground | 5877ce1b | pass | 451 | 3.4 | 0 |
| test_every_script_loads | 5877ce1b | pass | 233 | 3.1 | 0 |
| test_old_fences | 5877ce1b | pass | 302 | 4.8 | 0 |
| test_no_lawn | 5877ce1b | pass | 109 | 3.2 | 0 |
| test_post_rail | 5877ce1b | pass | 155 | 4.0 | 0 |
| test_yard_animals | 5877ce1b | pass | 169 | 4.5 | 0 |
| test_region_switch | 5877ce1b | pass | 335 | 5.1 | 0 |
| test_quarter_edge_places | 5877ce1b | pass | 803 | 3.4 | 0 |

