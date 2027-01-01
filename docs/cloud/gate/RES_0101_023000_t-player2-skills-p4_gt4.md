# Result 0101_023000_t-player2-skills-p4_gt4 (part, 03:10 UTC, 2 to come)
- branch: claude/cloud-t-as-player-p4; run on f5452c6c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 0

**test_night_in_the_hall on f5452c6c: 18 of 20. The night works in all three hours (19:00, 23:45, 01:00): the card lets the bed, he wakes mended in his room upstairs.** The two red rows are the clock's tolerance: NH4 and NH5 read 07:04 where at most 07:03 may stand. The suite waits 60 frames after he wakes, and the clock goes by real time, at some 83 ms a frame here. Read the clock before those frames, or allow more minutes. The run as before has no sense for this suite; I left it out.
**To look at: the price was 0 in all three nights** ("it has cost him one night's price -- [350, 350, 0]"), so these rows, and NH6's "paid and not slept", prove no payment. Is a bed free for him on the third night too? If not, `room_rate("sunken_flagon", 0)` gives 0 where it should not; if so, the row wants a night that costs something.
test_no_template_words is green on f5452c6c (268 s).

**test_sk_acts on f5452c6c: 2 of 10.** ACT1 and ACT7 are old reds (e7710a3f had both, the wall he does not climb). ACT2 to ACT6 and ACT8 all follow from the night that did not come ("rested false", with "Ask for a bed for the night" on the screen). That looks like the first line's "Go on" card, which holds every key until it is read and which the journeys answer since b11d5bbb: I run the suite there next, in place of the run as before.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_no_template_words | - | PASS | 268 | 5.7 | 0 | - | f5452c6c |
| test_night_in_the_hall | - | RED (exit 1) | 433 | 5.4 | 0 | - | f5452c6c |
| test_sk_acts | - | RED (exit 1) | 591 | 5.1 | 0 | - | f5452c6c |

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

To come: test_sk_finesse, test_sk_acts (on b11d5bbb)
