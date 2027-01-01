# Result 0101_023000_t-player2-skills-p4_gt4 (FINAL)
- branch: claude/cloud-t-as-player-p4; run on f5452c6c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 3 not green; SCRIPT ERROR 0

**test_night_in_the_hall on f5452c6c: 18 of 20. The night works in all three hours (19:00, 23:45, 01:00): the card lets the bed, he wakes mended in his room upstairs.** The two red rows are the clock's tolerance: NH4 and NH5 read 07:04 where at most 07:03 may stand. The suite waits 60 frames after he wakes, and the clock goes by real time, at some 83 ms a frame here. Read the clock before those frames, or allow more minutes. The run as before has no sense for this suite; I left it out.
**To look at: the price was 0 in all three nights** ("it has cost him one night's price -- [350, 350, 0]"), so these rows, and NH6's "paid and not slept", prove no payment. Is a bed free for him on the third night too? If not, `room_rate("sunken_flagon", 0)` gives 0 where it should not; if so, the row wants a night that costs something.
test_no_template_words is green on f5452c6c (268 s).

**test_sk_acts on f5452c6c: 2 of 10.** ACT1 and ACT7 are old reds (e7710a3f had both, the wall he does not climb). ACT2 to ACT6 and ACT8 all follow from the night that did not come ("rested false", with "Ask for a bed for the night" on the screen). That looks like the first line's "Go on" card, which holds every key until it is read and which the journeys answer since b11d5bbb: I run the suite there next, in place of the run as before.

**test_sk_finesse on f5452c6c: 8 of 12; FIN3, FIN4, FIN7, FIN8 red.** FIN4 is an old red. FIN7 and FIN8 come after the night and no blow falls and no arrow flies (spent 0.00, speed 0.00), as in test_sk_acts: the card that holds the keys, I think. FIN3 comes before the night and looks new: Bramble is saddled, he stands 1.3 m from her, and interact does not mount him. Next: the suite on b11d5bbb, and there as before.

test_sk_finesse goes on at 7250ded8: 0101_032500_t-player5-skills-p4.
(For whoever still uses b11d5bbb: it does not compile, life_journey.gd:44 wants `var at: WeakRef`; 7250ded8 has it. test_sk_acts goes on there, 0101_032500_t-player5-skills-p4.)
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_no_template_words | - | PASS | 268 | 5.7 | 0 | - | f5452c6c |
| test_night_in_the_hall | - | RED (exit 1) | 433 | 5.4 | 0 | - | f5452c6c |
| test_sk_acts | - | RED (exit 1) | 591 | 5.1 | 0 | - | f5452c6c |
| test_sk_finesse | - | RED (exit 1) | 532 | 5.3 | 0 | - | f5452c6c |

test_night_in_the_hall, the failing lines:
```
FAIL NH4 he wakes at seven, one night later -- ["07:04", 1]
FAIL NH5 he wakes at seven, one night later -- ["07:04", 0]
NIGHT IN THE HALL: 18/20 passed
```

test_sk_acts, the failing lines:
```
FAIL ACT1 planted fault: without the perks the shove, the steal key, the cast key without a staff, the forge's card and the wall are as they always were  [bout true bare true shove {  } steal { "open": true, "tried": 1, "why": [""], "odds": 0.0 } blade true tide true will 74.0 -> 74.0 forge true ["make", "buy", "order:open", "mend:open", "works_tool", "mode:standard", "mode:deep", "leave"] wall 0.00]
FAIL ACT2 a night at the Flagon, and the card's buttons choose the acts  [rested false pressed ["unarmed_1a", "unarmed_2a", "athletics_1b", "athletics_2b", "smithing_1a", "smithing_2a", "roguery_1a", "roguery_2a", "mysteries_1b", "mysteries_2b"] missed ["unarmed_1a ([])", "unarmed_2a ([])", "athletics_1b ([])", "athletics_2b ([])", "smithing_1a ([])", "smithing_2a ([])", "roguery_1a ([])", "roguery_2a ([])", "mysteries_1b ([])", "mysteries_2b ([])"] his []]
FAIL ACT3 the shove key with bare hands: dirt in Ser Aldric's eyes, and he begins no blow while he blinks  [{  }, blows begun 0, ground turf, stamina from 100]
FAIL ACT4 crouched behind a resident their purse is never felt going, and the town's record has the deed  [", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""] } coin 130 -> 130, seen by []]
FAIL ACT5 the cast key with the sword in his hand lays Tide's touch, for Will  [will 74.0 -> 74.0 {  }]
FAIL ACT6 the forge's card breaks up the spare blade for its iron  [rows [] iron 0 -> 0]
FAIL ACT7 forward and the jump key at a 1.4 m wall: he is on top of it (at its foot before)  [-1.50 m from the top, before 0.00; pulled up 0]
FAIL ACT8 saved and loaded, the acts are still his: the shove key throws again  [{  }]
SK acts: 2/10 passed
```

test_sk_finesse, the failing lines:
```
FAIL FIN3 mounted with the interact key, forward and sprint held: the metres ridden raise riding (riding:ride)  [saddled=true mounted=false ridden 0.0 -> 0.0 m, top 0.00 m/s, xp 449.00 -> 449.00]
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
FAIL FIN8 Flat Shot, Snap Shot, War Bow, Eye for the Head: the arrow is faster, bites at a short draw, carries the bow's pierce and lands a x1.875 head shot  [bow base 34.5 -> 0.0; draw 1.00 speed 0.00 dmg 0.0 ap 0.25 -> 0.00 (felt +0.20) head x0.000 head dmg 0.0]
FAIL FIN7 Light Hands, From the Flank, Deep Cut: the dagger costs 15% less; 75 degrees off his back is now a stab in the back at x2.6  [stamina mult 0.999 -> 0.849 (want 0.849) spent 9.98 -> 0.00; front 14.6 -> 48.6; 75 deg 15.4 -> 48.6 (x0.95 against the front) backstab=false]
SK FINESSE: 8/12 passed
```
