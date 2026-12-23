# Result 1223_051948_dungeons (part, 11:01 UTC, by GT5; 1 parts ended, 17 to come)
- taken by GT5, 10:10 UTC
- branch: claude/prod-bow-probe @ 49da8971; run_db_bots, setting=old_blood; Linux headless, no GPU, up to 2 other jobs beside; SCRIPT ERROR 0; BOT_ROW lines 18
- Not a pass or fail run. All BOT_ROW lines stand whole in `RES_1223_051948_dungeons_rows.md` (GT5 may write only RES_ files, so not in gate/rows/). A part is cut at 100 minutes. The kinds go in groups of two or three instead of six: a process of six was killed for memory in 1223_051932.

| part | exit | seconds | what |
|---|---|---|---|
| steady_1 | 0 | 872 | steady hold,den,delve, seeds 21,22 barrow,beast_nest,catacomb; 18 rows |

```
steady_1: BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_1: BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_1: BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_1: BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_1: BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_1: BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
steady_1: BOT_SUMMARY {"steady":{"boss_slain":12,"bosses":18,"cleared":12,"deaths":35,"minutes":49.9,"runs":18,"skipped":2,"supplies":151,"untold_deaths":0}}
```
