# RES 0101_063345_interface-play1-p4_gt7
- **in work, 1 to go**, GT7, 2027-01-01 07:54 UTC. claude/prod-interface-p4 3d5374487. **Taken by GT7, 06:40 UTC: test_stall_window, test_trade_window, test_map_stall, test_w_haggle_live, test_life_wanted, test_valley_matters, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 4 red.** SCRIPT ERROR lines: 2817. Orphan or leak lines: 0 suites.

**test_stall_window on 3d5374487: SW11 red,** the last line of the list, framed, reaches below it (277 + 82 over 146 + 209); then a SCRIPT ERROR, `_their_rows` asked of a freed window, and the test stood still; I ended it. On b5a531f56 (stall7) it was green whole.
**test_map_stall, test_w_haggle_live (3d5374487): a test helper's fault, not the game's:** tests/life/stall_hand.gd:11 names the type `StallTrade`, which no file declares (items/stall_trade.gd has no class_name); it wants `const StallTrade := preload("res://items/stall_trade.gd")`; everything that depends on them fails to compile (2753 and 51 SCRIPT ERRORs).
test_valley_matters is red by the same helper. **The lane has mended it on its newer tip already** (the preload stands in tests/life/stall_hand.gd there); what is left of this list is not worth running on 3d5374487: dropped here, test_every_script_loads with it.

## Red
- `test_stall_window` rc -15, 517 s, 1 SCRIPT ERROR, peak 4792 MB, 0 beside at start
    - FAIL: SW11 the last line, framed, stands whole in the list: [P: (82.0, 277.0), S: (362.0, 82.0)] in [P: (82.0, 146.0), S: (372.0, 209.0)]
    - SCRIPT ERROR: Invalid access to property or key '_their_rows' on a base object of type 'previously freed'.
- `test_map_stall` rc 1, 279 s, 2753 SCRIPT ERROR, peak 4783 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
    - SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "shop" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "o" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
- `test_w_haggle_live` rc 1, 213 s, 51 SCRIPT ERROR, peak 4962 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
    - SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "shop" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "o" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
- `test_valley_matters` rc 1, 193 s, 12 SCRIPT ERROR, peak 4890 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
    - SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "shop" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "o" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - FAIL VM3 the key beside them opens both sides' card -- ["[@interact] Speak with Aldric of Elilmar, who called your name", [], ""]
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - FAIL VM4 his word and his work count, once, for one side -- ["", "", 230, 230, 0, 0, []]
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - FAIL VM6 saved and loaded in the middle -- [{ "ok": true, "path": "/home/user/gt7/ud/0101_063345_interface_play1_p4_gt7_test_valley_matters/godot/app_userdata/Realm/life_tmp_matters/matters_saves/world-000000000000000b/quick.rlmsav", "format_version": 3, "theme_id": "fantasy", "chunks": ["KNOB", "PERS", "HOUS", "SETL", "BLDG", "PROV", "FCTN", "PRTY", "SITE", "EVNT", "INFO", "RELN", "SITU", "ANML", "PSLT", "RWTH", "SC
    - FAIL VM7 it ends his way and the price of grain moves -- [[{ "id": "cheap_grain", "began": 1998, "day": 2004, "won": "b", "heard": 1, "said": {  }, "worked": {  }, "told": {  }, "deeds": {  }, "args": {  }, "acted": {  }, "text": "The farmers sold. Grain is cheaper still at the stalls for a while, and Dain has a full barn." }], 2500, 2500, [{ "day": 1998, "what": "heard", "id": "cheap_grain" }, { "day": 2004, "what":
    - FAIL VM16 one messenger at a time: while the war's man is about, nobody of the town runs up -- [{ "phase": "", "hearing": false, "spot": [(-10.0, -26.0), (-8.8, -26.0)], "event": false, "runner": "", "called": false, "why": "" }, "coming", {  }]
    - FAIL VM16b planted: without the rule he sets out beside the war's man -- { "phase": "", "hearing": false, "spot": [(-10.0, -26.0), (-8.8, -26.0)], "event": false, "runner": "", "called": false, "why": "" }
    - FAIL VM8 somebody finds him with the outcome -- ["", "", ""]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_trade_window | 3d5374487 | pass | 40 | 3.4 | 0 |
