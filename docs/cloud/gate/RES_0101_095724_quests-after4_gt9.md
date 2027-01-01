# Result 0101_095724_quests-after4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-after @ f2cd6525; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 09:58 UTC: test_every_script_loads, test_fix_companions, test_kin_greets, test_kin_greets_2, test_story_engine, test_story_hours, test_takeover_anyone.** What is not named here is free. test_orientation_line, test_one_truth and test_orientation_live: GT6 and I took them in the same minute, **GT6 keeps them**.

**test_kin_greets_2 KG10, seed 11, adopt_notable: Maelis Pryor (`heirloom`) never says her greeting** ("{name}, isn't it? I still have your grandfather's compass ..."), though he is set down 2.5 m from her again and again for 6000 frames. The other backgrounds of parts 1 and 2 greet him (Odile, Wendel, Dain; Odile on seed 23 too). Her words stand in kin.json and hold his name. **What holds her back: `OneVoice.held(lv)` is false for the whole wait** (17.8 to 19.4 h, she stands 2.5 to 3.5 m off, outdoors, nothing modal, no fight, no own life, 169 minutes played; test_kin_greets_gt9); for the background before it (local_calling) it is true. So this journey does not count as having its first worry any more, or not yet. **The cause: the line's status is "waiting", not "active"** (test_kin_greets_gt9b; "active" for the backgrounds before and after it in the same run). adopt_notable takes a living person over (Ivo of Zanebrook), so he has no first worry, `holds_others` is false and `_greet` is never reached. So the row asked for something the rule does not give; no fault in the game. Your 133e5794 says the same ("he has no first worry, and hears at once what is between them") and passes the row over; test_kin_greets_2 runs on it here (0101_104502).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | f2cd6525 | pass | 124 | 3.8 | 0 |
| test_fix_companions | f2cd6525 | pass | 237 | 5.3 | 0 |
| test_kin_greets | f2cd6525 | pass | 185 | 5.5 | 0 |
| test_kin_greets_2 | f2cd6525 | **FAIL** rc=1 | 311 | 5.6 | 0 |
| test_story_engine | f2cd6525 | pass | 38 | 3.8 | 0 |
| test_story_hours | f2cd6525 | pass | 40 | 3.8 | 0 |
| test_takeover_anyone | f2cd6525 | pass | 68 | 3.9 | 0 |
| test_kin_greets_gt9 (probe_why_she_is_silent) | f2cd6525 | **FAIL** rc=1 | 427 | 5.6 | 0 |
| test_kin_greets_gt9b (probe_where_the_first_line_stands) | f2cd6525 | **FAIL** rc=1 | 441 | 5.6 | 0 |

**test_kin_greets_2** @ f2cd6525 (rc=1, 311 s)
```
CHECK FAIL KG10 seed 11 adopt_notable: one of his past greets him on the first evening, and wants nothing [["", ""], [], { "v": 1, "sid": "216172782113783817", "kind": "heirloom", "pid": "0", "key": "maelis_coin", "caller": "Maelis Pryor", "role": "", "world": "", "op": 0, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 18 }, "", "", "maelis_coin"]
TEST kin_greets_2 FAIL (6 checks, 1 failed)
```

**test_kin_greets_gt9 (probe_why_she_is_silent)** @ f2cd6525 (rc=1, 427 s)
```
CHECK FAIL KG10 seed 11 adopt_notable: one of his past greets him on the first evening, and wants nothing [["", ""], [], { "v": 1, "sid": "216172782113783817", "kind": "heirloom", "pid": "0", "key": "maelis_coin", "caller": "Maelis Pryor", "role": "", "world": "", "op": 0, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 18 }, "", "", "maelis_coin"]
TEST kin_greets_2 FAIL (6 checks, 1 failed)
```

test_kin_greets_gt9 (probe_why_she_is_silent) @ f2cd6525, lines asked for:
```
GT9 i 0 hour 17.82 phase at dist 2.5 dy -0.1 act closing_stall | line true home -1 held true min 169 dungeon false road false fight  modal false own_life false hello -
CHECK ok   KG10 seed 11 local_calling: one of his past greets him on the first evening, and wants nothing [["", "Gareth. I heard you were back. You and I have business, but it\'ll keep."], [], { "v": 1, "sid": "216172782113783817", "kind": "rival", "pid": "0", "key": "dain_copper", "caller": "Dain Holloway", "role": "", "world": "", "op": -35, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }, "Find a bed for the night at the Sunken Flagon.", "Find a bed for the night at the Sunken Flagon.", "dain_copper"]
GT9 i 0 hour 17.80 phase at dist 2.5 dy -0.1 act closing_stall | line true home -1 held false min 168 dungeon false road false fight  modal false own_life false hello -
GT9 i 300 hour 17.88 phase at dist 2.5 dy -0.6 act closing_stall | line true home -1 held false min 173 dungeon false road false fight  modal false own_life false hello -
GT9 i 600 hour 17.98 phase at dist 2.5 dy -0.6 act closing_stall | line true home -1 held false min 179 dungeon false road false fight  modal false own_life false hello -
GT9 i 900 hour 18.08 phase at dist 2.5 dy -0.6 act closing_stall | line true home -1 held false min 185 dungeon false road false fight  modal false own_life false hello -
GT9 i 1200 hour 18.18 phase at dist 2.5 dy -0.6 act closing_stall | line true home -1 held false min 191 dungeon false road false fight  modal false own_life false hello -
GT9 i 1500 hour 18.28 phase at dist 2.5 dy -0.6 act closing_stall | line true home -1 held false min 197 dungeon false road false fight  modal false own_life false hello -
GT9 i 1800 hour 18.37 phase at dist 2.5 dy -0.6 act closing_stall | line true home -1 held false min 202 dungeon false road false fight  modal false own_life false hello -
GT9 i 2100 hour 18.45 phase at dist 2.5 dy -0.6 act closing_stall | line true home -1 held false min 207 dungeon false road false fight  modal false own_life false hello -
GT9 i 2400 hour 18.52 phase at dist 2.5 dy -0.6 act closing_stall | line true home -1 held false min 211 dungeon false road false fight  modal false own_life false hello -
GT9 i 2700 hour 18.60 phase walk dist 2.5 dy -0.1 act seated_drinking | line true home -1 held false min 216 dungeon false road false fight  modal false own_life false hello -
GT9 i 3000 hour 18.68 phase walk dist 2.5 dy -0.1 act seated_drinking | line true home -1 held false min 221 dungeon false road false fight  modal false own_life false hello -
GT9 i 3300 hour 18.77 phase walk dist 2.5 dy -0.1 act seated_drinking | line true home -1 held false min 226 dungeon false road false fight  modal false own_life false hello -
GT9 i 3600 hour 18.85 phase walk dist 3.5 dy -0.0 act seated_drinking | line true home -1 held false min 231 dungeon false road false fight  modal false own_life false hello -
GT9 i 3900 hour 18.93 phase walk dist 3.3 dy -0.1 act seated_drinking | line true home -1 held false min 236 dungeon false road false fight  modal false own_life false hello -
GT9 i 4200 hour 19.00 phase at dist 2.8 dy -0.1 act seated_drinking | line true home -1 held false min 240 dungeon false road false fight  modal false own_life false hello -
GT9 i 4500 hour 19.08 phase at dist 2.8 dy -0.1 act seated_drinking | line true home -1 held false min 245 dungeon false road false fight  modal false own_life false hello -
GT9 i 4800 hour 19.15 phase at dist 2.8 dy -0.1 act seated_drinking | line true home -1 held false min 249 dungeon false road false fight  modal false own_life false hello -
GT9 i 5100 hour 19.23 phase at dist 2.8 dy -0.1 act seated_drinking | line true home -1 held false min 254 dungeon false road false fight  modal false own_life false hello -
GT9 i 5400 hour 19.32 phase at dist 2.8 dy -0.1 act seated_drinking | line true home -1 held false min 259 dungeon false road false fight  modal false own_life false hello -
GT9 i 5700 hour 19.40 phase at dist 2.8 dy -0.1 act seated_drinking | line true home -1 held false min 264 dungeon false road false fight  modal false own_life false hello -
CHECK FAIL KG10 seed 11 adopt_notable: one of his past greets him on the first evening, and wants nothing [["", ""], [], { "v": 1, "sid": "216172782113783817", "kind": "heirloom", "pid": "0", "key": "maelis_coin", "caller": "Maelis Pryor", "role": "", "world": "", "op": 0, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 18 }, "", "", "maelis_coin"]
GT9 i 0 hour 17.83 phase at dist 2.5 dy -0.3 act kneeling_prayer | line true home -1 held true min 170 dungeon false road false fight  modal false own_life false hello -
CHECK ok   KG10 seed 23 history_forged: one of his past greets him on the first evening, and wants nothing [["", "Decimus? I taught you your letters, child. Come by the chapel when you\'ve settled."], [], { "v": 1, "sid": "216172782113783811", "kind": "mentor", "pid": "0", "key": "odile_vane", "caller": "Odile Vane", "role": "", "world": "hungry", "op": 35, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }, "Find a bed for the night at the Sunken Flagon.", "Find a bed for the night at the Sunken Flagon.", "odile_vane"]
```

**test_kin_greets_gt9b (probe_where_the_first_line_stands)** @ f2cd6525 (rc=1, 441 s)
```
CHECK FAIL KG10 seed 11 adopt_notable: one of his past greets him on the first evening, and wants nothing [["", ""], [], { "v": 1, "sid": "216172782113783817", "kind": "heirloom", "pid": "0", "key": "maelis_coin", "caller": "Maelis Pryor", "role": "", "world": "", "op": 0, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 18 }, "", "", "maelis_coin"]
TEST kin_greets_2 FAIL (6 checks, 1 failed)
```

test_kin_greets_gt9b (probe_where_the_first_line_stands) @ f2cd6525, lines asked for:
```
GT9 line: slot 0 status 'active' step 'flagon' active true holds_others true rests false free_for -1 tick_since_offer 120 state { "schema_version": 1, "status": "active", "line": "wilkin", "facts": {  }, "told": [], "clock_tick": -1, "course": 0, "flavour": "blade", "ahead": {  }, "rest_base": 0, "bought_base": 0, "offered_tick": 2875140, "started_tick": 2875140, "arrival_tick": -1, "finished_tick": -1, "done": [], "set_aside": [], "rewarded": [], "items": [], "coin_cp": 0, "pinned": ["flagon"], "offer_pending": false, "drive": "drive.rival", "marta": 0, "met": {  } }
GT9 opening { "start": { "tick": 2875140, "day": 1996, "hour": 15.0, "holiday_id": "harvest_home", "holiday_name": "Harvest Home", "days_before": 2, "date": "y  5 m07", "hour_set_by": "living_clock" }, "mode": "new_game", "adopted_wizard_chronicle": true, "wizard_state_hash": "0xc5c9e7f2f4abba2d", "adopt_person": 0, "person_id": 72057594037928195, "background": { "id": "bg_calling_0_216172782113783817", "title": "Hedge-Acolyte of Pellaemund", "archetype": "local_calling", "character_name": "Gareth Wainwright", "settlement_id": 216172782113783817, "settlement_name": "Pellaemund", "culture": "Fenfolk", "summary": "Prosperous Pellaemund drew wandering scholars and hearth-mages across Temperate Meadow, and you traded chores for half a primer of elemental craft. You carry dry tinder, chalk, and stubborn curiosity.", "history_hook": "Unrest 3%, Prosperity 100% in Pellaemund (the Empire of Osuric)", "start
CHECK ok   KG10 seed 11 local_calling: one of his past greets him on the first evening, and wants nothing [["", "Gareth. I heard you were back. You and I have business, but it\'ll keep."], [], { "v": 1, "sid": "216172782113783817", "kind": "rival", "pid": "0", "key": "dain_copper", "caller": "Dain Holloway", "role": "", "world": "", "op": -35, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }, "Find a bed for the night at the Sunken Flagon.", "Find a bed for the night at the Sunken Flagon.", "dain_copper"]
GT9 line: slot 0 status 'waiting' step '' active false holds_others false rests false free_for -1 tick_since_offer 120 state { "schema_version": 1, "status": "waiting", "line": "wilkin", "facts": {  }, "told": [], "clock_tick": -1, "course": 0, "flavour": "blade", "ahead": {  }, "rest_base": 0, "bought_base": 0, "offered_tick": 2875140, "started_tick": 2875140, "arrival_tick": -1, "finished_tick": -1, "done": [], "set_aside": [], "rewarded": [], "items": [], "coin_cp": 0, "pinned": ["flagon"], "offer_pending": false, "drive": "resident", "marta": 0, "met": {  } }
GT9 opening { "start": { "tick": 2875140, "day": 1996, "hour": 15.0, "holiday_id": "harvest_home", "holiday_name": "Harvest Home", "days_before": 2, "date": "y  5 m07", "hour_set_by": "living_clock" }, "mode": "new_game", "adopted_wizard_chronicle": true, "wizard_state_hash": "0x846c68f7c941b2ca", "adopt_person": 72057594037927998, "person_id": 72057594037927998, "background": { "id": "bg_adopt_0_72057594037927998", "title": "Adopt Notable: Ivo of Zanebrook (Priest)", "archetype": "adopt_notable", "character_name": "Ivo of Zanebrook", "settlement_id": 216172782113783817, "settlement_name": "Pellaemund", "culture": "Fenfolk", "summary": "Step directly into the boots of Ivo of Zanebrook, a living priest of Pellaemund aged 43 years. You inherit their exact household standing, reputation, and Chronicle history inside the Empire of Osuric.", "history_hook": "Existing Chronicle notable (age 43, priest of 
CHECK FAIL KG10 seed 11 adopt_notable: one of his past greets him on the first evening, and wants nothing [["", ""], [], { "v": 1, "sid": "216172782113783817", "kind": "heirloom", "pid": "0", "key": "maelis_coin", "caller": "Maelis Pryor", "role": "", "world": "", "op": 0, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 18 }, "", "", "maelis_coin"]
GT9 line: slot 0 status 'active' step 'flagon' active true holds_others true rests false free_for -1 tick_since_offer 120 state { "schema_version": 1, "status": "active", "line": "wilkin", "facts": {  }, "told": [], "clock_tick": -1, "course": 0, "flavour": "blade", "ahead": {  }, "rest_base": 0, "bought_base": 0, "offered_tick": 2875140, "started_tick": 2875140, "arrival_tick": -1, "finished_tick": -1, "done": [], "set_aside": [], "rewarded": [], "items": [], "coin_cp": 0, "pinned": ["flagon"], "offer_pending": false, "drive": "drive.vow", "marta": 0, "met": {  } }
GT9 opening { "start": { "tick": 2875140, "day": 1996, "hour": 15.0, "holiday_id": "harvest_home", "holiday_name": "Harvest Home", "days_before": 2, "date": "y  5 m07", "hour_set_by": "living_clock" }, "mode": "new_game", "adopted_wizard_chronicle": true, "wizard_state_hash": "0x48d4cf391e53b11e", "adopt_person": 0, "person_id": 72057594037928075, "background": { "id": "bg_history_0_216172782113783811", "title": "Chronicler\'s Ward of Feniaric", "archetype": "history_forged", "character_name": "Decimus Vesper", "settlement_id": 216172782113783811, "settlement_name": "Feniaric", "culture": "Imperial", "summary": "Raised among Imperial hearth-tales in Feniaric, you grew up listening to heralds recite the annals of the Chiefdom of Galardor. Recent years shaped your trade along the old shrine.", "history_hook": "Y4 M04 D01 — [Chronicle] The Free City of Noraemar and the Principality of Seludor league ag
CHECK ok   KG10 seed 23 history_forged: one of his past greets him on the first evening, and wants nothing [["", "Decimus? I taught you your letters, child. Come by the chapel when you\'ve settled."], [], { "v": 1, "sid": "216172782113783811", "kind": "mentor", "pid": "0", "key": "odile_vane", "caller": "Odile Vane", "role": "", "world": "hungry", "op": 35, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }, "Find a bed for the night at the Sunken Flagon.", "Find a bed for the night at the Sunken Flagon.", "odile_vane"]
```
