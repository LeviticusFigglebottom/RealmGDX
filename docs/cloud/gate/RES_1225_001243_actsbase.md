# Result 1225_001243_actsbase (complete, by GT10)
- branch: claude/cloud-qa-country4 @ ec5216f1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 00:16 UTC, next on this box (the tree is built here).**

**Red here already, 2 of 10, so an act's red on a tree above this one is not that tree's own.** (`REALM_REGION` unset; this sha still has the country off by default.)
**Seven of the eight rows are one chain:** ACT2, "rested false": the night at the Flagon is never taken. The prompt is right ("Take a room at The Belorgard House") and the card opens, but it has no row for a night: buy, sell, hearth_tales, haunted_chamber, wash_pots, lift_purse, own:buy, own:lease, leave (`SkNight: no night taken`). Without the night no perk is chosen, and ACT3 to ACT8 have nothing to show.
**ACT1 is red for the forge alone, before the night:** "forge false []", the smith's card did not open when the test went there; everything else in that row is as it should be (without the perks the shove, the steal key, the touch and the wall do nothing). ACT6 is the forge again.
So twice a townsman's card is not what the test expects: the smith's does not open, the inn's has no bed on it. The test's own helper says that by day the rooms are not let and the card offers to wait; no such row was there either. Not traced further.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sk_acts | ec5216f1 | **FAIL** rc=1 | 417 | 4.4 | 0 |

**test_sk_acts** @ ec5216f1 (rc=1, 417 s)
```
FAIL ACT1 planted fault: without the perks the shove, the steal key, the cast key without a staff, the forge's card and the wall are as they always were  [bout true bare true shove {  } steal { "ok": false, "tried": 7, "why": ["nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing"] } blade true tide true will 74.0 -> 74.0 forge false [] wall -0.99]
FAIL ACT2 a night at the Flagon, and the card's buttons choose the acts  [rested false pressed ["unarmed_1a", "unarmed_2a", "athletics_1b", "athletics_2b", "smithing_2a", "roguery_1a", "roguery_2a", "mysteries_1b", "mysteries_2b"] missed ["unarmed_1a ([])", "unarmed_2a ([])", "athletics_1b ([])", "athletics_2b ([])", "smithing_2a ([])", "roguery_1a ([])", "roguery_2a ([])", "mysteries_1b ([])", "mysteries_2b ([])"] his []]
FAIL ACT3 the shove key with bare hands: dirt in Ser Aldric's eyes, and he begins no blow while he blinks  [{  }, blows begun 0, ground dirt, stamina from 100]
FAIL ACT4 crouched behind a resident the steal key has their purse, and the town's record has a theft  [ "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing", "nothing"] } coin 130 -> 130, seen by []]
FAIL ACT5 the cast key with the sword in his hand lays Tide's touch, for Will  [will 74.0 -> 74.0 {  }]
FAIL ACT6 the forge's card breaks up the spare blade for its iron  [rows [] iron 0 -> 0]
FAIL ACT7 forward and the jump key at a 1.4 m wall: he is on top of it (at its foot before)  [-0.98 m from the top, before -0.99; pulled up 0]
FAIL ACT8 saved and loaded, the acts are still his: the shove key throws again  [{  }]
```
