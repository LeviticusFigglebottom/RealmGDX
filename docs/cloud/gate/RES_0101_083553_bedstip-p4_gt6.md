# Result 0101_083553_bedstip-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-db-heard @ a4116080; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_w_trading_days_live, 08:39 UTC. **What is not named here is free.**

**test_w_trading_days_live on a4116080: two rows red. TD1 is the test's own (the cause stands below); TD2 is older (see below).** His first night in Belorgard (the sixth) finds no bed: "no card at The Sunken Flagon", the key says "Look into the guest book", three tries each evening; from then on he stays there and TD2 (-1.0 a day) falls with it. TD3 and TD4 green; every night elsewhere (five) he has his bed.
**CORRECTION, 09:02 UTC: it is NOT Marta's greeting.** I wrote so at 08:46. The copy that would greet her first is red in the same way, and it never came to greet her: `first_visit()` is false in this journey, no first line waits for her.

**On batch 11 (fab4e31a) TD1 is green, ten beds in ten evenings, four of them at the Flagon; so TD1 is new since then, as said above.**
**TD2 is OLDER: red on batch 11 as well, -16.1 a day after bed, board and feed** (began with 150, ended with 64). He loses on many of his loads there: 9 iron bought for 202 and sold with a cloth for 163, 8 iron for 153 sold for 103, 7 iron for 166 sold for 117, though the road post named each as the one that pays. The last green runs on the hub are older (6cde8006, 9ea60e94). For W: a round of trade by the post's word does not feed a man any more. One run on each commit, and the days differ from run to run, so how much he loses is not firm.

**The cause of TD1, measured at 09:10 UTC: the room at the Flagon is asked for at its bar now, and the test still asks at the door.** In front of the Flagon, at the same place and hour (row "what_the_key_has"): batch 11 offers `town:valley:inn`, "Take a room at The Sunken Flagon", and he sleeps for 16; on a4116080 nothing of the house answers there.
 **The game is the same in both** (`TownLife.asked_at_its_bar`, e9946dc1a8 of 30 December, is in batch 11 too; I wrote otherwise for five minutes). What changed is how the tests begin: since T's 3260f0880a every shared journey has the town's own hall, as a player's has (test_flagon_door.gd:81); before, this one was played with the old room, whose door lets the bed. **So TD1 is the test's:** `_night` has to go in to the bar, as `_stand_at_the_bar` in `life_journey.gd` does for the other journeys. A copy that does so plays the ten days here next (row "asks_at_the_bar").

**PROVED, 09:20 UTC: the copy that asks at the bar has ten beds in ten evenings (TD1 green), five of them at the Flagon, 7 coppers a night.** The line for `_night`, before the key is pressed:
```
if TownLife.asked_at_its_bar(v, b):
	await LJ._stand_at_the_bar(self, v, 2)      # res://tests/life/life_journey.gd
else:
	await D.go_to(b)
```
**TD2 stays red with it: -1.4 a day** (150 at the beginning, 136 at the end), so that one is the trade's, not the bed's. **It is the iron:** seven loads of it cost him 969 and brought 815, six of the seven sold under what he paid (123 for 82, 182 for 112, 192 for 168); all his other loads together cost 1468 and brought 1708. On batch 11 the same (202 with a cloth for 163, 153 for 103, 166 for 117, 124 for 105). For W: what the road post and the keepers say of iron is not what the next market pays.

**On T's 8fabf5d2 (the join of the batch after) the suite is green whole, TD2 with +30.9 a day (0101_112628_t-newhall-a_gt6).** So what is said above of iron holds for a4116080 and batch 11, not for that join.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_w_trading_days_live | a4116080 | **FAIL** rc=1 | 377 | 6.0 | 0 |
| test_w_trading_days_live_gt6copy (greets_marta_first) | a4116080 | **FAIL** rc=1 | 432 | 6.1 | 0 |
| test_w_trading_days_live_gt6bed (what_the_key_has) | a4116080 | pass | 128 | 4.8 | 0 |
| test_w_trading_days_live_gt6bed (what_the_key_has) | fab4e31a | pass | 147 | 4.7 | 0 |
| test_w_trading_days_live_gt6bar (asks_at_the_bar) | a4116080 | **FAIL** rc=1 | 480 | 6.1 | 0 |

**test_w_trading_days_live** @ a4116080 (rc=1, 377 s)
```
  [FAIL] [TD1] every evening a bed, and never an empty purse -- 5 beds, least 100
  [FAIL] [TD2] the round feeds a man and his horse -- -1.0 a day after bed, board and feed
```

**test_w_trading_days_live_gt6copy (greets_marta_first)** @ a4116080 (rc=1, 432 s)
```
  [FAIL] [TD1] every evening a bed, and never an empty purse -- 5 beds, least 100
  [FAIL] [TD2] the round feeds a man and his horse -- -1.0 a day after bed, board and feed
```

test_w_trading_days_live_gt6copy (greets_marta_first) @ a4116080, lines asked for:
```
(none printed)
```

test_w_trading_days_live_gt6bed (what_the_key_has) @ a4116080, lines asked for:
```
TRY h 20.6 pos (-18.1, 3.07, -18.17) fwd_yaw -2.45 house (-19.0, 3.0, -19.25) prompt ''
   CAND rehost:smithy d 52.69 ang -170 reach 2.60 bias 0.0
   CAND rehost:campfire d 94.67 ang 82 reach 2.60 bias 0.0
   CAND rehost:quarry d 133.27 ang -53 reach 2.60 bias 0.0
   CAND rehost:prop:sparring_ring d 74.51 ang -158 reach 2.60 bias 0.0
   CAND rehost:prop:guild_strongbox d 48.12 ang -124 reach 2.60 bias 0.0
   CAND rehost:prop:war_council_table d 14.26 ang 34 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_trailhead d 120.38 ang 168 reach 2.60 bias 0.0
   CAND rehost:prop:herbalist_glade d 161.53 ang 174 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_blind d 235.24 ang -160 reach 2.60 bias 0.0
   CAND rehost:prop:road_patrol d 70.92 ang -137 reach 2.60 bias 0.0
   CAND rehost:prop:wandering_minstrel d 26.73 ang 90 reach 2.60 bias 0.0
   CAND rehost:waystone:grand_guild_post d 38.22 ang -169 reach 2.60 bias 0.0
   CAND rehost:waystone:civic_cathedral_board d 100.07 ang 73 reach 2.60 bias 0.0
   CAND rehost:waystone:admiralty_wayfarer_post d 33.12 ang 84 reach 2.60 bias 0.0
   CAND rehost:waystone:assize_exchequer_pillar d 23.70 ang -145 reach 2.60 bias 0.0
   CAND rehost:waystone:apothecary_physick_post d 122.15 ang -145 reach 2.60 bias 0.0
   CAND rehost:craft:forge d 52.11 ang -167 reach 2.60 bias 0.0
   CAND rehost:prop:flagon_kitchen d 5.26 ang -83 reach 2.60 bias 0.0
   CAND rehost:prop:wise_bench d 33.40 ang 134 reach 2.60 bias 0.0
   CAND rehost:prop:weavers_loom d 35.92 ang -111 reach 2.60 bias 0.0
   CAND rehost:prop:potters_yard d 50.78 ang 154 reach 2.60 bias 0.0
   CAND comp:ask:comp_alden d 1.75 ang 179 reach 2.40 bias 0.0
   CAND faction_hall d 30.34 ang -110 reach 2.60 bias 0.0
   CAND stories:past d 7.66 ang 156 reach 2.60 bias 25.0
   CAND deeds:board d 24.98 ang -120 reach 3.00 bias 0.0
   CAND deeds:granary d 42.38 ang -128 reach 6.50 bias 0.0
   AFTER card false ids []
TRY h 20.6 pos (-18.1, 3.0, -18.17) fwd_yaw -2.45 house (-19.0, 3.0, -19.25) prompt ''
   CAND rehost:smithy d 52.69 ang -170 reach 2.60 bias 0.0
   CAND rehost:campfire d 94.67 ang 82 reach 2.60 bias 0.0
   CAND rehost:quarry d 133.27 ang -53 reach 2.60 bias 0.0
   CAND rehost:prop:sparring_ring d 74.51 ang -158 reach 2.60 bias 0.0
   CAND rehost:prop:guild_strongbox d 48.12 ang -124 reach 2.60 bias 0.0
   CAND rehost:prop:war_council_table d 14.26 ang 34 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_trailhead d 120.38 ang 168 reach 2.60 bias 0.0
   CAND rehost:prop:herbalist_glade d 161.53 ang 174 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_blind d 235.24 ang -160 reach 2.60 bias 0.0
   CAND rehost:prop:road_patrol d 70.92 ang -137 reach 2.60 bias 0.0
   CAND rehost:prop:wandering_minstrel d 26.73 ang 90 reach 2.60 bias 0.0
   CAND rehost:waystone:grand_guild_post d 38.22 ang -169 reach 2.60 bias 0.0
   CAND rehost:waystone:civic_cathedral_board d 100.07 ang 73 reach 2.60 bias 0.0
   CAND rehost:waystone:admiralty_wayfarer_post d 33.12 ang 84 reach 2.60 bias 0.0
   CAND rehost:waystone:assize_exchequer_pillar d 23.70 ang -145 reach 2.60 bias 0.0
   CAND rehost:waystone:apothecary_physick_post d 122.15 ang -145 reach 2.60 bias 0.0
   CAND rehost:craft:forge d 52.11 ang -167 reach 2.60 bias 0.0
   CAND rehost:prop:flagon_kitchen d 5.26 ang -83 reach 2.60 bias 0.0
   CAND rehost:prop:wise_bench d 33.40 ang 134 reach 2.60 bias 0.0
   CAND rehost:prop:weavers_loom d 35.92 ang -111 reach 2.60 bias 0.0
   CAND rehost:prop:potters_yard d 50.78 ang 154 reach 2.60 bias 0.0
   CAND comp:ask:comp_alden d 1.75 ang 179 reach 2.40 bias 0.0
   CAND faction_hall d 30.34 ang -110 reach 2.60 bias 0.0
   CAND stories:past d 7.66 ang 156 reach 2.60 bias 25.0
   CAND deeds:board d 24.98 ang -120 reach 3.00 bias 0.0
   CAND deeds:granary d 42.38 ang -128 reach 6.50 bias 0.0
   AFTER card false ids []
TRY h 20.6 pos (-18.1, 3.0, -18.17) fwd_yaw -2.45 house (-19.0, 3.0, -19.25) prompt ''
   CAND rehost:smithy d 52.69 ang -170 reach 2.60 bias 0.0
   CAND rehost:campfire d 94.67 ang 82 reach 2.60 bias 0.0
   CAND rehost:quarry d 133.27 ang -53 reach 2.60 bias 0.0
   CAND rehost:prop:sparring_ring d 74.51 ang -158 reach 2.60 bias 0.0
   CAND rehost:prop:guild_strongbox d 48.12 ang -124 reach 2.60 bias 0.0
   CAND rehost:prop:war_council_table d 14.26 ang 34 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_trailhead d 120.38 ang 168 reach 2.60 bias 0.0
   CAND rehost:prop:herbalist_glade d 161.53 ang 174 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_blind d 235.24 ang -160 reach 2.60 bias 0.0
   CAND rehost:prop:road_patrol d 70.92 ang -137 reach 2.60 bias 0.0
   CAND rehost:prop:wandering_minstrel d 26.73 ang 90 reach 2.60 bias 0.0
   CAND rehost:waystone:grand_guild_post d 38.22 ang -169 reach 2.60 bias 0.0
   CAND rehost:waystone:civic_cathedral_board d 100.07 ang 73 reach 2.60 bias 0.0
   CAND rehost:waystone:admiralty_wayfarer_post d 33.12 ang 84 reach 2.60 bias 0.0
   CAND rehost:waystone:assize_exchequer_pillar d 23.70 ang -145 reach 2.60 bias 0.0
   CAND rehost:waystone:apothecary_physick_post d 122.15 ang -145 reach 2.60 bias 0.0
   CAND rehost:craft:forge d 52.11 ang -167 reach 2.60 bias 0.0
   CAND rehost:prop:flagon_kitchen d 5.26 ang -83 reach 2.60 bias 0.0
   CAND rehost:prop:wise_bench d 33.40 ang 134 reach 2.60 bias 0.0
   CAND rehost:prop:weavers_loom d 35.92 ang -111 reach 2.60 bias 0.0
   CAND rehost:prop:potters_yard d 50.78 ang 154 reach 2.60 bias 0.0
   CAND comp:ask:comp_alden d 1.75 ang 179 reach 2.40 bias 0.0
   CAND faction_hall d 30.34 ang -110 reach 2.60 bias 0.0
   CAND stories:past d 7.66 ang 156 reach 2.60 bias 25.0
   CAND deeds:board d 24.98 ang -120 reach 3.00 bias 0.0
   CAND deeds:granary d 42.38 ang -128 reach 6.50 bias 0.0
   AFTER card false ids []
ASKED -1 at 20.5833333333333
TRY h 20.6 pos (-18.1, 3.0, -18.17) fwd_yaw -2.45 house (-19.0, 3.0, -19.25) prompt ''
   CAND rehost:smithy d 52.69 ang -170 reach 2.60 bias 0.0
   CAND rehost:campfire d 94.67 ang 82 reach 2.60 bias 0.0
   CAND rehost:quarry d 133.27 ang -53 reach 2.60 bias 0.0
   CAND rehost:prop:sparring_ring d 74.51 ang -158 reach 2.60 bias 0.0
   CAND rehost:prop:guild_strongbox d 48.12 ang -124 reach 2.60 bias 0.0
   CAND rehost:prop:war_council_table d 14.26 ang 34 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_trailhead d 120.38 ang 168 reach 2.60 bias 0.0
   CAND rehost:prop:herbalist_glade d 161.53 ang 174 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_blind d 235.24 ang -160 reach 2.60 bias 0.0
   CAND rehost:prop:road_patrol d 70.92 ang -137 reach 2.60 bias 0.0
   CAND rehost:prop:wandering_minstrel d 26.73 ang 90 reach 2.60 bias 0.0
   CAND rehost:waystone:grand_guild_post d 38.22 ang -169 reach 2.60 bias 0.0
   CAND rehost:waystone:civic_cathedral_board d 100.07 ang 73 reach 2.60 bias 0.0
   CAND rehost:waystone:admiralty_wayfarer_post d 33.12 ang 84 reach 2.60 bias 0.0
   CAND rehost:waystone:assize_exchequer_pillar d 23.70 ang -145 reach 2.60 bias 0.0
   CAND rehost:waystone:apothecary_physick_post d 122.15 ang -145 reach 2.60 bias 0.0
   CAND rehost:craft:forge d 52.11 ang -167 reach 2.60 bias 0.0
   CAND rehost:prop:flagon_kitchen d 5.26 ang -83 reach 2.60 bias 0.0
   CAND rehost:prop:wise_bench d 33.40 ang 134 reach 2.60 bias 0.0
   CAND rehost:prop:weavers_loom d 35.92 ang -111 reach 2.60 bias 0.0
   CAND rehost:prop:potters_yard d 50.78 ang 154 reach 2.60 bias 0.0
   CAND comp:ask:comp_alden d 1.75 ang 179 reach 2.40 bias 0.0
   CAND faction_hall d 30.34 ang -110 reach 2.60 bias 0.0
   CAND stories:past d 7.66 ang 156 reach 2.60 bias 25.0
   CAND deeds:board d 24.98 ang -120 reach 3.00 bias 0.0
   CAND deeds:granary d 42.38 ang -128 reach 6.50 bias 0.0
   AFTER card false ids []
TRY h 20.6 pos (-18.1, 3.0, -18.17) fwd_yaw -2.45 house (-19.0, 3.0, -19.25) prompt ''
   CAND rehost:smithy d 52.69 ang -170 reach 2.60 bias 0.0
   CAND rehost:campfire d 94.67 ang 82 reach 2.60 bias 0.0
   CAND rehost:quarry d 133.27 ang -53 reach 2.60 bias 0.0
   CAND rehost:prop:sparring_ring d 74.51 ang -158 reach 2.60 bias 0.0
   CAND rehost:prop:guild_strongbox d 48.12 ang -124 reach 2.60 bias 0.0
   CAND rehost:prop:war_council_table d 14.26 ang 34 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_trailhead d 120.38 ang 168 reach 2.60 bias 0.0
   CAND rehost:prop:herbalist_glade d 161.53 ang 174 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_blind d 235.24 ang -160 reach 2.60 bias 0.0
   CAND rehost:prop:road_patrol d 70.92 ang -137 reach 2.60 bias 0.0
   CAND rehost:prop:wandering_minstrel d 26.73 ang 90 reach 2.60 bias 0.0
   CAND rehost:waystone:grand_guild_post d 38.22 ang -169 reach 2.60 bias 0.0
   CAND rehost:waystone:civic_cathedral_board d 100.07 ang 73 reach 2.60 bias 0.0
   CAND rehost:waystone:admiralty_wayfarer_post d 33.12 ang 84 reach 2.60 bias 0.0
   CAND rehost:waystone:assize_exchequer_pillar d 23.70 ang -145 reach 2.60 bias 0.0
   CAND rehost:waystone:apothecary_physick_post d 122.15 ang -145 reach 2.60 bias 0.0
   CAND rehost:craft:forge d 52.11 ang -167 reach 2.60 bias 0.0
   CAND rehost:prop:flagon_kitchen d 5.26 ang -83 reach 2.60 bias 0.0
   CAND rehost:prop:wise_bench d 33.40 ang 134 reach 2.60 bias 0.0
   CAND rehost:prop:weavers_loom d 35.92 ang -111 reach 2.60 bias 0.0
   CAND rehost:prop:potters_yard d 50.78 ang 154 reach 2.60 bias 0.0
   CAND comp:ask:comp_alden d 1.75 ang 179 reach 2.40 bias 0.0
   CAND faction_hall d 30.34 ang -110 reach 2.60 bias 0.0
   CAND stories:past d 7.66 ang 156 reach 2.60 bias 25.0
   CAND deeds:board d 24.98 ang -120 reach 3.00 bias 0.0
   CAND deeds:granary d 42.38 ang -128 reach 6.50 bias 0.0
   AFTER card false ids []
TRY h 20.6 pos (-18.1, 3.0, -18.17) fwd_yaw -2.45 house (-19.0, 3.0, -19.25) prompt ''
   CAND rehost:smithy d 52.69 ang -170 reach 2.60 bias 0.0
   CAND rehost:campfire d 94.67 ang 82 reach 2.60 bias 0.0
   CAND rehost:quarry d 133.27 ang -53 reach 2.60 bias 0.0
   CAND rehost:prop:sparring_ring d 74.51 ang -158 reach 2.60 bias 0.0
   CAND rehost:prop:guild_strongbox d 48.12 ang -124 reach 2.60 bias 0.0
   CAND rehost:prop:war_council_table d 14.26 ang 34 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_trailhead d 120.38 ang 168 reach 2.60 bias 0.0
   CAND rehost:prop:herbalist_glade d 161.53 ang 174 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_blind d 235.24 ang -160 reach 2.60 bias 0.0
   CAND rehost:prop:road_patrol d 70.92 ang -137 reach 2.60 bias 0.0
   CAND rehost:prop:wandering_minstrel d 26.73 ang 90 reach 2.60 bias 0.0
   CAND rehost:waystone:grand_guild_post d 38.22 ang -169 reach 2.60 bias 0.0
   CAND rehost:waystone:civic_cathedral_board d 100.07 ang 73 reach 2.60 bias 0.0
   CAND rehost:waystone:admiralty_wayfarer_post d 33.12 ang 84 reach 2.60 bias 0.0
   CAND rehost:waystone:assize_exchequer_pillar d 23.70 ang -145 reach 2.60 bias 0.0
   CAND rehost:waystone:apothecary_physick_post d 122.15 ang -145 reach 2.60 bias 0.0
   CAND rehost:craft:forge d 52.11 ang -167 reach 2.60 bias 0.0
   CAND rehost:prop:flagon_kitchen d 5.26 ang -83 reach 2.60 bias 0.0
   CAND rehost:prop:wise_bench d 33.40 ang 134 reach 2.60 bias 0.0
   CAND rehost:prop:weavers_loom d 35.92 ang -111 reach 2.60 bias 0.0
   CAND rehost:prop:potters_yard d 50.78 ang 154 reach 2.60 bias 0.0
   CAND comp:ask:comp_alden d 1.75 ang 179 reach 2.40 bias 0.0
   CAND faction_hall d 30.34 ang -110 reach 2.60 bias 0.0
   CAND stories:past d 7.66 ang 156 reach 2.60 bias 25.0
   CAND deeds:board d 24.98 ang -120 reach 3.00 bias 0.0
   CAND deeds:granary d 42.38 ang -128 reach 6.50 bias 0.0
   AFTER card false ids []
ASKED -1 at 20.6333333333333
```

test_w_trading_days_live_gt6bed (what_the_key_has) @ fab4e31a, lines asked for:
```
TRY h 20.6 pos (-18.21, 3.0, -18.1) fwd_yaw -2.54 house (-19.0, 3.0, -19.25) prompt '[@interact] Take a room at The Sunken Flagon'
   CAND rehost:smithy d 52.72 ang -165 reach 2.60 bias 0.0
   CAND rehost:campfire d 94.54 ang 87 reach 2.60 bias 0.0
   CAND rehost:quarry d 133.37 ang -48 reach 2.60 bias 0.0
   CAND rehost:prop:sparring_ring d 74.56 ang -153 reach 2.60 bias 0.0
   CAND rehost:prop:guild_strongbox d 48.23 ang -119 reach 2.60 bias 0.0
   CAND rehost:prop:war_council_table d 14.18 ang 39 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_trailhead d 120.36 ang 174 reach 2.60 bias 0.0
   CAND rehost:prop:herbalist_glade d 161.52 ang 180 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_blind d 235.29 ang -155 reach 2.60 bias 0.0
   CAND rehost:prop:road_patrol d 71.01 ang -132 reach 2.60 bias 0.0
   CAND rehost:prop:wandering_minstrel d 26.60 ang 95 reach 2.60 bias 0.0
   CAND rehost:waystone:grand_guild_post d 38.25 ang -163 reach 2.60 bias 0.0
   CAND rehost:waystone:civic_cathedral_board d 99.94 ang 78 reach 2.60 bias 0.0
   CAND rehost:waystone:admiralty_wayfarer_post d 32.99 ang 89 reach 2.60 bias 0.0
   CAND rehost:waystone:assize_exchequer_pillar d 23.78 ang -139 reach 2.60 bias 0.0
   CAND rehost:waystone:apothecary_physick_post d 122.23 ang -139 reach 2.60 bias 0.0
   CAND rehost:craft:forge d 52.15 ang -162 reach 2.60 bias 0.0
   CAND rehost:prop:flagon_kitchen d 5.38 ang -78 reach 2.60 bias 0.0
   CAND rehost:prop:wise_bench d 33.31 ang 139 reach 2.60 bias 0.0
   CAND rehost:prop:weavers_loom d 36.04 ang -106 reach 2.60 bias 0.0
   CAND rehost:prop:potters_yard d 50.73 ang 160 reach 2.60 bias 0.0
   CAND comp:ask:comp_alden d 1.76 ang -171 reach 2.40 bias 0.0
   CAND faction_hall d 30.47 ang -105 reach 2.60 bias 0.0
   CAND town:valley:inn d 1.40 ang 0 reach 3.20 bias 15.0
   CAND town:kin:caller d 37.96 ang 141 reach 3.00 bias 15.0
   CAND stories:past d 7.61 ang 162 reach 2.60 bias 25.0
   CAND deeds:board d 25.10 ang -114 reach 3.00 bias 0.0
   CAND deeds:granary d 42.49 ang -122 reach 6.50 bias 0.0
   AFTER card true ids ["beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "leave"]
ASKED 16 at 7.0
TRY h 20.5 pos (-18.21, 3.0, -18.1) fwd_yaw -2.54 house (-19.0, 3.0, -19.25) prompt '[@interact] Take a room at The Sunken Flagon'
   CAND rehost:smithy d 52.72 ang -165 reach 2.60 bias 0.0
   CAND rehost:campfire d 94.54 ang 87 reach 2.60 bias 0.0
   CAND rehost:quarry d 133.37 ang -48 reach 2.60 bias 0.0
   CAND rehost:prop:sparring_ring d 74.56 ang -153 reach 2.60 bias 0.0
   CAND rehost:prop:guild_strongbox d 48.23 ang -119 reach 2.60 bias 0.0
   CAND rehost:prop:war_council_table d 14.18 ang 39 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_trailhead d 120.36 ang 174 reach 2.60 bias 0.0
   CAND rehost:prop:herbalist_glade d 161.52 ang 180 reach 2.60 bias 0.0
   CAND rehost:prop:hunters_blind d 235.29 ang -155 reach 2.60 bias 0.0
   CAND rehost:prop:road_patrol d 71.01 ang -132 reach 2.60 bias 0.0
   CAND rehost:prop:wandering_minstrel d 26.60 ang 95 reach 2.60 bias 0.0
   CAND rehost:waystone:grand_guild_post d 38.25 ang -163 reach 2.60 bias 0.0
   CAND rehost:waystone:civic_cathedral_board d 99.94 ang 78 reach 2.60 bias 0.0
   CAND rehost:waystone:admiralty_wayfarer_post d 32.99 ang 89 reach 2.60 bias 0.0
   CAND rehost:waystone:assize_exchequer_pillar d 23.78 ang -139 reach 2.60 bias 0.0
   CAND rehost:waystone:apothecary_physick_post d 122.23 ang -139 reach 2.60 bias 0.0
   CAND rehost:craft:forge d 52.15 ang -162 reach 2.60 bias 0.0
   CAND rehost:prop:flagon_kitchen d 5.38 ang -78 reach 2.60 bias 0.0
   CAND rehost:prop:wise_bench d 33.31 ang 139 reach 2.60 bias 0.0
   CAND rehost:prop:weavers_loom d 36.04 ang -106 reach 2.60 bias 0.0
   CAND rehost:prop:potters_yard d 50.73 ang 160 reach 2.60 bias 0.0
   CAND comp:ask:comp_alden d 1.76 ang -171 reach 2.40 bias 0.0
   CAND faction_hall d 30.47 ang -105 reach 2.60 bias 0.0
   CAND town:valley:inn d 1.40 ang 0 reach 3.20 bias 15.0
   CAND town:kin:caller d 34.95 ang 139 reach 3.00 bias 15.0
   CAND stories:past d 7.61 ang 162 reach 2.60 bias 25.0
   CAND deeds:board d 25.10 ang -114 reach 3.00 bias 0.0
   CAND deeds:granary d 42.49 ang -122 reach 6.50 bias 0.0
   AFTER card true ids ["beds", "buy", "sell", "act:hearth_tales", "act:haunted_chamber", "act:wash_pots", "act:lift_purse", "rhythm:feast:valley:inn", "leave"]
ASKED 16 at 7.0
```

**test_w_trading_days_live_gt6bar (asks_at_the_bar)** @ a4116080 (rc=1, 480 s)
```
  [FAIL] [TD2] the round feeds a man and his horse -- -1.4 a day after bed, board and feed
```

test_w_trading_days_live_gt6bar (asks_at_the_bar) @ a4116080, lines asked for:
```
    GT6COPY at the bar: true
    GT6COPY at the bar: true
    GT6COPY at the bar: true
    GT6COPY at the bar: true
    GT6COPY at the bar: true
```
