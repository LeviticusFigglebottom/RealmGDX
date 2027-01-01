# Result 0101_032500_t-player5-skills-p4_gt4 (part, 03:38 UTC, 3 to come)
- branch: claude/cloud-t-as-player-p4; run on 7250ded8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

**test_sk_finesse on 7250ded8: 10 of 12. The night and all that follows it are green now (FIN6, FIN5, FIN7 to FIN11; FIN7 and FIN8 were red on f5452c6c): the "Go on" card was the cause.** Left: FIN3, interact beside the saddled Bramble does not mount him (before the night; FIN9 rides her later the same day), and FIN4, an old red that wants FIN3's ride. The run with REALM_TEST_AS_BEFORE=1 is next.

**test_sk_acts on 7250ded8: still 2 of 10.** ACT1 and ACT7 are the old reds; ACT2 and all after it follow from a night that does not come. Not the "Go on" card this time (test_sk_finesse sleeps on the same sha): at 21:00 at the bar the words are "Ask for a bed for the night", interact brings no card, and from then on a TALK is open and holds the keys. Who speaks there I find out with a copy of the suite that prints it; it runs next.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_sk_finesse | - | RED (exit 1) | 594 | 5.1 | 0 | - | 7250ded8 |
| test_sk_acts | - | RED (exit 1) | 599 | 5.0 | 0 | - | 7250ded8 |

test_sk_finesse, the failing lines:
```
FAIL FIN3 mounted with the interact key, forward and sprint held: the metres ridden raise riding (riding:ride)  [saddled=true mounted=false ridden 0.0 -> 0.0 m, top 0.00 m/s, xp 449.00 -> 449.00]
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
SK FINESSE: 10/12 passed
```

test_sk_acts, the failing lines:
```
FAIL ACT1 planted fault: without the perks the shove, the steal key, the cast key without a staff, the forge's card and the wall are as they always were  [bout true bare true shove {  } steal { "open": true, "tried": 1, "why": [""], "odds": 0.62324756675962 } blade true tide true will 74.0 -> 74.0 forge true ["make", "buy", "order:open", "mend:open", "works_tool", "mode:standard", "mode:deep", "leave"] wall 0.00]
FAIL ACT2 a night at the Flagon, and the card's buttons choose the acts  [rested false pressed ["unarmed_1a", "unarmed_2a", "athletics_1b", "athletics_2b", "smithing_1a", "smithing_2a", "roguery_1a", "roguery_2a", "mysteries_1b", "mysteries_2b"] missed ["unarmed_1a ([])", "unarmed_2a ([])", "athletics_1b ([])", "athletics_2b ([])", "smithing_1a ([])", "smithing_2a ([])", "roguery_1a ([])", "roguery_2a ([])", "mysteries_1b ([])", "mysteries_2b ([])"] his []]
FAIL ACT3 the shove key with bare hands: dirt in Ser Aldric's eyes, and he begins no blow while he blinks  [{  }, blows begun 0, ground turf, stamina from 100]
FAIL ACT4 crouched behind a resident their purse is never felt going, and the town's record has the deed  [", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""] } coin 143 -> 143, seen by []]
FAIL ACT5 the cast key with the sword in his hand lays Tide's touch, for Will  [will 74.0 -> 74.0 {  }]
FAIL ACT6 the forge's card breaks up the spare blade for its iron  [rows [] iron 0 -> 0]
FAIL ACT7 forward and the jump key at a 1.4 m wall: he is on top of it (at its foot before)  [-1.50 m from the top, before 0.00; pulled up 0]
FAIL ACT8 saved and loaded, the acts are still his: the shove key throws again  [{  }]
SK acts: 2/10 passed
```

To come: test_sk_finesse (as before), test_sk_acts (as before), test_sk_acts (probe)
