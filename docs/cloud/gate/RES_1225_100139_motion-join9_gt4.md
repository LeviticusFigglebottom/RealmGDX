# Result 1225_100139_motion-join9_gt4 (final)
- branch: claude/prod-motion-ride; run on 43c53166; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**The ride joins cleanly as far as it ran here: every script loads.**

**mod_lint's own tests: 194 of 195, and the one red is batch 9's, not the ride's: red on c667554d1 too.** `test_spec_covers_every_open_data_file`: `themes/fantasy/hamlets/matters.json` (MQ's hamlets) is open to mods, but tools/mod_lint's spec names no registry for it. Cure, for MQ or Z: give it its line in the spec, or close the file there. The fixture this commit renewed is right (`gen_expected.py --check`: up to date), and both example packs lint clean with --strict. Run as tools/ci/data_tools_ci.sh does; 419 s on a full box.

**test_valley_mounts, 111 of 112: only the tick's cost, and it is no worse than without the ride:** 121.9 us ridden, 4.4 standing, 199.6 live average, with one journey beside it; batch 9 alone gave 124.0 this morning (e6a20152c, nothing beside it) and 123.5 on c9cbc260e. No row of the ride is red.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 182 | 3.0 | 0 | - | 43c53166 |
| test_valley_mounts | - | RED (exit 1) | 292 | 4.4 | 0 | 2829 | 43c53166 |

test_valley_mounts, the failing lines:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 121.9 us, idle 4.4 us, live average 199.6 us
SUMMARY 111/112
```

test_valley_mounts, the lines asked for:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 121.9 us, idle 4.4 us, live average 199.6 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 66 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
```
