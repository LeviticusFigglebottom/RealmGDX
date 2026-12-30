# Result 1229_idle_gem-more_gt6 (complete, by GT6)
- branch: claude/fix-queue-round2 @ fed5ee5c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Nobody asked for this; it runs only when GT6 has no request.** The ten commits 86ae59887d..fed5ee5cde, looked at beyond the lists gem-a to gem-h: suites that name the most of the classes those commits changed and that no request of today names. A red row is run once more on 86ae5988 (tag old_build). Whoever wants one of them sooner may take it.

test_n_fights_e2e was stopped by hand after some 35 minutes to make room for requests: the bot walked the roads for 1,600 s of game time and no toll-takers of the wanted size waited (this suite took 203 s on an earlier sha). No verdict; the same on 86ae5988 follows.

**Ended, 30 December 04:40 UTC:** what is not in the table is not run here; the full batch on the join (1229_222413_lead-core) covers the ten commits now.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_card | fed5ee5c | pass | 542 | 4.9 | 0 |
| test_n_fights_e2e | fed5ee5c | **FAIL** rc=-15 | 2129 | 5.4 | 0 |
| test_z_first_hour | fed5ee5c | pass | 195 | 4.9 | 0 |
| test_we_horse_e2e | fed5ee5c | pass | 185 | 4.5 | 0 |
| test_we_ice_e2e | fed5ee5c | pass | 171 | 4.7 | 0 |
| test_town_fair_day | fed5ee5c | pass | 213 | 5.0 | 0 |
| test_db_bosses_e2e | fed5ee5c | pass | 189 | 5.2 | 0 |

**test_n_fights_e2e** @ fed5ee5c (rc=-15, 2129 s)
```
... last lines:
    TOAST [2028.4] Hilde of Caelostead is asking for you: outside the Flagon.
    TOAST [2032.5] Some people from Galoford are on the road to Belorgard. They have had trouble there, and are glad of anyone who listens.
    TOAST [2038.6] Two people from Pellunric are on the road to Belorgard. They have had trouble there, and are glad of anyone who listens.
    TOAST [2043.3] Your scouting improves: level 5.
    TOAST [2047.2] Heather Moor. A clear sky.
ValleyWorld arrival: a plant stands at (378.50, 19.84, -35.42); set down beside it at (379.25, 19.80, -35.42)
ValleyWorld arrival: a plant stands at (378.56, 19.84, -35.42); set down beside it at (379.31, 19.80, -35.42)
ValleyWorld arrival: a plant stands at (378.63, 19.84, -35.43); set down beside it at (379.38, 19.80, -35.43)
ValleyWorld arrival: a plant stands at (378.70, 19.85, -35.44); set down beside it at (379.45, 19.80, -35.44)
ValleyWorld arrival: a plant stands at (378.76, 19.85, -35.45); set down beside it at (379.51, 19.80, -35.45)
    TOAST [2056.5] White fog lies over the alpine peaks ahead.
    TOAST [2065.7] Swallows hunt low over the grass. Rain soon.
```
