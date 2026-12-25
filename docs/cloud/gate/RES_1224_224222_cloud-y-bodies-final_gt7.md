# RES 1224_224222_cloud-y-bodies-final_gt7
- **FINAL**, GT7, 2026-12-25 21:44 UTC. claude/cloud-y-bodies-country e9cb4dfeb. **Taken by GT7, 22:44 UTC: test_wild_places_reach, test_wild_places_journey, test_n_horse_e2e, test_place_bodies_stand parts 1 and 2.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 3 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 5 suites.

- **`test_wild_places_journey` WJ2:** the toast "Found: The wayside shrine" does come, but the test holds the last found, `wp:hillfort`, which came into view on the same walk and has no journal line and no pin in what the test reads. Either the hillfort is found without its line and pin, or the test must ask for the shrine by name. It was green on join8 2d5f2a343 (GT6).
- `test_place_bodies_stand` part 1 was killed for memory after 280 s (three country journeys of 4 GB at once), no verdict; it runs again.
- `test_n_horse_e2e` is green here: HK07, red on join7, is cured.
- **For worldgen and T, a fault of the game, not of the bodies (part 1, twice): `SCRIPT ERROR: Trying to assign invalid previously freed instance`, `region_pager.gd:1622`, `_drop_site_out`.** `var n: Node = run.out.get(nk)` assigns to a typed variable before `is_instance_valid(n)` is asked; when the node or body of a site was freed meanwhile, the line throws and `run.out = {}` below it never runs. The cause is proved in a ten-line script outside the game (same error, the rest of the function never runs); untyped it runs through. The mend itself has not been tried in the pager. Leave the variable untyped (`var n = run.out.get(nk)`) and ask `is_instance_valid(n)` first. The file is byte for byte the same on claude/cloud-t-switch d7bfed25c. It came once while the ground was changed under a set down hero, once at a save (F5).
- Part 1, 127 of 137, the reds: **fishing_weir** help and buy ("The traps are frozen in. The work waits for the thaw.", so winter shuts both); **troll_bridge** BS2, BS5, BS9, BS11 (the nomad camp beside it takes the prompt); **oracle_cave** BS2, BS3; BS7 is the SCRIPT ERROR above.
- Part 2, 131 of 140, the reds: **waterfall_grotto** ledge, ritual, rest, and no way in by keys (BS6); **tor** rest; **plague_pit** search; **cliff_dwellings** view, and BS6.

## Red
- `test_wild_places_journey` rc 1, 373 s, 0 SCRIPT ERROR, peak 4310 MB, 1 beside at start
    - FAIL WJ2 walking out to the shrine finds it: a toast, a journal line and a map pin  [toasts ["Found: The old battlefield", "Found: The wayside shrine", "Found: The hillfort"] found { "id": "wp:hillfort", "journal": "", "pin": "" }]
- `test_place_bodies_stand:part1` rc -9 (killed, memory?), 280 s, 0 SCRIPT ERROR, peak 3886 MB, 2 beside at start
    - no FAIL line; last lines:
    - ValleyWorld arrival: Actor1001 held at (-414.31, 7.94, 276.36) until the ground there is live
    -     HITCH 11034 ms at d1 15:04 ()
    -     HITCH 5755 ms at d1 15:04 ()
    -     HITCH 5238 ms at d1 15:04 ()
    -     HITCH 4148 ms at d1 15:04 ()
    -     HITCH 8124 ms at d1 15:04 ()
- `test_place_bodies_stand:part1` rc 1, 2077 s, 2 SCRIPT ERROR, peak 4913 MB, 1 beside at start
    - SCRIPT ERROR: Trying to assign invalid previously freed instance.
    - SCRIPT ERROR: Trying to assign invalid previously freed instance.
    - FAIL BS3 fishing_weir help done at the thing, and seen  [0.7 m short, '[@interact] Lend a hand for a few hours (5 copper)' (his words: 'Lend a hand for a few hours (5 copper)') | The traps are frozen in. The work waits for the thaw. / after dark: The traps are frozen in. The work waits for the thaw. | changed false]
    - FAIL BS3 fishing_weir buy done at the thing, and seen  [12.4 m short, '' (his words: 'Buy a string of fish (4 copper)') | The traps are frozen in. The work waits for the thaw. | changed false]
    - FAIL BS2 troll_bridge on foot by day  [2.9 m short, '[@interact] Approach the nomad camp']
    - FAIL BS11 troll_bridge at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the nomad camp' -> '[@interact] Dismount at the nomad camp', 0.0 m/s]
    - FAIL BS9 troll_bridge from the saddle he reads where he is  ['[@interact] Dismount at the nomad camp']
    - FAIL BS5 troll_bridge after a load it stands as it was left  [{ "did_gift": 2001, "did_herd": 2001 } 44e709a26c8c49c3 | { "did_gift": 2001, "did_herd": 2001 } 184241fcf1e6d57b | floor 52.250; its spec occupied { "did": { "gift": 0, "herd": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1 } relief 542879598 | intact { "did": { "gif
    - FAIL BS2 oracle_cave on foot by day  [8.3 m short, '[@interact] Ask a question at the oracle's cave']
    - FAIL BS3 oracle_cave name done at the thing, and seen  [15.3 m short, '[@interact] Ask a question at the oracle's cave' (his words: 'Scratch your name beside the others') | "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. / after dark: "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs 
    - FAIL BS3 oracle_cave gift done at the thing, and seen  [14.9 m short, '[@interact] Ask a question at the oracle's cave' (his words: 'Share food or leave a gift (3 copper)') | "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. | changed false]
    - FAIL BS7 no SCRIPT ERROR; never through the floor  [2 ["region_pager.gd:1622 RegionPager._drop_site_out Trying to assign invalid previously freed instance. ", "region_pager.gd:1622 RegionPager._drop_site_out Trying to assign invalid previously freed instance. "] falls 0; { "built": 95, "dropped": 88, "make_ms_max": 5611.647, "set_ms_max": 214.394, "faces": 73630 }]
- `test_place_bodies_stand:part2` rc 1, 2612 s, 0 SCRIPT ERROR, peak 4816 MB, 2 beside at start
    - FAIL BS3 waterfall_grotto ledge done at the thing, and seen  [10.7 m short, '[@interact] Stand in the spray of the falls' (his words: 'Reach behind the curtain of water') | You sit until your breath is slow. Your hurts ache less. / after dark: You sit until your breath is slow. Your hurts ache less. | changed false]
    - FAIL BS3 waterfall_grotto ritual done at the thing, and seen  [5.3 m short, '[@interact] Stand in the spray of the falls' (his words: 'Let the spray wash the road off your face') | You sit until your breath is slow. Your hurts ache less. | changed false]
    - FAIL BS3 waterfall_grotto rest done at the thing, and seen  [3.7 m short, '[@interact] Stand in the spray of the falls' (his words: 'Sit a while and rest') | You sit until your breath is slow. Your hurts ache less. | changed false]
    - FAIL BS6 waterfall_grotto he walks in by keys  [at (349.7, 16.7, 11.0), its inside at (355.2, 18.8, 2.3), tries 4]
    - FAIL BS3 tor rest done at the thing, and seen  [0.7 m short, '' (his words: 'Sit a while and rest') | From up here you see the roads, the smoke of the town, the dark of the woods. (Far sight: you know where to look: places near are on your map.) From what you learnt you mark the mirror pond on your map. / after dark: From up here you see the roads, the smoke of the town, the dark of the woods. (Far sight: you know wh
    - FAIL BS3 plague_pit search done at the thing, and seen  [0.7 m short, '[@interact] Search the dead' (his words: 'Search the dead') | In the lime at the edge, where they threw down the clothes, you find a dead man's purse and ring. You wash your hands twice. | changed false]
    - FAIL BS3 cliff_dwellings view done at the thing, and seen  [1.0 m short, '[@interact] Search the ruin' (his words: 'Climb up for the view') | In a back room with a swept floor you find a carved token. Somebody swept it lately. / after dark: Picked clean. Someone was here before you, or you were. | changed true]
    - FAIL BS3 cliff_dwellings search done at the thing, and seen  [0.7 m short, '[@interact] Search the ruin' (his words: 'Search the ruin') | Picked clean. Someone was here before you, or you were. | changed false]
    - FAIL BS6 cliff_dwellings he walks in by keys  [at (895.7, 79.6, -144.9), its inside at (896.3, 84.0, -144.6), tries 4]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_wild_places_reach | e9cb4dfeb | pass | 269 | 4.0 | yes |
| test_n_horse_e2e | e9cb4dfeb | pass | 411 | 4.4 | yes |
