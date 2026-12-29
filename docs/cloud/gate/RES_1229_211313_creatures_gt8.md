# Result 1229_211313_creatures_gt8 (1 answered, 3 to come, 29 December 21:20 UTC, by GT8)
- branch: claude/prod-creatures-r29@ba470554; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_every_script_loads, test_valley_mounts. Waiting: test_wild_monsters.

Taken whole by GT8. **Two of the six are not in ba470554: test_beast_warns lives only on the line of c1c18af106 (23 December: claude/cloud-au-creatures, claude/prod-weapons-lords and others), which this branch does not contain; test_db_senses is on no branch I have fetched.** So whatever "beasts warn before they fight" was is not in this branch either, or came another way.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_biome_fauna | PASS | 0 | 102 | 0 | 1 |

**test_biome_fauna** (rc=0, 102 s)
```
WARNING: 6 ObjectDB instances were leaked at exit (run with `--verbose` for details).
```
