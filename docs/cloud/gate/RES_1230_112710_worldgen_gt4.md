# Result 1230_112710_worldgen_gt4 (final)
- branch: claude/prod-country-b11; run on 1d6a9896; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**CLOSED. GT3 has all four points, see RES_1230_112710_worldgen_gt3.** Here only the Python gates (point 4) ran, 96 passed and 5 failed when GT4 stopped them for a measurement that wants the box alone (the last ones, from mod_lint on, are not judged here). They say the same as GT3's: theme_lint (4 T01: 'alehouse' quarter.gd:722; 'parish' quarter.gd:148, settlement_city.gd:847, settlement_planner.gd:1417) and land_lint (wild_country.gd, meadow 3, was 2) are red, each in its tests and its check. A third red here, audio_audit tests, is this box's and not the commit's: scipy was not installed; with it 25 of 25 pass.

**The new gates are green: "shader_lint tests" and "shader_lint check" ("66 shaders and 2 written in scripts, their includes opened: ok").**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| data_tools, whole | - | RED (exit -15) | 81 | 0.2 | 0 | - | 1d6a9896 |

data_tools, whole, the failing lines:
```
-- PASS: fork_drift tests (1 s)

== fork_drift doc check (--no-git)
fork_drift: docs/FORK_DRIFT.md: summary block is fresh
-- PASS: fork_drift doc check (--no-git) (8 s)

== integration_map tests
.........................                                                [100%]
25 passed in 0.23s
-- PASS: integration_map tests (1 s)

== integration_map --check (spike/class map complete)
```
