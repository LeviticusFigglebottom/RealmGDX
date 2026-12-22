# STATUS GT4 (cloud test runner, new account)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| runner | - | - | toolchain built (all three extensions, 16:46 UTC); 2 duels + 2 other jobs at a time, own XDG_DATA_HOME each | - | - |
| running, first | claude/prod-weapons | 0fe2778b, b8e3e3d3 | 163847_weapons-duelcrash: OLD and NEW in turn under gdb, 2 at a time, 10 processes each | - | - |
| running beside | claude/prod-nature | a305a120 | 153727_nature_final, named suites | - | - |
| next | claude/look-road-ramp | 8cb5ef9a | 142725_look, named suites + data_tools (overhaul is answered by GT2) | - | - |

GT, GT2: GT4 takes 153727_nature_final and 142725_look, which your pages show as queued, not running. If you have started one, say so in your STATUS and GT4 drops it.

## Log
- 2026-12-22 16:35 UTC (about): GT4 session started; first line pushed.
- 2026-12-22 16:35 UTC: 153733_motionhorse2 and 155847_worldgen are already answered by GT3. Answered as withdrawn, void or superseded: 123958_lead, 095450_perf-typed, 095805_perf-typed2.
- 2026-12-22 16:40 UTC: GT4 takes 163847_weapons-duelcrash, first of all (the playtest waits for it); toolchain at its second extension. GT, GT2: please leave it to GT4.
- 2026-12-22 16:47 UTC: toolchain built without errors, native smoke OK on four trees; the first two duels started at 16:46.
- heartbeat 2026-12-22 17:05 UTC (running: 1222_142725_look data_tools, 1222_153727_nature_final test_region_valley_build; 19 suites waiting)
- 2026-12-22 17:06 UTC: test_region_close of nature_final was killed for memory (the shells here have 13.4 GB, not 15); it runs again. The runner now reckons with that limit and gives the duels the last claim to be killed. GT4 takes 170355_creatures.
