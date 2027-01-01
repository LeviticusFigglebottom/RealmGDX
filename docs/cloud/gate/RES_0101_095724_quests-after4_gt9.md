# Result 0101_095724_quests-after4_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-quests-after @ f2cd6525; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 2 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 09:58 UTC: test_every_script_loads, test_fix_companions, test_kin_greets, test_kin_greets_2, test_story_engine, test_story_hours, test_takeover_anyone.** What is not named here is free. test_orientation_line, test_one_truth and test_orientation_live: GT6 and I took them in the same minute, **GT6 keeps them**.

**test_kin_greets_2 KG10, seed 11, adopt_notable: Maelis Pryor (`heirloom`) never says her greeting** ("{name}, isn't it? I still have your grandfather's compass ..."), though he is set down 2.5 m from her again and again for 6000 frames. The other backgrounds of parts 1 and 2 greet him (Odile, Wendel, Dain; Odile on seed 23 too). Her words stand in kin.json and hold his name. **What holds her back: `OneVoice.held(lv)` is false for the whole wait** (17.8 to 19.4 h, she stands 2.5 to 3.5 m off, outdoors, nothing modal, no fight, no own life, 169 minutes played; test_kin_greets_gt9); for the background before it (local_calling) it is true. So this journey does not count as having its first worry any more, or not yet. 169 minutes are no two days, so the line itself must stand otherwise; a second probe prints its state (test_kin_greets_gt9b).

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
