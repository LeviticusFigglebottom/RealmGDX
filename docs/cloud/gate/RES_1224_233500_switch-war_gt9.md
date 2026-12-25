# Result 1224_233500_switch-war_gt9 (complete, by GT9)
- branch: claude/cloud-t-switch @ d7bfed25; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **18 pass, 23 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 39

**Taken by GT9, 23:30 UTC, the whole war list, begun at once.** REALM_REGION is unset, so the open country is ON; a red row runs once more on the same sha with REALM_REGION=0 (named so in the table).

**From 00:08 UTC on (INBOX_GT9) what had not begun runs on claude/pc-country-on 4d04747b;** the column "commit" says which. Comparisons with REALM_REGION=0 run on the sha of the red row.

**test_war_preset_frontier, 7 of 8, not the switch's:** the same row is red with REALM_REGION=0 ("the battle is fought and the ruler, who stayed, hears of it", no word comes). It was red on next5 on 23 December too.

**test_war_preset_bound, 2 of 3, not the switch's:** the same row is red with REALM_REGION=0, and was on next5 on 23 December: the card says "The wars here are yours to begin" where the test wants a seed on which no war can be declared.

**test_war_preset_wide, 12 of 13:** "the league was called by the click". Known red on next5 on 23 December; the run with REALM_REGION=0 follows.

The run of test_war_preset_wide with REALM_REGION=0 is red with the same row: not the switch's.

**test_siege_host, 14 of 21: THE SWITCH'S, and it matters to a player who rules.** On the same sha 4d04747b it is red twice with the country on (rows "" and "again", the same first row both times) and green with REALM_REGION=0. A ruler who rides to the town his host besieges does not arrive there: asked for settlement 216172782113783818 (Halidor) the session says 216172782113783835. The other six red rows follow from it: no climb, the town is not taken, no ruins and no burnt houses after.
**Likely cause, read from the code and not proved by a cure:** `ValleyEconomyBinding.follow_place` (scenes/valley/valley_economy_binding.gd, about line 431) does nothing without the region. `ValleyWarCampaign.ride` travels to a town that is no hamlet of this country, sets `active_settlement_id` to it and builds it with `_rebuild_world_for_hamlet(0)`, on Belorgard's page. `hamlet_containing` then finds him on that page and writes Belorgard's id back over the besieged town's. A town outside the roster that he rode to would have to be left alone there. Anything else that uses the `travel_settlement` command to a town abroad may show the same. test_siege_town is green with the country on.

**test_enlist_serve does not end with the country on: twice, at the same moment; with REALM_REGION=0 it ends in 369 s. The switch brings it out, but it is a trap in the test and no fault a player meets.** After the first battle he is to wait at the inn for the next drum. A scratch copy that prints what is before him says: he stands at the Flagon's door where he should, but Wendel Marsh stands 2.8 m in front of him and takes the key (target "talk:wendel_marsh"), so the inn's card never opens. No time passes, so Wendel never goes away, and `_wait` asks for ever. A player takes a step aside. For the test: `_flagon` (test_enlist_journey.gd:193) should try from another side when the key's target is a person, and `_wait` should give up after some tries. The two rows rc=-15 are my stopping it. Everything before that moment is green but for the word below.

**One word is behind test_war_march, test_envoys and every red row of the enlist suites (TERMS, DRUM, AMEND, ROLL, DISCHARGE, WALK): not the switch.** The cards say "coppers" now where the tests want "copper" or "coin" ("10 coppers a day", "asks 400 coppers", "Pay the deserter's fine (70 coppers)"). The numbers are all there. **Mended on `claude/cloud-gt9-coppers` f0e7823e** (4d04747b and nothing but the wording in test_enlist_journey.gd, test_war_campaign_journey.gd line 507 and test_envoys.gd line 133); the rows "mended" below run on it: test_enlist_peace, test_enlist_field, test_enlist_walk, test_war_march and test_envoys are green so. One line of mine was wrong and is taken back in **cfb71d7e, the tip to take**: the told line in RISE still says "15 copper a day" (line 458).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_war_march | d7bfed25 | **FAIL** rc=1 | 444 | 4.4 | 0 |
| test_war_stay | d7bfed25 | pass | 425 | 4.4 | 0 |
| test_war_recall | d7bfed25 | pass | 283 | 4.1 | 0 |
| test_war_lose | d7bfed25 | pass | 295 | 4.1 | 0 |
| test_war_walls | d7bfed25 | pass | 658 | 4.2 | 0 |
| test_small_crown | 4d04747b | pass | 500 | 4.6 | 0 |
| test_war_brought | d7bfed25 | pass | 667 | 4.6 | 0 |
| test_envoys | d7bfed25 | **FAIL** rc=1 | 650 | 4.6 | 0 |
| test_war_preset_dark | d7bfed25 | pass | 337 | 4.3 | 0 |
| test_war_preset_cities | d7bfed25 | pass | 265 | 4.1 | 0 |
| test_war_preset_frontier | d7bfed25 | **FAIL** rc=1 | 273 | 4.3 | 0 |
| test_war_preset_wide | d7bfed25 | **FAIL** rc=1 | 536 | 4.5 | 0 |
| test_war_preset_bound | d7bfed25 | **FAIL** rc=1 | 293 | 4.1 | 0 |
| test_war_preset_old | 4d04747b | pass | 317 | 4.1 | 0 |
| test_siege_host | 4d04747b | **FAIL** rc=1 | 456 | 4.4 | 0 |
| test_siege_town | 4d04747b | pass | 636 | 4.3 | 0 |
| test_three_crowns | 4d04747b | pass | 295 | 4.3 | 0 |
| test_enlist_serve | 4d04747b | **FAIL** rc=-15 | 2189 | 4.1 | 0 |
| test_enlist_field | 4d04747b | **FAIL** rc=1 | 259 | 4.3 | 0 |
| test_enlist_miss | 4d04747b | **FAIL** rc=1 | 231 | 3.9 | 0 |
| test_enlist_fell | 4d04747b | **FAIL** rc=1 | 255 | 3.9 | 0 |
| test_enlist_peace | 4d04747b | **FAIL** rc=1 | 265 | 4.1 | 0 |
| test_enlist_walk | 4d04747b | **FAIL** rc=1 | 273 | 4.4 | 0 |
| test_enlist_frontier | 4d04747b | **FAIL** rc=1 | 345 | 4.1 | 0 |
| test_enlist_absent | 4d04747b | **FAIL** rc=1 | 205 | 3.9 | 0 |
| test_war_is_named | 4d04747b | pass | 169 | 3.9 | 0 |
| test_war_march (REALM_REGION=0) | d7bfed25 | **FAIL** rc=1 | 291 | 4.2 | 0 |
| test_envoys (REALM_REGION=0) | d7bfed25 | **FAIL** rc=1 | 453 | 4.5 | 0 |
| test_war_preset_frontier (REALM_REGION=0) | d7bfed25 | **FAIL** rc=1 | 207 | 4.0 | 0 |
| test_war_preset_bound (REALM_REGION=0) | d7bfed25 | **FAIL** rc=1 | 203 | 4.0 | 0 |
| test_war_preset_wide (REALM_REGION=0) | d7bfed25 | **FAIL** rc=1 | 453 | 4.5 | 0 |
| test_siege_host (REALM_REGION=0) | 4d04747b | pass | 335 | 4.3 | 0 |
| test_enlist_field (REALM_REGION=0) | 4d04747b | **FAIL** rc=1 | 217 | 3.8 | 0 |
| test_siege_host (again) | 4d04747b | **FAIL** rc=1 | 369 | 4.3 | 0 |
| test_enlist_peace (mended) | f0e7823e | pass | 271 | 4.1 | 0 |
| test_enlist_field (mended) | f0e7823e | pass | 259 | 4.1 | 0 |
| test_enlist_walk (mended) | f0e7823e | pass | 301 | 4.4 | 0 |
| test_war_march (mended) | f0e7823e | pass | 377 | 4.5 | 0 |
| test_envoys (mended) | f0e7823e | pass | 592 | 4.5 | 0 |
| test_enlist_serve (REALM_REGION=0) | 4d04747b | **FAIL** rc=1 | 369 | 4.2 | 0 |
| test_enlist_serve (mended) | f0e7823e | **FAIL** rc=-15 | 823 | 4.2 | 0 |

**test_war_march** @ d7bfed25 (rc=1, 444 s)
```
FAIL [MARCH] the march card names both hosts and the war's daily cost  (The host marches / the Empire of Vararford against the Holy See of Caeloias / Leave /  / The levy falls in behind the banners on the road toward Torenfell. You said you would march with it: the hours pass on the road until the hosts meet, and you and your band stand in its line. Or stay, and hear th)
```

**test_envoys** @ d7bfed25 (rc=1, 650 s)
```
FAIL [EMBASSY] the card says who asks what, both hosts, and until when  (A tribute is asked / the Empire of Vararford / Leave /  / The envoy of the Empire of Vararford does not sit down. "My lord asks 400 coppers, for the peace between us, and does not ask it twice." Sent home without it, they may come back with their host. He waits until 00:00, 5 days from now; silence sends him home too. / Their ruler / Dagna of Pellorwick / Can call out / 597 men / Our host / 81 men /  /  / Pay the tribute / 400 coppers; the crown's standing suffers a little, and their ruler is content / Send him home witho
```

**test_war_preset_frontier** @ d7bfed25 (rc=1, 273 s)
```
FAIL [FRONTIER] the battle is fought and the ruler, who stayed, hears of it  ([])
```

**test_war_preset_wide** @ d7bfed25 (rc=1, 536 s)
```
FAIL [CALL] the league was called by the click
```

**test_war_preset_bound** @ d7bfed25 (rc=1, 293 s)
```
FAIL [BOUND] the card says before the start that no war can be declared  (A Great Crown / The Chiefdom of Norothas, under Katla of Lorarbrook / 12 towns, 8,518 people, 278,819 in the treasury. / Your strongest neighbour, the Kingdom of Varenmar, can call out 120 men to your 212. The wars here are yours to begin, and yours to pay for.)
```

**test_siege_host** @ 4d04747b (rc=1, 456 s)
```
FAIL [HOST] the ride takes the player to the besieged town  (ride:216172782113783818; at 216172782113783835)
FAIL [HOST] what the player does at the walls moves the Chronicle's own siege  ({ "storm": 1 })
FAIL [HOST] the climb: up the ladder or through the breach by the interact key, and the fight goes on inside  (0 climbs in 1 storms)
FAIL [HOST] the town is taken  (after 1 days: {  })
FAIL [HOST] AFTER: bread is dearer than the Chronicle's own price for days (or at the most a stall may ask)  (grain 6, Chronicle 3, shortage 0.00)
FAIL [HOST] AFTER: the works lie in ruins, the camp is gone
FAIL [HOST] AFTER: houses stand burnt when the town is next built  ([])
```

**test_enlist_serve** @ 4d04747b (rc=-15, 2189 s)
```
FAIL [SERVE] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Kingdom of Zanaeholt / Serjeant Tilda Crane, for the Kingdom of Zanaeholt / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with the host and stand in its line. At war with the Kingdom of Haledor. Its host, 64 strong, lies before Zanuthas, 1.6 km from here; the drum calls companies to the lines. By the Burning B
FAIL [DRUM] the card names both hosts, what is asked, and what staying away costs  (The drum beats: fall in / the Kingdom of Zanaeholt against the Kingdom of Haledor / Leave /  / Your company goes to relieve the men in the siege lines. You fall in now and walk out by the road; the garrison comes out at the trenches most nights. You stand in the line until it is thrown back or you are. Leaving it while it fights is desertion. / Our host / 64 men / Before / Zanuthas, 1.6 km /  /  / Fall in and march / Some hours on the road / Do not answer / 20 coppers from your pay and a mark against you / )
FAIL [RISE] the serjeant's roll has him so  (The Recruiting Serjeant / Serjeant Tilda Crane, for the Kingdom of Zanaeholt / Leave /  / "File-leader in the host of the Kingdom of Zanaeholt, until day 1087," Serjeant Tilda Crane reads from the roll. At war with the Kingdom of Haledor. Its host, 64 strong, lies before Zanuthas, 1.6 km from here; the drum calls companies to the lines. / Your rank / File-leader / The wage / 15 coppers a day / Next roll / by day 1083 (today is day 1080) / In the line / battles 1, marks 4; serjeant at 9 marks and 2 battles /  /  / Answer the roll / Nothing is due bef
```

**test_enlist_field** @ 4d04747b (rc=1, 259 s)
```
FAIL [FIELD] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Kingdom of Rosenthas / Serjeant Madoc Redhand, for the Kingdom of Rosenthas / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with the host and stand in its line. At war with the Holy See of Lorunias. Its host, 43 strong, lies before Torunholt, 0.7 km from here; the drum calls companies to the lines. / The wage 
FAIL [AMEND] at the post: the fine or the days, in numbers; no terms offered to a deserter  (The Recruiting Serjeant / Serjeant Madoc Redhand, for the Kingdom of Rosenthas / Leave /  / Serjeant Madoc Redhand looks at you for a long moment. "The roll of the Kingdom of Rosenthas has you as a deserter. Pay, or come back into the ranks and serve what you owe. Or run, and see how far." / The fine / 70 coppers / Or serve / 7 days /  /  / Pay the deserter's fine (70 coppers) / Your name is struck clean; the watch is told / Go back into the ranks for 7 days / As a footman at 10 coppers a day, n)
```

**test_enlist_miss** @ 4d04747b (rc=1, 231 s)
```
FAIL [MISS] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Kingdom of Zanaeholt / Serjeant Tilda Crane, for the Kingdom of Zanaeholt / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with the host and stand in its line. At war with the Kingdom of Haledor. Its host, 64 strong, lies before Zanuthas, 1.6 km from here; the drum calls companies to the lines. By the Burning Br
```

**test_enlist_fell** @ 4d04747b (rc=1, 255 s)
```
FAIL [FELL] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Kingdom of Zanaeholt / Serjeant Tilda Crane, for the Kingdom of Zanaeholt / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with the host and stand in its line. At war with the Kingdom of Haledor. Its host, 64 strong, lies before Zanuthas, 1.6 km from here; the drum calls companies to the lines. By the Burning Br
```

**test_enlist_peace** @ 4d04747b (rc=1, 265 s)
```
FAIL [PEACE] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Empire of Caelenwyn / Serjeant Linnet Thatch, for the Empire of Caelenwyn / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with the host and stand in its line. No war now: you hold the town and answer the roll. You will be called if war comes. / The wage / 10 coppers a day, and 10 more for a battle stood / If y
FAIL [ROLL] three days on, the serjeant has three days' wage or more waiting  (due 30: The Recruiting Serjeant / Serjeant Linnet Thatch, for the Empire of Caelenwyn / Leave /  / "Footman in the host of the Empire of Caelenwyn, until day 36203," Serjeant Linnet Thatch reads from the roll. No war now: you hold the town and answer the roll. You will be called if war comes. / Your rank / Footman / The wage / 10 coppers a day / Pay due / 30 coppers / Next roll / by day 36199 (today is da)
FAIL [DISCHARGE] the card offers the discharge with both sums, and no more to walk out from  (The Recruiting Serjeant / Serjeant Linnet Thatch, for the Empire of Caelenwyn / Leave /  / "Footman in the host of the Empire of Caelenwyn, until day 36203," Serjeant Linnet Thatch reads from the roll. No war now: you hold the town and answer the roll. You will be called if war comes. / Your rank / Footman / The wage / 10 coppers a day / Pay due / 10 coppers / Next roll / by day 36205 (today is day 36203) / In the line / battles 0, marks 0; file-leader at 4 marks and 1 battles /  /  / Take your )
```

**test_enlist_walk** @ 4d04747b (rc=1, 273 s)
```
FAIL [WALK] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Empire of Caelenwyn / Serjeant Linnet Thatch, for the Empire of Caelenwyn / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with the host and stand in its line. No war now: you hold the town and answer the roll. You will be called if war comes. / The wage / 10 coppers a day, and 10 more for a battle stood / If yo
FAIL [WALK] the price is named before the last click: the pay lost, the fine, the watch, the realm's memory  (Break your oath? / the Empire of Caelenwyn / Leave /  / You signed until day 36203. Go now and you are a deserter: the 20 coppers owed you is forfeit, the fine is 70 coppers, the watch of the town is told, and the Empire of Caelenwyn will not forget it. You can make it good here later. /  /  / Stay with the colours /  / Go anyway / You lose 20 coppers of pay, owe a fine of 70, and the watch is told / )
```

**test_enlist_frontier** @ 4d04747b (rc=1, 345 s)
```
FAIL [SERVE] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Colony of Bramoias / Serjeant Cobb Longstride, for the Colony of Bramoias / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with the host and stand in its line. At war with the Colony of Moraven. Its host, 40 strong, lies before Wilowyn, 2.9 km from here; the drum calls companies to the lines. By the Dyke Muster
FAIL [DRUM] the card names both hosts, what is asked, and what staying away costs  (The drum beats: fall in / the Colony of Bramoias against the Colony of Moraven / Leave /  / Your company goes to relieve the men in the siege lines. You fall in now and walk out by the road; the garrison comes out at the trenches most nights. You stand in the line until it is thrown back or you are. Leaving it while it fights is desertion. / Our host / 40 men / Before / Wilowyn, 2.9 km /  /  / Fall in and march / Some hours on the road / Do not answer / 20 coppers from your pay and a mark against you / )
FAIL [RISE] the serjeant's roll has him so  (The Recruiting Serjeant / Serjeant Cobb Longstride, for the Colony of Bramoias / Leave /  / "File-leader in the host of the Colony of Bramoias, until day 3337," Serjeant Cobb Longstride reads from the roll. At war with the Colony of Moraven. Its host, 40 strong, lies before Wilowyn, 2.9 km from here; the drum calls companies to the lines. / Your rank / File-leader / The wage / 15 coppers a day / Next roll / by day 3333 (today is day 3330) / In the line / battles 1, marks 4; serjeant at 9 marks and 2 battles /  /  / Answer the roll / Nothing is due b
```

**test_enlist_absent** @ 4d04747b (rc=1, 205 s)
```
FAIL [ABSENT] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Empire of Caelenwyn / Serjeant Linnet Thatch, for the Empire of Caelenwyn / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with the host and stand in its line. No war now: you hold the town and answer the roll. You will be called if war comes. / The wage / 10 coppers a day, and 10 more for a battle stood / If 
```

**test_war_march (REALM_REGION=0)** @ d7bfed25 (rc=1, 291 s)
```
FAIL [MARCH] the march card names both hosts and the war's daily cost  (The host marches / the Empire of Vararford against the Holy See of Caeloias / Leave /  / The levy falls in behind the banners on the road toward Torenfell. You said you would march with it: the hours pass on the road until the hosts meet, and you and your band stand in its line. Or stay, and hear th)
```

**test_envoys (REALM_REGION=0)** @ d7bfed25 (rc=1, 453 s)
```
FAIL [EMBASSY] the card says who asks what, both hosts, and until when  (A tribute is asked / the Empire of Vararford / Leave /  / The envoy of the Empire of Vararford does not sit down. "My lord asks 400 coppers, for the peace between us, and does not ask it twice." Sent home without it, they may come back with their host. He waits until 00:00, 5 days from now; silence sends him home too. / Their ruler / Dagna of Pellorwick / Can call out / 597 men / Our host / 81 men /  /  / Pay the tribute / 400 coppers; the crown's standing suffers a little, and their ruler is content / Send him home witho
```

**test_war_preset_frontier (REALM_REGION=0)** @ d7bfed25 (rc=1, 207 s)
```
FAIL [FRONTIER] the battle is fought and the ruler, who stayed, hears of it  ([])
```

**test_war_preset_bound (REALM_REGION=0)** @ d7bfed25 (rc=1, 203 s)
```
FAIL [BOUND] the card says before the start that no war can be declared  (A Great Crown / The Chiefdom of Norothas, under Katla of Lorarbrook / 12 towns, 8,518 people, 278,819 in the treasury. / Your strongest neighbour, the Kingdom of Varenmar, can call out 120 men to your 212. The wars here are yours to begin, and yours to pay for.)
```

**test_war_preset_wide (REALM_REGION=0)** @ d7bfed25 (rc=1, 453 s)
```
FAIL [CALL] the league was called by the click
```

**test_enlist_field (REALM_REGION=0)** @ 4d04747b (rc=1, 217 s)
```
FAIL [FIELD] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Kingdom of Rosenthas / Serjeant Madoc Redhand, for the Kingdom of Rosenthas / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with the host and stand in its line. At war with the Holy See of Lorunias. Its host, 43 strong, lies before Torunholt, 0.7 km from here; the drum calls companies to the lines. / The wage 
FAIL [AMEND] at the post: the fine or the days, in numbers; no terms offered to a deserter  (The Recruiting Serjeant / Serjeant Madoc Redhand, for the Kingdom of Rosenthas / Leave /  / Serjeant Madoc Redhand looks at you for a long moment. "The roll of the Kingdom of Rosenthas has you as a deserter. Pay, or come back into the ranks and serve what you owe. Or run, and see how far." / The fine / 70 coppers / Or serve / 7 days /  /  / Pay the deserter's fine (70 coppers) / Your name is struck clean; the watch is told / Go back into the ranks for 7 days / As a footman at 10 coppers a day, n)
```

**test_siege_host (again)** @ 4d04747b (rc=1, 369 s)
```
FAIL [HOST] the ride takes the player to the besieged town  (ride:216172782113783818; at 216172782113783835)
FAIL [HOST] what the player does at the walls moves the Chronicle's own siege  ({ "storm": 1 })
FAIL [HOST] the climb: up the ladder or through the breach by the interact key, and the fight goes on inside  (0 climbs in 1 storms)
FAIL [HOST] the town is taken  (after 1 days: {  })
FAIL [HOST] AFTER: bread is dearer than the Chronicle's own price for days (or at the most a stall may ask)  (grain 6, Chronicle 3, shortage 0.00)
FAIL [HOST] AFTER: the works lie in ruins, the camp is gone
FAIL [HOST] AFTER: houses stand burnt when the town is next built  ([])
```

**test_enlist_serve (REALM_REGION=0)** @ 4d04747b (rc=1, 369 s)
```
FAIL [SERVE] TERMS: wage, bounty, roll, drum, desertion, discharge and the war are named in numbers before the click  (The terms of the Kingdom of Zanaeholt / Serjeant Tilda Crane, for the Kingdom of Zanaeholt / Leave /  / You serve 7 or 30 days, as you choose. You answer the roll at this post every 3 days, and your pay is handed to you there. When the drum beats you have some hours' warning, then you march with the host and stand in its line. At war with the Kingdom of Haledor. Its host, 64 strong, lies before Zanuthas, 1.6 km from here; the drum calls companies to the lines. By the Burning B
FAIL [DRUM] the card names both hosts, what is asked, and what staying away costs  (The drum beats: fall in / the Kingdom of Zanaeholt against the Kingdom of Haledor / Leave /  / Your company goes to relieve the men in the siege lines. You fall in now and walk out by the road; the garrison comes out at the trenches most nights. You stand in the line until it is thrown back or you are. Leaving it while it fights is desertion. / Our host / 64 men / Before / Zanuthas, 1.6 km /  /  / Fall in and march / Some hours on the road / Do not answer / 20 coppers from your pay and a mark against you / )
FAIL [RISE] the serjeant's roll has him so  (The Recruiting Serjeant / Serjeant Tilda Crane, for the Kingdom of Zanaeholt / Leave /  / "File-leader in the host of the Kingdom of Zanaeholt, until day 1087," Serjeant Tilda Crane reads from the roll. At war with the Kingdom of Haledor. Its host, 64 strong, lies before Zanuthas, 1.6 km from here; the drum calls companies to the lines. / Your rank / File-leader / The wage / 15 coppers a day / Next roll / by day 1087 (today is day 1084) / In the line / battles 2, marks 6; serjeant at 9 marks and 2 battles /  /  / Answer the roll / Nothing is due bef
```

**test_enlist_serve (mended)** @ f0e7823e (rc=-15, 823 s)
```
FAIL [RISE] made file-leader for what he did in the line: a higher wage  (rank 1 after 1 battles, 4 marks)
```
