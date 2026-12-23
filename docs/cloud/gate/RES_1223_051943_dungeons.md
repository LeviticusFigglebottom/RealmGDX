# Result 1223_051943_dungeons (part, 9 to come, 10:52 UTC, by GT8)
- branch: claude/prod-bow-probe@49da8971; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| delve_hold+dragon_roost | 0 | 891 | 0 | 0 |

All 12 rows whole: `RES_1223_051943_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**delve_hold+dragon_roost** (rc=0, 891 s)
```
BOT_FAULT {"class":"unfair","kind":"delve_hold","site_id":"bot_delve_hold_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
BOT_SUMMARY {"steady":{"boss_slain":9,"bosses":12,"cleared":9,"deaths":18,"minutes":61.5,"runs":12,"skipped":1,"supplies":101,"untold_deaths":0}}
12 rows
```


