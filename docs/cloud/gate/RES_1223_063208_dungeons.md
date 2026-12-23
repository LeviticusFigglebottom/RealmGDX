# Result 1223_063208_dungeons (part, 5 to come, by GT6)
- branch: claude/prod-looker @ c99b5ec2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **1 pass, 0 red, 5 to come**; SCRIPT ERROR lines: 0; leaks at exit: none

Not pass or fail. All BOT_ROW lines stand whole in `RES_1223_063208_dungeons_rows.md`. A part is cut at 100 minutes; the rows it has are handed in.
The quick first run is done, no SCRIPT ERROR: its rows are in. The four parts follow.

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| run_db_bots -- --mode=full --kinds=mine,barrow --sizes=den,hold --skills=looker,steady --setting=wayfarer --seeds=21 | pass | 98 | 0 |

run_db_bots -- --mode=full --kinds=mine,barrow --sizes=den,hold --skills=looker,steady --setting=wayfarer --seeds=21: 8 rows, PLAY_IDLE lines 0
```
BOT_SUMMARY {"looker":{"boss_slain":4,"bosses":4,"cleared":4,"deaths":2,"minutes":9.9,"runs":4,"skipped":0,"supplies":20,"untold_deaths":0},"steady":{"boss_slain":4,"bosses":4,"cleared":4,"deaths":0,"minutes":7.2,"runs":4,"skipped":0,"supplies":17,"untold_deaths":0}}
```

---

## Carried on by the new GT6 session, 2026-12-23 10:00 UTC
- branch: claude/prod-looker @ c99b5ec2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 0 red, 5 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|


