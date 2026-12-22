# Result 1222_150138_weapons-saddle
- branch: claude/prod-weapons-saddle @ 4581162b44b251b6d0ef69372526a5ec2acf5fc6; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_ride_pose | PASS 37/37 | 7 | |
| test_saddle_fight | PASS 114 checks, **but leaks at exit** | 45 | direct (not a row in run_godot_headless_ci.ps1); see below |
| test_n_water_e2e | PASS 60/60 | 316 | |
| test_valley_mounts | PASS 100/100 | 175 | |

test_saddle_fight exit:
```
WARNING: 19 ObjectDB instances were leaked at exit (run with `--verbose` for details).
ERROR: 1 RID allocations of type 'N13RendererDummy15MaterialStorage13DummyMaterialE' were leaked at exit.
ERROR: 1 RID allocations of type 'N13RendererDummy15MaterialStorage11DummyShaderE' were leaked at exit.
ERROR: 2 RID allocations of type 'N13RendererDummy9DummyMeshE' were leaked at exit.
ERROR: 2 RID allocations of type 'N17RendererSceneCull8InstanceE' were leaked at exit.
```
Not on prod-weapons (test_saddle_fight there exits clean): something this branch adds (a mesh instance with its material, 2 of them) is not freed with the scene. The rule is 0 orphans.

- SCRIPT ERROR: 0
