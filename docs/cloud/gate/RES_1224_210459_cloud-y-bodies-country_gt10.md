# Result 1224_210459_cloud-y-bodies-country_gt10 (complete, by GT10)
- branch: claude/cloud-y-bodies-country @ 61661e52; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 5 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 6

**Taken by GT10, 21:06 UTC: test_place_bodies_stand part 3 and part 4, test_places_apart (Y_SEEDS=1,5,11), test_wild_places_data, test_sk_bodies, test_ct_bodies.** What is not named here is not mine.

**test_places_apart, 3 of 4, one fault of 113 places:** seed 5, the necromancer's tower wc:necromancer_tower:625_-35 stands under a shrine, one of nature's set pieces (PA3: the woods were told and it is there all the same). Y's own STATUS has the suite 4 of 4 on seeds 1, 5 and 11 on claude/cloud-y-bodies, so by that it comes with the country's ground (not run on that branch here). Bodies against bodies, sites, roads and water (PA1, PA2) are clean on all three seeds.

**test_place_bodies_stand: a part as asked walks 4 of its 14 kinds and no more.** Country 11 has two free places that can wear a missing kind; the test takes those and leaves the rest out (BS0 "4 of 14"). So "37 of 39" speaks for wayshrine, standing_stones, nomad_camp and hanging_tree in part 3, and for ice_shrine, giant_tree, hermit_cottage and mushroom_hollow in part 4; the other twenty kinds were not tried. Parts 1 and 2 on country 5 may well be the same (GT4). GT10 runs the twenty two at a time (rows "pair_..."), so each has a place.

Part 3, the one real red: **standing_stones, the ritual cannot be done** (BS3): "Touch the tallest stone as the sun goes down" says "The place keeps its secret until dusk", and the same words after dark, nothing changes. Its rest, the rider's prompt, F5 and F9 are green. It stood on a borrowed place (the sacrificial altar's); not shown whether that matters.

Part 4, the one real red: **mushroom_hollow is not the same after F5 and F9** (BS5): the store holds the same acts (did_caps, did_gift), but the voxels differ (fb65955a before, 4f7a5e00 after). Both reds, this and the standing stones' ritual, run once more in the row "both_reds".

The pairs (both kinds placed in each):
- slot_canyon, floodgate: 19 of 20. **slot_canyon cannot be walked into by keys** (BS6): four tries, he stands at (625.9, 34.9, 174.3), its inside is at (614.4, 34.9, 183.6), 14.8 m on. floodgate is green.

"both_reds":
- **standing_stones: red again, the same words at dusk and after dark. No chance.**
- **mushroom_hollow is green this time:** the same digest before (fb65955a) and after the load. In part 4 the digest after the load was another one (4f7a5e00), so it comes and goes; 1 of 2 runs, both under load. The body may not have been laid whole yet when it was read, a guess.

**21:54 UTC: superseded by ecd31571 (1224_215243). The pairs not begun are dropped;** the test there lets any place wear a missing kind, so all fourteen of a part are walked. glass_garden and mirage_pool were running and still end here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies_stand (part_3) | 61661e52 | **FAIL** rc=1 | 723 | 4.6 | 0 |
| test_place_bodies_stand (part_4) | 61661e52 | **FAIL** rc=1 | 707 | 4.2 | 0 |
| test_wild_places_data | 61661e52 | pass | 40 | 2.6 | 0 |
| test_places_apart | 61661e52 | **FAIL** rc=1 | 213 | 2.7 | 0 |
| test_sk_bodies | 61661e52 | pass | 145 | 2.7 | 0 |
| test_ct_bodies | 61661e52 | pass | 243 | 2.6 | 0 |
| test_place_bodies_stand (pair_slot_canyon+floodgate) | 61661e52 | **FAIL** rc=1 | 434 | 4.2 | 0 |
| test_place_bodies_stand (pair_woodcutters_camp+waterhole) | 61661e52 | pass | 580 | 4.3 | 0 |
| test_place_bodies_stand (pair_glass_garden+mirage_pool) | 61661e52 | pass | 388 | 4.4 | 0 |
| test_place_bodies_stand (both_reds) | 61661e52 | **FAIL** rc=1 | 551 | 4.3 | 0 |

**test_place_bodies_stand (part_3)** @ 61661e52 (rc=1, 723 s)
```
FAIL BS0 every kind asked for has a place in this country  [4 of 14]
FAIL BS3 standing_stones ritual done at the thing, and seen  [0.6 m short, '[@interact] Touch the tallest stone as the sun goes down' (his words: 'Touch the tallest stone as the sun goes down') | Nothing happens. The place keeps its secret until dusk. / after dark: Nothing happens. The place keeps its secret until dusk. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 32, "dropped": 29, "make_ms_max": 4434.741, "set_ms_max": 258.078, "faces": 34428 }]
```

**test_place_bodies_stand (part_4)** @ 61661e52 (rc=1, 707 s)
```
FAIL BS0 every kind asked for has a place in this country  [4 of 14]
FAIL BS5 mushroom_hollow after a load it stands as it was left  [{ "did_caps": 1997, "did_gift": 1997 } fb65955aabd08746 | { "did_caps": 1997, "did_gift": 1997 } 4f7a5e0096e57ebe | floor 67.113]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 25, "dropped": 22, "make_ms_max": 3837.277, "set_ms_max": 111.4, "faces": 28946 }]
```

**test_places_apart** @ 61661e52 (rc=1, 213 s)
```
FAIL PA3 no set piece of nature's stands on one of them (untold, 4 would)  [["seed 5 wc:necromancer_tower:625_-35 under nature\'s shrine"]]
```

**test_place_bodies_stand (pair_slot_canyon+floodgate)** @ 61661e52 (rc=1, 434 s)
```
FAIL BS6 slot_canyon he walks in by keys  [at (625.9, 34.9, 174.3), its inside at (614.4, 34.9, 183.6), tries 4]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 13, "dropped": 10, "make_ms_max": 5653.222, "set_ms_max": 47.169, "faces": 28540 }]
```

**test_place_bodies_stand (both_reds)** @ 61661e52 (rc=1, 551 s)
```
FAIL BS3 standing_stones ritual done at the thing, and seen  [0.6 m short, '[@interact] Touch the tallest stone as the sun goes down' (his words: 'Touch the tallest stone as the sun goes down') | Nothing happens. The place keeps its secret until dusk. / after dark: Nothing happens. The place keeps its secret until dusk. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 12, "dropped": 10, "make_ms_max": 4669.147, "set_ms_max": 50.231, "faces": 28854 }]
```
