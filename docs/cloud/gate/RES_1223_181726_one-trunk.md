# RES 1223_181726_one-trunk
- **Closed 24 Dec 00:40 UTC, incomplete: superseded, 460 rows never ran.** claude/one has moved to 37ceeb025; the trunk's rows are covered next by next5's core (RES_z-next5_core.md), which stands on 5db69a54a. What follows is all that was run. **in work, 460 to go**, GT7, 2026-12-23 20:10 UTC. claude/one 5db69a54a, the core profile, whole (after the playtest's round, as asked).
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

## Red
- `test_fix_companions` rc 1, 217 s, 0 SCRIPT ERROR, peak 3199 MB, 1 beside at start
    - FAIL FC1 the first-timer's E and first button take on only Maren; every other card shuts join, not first, with its reason  [joined=[] bad=["comp_maren", "comp_torin", "comp_vespera"] purse 130->130]
    - FAIL FC2 planted faults: Torin's terms wiped makes a second free join (caught); the Ledger's door is refused  [torin_free_join=false ledger=ask_in_person]
    - FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ]
    - FAIL FC7 a good deed earns Alden and he is named; the party cap of 4 keeps him waiting  [told=Word of what you did reaches Ser Alden of Oakhaven. He would ride with you now, if you ask him. hint=]
    - claude/one before it, 818bd4e47: RED too (rc 1): FAIL FC1 the first-timer's E and first button take on only Maren; every other card shuts join, not first, with its reason  [joined=[] bad=["comp_maren", "comp_torin", "comp_vespera"] purse 130->130] // FAIL FC2 planted faults: Torin's terms wiped makes a second free join (caught); the Ledger's door is refused  [torin_free_join=false ledger=ask_in_person] // FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ] // FAIL FC7 a good deed earns Alden and he is named; the party cap of 4 keeps him waiting  [told=Word of what you did reaches Ser Alden of Oakhaven. He would ride with you now, if you ask him. hint=] 201 s

## Green (seconds)
test_every_script_loads 121, test_two_journeys 365 (orphans/leak lines), input_lint 8, raw_rng_lint 16, mouse_capture_lint 8, test_home_land 816 (orphans/leak lines), shortcut_clash_lint 2
