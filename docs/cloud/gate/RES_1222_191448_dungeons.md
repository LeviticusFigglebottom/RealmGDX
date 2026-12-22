# Result 1222_191448_dungeons (first blow)
- branch: claude/prod-first-blow @ cb2d507e8d12639e8038cce867338a7be4cf078c; Godot 4.8-beta5 Linux headless
- freed_lambda_hammer.gd -- form=signal, 3 fresh processes: all exit 0, no crash
```
HAMMER 1 form=signal rc=0 1s :: HAMMER form=signal rounds=400 errors={  } still valid=0
HAMMER 2 form=signal rc=0 0s :: HAMMER form=signal rounds=400 errors={  } still valid=0
HAMMER 3 form=signal rc=0 1s :: HAMMER form=signal rounds=400 errors={  } still valid=0
```

## GT3 (19:23 UTC)
- (3) hammer on claude/prod-first-blow 6b9b65d6 (fresh process each; cb2d507e added the form):
```
run 1 exit 0: HAMMER form=signal rounds=400 errors={  } still valid=0 | SCRIPT ERROR 0 | slot_max lines 0
run 2 exit 0: HAMMER form=signal rounds=400 errors={  } still valid=0 | SCRIPT ERROR 0 | slot_max lines 0
run 3 exit 0: HAMMER form=signal rounds=400 errors={  } still valid=0 | SCRIPT ERROR 0 | slot_max lines 0
```
