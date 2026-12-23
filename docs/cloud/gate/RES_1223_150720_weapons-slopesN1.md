# Result 1223_150720_weapons-slopesN1 (part, 2 to come, 15:18 UTC, by GT8)
- branch: claude/prod-slopes-keep@dc2e9abb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_another_ground | 0 | 469 | 0 | 1 |
| test_every_script_loads | 0 | 258 | 0 | 0 |
| test_kept_ground | 137 | 366 | 0 | 0 |

**test_another_ground** (rc=0, 469 s)
```
SUMMARY PASS
```

**test_every_script_loads** (rc=0, 258 s)
```
```

**test_kept_ground** (rc=137, 366 s)
```
(tail)
ok   opened after a new one: the hero where he stood, on the ground ([-50.75, 6.822, 135.75], was [-50.75, 6.822, 135.75])
ok   opened after a new one: his horse ([-49.25, 12.5, 136.25], was [-49.25, 12.5, 136.25])
ok   opened after a new one: the three things he laid down, on the ground []
ok   and takes the number along to other scenes
ok   it saves
ok   a new journey after it: the ground of today again
ok   it has a save of its own
/home/user/gt8/g.sh: line 8: 11773 Killed                  timeout -k 10 $to /home/user/.cache/realmgdx-cloud/godot/godot --headless $EXTRA --path game --script res://$p "$@"
```


