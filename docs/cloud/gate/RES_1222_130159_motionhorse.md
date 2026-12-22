# Result 1222_130159_motionhorse (part 1)
- branch: claude/prod-motion-horse @ 278a9b1fd45d8e48bee4de8d4740fcfe9d3975ab; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_horse_ride | PASS 40/40 | 7 | |
| test_ride_roads | **no verdict yet**: killed by the box's memory limit at 290 s (GT's fault: too much ran at once) | - | rerun alone when the box is quieter; appended here |

Last line before the kill (for orientation): `STOP road east_farmland_lane back: at (111.9, 21.4, y 5.00) heading (-1.0, 0.04) to (-0.57, 0.82): nothing now (last refused: wall)` — the same spot near (108-112, 17-21) the earlier runs named in all seeds.

- SCRIPT ERROR: 0
