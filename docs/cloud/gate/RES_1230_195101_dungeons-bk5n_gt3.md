# Result 1230_195101_dungeons-bk5n_gt3 (part, 4 to come, 20:08 UTC, by GT3)
- branch: claude/prod-dungeons-r29-z @ 373f2e84e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: SCRATCH_dodger_612b42da02.told1, SCRATCH_dodger_612b42da02.told2, SCRATCH_dodger_6655e0bec7.told1, SCRATCH_dodger_6655e0bec7.told2.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**The dodger beats the barrow king in 7 of 10 fights on f777cb9e0 (the first preview) and in 0 of 10 on 373f2e84e9.** So it is no bad luck of one seed: something between the two takes the fight away from him.

- **The king is not what kills him, his three rowers are.** On 373f2e84e9 he loses 215 to 253 life to them in every fight and 0 to 37 to the king, whose blows he dodges nearly all. They strike one after another, a blow every 0.6 to 1 s, 8 life each. On f777cb9e0 it is much the same (189 to 248 to them), but there the king dies first.
- **So it is a matter of time and of the king's life:** the fights last 84 s on the mean on f777cb9e0 and 120 s on 373f2e84e9, and when he falls the king still has 5 to 35 % left.
- **Whose change it is I do not know yet; two things changed at once.** The king (guard, going round the hero, 612b42da02 and c2a7f97d9d) and the bot himself (6edb44ee05 and 3cd6d29b78: how he reads a blow, that he keeps the breath of one roll and so strikes less, that he gives ground until he has room to drink). If it is the bot, the king is no harder for a player. The same ten seeds run on the commits between now.

The seed is `duels.seed` of data/dungeons/db/bots.json (7 is the test's own); the style is "dodge"; every fight in the same hall as the test's. Scratch copies of test_db_barrow_king.gd, nothing pushed, nothing left in the trees. With the parry's fight before it, as the test has it, seed 7 ends as here. Both shas ran with REALM_BOTS_VERBOSE=1, which names each blow.

| sha | seed | won or dead | seconds | king's health left | phase | the king's blows | life lost to the king | to his rowers (their blows that hurt / all) | to the ground |
|---|---|---|---|---|---|---|---|---|---|
| 373f2e84e9 | 7 (own) | dead | 132.1 | 28.1% | 3 | dodged: 7 | 0 | 253 (57 / 153) | 0 |
| 373f2e84e9 | 1 | dead | 142.7 | 30.9% | 3 | dodged: 8, parried: 1 | 0 | 250 (56 / 158) | 0 |
| 373f2e84e9 | 2 | dead | 91.5 | 30.2% | 3 | dodged: 6, hit: 1 | 15 | 237 (41 / 98) | 0 |
| 373f2e84e9 | 3 | dead | 104.7 | 12.2% | 3 | dodged: 7 | 0 | 252 (48 / 115) | 0 |
| 373f2e84e9 | 4 | dead | 82.1 | 19.4% | 3 | dodged: 7 | 0 | 252 (43 / 86) | 0 |
| 373f2e84e9 | 5 | dead | 108.7 | 4.5% | 3 | dodged: 6, hit: 1 | 20 | 230 (38 / 118) | 0 |
| 373f2e84e9 | 11 | dead | 104.7 | 34.5% | 2 | dodged: 7 | 0 | 253 (47 / 113) | 0 |
| 373f2e84e9 | 19 | dead | 110.6 | 28.1% | 3 | dodged: 6, hit: 2 | 37 | 215 (45 / 127) | 0 |
| 373f2e84e9 | 23 | dead | 122.8 | 21.3% | 3 | dodged: 7 | 0 | 253 (49 / 139) | 0 |
| 373f2e84e9 | 42 | dead | 195.5 | 32.2% | 3 | dodged: 7 | 0 | 251 (50 / 240) | 0 |
| f777cb9e0 | 7 (own) | dead | 75.8 | 21.0% | 3 | dodged: 7, hit: 2 | 60 | 189 (31 / 88) | 0 |
| f777cb9e0 | 1 | won | 91.7 | 0.0% | 3 | dodged: 7 | 0 | 238 (35 / 107) | 0 |
| f777cb9e0 | 2 | won | 111.7 | 0.0% | 3 | dodged: 7, hit: 1 | 15 | 234 (33 / 128) | 0 |
| f777cb9e0 | 3 | won | 99.8 | 0.0% | 3 | dodged: 10 | 0 | 248 (37 / 113) | 0 |
| f777cb9e0 | 4 | dead | 90.1 | 4.3% | 3 | dodged: 7, hit: 1 | 30 | 220 (32 / 104) | 0 |
| f777cb9e0 | 5 | won | 80.3 | 0.0% | 3 | dodged: 7 | 0 | 216 (30 / 89) | 0 |
| f777cb9e0 | 11 | won | 90.6 | 0.0% | 3 | dodged: 8, hit: 1 | 30 | 220 (35 / 105) | 0 |
| f777cb9e0 | 19 | won | 58.7 | 0.0% | 3 | dodged: 9 | 0 | 216 (30 / 60) | 0 |
| f777cb9e0 | 23 | won | 50.5 | 0.0% | 3 | dodged: 6, hit: 2 | 33 | 180 (24 / 52) | 0 |
| f777cb9e0 | 42 | dead | 87.6 | 17.2% | 3 | dodged: 8, hit: 1, downed: 1 | 49 | 202 (29 / 100) | 0 |

10 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| SCRATCH_dodger_373f2e84e9.part0 | PASS | 70 | 3.7 | 2 |
| SCRATCH_dodger_373f2e84e9.part1 | PASS | 75 | 3.7 | 2 |
| SCRATCH_dodger_373f2e84e9.part2 | PASS | 76 | 3.7 | 1 |
| SCRATCH_dodger_373f2e84e9.told0 | PASS | 67 | 3.7 | 2 |
| SCRATCH_dodger_373f2e84e9.told1 | PASS | 73 | 3.7 | 2 |
| SCRATCH_dodger_373f2e84e9.told2 | PASS | 80 | 3.7 | 2 |
| SCRATCH_dodger_f777cb9e0.part0 | PASS | 64 | 3.7 | 2 |
| SCRATCH_dodger_f777cb9e0.told0 | PASS | 64 | 3.7 | 2 |
| SCRATCH_dodger_f777cb9e0.told1 | PASS | 71 | 3.7 | 2 |
| SCRATCH_dodger_f777cb9e0.told2 | PASS | 85 | 3.7 | 2 |
