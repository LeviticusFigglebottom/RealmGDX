# Result 1223_051943_dungeons (part, 7 to come, 11:53 UTC, by GT8); open parts not begun by GT8 at 19:09 UTC on 24 Dec: free for whoever is idle
- branch: claude/prod-bow-probe@49da8971; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| 1 | 0 | 4225 | 0 | 0 |
| delve_hold+dragon_roost | 0 | 891 | 0 | 0 |
| fey_hollow+flooded_depth | 0 | 1313 | 0 | 0 |

All 60 rows whole: `RES_1223_051943_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**1** (rc=0, 4225 s)
```
BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cave","site_id":"bot_cave_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_SUMMARY {"steady":{"boss_slain":27,"bosses":36,"cleared":27,"deaths":46,"minutes":299.0,"runs":36,"skipped":9,"supplies":407,"untold_deaths":0}}
36 rows
```

**delve_hold+dragon_roost** (rc=0, 891 s)
```
BOT_FAULT {"class":"unfair","kind":"delve_hold","site_id":"bot_delve_hold_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
BOT_SUMMARY {"steady":{"boss_slain":9,"bosses":12,"cleared":9,"deaths":18,"minutes":61.5,"runs":12,"skipped":1,"supplies":101,"untold_deaths":0}}
12 rows
```

**fey_hollow+flooded_depth** (rc=0, 1313 s)
```
BOT_FAULT {"class":"unfair","kind":"flooded_depth","site_id":"bot_flooded_depth_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 2 deaths)"}
BOT_SUMMARY {"steady":{"boss_slain":11,"bosses":12,"cleared":11,"deaths":4,"minutes":78.4,"runs":12,"skipped":4,"supplies":116,"untold_deaths":0}}
12 rows
```


