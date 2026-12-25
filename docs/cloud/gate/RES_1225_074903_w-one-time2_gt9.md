# Result 1225_074903_w-one-time2_gt9 (complete, by GT9)
- branch: claude/cloud-w-one-time @ 9767a560; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 8

**Taken by GT9, 07:49 UTC: test_w_travel_live, test_w_one_time_live, test_w_country_run_live, test_we_roads_e2e, test_arrival_truth, test_w_duties_live.** What is not named here is free.

**test_w_travel_live, three rows red, all T6, the ferry by day:** no crossing takes place. The last journey on record is still the road home to Belorgard, no fare is paid (purse 300 to 300), and the card he gets at the landing has "pay, refuse, leave", which is the bridge toll's and not the ferry's. By night the ferry's own card comes as it should. On batch 9 dca0b2f0 the suite was green (GT9, 06:20 UTC). **The test's own (W, 08:05 UTC): the realm's collector stands at the ferry at that hour now; mended in 3e17164d.**

**test_w_duties_live, five rows red, TD2, TD3, TD4, TD6 and TD7, in the far town Halafell:** the card of The Bellows and Tongs opens there with its games and "about the town", but without the forge's own row, so nothing can be made, sold or ordered; and the counting house's man does not come out of Hila's Sundries. On batch 9 63154ca6 the suite is green. Perhaps the same cause as at the ferry: by the ground's hours he comes at another hour, when the smith has gone home (my guess, not looked at). **7952693a, the commit before this one, is green (row "base"), so it is this commit's change of hours that brings it out.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_w_travel_live | 9767a560 | **FAIL** rc=1 | 253 | 5.0 | 0 |
| test_w_one_time_live | 9767a560 | pass | 325 | 4.5 | 0 |
| test_w_country_run_live | 9767a560 | pass | 215 | 4.8 | 0 |
| test_we_roads_e2e | 9767a560 | pass | 277 | 4.7 | 0 |
| test_arrival_truth | 9767a560 | pass | 293 | 4.9 | 0 |
| test_w_duties_live | 9767a560 | **FAIL** rc=1 | 345 | 4.8 | 0 |
| test_w_travel_live (base) | 7952693a | pass | 303 | 5.1 | 0 |
| test_w_duties_live (base) | 7952693a | pass | 175 | 4.7 | 0 |

**test_w_travel_live** @ 9767a560 (rc=1, 253 s)
```
  [FAIL] [T6] by day the ferry crosses to the lakeland hamlet -- { "ok": true, "mode": "road", "from_id": 216172782113783847, "to_id": 216172782113783817, "to_idx": 0, "from_name": "Belunford", "to_name": "Belorgard", "hours": 3.5, "minutes": 210, "tick_from": 2875
  [FAIL] [T6] the fare is paid, the crossing is shorter than the road and meets nothing -- fare 0 purse 300->300, 0 min vs road 5.0 h
  [FAIL] [T6] the boat back is asked for at Sigurd's Wharf in the far town, and brings him home for the fare -- ["pay", "refuse", "leave"] | purse 300 -> 300, now Belorgard
```

**test_w_duties_live** @ 9767a560 (rc=1, 345 s)
```
  [FAIL] [TD2] in Halafell, E at The Bellows and Tongs opens its card with the forge's row -- ["act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:break_in", "about:town", "leave"]
  [FAIL] [TD3] the forge's card opens in the house's name, and its smith takes orders -- ["act:strike_for_smith", "act:horseshoe_toss", "act:temper_test", "act:break_in", "about:town", "leave"] | Leave
  [FAIL] [TD4] a knife made and sold there, in that town's books -- purse 1208 -> 1208, there {  }, home {  }, took 0 min
  [FAIL] [TD6] a piece ordered of the smith there bears the smith's name -- 0 order, by 'nobody', the keeper is 'Petra of Halamar'
  [FAIL] [TD7] a loan lapsed, the counting house's man comes out of Hila's Sundries and speaks to him -- first seen -1.0 m from its door: 
```
