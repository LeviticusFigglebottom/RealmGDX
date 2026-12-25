# Result 1225_074903_w-one-time2_gt9 (part, 4 to come, by GT9)
- branch: claude/cloud-w-one-time @ 9767a560; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT9, 07:49 UTC: test_w_travel_live, test_w_one_time_live, test_w_country_run_live, test_we_roads_e2e, test_arrival_truth, test_w_duties_live.** What is not named here is free.

**test_w_travel_live, three rows red, all T6, the ferry by day:** no crossing takes place. The last journey on record is still the road home to Belorgard, no fare is paid (purse 300 to 300), and the card he gets at the landing has "pay, refuse, leave", which is the bridge toll's and not the ferry's. By night the ferry's own card comes as it should. On batch 9 dca0b2f0 the suite was green (GT9, 06:20 UTC). It runs on the commit before this one, 7952693a (row "base").

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_w_travel_live | 9767a560 | **FAIL** rc=1 | 253 | 5.0 | 0 |
| test_w_one_time_live | 9767a560 | pass | 325 | 4.5 | 0 |
| test_we_roads_e2e | 9767a560 | pass | 277 | 4.7 | 0 |

**test_w_travel_live** @ 9767a560 (rc=1, 253 s)
```
  [FAIL] [T6] by day the ferry crosses to the lakeland hamlet -- { "ok": true, "mode": "road", "from_id": 216172782113783847, "to_id": 216172782113783817, "to_idx": 0, "from_name": "Belunford", "to_name": "Belorgard", "hours": 3.5, "minutes": 210, "tick_from": 2875
  [FAIL] [T6] the fare is paid, the crossing is shorter than the road and meets nothing -- fare 0 purse 300->300, 0 min vs road 5.0 h
  [FAIL] [T6] the boat back is asked for at Sigurd's Wharf in the far town, and brings him home for the fare -- ["pay", "refuse", "leave"] | purse 300 -> 300, now Belorgard
```
