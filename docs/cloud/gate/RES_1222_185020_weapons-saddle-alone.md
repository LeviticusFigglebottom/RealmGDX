# Result 1222_185020_weapons-saddle-alone
- branch: claude/prod-weapons-saddle-alone @ 4a7786551e97fa76023fe8d500f5a266383271b7; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_ride_pose | PASS 37/37 | 5 | |
| test_saddle_fight | PASS, no leak at exit | 22 | direct; the 19-instance leak of 4581162b is gone |
| test_valley_saddle | PASS 45/45 | 274 | |
| test_save_released_formats | PASS | 64 | |
| test_valley_mounts | 99/100: PERF only | 229 | ridden 151.6 us vs < 100 on a loaded box: number, not a verdict |
| data_tools | **FAIL 68/76** | 551 | the shared-line gates of the 18:00 prod-weapons line, below |

```
audio_bus_lint (x2)        game/audio/tests/test_audio_buses.gd:82  set_bus_send takes no audio lock ... -> audio_bus_lint: FAIL, 1
op_lint                    105 open operators in 61 worker functions
raw_rng_lint / determinism R01 game/rig/figure/tools/bench_crowd.gd (global RNG)
save_audit (x2)            UNMAPPED entry point: game/tools/combat_anim/saddle_dump.gd::_run (line 11, write, unknown) (+ the shared rows)
world_grammar              golden plan differs
```
All of them are fixed on claude/prod-weapons ff18795d except saddle_dump.gd's SAVES.md row (RES_1222_183539_weapons): merging that line clears the rest.
- SCRIPT ERROR: 0; engine orphans: none reported
