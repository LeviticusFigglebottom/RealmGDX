# Result 1224_023213_worldgen (final, 02:55 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 50d056878; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_great_water is not on claude/prod-worldgen-home 50d05687**; it runs on the water branch a289a286, in RES_1224_023229_worldgen.md.

**test_region_pages on 50d05687 (run because this commit is about it): the step is still 7.4 m, under 6 is allowed, and the test now says where: (-950, 864), in karst.** It is the same height as on 3229fadb, so the new end of the shoulders does not reach this spot. The new row is green: in the countries of seeds 2, 4 and 7 the steepest climbs are 4.7, 5.6 and 5.8 m, and the planted sheer end is found (8.6 m). The foot of the rise stands 92 m inside the bounds on average (172 m before), mean climb 107 m.

The second red row is Belorgard's shipped cache, which waits for the lead's bake at the join, as before.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_pages | **red** | 355 | 3.4 | 2 |

test_region_pages:
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (30121b6d81451869; shipped -; read this run: on false, off false, user:voxel_field_81b268aaae2051acd60cf524.bin and user:voxel_field_81b268aaae2051acd60cf524.bin)
FAIL the bounds are closed by a rise: at 0 of 352 places round them (148 more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands 92 m inside the bounds on average and up to 206 m; mean climb from the foot to the wall 107 m; steepest 2 m climbs 7.4 m at (-950.0, 864.0) in karst (a slope,
REGION PAGES: 2 FAILED
```
