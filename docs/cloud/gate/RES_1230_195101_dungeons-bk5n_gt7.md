# RES 1230_195101_dungeons-bk5n_gt7
- **FINAL**, GT7, 2026-12-30 20:24 UTC. claude/prod-dungeons-r29-z. **Taken by GT7, 19:53 UTC: the dodger's fight with ten seeds on f777cb9e0 and on 373f2e84e.** The table comes below; the zeros of the next lines say nothing.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**The dodger loses 6 of 11 on f777cb9e0 and 11 of 11 on 373f2e84e.** (Ten seeds were asked for, eleven were run; without the last it is 6 of 10 and 10 of 10.) Only the seed of the bot's own draw (`duels.seed`) differs; a parry fight goes before the first, as in the test, and seed 7 gives the test's own numbers on f777cb9e0 (76 s, dead). All eleven of a sha one after another in one process. Scratch copy only, nothing pushed.

| sha | seed | | s | king's health left | phase | his health | blows of the king dodged | hits by the king | parried |
|---|---|---|---|---|---|---|---|---|---|
| f777cb9e0 | 7 (the test's own) | dead | 76 | 21% | 2 | 0% | 7 | 2 | 0 |
| f777cb9e0 | 1 | won | 92 | 0% | 2 | 12% | 7 | 0 | 0 |
| f777cb9e0 | 2 | won | 112 | 0% | 2 | 0% | 7 | 1 | 0 |
| f777cb9e0 | 3 | won | 100 | 0% | 2 | 5% | 10 | 0 | 0 |
| f777cb9e0 | 4 | dead | 90 | 4% | 2 | 0% | 7 | 1 | 0 |
| f777cb9e0 | 5 | won | 80 | 0% | 2 | 33% | 7 | 0 | 0 |
| f777cb9e0 | 6 | dead | 122 | 6% | 2 | 0% | 8 | 0 | 0 |
| f777cb9e0 | 8 | dead | 72 | 19% | 2 | 0% | 7 | 0 | 0 |
| f777cb9e0 | 9 | dead | 86 | 16% | 2 | 0% | 8 | 1 | 0 |
| f777cb9e0 | 10 | dead | 85 | 4% | 2 | 0% | 7 | 1 | 0 |
| f777cb9e0 | 11 | won | 91 | 0% | 2 | 1% | 8 | 1 | 0 |

| sha | seed | | s | king's health left | phase | his health | blows of the king dodged | hits by the king | parried |
|---|---|---|---|---|---|---|---|---|---|
| 373f2e84e | 7 (the test's own) | dead | 132 | 28% | 2 | 0% | 7 | 0 | 0 |
| 373f2e84e | 1 | dead | 143 | 31% | 2 | 0% | 8 | 0 | 1 |
| 373f2e84e | 2 | dead | 92 | 30% | 2 | 0% | 6 | 1 | 0 |
| 373f2e84e | 3 | dead | 105 | 12% | 2 | 0% | 7 | 0 | 0 |
| 373f2e84e | 4 | dead | 82 | 19% | 2 | 0% | 7 | 0 | 0 |
| 373f2e84e | 5 | dead | 109 | 4% | 2 | 0% | 6 | 1 | 0 |
| 373f2e84e | 6 | dead | 187 | 30% | 2 | 0% | 7 | 0 | 0 |
| 373f2e84e | 8 | dead | 116 | 19% | 2 | 0% | 8 | 0 | 0 |
| 373f2e84e | 9 | dead | 104 | 22% | 2 | 0% | 8 | 0 | 0 |
| 373f2e84e | 10 | dead | 134 | 20% | 2 | 0% | 6 | 1 | 0 |
| 373f2e84e | 11 | dead | 105 | 34% | 1 | 0% | 7 | 0 | 0 |

- He used all 5 of his kit in every one of the 22 fights.
- **It is the skeletons who kill him, not the king.** Three of the fights on 373f2e84e again with every blow and its loss by name (the outcomes are the same as in the table):

    | seed | life lost to the king | life lost to skeletons | what the skeletons' blows came to |
    |---|---|---|---|
    | 7 (132 s) | 0 | 250.3 | dodged 49, blocked 33, parried 26, hit 23, guard broken 21, missed 2, downed 1 |
    | 6 (187 s) | 0 | 250.1 | dodged 106, parried 61, hit 25, blocked 24, guard broken 10, missed 2, downed 1 |
    | 8 (116 s) | 0 | 250.3 | dodged 50, hit 26, parried 20, blocked 19, guard broken 13, missed 2 |

    And on f777cb9e0:

    | seed | life lost to the king | life lost to skeletons | what the skeletons' blows came to |
    |---|---|---|---|
    | 7 (76 s) | 59.9 | 190.3 | dodged 41, hit 21, parried 15, blocked 9, missed 2, guard broken 1, downed 1 |
    | 6 (122 s) | 0 | 249.9 | dodged 69, hit 28, parried 27, blocked 11, guard broken 8, missed 2, downed 1 |
    | 8 (72 s) | 0 | 249.9 | dodged 38, hit 30, parried 5, blocked 4, guard broken 4, missed 2, downed 1 |

    His full life is 100, so with the kit he loses two and a half lives; in five of the six fights all of it goes to them, and they strike at him about once a second. On 373f2e84e he takes more of their blows on his guard, and it breaks more often (10 to 21 times against 1 to 8). It would explain BF1 as well (the king's blows weigh nothing and the stranger falls all the same); that fight I have not read out. Not looked into: how many skeletons there are at a time, and what in b1495e93d made them deadlier than on b7c48b20f0.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
