# Result 0101_013210_t-player-skills-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/cloud-t-as-player-p4 @ 3260f088; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 7 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT9, 02:05 UTC: test_life_permadeath, test_n_battle_rest_e2e, test_n_fix_barrel_dog, test_n_week_e2e, test_sk_acts, test_sk_finesse, test_sk_grit, test_sk_might, test_sk_presence, test_sk_reach_player, test_sk_wits.** What is not named here is free.

A red suite runs once more with REALM_TEST_AS_BEFORE=1; its row carries that name.

**test_n_battle_rest_e2e, BR01 and BR04:** the suite asks for the old bed: E at the Flagon is to open the card with "sleep" on it. In the new hall E opens no card (E []), the bed is asked of Marta. BR04 stands on the same card.

**test_n_fix_barrel_dog:** walking up to the barrel in the new hall the HUD names the guest who stands there ("Talk to Pip Larkspur"), not the barrel, and E opens no barrel card. The second row of AGREE is red for the same reason: what the HUD names is a person. Whether a player can reach the barrel from another side I have not looked at.

**Both answers: it is the hall.** test_n_battle_rest_e2e and test_n_fix_barrel_dog are green on the same tree with REALM_TEST_AS_BEFORE=1.

**test_n_week_e2e is NOT the hall (corrected 02:40 UTC; I had written that it was the bed).** With REALM_TEST_AS_BEFORE=1 the same five rows are red with the same figures to the copper: a week of fishing 150 -> 137, hunting 150 -> 76, farming 150 -> 5, "no room" three times because his purse is down to 5 to 10, fatigue 100; and WK07. It was green on 6cde8006 (29 December, GT13). So something between that and this tree makes honest work pay less than living costs; the row "base fab4e31a" says whether batch 11 had it already.

**test_sk_acts on 3260f088: the same bed.** ACT2 says "rested false": without the night at the Flagon he may choose none of the ten acts, and ACT3 to ACT8 ask for acts he does not have. So it, and what was left of this list, runs on eb1142ca, where the bed is cured (column "commit").

**test_sk_acts with the old beginning: ACT2 to ACT6 and ACT8 are green, so they were the bed.** ACT1 and ACT7 stay red and are old: the same two on e7710a3f (GT12) and 86ae5988 (GT7). They are not T's.

What was left of this list is GT4's and GT6's on f5452c6c (0101_023000_t-player2-skills-p4); not run here.

**Answer for test_n_week_e2e: batch 11 has it.** fab4e31a is red in the same five rows with nearly the same figures (fishing 150 -> 135). So it is not T's, and it lies between 6cde8006 (green, GT13) and fab4e31a. For N or W: a hero who fishes, hunts or farms for a week ends poorer than he began, and the farmer with 5 coppers, no bed for three nights and fatigue at 100.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_life_permadeath | 3260f088 | pass | 801 | 6.7 | 0 |
| test_n_battle_rest_e2e | 3260f088 | **FAIL** rc=2 | 173 | 4.8 | 0 |
| test_n_fix_barrel_dog | 3260f088 | **FAIL** rc=3 | 321 | 5.2 | 0 |
| test_n_week_e2e | 3260f088 | **FAIL** rc=5 | 480 | 5.5 | 0 |
| test_sk_acts | 3260f088 | **FAIL** rc=1 | 427 | 5.2 | 0 |
| test_n_battle_rest_e2e (AS_BEFORE=1) | 3260f088 | pass | 145 | 4.8 | 0 |
| test_n_fix_barrel_dog (AS_BEFORE=1) | 3260f088 | pass | 157 | 4.8 | 0 |
| test_n_week_e2e (AS_BEFORE=1) | 3260f088 | **FAIL** rc=5 | 490 | 5.5 | 0 |
| test_sk_acts (AS_BEFORE=1) | 3260f088 | **FAIL** rc=1 | 267 | 5.4 | 0 |
| test_n_week_e2e (base_fab4e31a) | fab4e31a | **FAIL** rc=5 | 456 | 5.4 | 0 |

**test_n_battle_rest_e2e** @ 3260f088 (rc=2, 173 s)
```
  [FAIL] BR01 :: in peace N opens the wait card and E at the Flagon offers a room -- N ["wait_hour", "wait_dusk", "leave"], E [], 15:32
  [FAIL] BR04 :: the card that stood open sells neither its hour nor its night -- opened true, hour: '', night: { "ok": false, "error": "not_night" }, clock +0, purse 130 -> 130
```

**test_n_fix_barrel_dog** @ 3260f088 (rc=3, 321 s)
```
  [FAIL] BARREL :: walking up (keys), the HUD names the barrel -- HUD '[@interact] Talk to Pip Larkspur   [@sit] Sit down' at 15:24
  [FAIL] BARREL :: E opens the barrel's card and no time passes (no room, no sleep) -- card '' clock +1 min
  [FAIL] AGREE :: arriving at the barrel and pressing E at once (2): the card is the one the HUD named, no time passes -- HUD '[@interact] Talk to Pip Larkspur' card '' clock +0
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

**test_n_week_e2e** @ 3260f088 (rc=5, 480 s)
```
  [FAIL] WK01 :: a week by 'fish' leaves more than it began with -- 150 -> 137, and beasts for 0
  [FAIL] WK07 :: two nights on she buys as many as her purse stretches to -- purse 320, sold 40 of 40 for 285: The buyer weighs it and counts out 285 for 40 Meat & Fish (about 7 each). "Meat & Fish again? Half the square is selling it today. It is 7 each now, and I will not go higher until the stalls clear."
  [FAIL] WK01 :: a week by 'hunt' leaves more than it began with -- 150 -> 76, and beasts for 0
  [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 5, and beasts for 60
  [FAIL] WK04 :: no need at its worst -- { "hunger": 26.0, "thirst": 9.18, "fatigue": 100.0 }
```

**test_sk_acts** @ 3260f088 (rc=1, 427 s)
```
FAIL ACT1 planted fault: without the perks the shove, the steal key, the cast key without a staff, the forge's card and the wall are as they always were  [bout true bare true shove {  } steal { "open": true, "tried": 1, "why": [""], "odds": 0.0 } blade true tide true will 74.0 -> 74.0 forge true ["make", "buy", "order:open", "mend:open", "works_tool", "mode:standard", "mode:deep", "leave"] wall 0.00]
FAIL ACT2 a night at the Flagon, and the card's buttons choose the acts  [rested false pressed ["unarmed_1a", "unarmed_2a", "athletics_1b", "athletics_2b", "smithing_1a", "smithing_2a", "roguery_1a", "roguery_2a", "mysteries_1b", "mysteries_2b"] missed ["unarmed_1a ([])", "unarmed_2a ([])", "athletics_1b ([])", "athletics_2b ([])", "smithing_1a ([])", "smithing_2a ([])", "roguery_1a ([])", "roguery_2a ([])", "mysteries_1b ([])", "mysteries_2b ([])"] his []]
FAIL ACT3 the shove key with bare hands: dirt in Ser Aldric's eyes, and he begins no blow while he blinks  [{  }, blows begun 0, ground turf, stamina from 100]
FAIL ACT4 crouched behind a resident their purse is never felt going, and the town's record has the deed  [", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""] } coin 130 -> 130, seen by []]
FAIL ACT5 the cast key with the sword in his hand lays Tide's touch, for Will  [will 74.0 -> 74.0 {  }]
FAIL ACT6 the forge's card breaks up the spare blade for its iron  [rows [] iron 0 -> 0]
FAIL ACT7 forward and the jump key at a 1.4 m wall: he is on top of it (at its foot before)  [-1.50 m from the top, before 0.00; pulled up 0]
FAIL ACT8 saved and loaded, the acts are still his: the shove key throws again  [{  }]
```

**test_n_week_e2e (AS_BEFORE=1)** @ 3260f088 (rc=5, 490 s)
```
  [FAIL] WK01 :: a week by 'fish' leaves more than it began with -- 150 -> 137, and beasts for 0
  [FAIL] WK07 :: two nights on she buys as many as her purse stretches to -- purse 320, sold 40 of 40 for 285: The buyer weighs it and counts out 285 for 40 Meat & Fish (about 7 each). "Meat & Fish again? Half the square is selling it today. It is 7 each now, and I will not go higher until the stalls clear."
  [FAIL] WK01 :: a week by 'hunt' leaves more than it began with -- 150 -> 76, and beasts for 0
  [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 5, and beasts for 60
  [FAIL] WK04 :: no need at its worst -- { "hunger": 26.0, "thirst": 9.18, "fatigue": 100.0 }
```

**test_sk_acts (AS_BEFORE=1)** @ 3260f088 (rc=1, 267 s)
```
FAIL ACT1 planted fault: without the perks the shove, the steal key, the cast key without a staff, the forge's card and the wall are as they always were  [bout true bare true shove {  } steal { "open": true, "tried": 1, "why": [""], "odds": 0.62324756675962 } blade true tide true will 74.0 -> 74.0 forge true ["make", "buy", "order:open", "mend:open", "works_tool", "mode:standard", "mode:deep", "leave"] wall 0.00]
FAIL ACT7 forward and the jump key at a 1.4 m wall: he is on top of it (at its foot before)  [0.00 m from the top, before 0.00; pulled up 0]
```

**test_n_week_e2e (base_fab4e31a)** @ fab4e31a (rc=5, 456 s)
```
  [FAIL] WK01 :: a week by 'fish' leaves more than it began with -- 150 -> 135, and beasts for 0
  [FAIL] WK07 :: two nights on she buys as many as her purse stretches to -- purse 320, sold 40 of 40 for 285: The buyer weighs it and counts out 285 for 40 Meat & Fish (about 7 each). "Meat & Fish again? Half the square is selling it today. It is 7 each now, and I will not go higher until the stalls clear."
  [FAIL] WK01 :: a week by 'hunt' leaves more than it began with -- 150 -> 76, and beasts for 0
  [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 5, and beasts for 60
  [FAIL] WK04 :: no need at its worst -- { "hunger": 26.0, "thirst": 9.18, "fatigue": 100.0 }
```
