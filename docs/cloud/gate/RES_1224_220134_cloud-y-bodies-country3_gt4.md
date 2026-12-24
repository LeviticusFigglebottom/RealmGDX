# Result 1224_220134_cloud-y-bodies-country3_gt4 (final)
- branch: claude/cloud-y-bodies-country; run on a205dee8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**data_tools is green on a205dee8, every gate.**

**test_place_bodies_stand part 1, 127 of 137, now with all fifteen kinds seen (2168 s, near the 2400 asked; three jobs on the box). Twelve kinds are green in every row; three are not:**
- **oracle_cave (4 rows):** as on 61661e52, nobody gets in by keys: he ends at (-570.5, 65.9, -946.0), the inside lies at (-548.2, 72.0, -948.6), 6 m higher. The two acts inside are 15 and 25 m short, and the prompt on foot is met 8 m short.
- **fishing_weir (2 rows):** the season, not the body: "The traps are frozen in. The work waits for the thaw." Both acts answer so, and the test counts no change. The journey's date is winter; the row could take the answer, or the kind ask for a thaw.
- **troll_bridge (4 rows):** it wears the nomad camp's place, and the prompts still say "the nomad camp" (BS2, BS9, BS11), so the rows find the wrong name. BS5 may come from the same: after the load the place has another body, with `did_gift` and `did_herd` of the camp kept beside `did: 0`. By the look of it the lent place, not the bridge; not tried on a bridge of its own.


**Part 2: not run to its end:** killed for memory after 2100 s; GT7 runs it on the newer e9cb4dfe (1224_224222_cloud-y-bodies-final).

What its log held before the kill (no verdict, but these rows were red), eight in all:
- **waterfall_grotto and cliff_dwellings: nobody walks in by keys** (BS6; the inside is 2.1 and 4.4 m higher than where he ends), as at the oracle's cave.
- waterfall_grotto: `ritual` and `rest` are 5 m short of their things, the prompt stays the grotto's own; tor `rest`: no prompt at 0.6 m.
- plague_pit `search` and cliff_dwellings `search`: the act is done and answers, but the body does not change; cliff_dwellings `view`: the key says "Search the ruin" there.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| data_tools | - | PASS | 1801 | 2.4 | 0 | - | a205dee8 |
| test_place_bodies_stand_part_1 | - | RED (exit 1) | 2214 | 4.5 | 0 | 372 | a205dee8 |

test_place_bodies_stand_part_1, the failing lines:
```
FAIL BS3 fishing_weir help done at the thing, and seen  [0.6 m short, '[@interact] Lend a hand for a few hours (5 copper)' (his words: 'Lend a hand for a few hours (5 copper)') | The traps are frozen in. The work waits for the thaw. / after dark: The traps are frozen in. The work waits for the thaw. | changed false]
FAIL BS3 fishing_weir buy done at the thing, and seen  [12.4 m short, '' (his words: 'Buy a string of fish (4 copper)') | The traps are frozen in. The work waits for the thaw. | changed false]
FAIL BS2 troll_bridge on foot by day  [2.9 m short, '[@interact] Approach the nomad camp']
FAIL BS11 troll_bridge at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the nomad camp' -> '[@interact] Dismount at the nomad camp', 0.0 m/s]
FAIL BS9 troll_bridge from the saddle he reads where he is  ['[@interact] Dismount at the nomad camp']
FAIL BS5 troll_bridge after a load it stands as it was left  [{ "did_gift": 2001, "did_herd": 2001 } ba455fc336dc57cf | { "did_gift": 2001, "did_herd": 2001 } 184241fcf1e6d57b | floor 52.250; its spec occupied { "did": { "gift": 0, "herd": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1 } relief 542879598 | intact { "did": { "gift": 0, "herd": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1 } relief 2930159307]
FAIL BS2 oracle_cave on foot by day  [8.0 m short, '[@interact] Ask a question at the oracle's cave']
FAIL BS3 oracle_cave name done at the thing, and seen  [15.0 m short, '[@interact] Ask a question at the oracle's cave' (his words: 'Scratch your name beside the others') | "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. / after dark: "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. | changed false]
FAIL BS3 oracle_cave gift done at the thing, and seen  [25.3 m short, '[@interact] Ask a question at the oracle's cave' (his words: 'Share food or leave a gift (3 copper)') | "Not that one. Not that one either, if you like your eyes." At the end she ties a bundle of witch herbs for you with red thread. | changed false]
FAIL BS6 oracle_cave he walks in by keys  [at (-570.5, 65.9, -946.0), its inside at (-548.2, 72.0, -948.6), tries 4]
test_place_bodies_stand: 127/137 passed
```
