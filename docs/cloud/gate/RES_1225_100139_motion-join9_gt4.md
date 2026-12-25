# Result 1225_100139_motion-join9_gt4 (part, 10:07 UTC, 1 to come)
- branch: claude/prod-motion-ride; run on 43c53166; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

Also taken: mod_lint's own tests (tools/mod_lint/tests, the fixture and the two example packs), as tools/ci/data_tools_ci.sh runs them. So far: `gen_expected.py --check` says expected.json is up to date.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 182 | 3.0 | 0 | - | 43c53166 |

To come: test_valley_mounts
