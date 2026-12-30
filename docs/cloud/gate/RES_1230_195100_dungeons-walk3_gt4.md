# Result 1230_195100_dungeons-walk3_gt4 (part, 20:10 UTC, 1 to come)
- branch: claude/prod-dungeons-r29-z; run on 373f2e84; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**GT4 has both walks on 373f2e84e9; both are below ground and past the first riddle (20:04 UTC, still going).** On seed 1, as the tool types it:

- The barrow stands now: "site_11 made_bearers_fire_1" among twelve mouths; Marta tells of the Lamplit Howe, "a good walk south-east along the road to Ithenholt".
- The road: 1555 and 1560 m, by keys (one step helped in 137), in by the mouth and down.
- **pz0 bearers_fires: solved true in both,** the riddle that stopped both walks on e92107fb2a.

The PLAY_ lines and PLAY_ROW come whole when each walk ends. Run with --fixed-fps 60, as the tool's own head says.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| walk with the fight | --fixed-fps 60 --place=bearers_fire | PASS | 1102 | 6.1 | 0 | 3 | 373f2e84 |

To come: walk whole
