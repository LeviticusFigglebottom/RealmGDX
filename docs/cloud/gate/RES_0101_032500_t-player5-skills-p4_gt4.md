# Result 0101_032500_t-player5-skills-p4_gt4 (part, 03:28 UTC, 2 to come)
- branch: claude/cloud-t-as-player-p4; run on 7250ded8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_sk_finesse on 7250ded8: 10 of 12. The night and all that follows it are green now (FIN6, FIN5, FIN7 to FIN11; FIN7 and FIN8 were red on f5452c6c): the "Go on" card was the cause.** Left: FIN3, interact beside the saddled Bramble does not mount him (before the night; FIN9 rides her later the same day), and FIN4, an old red that wants FIN3's ride. The run with REALM_TEST_AS_BEFORE=1 is next.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_sk_finesse | - | RED (exit 1) | 594 | 5.1 | 0 | - | 7250ded8 |

test_sk_finesse, the failing lines:
```
FAIL FIN3 mounted with the interact key, forward and sprint held: the metres ridden raise riding (riding:ride)  [saddled=true mounted=false ridden 0.0 -> 0.0 m, top 0.00 m/s, xp 449.00 -> 449.00]
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
SK FINESSE: 10/12 passed
```

To come: test_sk_acts, test_sk_finesse (as before)
