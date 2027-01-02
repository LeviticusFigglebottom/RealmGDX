# Result 0102_idle_sk-after-sweep5_gt8 (FINAL, 12:33 UTC, by GT8)
- branch: claude/cloud-sk-after@070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_awareness_eye | PASS | 0 | 143 | 0 | 0 |
| test_city_hours | **FAIL** | 1 | 359 | 0 | 0 |
| test_country_errand | PASS | 0 | 562 | 0 | 1 |
| test_crime_notice | PASS | 0 | 42 | 0 | 0 |
| test_fix_crime | PASS | 0 | 287 | 0 | 2 |
| test_key_as_told | **FAIL** | 5 | 438 | 0 | 1 |
| test_key_by_the_look | PASS | 0 | 345 | 0 | 1 |
| test_life_bond | PASS | 0 | 409 | 0 | 2 |
| test_life_family_home | PASS | 0 | 368 | 0 | 2 |
| test_life_regard | no verdict (killed) | 143 | 1204 | 0 | 0 |
| test_life_regard_station | PASS | 0 | 715 | 0 | 1 |
| test_life_wanted | PASS | 0 | 246 | 0 | 2 |
| test_map_stall | PASS | 0 | 206 | 0 | 1 |
| test_n_city_e2e | PASS | 0 | 609 | 0 | 0 |
| test_n_family_e2e | PASS | 0 | 406 | 0 | 2 |
| test_n_own_bar | PASS | 0 | 260 | 0 | 1 |
| test_n_quarter_hours | PASS | 0 | 459 | 0 | 0 |
| test_n_village_day | PASS | 0 | 126 | 0 | 0 |
| test_n_villages_e2e | PASS | 0 | 313 | 0 | 1 |
| test_q6_morning_errand | PASS | 0 | 218 | 0 | 1 |
| test_siege_seen | PASS | 0 | 346 | 0 | 1 |
| test_sk_finesse | PASS | 0 | 416 | 0 | 1 |
| test_sk_magic_tutor | PASS | 0 | 509 | 0 | 1 |
| test_sk_presence | **FAIL** | 1 | 221 | 0 | 1 |
| test_sk_wits | PASS | 0 | 525 | 0 | 2 |
| test_stall_window | PASS | 0 | 131 | 0 | 0 |
| test_taken_by_the_watch | **FAIL** | 1 | 731 | 0 | 0 |
| test_text_fit_world_cards | **FAIL** | 4 | 325 | 0 | 1 |
| test_theme_data | PASS | 0 | 45 | 0 | 0 |
| test_town_every_house | **FAIL** | 1 | 1774 | 0 | 1 |
| test_town_life_journey | **FAIL** | 1 | 199 | 0 | 1 |
| test_town_market_day | **FAIL** | 1 | 517 | 0 | 0 |
| test_town_services_gate | guard | 124 | 2700 | 0 | 0 |
| test_town_towns_journey | **FAIL** | 1 | 899 | 0 | 1 |
| test_trade_met | PASS | 0 | 216 | 0 | 1 |
| test_two_cards_a_door | PASS | 0 | 278 | 0 | 1 |
| test_valley_matters | PASS | 0 | 234 | 0 | 0 |
| test_w_country_run_live | PASS | 0 | 220 | 0 | 1 |
| test_w_far_haggle_live | PASS | 0 | 165 | 0 | 1 |
| test_w_fix_trade_live | **FAIL** | 1 | 1850 | 0 | 1 |
| test_w_grain_run_live | **FAIL** | 1 | 1136 | 0 | 1 |
| test_w_haggle_live | **FAIL** | 1 | 809 | 0 | 1 |
| test_w_ledger_law | PASS | 0 | 368 | 0 | 1 |
| test_w_no_money_loop | PASS | 0 | 131 | 0 | 0 |
| test_w_own_trade_live | PASS | 0 | 473 | 0 | 1 |
| test_w_trade_felt | **FAIL** | 1 | 370 | 0 | 1 |
| test_w_trading_days_live | **FAIL** | 1 | 489 | 0 | 1 |
| test_w_watch_comes | PASS | 0 | 198 | 0 | 0 |
| test_walk_smooth | **FAIL** | 2 | 1299 | 0 | 0 |
| test_we_horse_e2e | PASS | 0 | 187 | 0 | 2 |

**test_awareness_eye** (rc=0, 143 s)
```
AWARENESS EYE: 17 passed, 0 failed
```

**test_city_hours** (rc=1, 359 s)
```
  [FAIL] CH3 plain day 19:00: whoever goes in at an open door finds somebody -- 17 open ["temple settlement_hamlet_5_b3 (0 on the way)"]
  [FAIL] CH3 plain day 19:30: whoever goes in at an open door finds somebody -- 17 open ["temple settlement_hamlet_5_b3 (0 on the way)", "guard_tower settlement_hamlet_5_b19 (1 on the way)", "hospital settlement_hamlet_5_b8 (1 on the way)"]
  [FAIL] CH3 market day 19:30: whoever goes in at an open door finds somebody -- 24 open ["guard_tower settlement_hamlet_5_b19 (1 on the way)", "hospital settlement_hamlet_5_b8 (1 on the way)"]
CITY_HOURS_SUMMARY: passed=43 failed=3
```

**test_country_errand** (rc=0, 562 s)
```
SUMMARY 8/8
```

**test_crime_notice** (rc=0, 42 s)
```
CRIME NOTICE: 5/5 passed
```

**test_fix_crime** (rc=0, 287 s)
```
FIX CRIME: 14/14 passed
```

**test_key_as_told** (rc=5, 438 s)
```
  [FAIL] [KT5c] a fighter steps into reach between two askings: his words come up with the press, and it is his  [[screen empty, bout, his words up] [true, false, true]]
  [FAIL] [KT5c] PLANTED FAULT: a bout begins under an empty screen  [[true, false, false]]
  [FAIL] [KT5d] somebody steps before the forge whose words stand there: the press is the forge's  [words false, bout false, the forge's card false]
  [FAIL] [KT5d] PLANTED FAULT: without the screen's word the press is his  [bout false]
  [FAIL] [KT9] a fighter who walks into reach of a hero standing still has his words within a tenth of a second, and loses them so when he leaves  [ms late { "in": 213, "out": 22 }, longest frame 50 ms, hero moved 0.00 m, on his post true]
KEY AS TOLD: 14 passed, 5 failed
```

**test_key_by_the_look** (rc=0, 345 s)
```
```

**test_life_bond** (rc=0, 409 s)
```
LIFE BOND: 17/17 passed
```

**test_life_family_home** (rc=0, 368 s)
```
LIFE FAMILY HOME: 17/17 passed
```

**test_life_regard** (rc=143, 1204 s)
```
FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: They say you did right by us. I'd sooner hear it from you, but I'll take it. | brannoc: I know that face now. It took Belorgard a while, but it gets there.]
FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until 07:00.]
FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: There you are. I've heard your name twice this week, and neither time in a curse. | { "guard": "NOT OF THE POOL: Speak up. I\'ve time for people who\'ve done something.", "trader": "NOT OF THE POOL: A face I know. I\'ll skip the speech I give to strangers." } | brannoc: Back again? Good. We were running short of useful people. | sour harl_tenpenny: Say your piece. I've a pot on, and I like the pot.]
```

**test_life_regard_station** (rc=0, 715 s)
```
```

**test_life_wanted** (rc=0, 246 s)
```
LIFE LAW: 9/9 passed
```

**test_map_stall** (rc=0, 206 s)
```
MAP STALL: 9/9 passed
```

**test_n_city_e2e** (rc=0, 609 s)
```
N_CITY_E2E_SUMMARY: passed=10 failed=0
```

**test_n_family_e2e** (rc=0, 406 s)
```
```

**test_n_own_bar** (rc=0, 260 s)
```
THE HOUSE'S OWN BAR: 13/13 passed
```

**test_n_quarter_hours** (rc=0, 459 s)
```
SUMMARY 10 passed, 0 failed
```

**test_n_village_day** (rc=0, 126 s)
```
SUMMARY 11 passed, 0 failed
```

**test_n_villages_e2e** (rc=0, 313 s)
```
N_VILLAGES_E2E_SUMMARY: passed=6 failed=0
```

**test_q6_morning_errand** (rc=0, 218 s)
```
```

**test_siege_seen** (rc=0, 346 s)
```
SIEGE SEEN: 14/14 passed
```

**test_sk_finesse** (rc=0, 416 s)
```
SK FINESSE: 12/12 passed
```

**test_sk_magic_tutor** (rc=0, 509 s)
```
```

**test_sk_presence** (rc=1, 221 s)
```
FAIL PRES1 E in front of a resident opens talk; pressing Charm raises charm XP  [npc 72057594037927938 pressed false xp 181.0 -> 181.0 try {  }]
FAIL PRES3 the live chance of Charm (DialogueService.attitude_p) rises by 8 in a hundred, and the next Charm in talk rolls against it  [p 0.447 -> 0.527 (want 0.527); next talk npc 72057594037927938 rolled p -9.000 expect 0.527]
SK PRESENCE: 13/15 passed
```

**test_sk_wits** (rc=0, 525 s)
```
SK WITS: 13/13 passed
```

**test_stall_window** (rc=0, 131 s)
```
test_stall_window: passed=67 failed=0 cut=0
```

**test_taken_by_the_watch** (rc=1, 731 s)
```
FAIL TW3 who lies on the ground arrests nobody; on his feet again he does  [{ "warrant": "torwald_reed", "guard": "torwald_reed", "standing": false, "from_the_ground": false }]
FAIL TW8 he is dead, and it can be denied at the stone  [[true, ["hear", "plead_guilty", "plead_not_guilty", "buy_licence"]]]
(tail)
INFO the bench: exiled_outlaw { "witness_total": 224.0, "evidence_total": 0.0, "judge_bias": 2.1, "direct_eyewitnesses": 8, "hearsay_witnesses": 0, "raw_prosecution": 270.1, "defense_mitigation": 0.0, "effective_score": 140.0 }
PASS TW8 denied, and those who saw it are believed: outlawed  [exiled_outlaw]
PASS TW8 he serves the longest term  [48]
PASS TW8 in the cell the key sits it out  [["wait_hour", "wait_out", "earth_spoon"]]
PASS TW8 let out, nothing stands against him  [[false, 0, 0]]
PASS TW8 nobody of the watch comes for him  [{  }]
PASS TW8 he walks to a stall and buys a measure of grain  [[true, 79.9, 1497, ["buy:cloth", "buy_grain", "buy:meat_fish", "rumours:map", "rumours:other_side", "sell:grain", "haggle", "steal", "wares"]]]
TAKEN BY THE WATCH: 2 failed
```

**test_text_fit_world_cards** (rc=4, 325 s)
```
  FAIL: TC1 pad X at a stall opens its card
  FAIL: TC1 pad X at a stall opens its card
  FAIL: TC1 pad X at a stall opens its card
  FAIL: TC1 pad X at a stall opens its card
TEXT_FIT_IN_WORLD_CARDS_SUMMARY: passed=934 failed=4 cut=0
```

**test_theme_data** (rc=0, 45 s)
```
test_theme_data: 60/60 passed
```

**test_town_every_house** (rc=1, 1774 s)
```
FAIL EHa2 Draamere: every one of 47 doors has its keeper and its words  [["The Sahani Bequest (library): no card: \'[@interact] Trade with Sahani Karo-piko\'"]]
FAIL EHa4 Draamere: what was not used was shut all day by its hours or the rest day  [["bakery 04-14", "cooper 07-18"]; unexplained ["The Sign of the Peel", "The Tight Hoop"]]
TOWN EVERY HOUSE: 13/15 passed
```

**test_town_life_journey** (rc=1, 199 s)
```
FAIL TJ5a the inn's first page has a row for a bed, shut by day with the reason  [[]]
FAIL TJ5b "A bed for the night" shows the beds and nothing else  [["stake", "call:high", "call:low", "call:seven", "call:duel", "cards", "sleight", "leave"]]
FAIL TJ5c he wakes in his bed and not on the price list: You wake in The Sunken Flagon, warm and dry. Marta is already up, and wants to know if you slept. The sky is grey.
FAIL TJ5 a night's sleep: the player wakes at 20.0 h  [the inn's bed]
FAIL TJ6 at first light the shop is open  [[@interact] Cobb and Daughters (shut: opens at 07:00)]
FAIL TJ7 the keeper greets the player; buy, sell, haggle, odd job  [["act:haggle", "act:gossip", "act:odd_job", "act:break_in", "board:trade", "own:buy:valley:general_shop", "own:lease:valley:general_shop", "own:found:valley", "pride:home", "stand:take:valley", "leave"] | The door is barred. Cobb and Daughters opens at 07:00.]
FAIL TJ8 buying a loaf of trail bread: the purse pays 5, the shelf has one fewer  [150 -> 150 coin, 6 -> 6 on the shelf | []]
FAIL TJ10 a haggle is lost and the card says so
FAIL TJ12 an odd job pays and the keeper warms to the player  [150 -> 150 coin, friendship 0 -> 0 | ]
FAIL TJ17 every business in Belorgard is walked to, opened and used (3 of 7)  [["stable", "temple", "guard_tower"] of ["general_shop", "inn", "smith", "bakery", "stable", "temple", "guard_tower"]]
FAIL TJ18 a theft is caught: the keeper turns cold and the town's book has it  [ | friendship 0 -> 0]
TOWNLIFE JOURNEY: 13/24 passed
```

**test_town_market_day** (rc=1, 517 s)
```
FAIL MD3 the evening before (0.9 h, after 15 nights) the inn's card says who comes
FAIL MD4a market day, 1.0 h: the three who were named stand on the cross, 4 m and more apart  [[]]
TOWN MARKET DAY: 6/8 passed
```

**test_town_services_gate** (rc=124, 2700 s)
```
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): healer  [no card at the door of Gisla, Apothecary prompt '[@interact] Consult Gisla, Apothecary', cards []]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): watch  [no card at the door of The Long Watch prompt '[@interact] Climb The Long Watch', cards []]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): gaol  [no card at the door of The Ulilmund Clink prompt '[@interact] Visit The Ulilmund Clink', cards []]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): court  [no card at the door of The Long Watch prompt '[@interact] Climb The Long Watch', cards []]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): stable  [no card at the door of The Posting Yard prompt '[@interact] Visit The Posting Yard', cards []]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): homes  [1 of them van Veenwerd House '[@interact] Step outside' []]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): witness  [nothing to steal in sight of anybody ]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): healer  [no card at the door of The Green Jar prompt '[@interact] Consult The Green Jar', cards []]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): watch  [no card at the door of The Crow's Perch prompt '[@interact] Climb The Crow's Perch', cards []]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): gaol  [no card at the door of The Alargard Clink prompt '[@interact] Visit The Alargard Clink', cards []]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): court  [no card at the door of The Alargard Assize prompt '[@interact] Enter The Alargard Assize', cards []]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): stable  [no card at the door of The Horseshoe Yard prompt '[@interact] Visit The Horseshoe Yard', cards []]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): homes  [2 of them Nuri House '[@interact] For sale: Nuri House, 540 coppers' []]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): witness  [nothing to steal in sight of anybody ]
```

**test_town_towns_journey** (rc=1, 899 s)
```
FAIL TTcA arriving in Varaholt (village, fenfolk) shows 4 notices  [["You are warm again.", "From up here you can see far across the valley.", "Temperate Meadow.", "Swallows hunt low over the grass. Rain soon."]]
SUMMARY 17/18
(tail)
region settlement hamlet_2 "Keliawyn" at (620, 40): cloth, scatter round market, 109 buildings, hearthfolk, highland_moor
region settlement hamlet_3 "Ithiven" at (460, 560): trade, cross round well_square, 78 buildings, hearthfolk, blossom_vale
ValleyWorld arrival: @CharacterBody3D@16755 held at (-63.43, -2.20, 673.77) until the ground there is live
PASS TT8 quick save in Varaholt, a purchase, quick load: the town's state and the place come back as saved  [stood 0 m from the save spot]
TOWN TOWNS JOURNEY: 1 FAILED
SUMMARY 17/18
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_trade_met** (rc=0, 216 s)
```
REGION RIDE: 8/8 passed
```

**test_two_cards_a_door** (rc=0, 278 s)
```
SUMMARY 4/4
```

**test_valley_matters** (rc=0, 234 s)
```
VALLEY MATTERS 1: 11/11 passed
```

**test_w_country_run_live** (rc=0, 220 s)
```
W_FAR_HAGGLE_SUMMARY: passed=9 failed=0
```

**test_w_far_haggle_live** (rc=0, 165 s)
```
W_FAR_HAGGLE_SUMMARY: passed=10 failed=0
```

**test_w_fix_trade_live** (rc=1, 1850 s)
```
  [PASS] [T1] START: the merchant's pack holds goods to trade -- inv { "iron": 4, "cloth": 6, "luxury": 2 } purse 1800 at d36196 06:01 (+0h01)
  [FAIL] [T2] CARD: the stall offers its own goods and buys what the pack holds -- : []
  [FAIL] [T3] SELL: three cloth sold at the card's price, and Belorgard's board price of cloth falls with each -- paid [0], card said [""], board cloth [20, 20]
  [FAIL] [T4] BUY: a good of the stall's own line from the purse into the pack -- : 0 -> 0, purse 1793 -> 1793 (price 0)
  [FAIL] [T5] HOURS: by day most stalls are kept (at least 2 of 5 at 08:00, 12:00 and 15:00) -- open 0 / 3 / 1
W FIX TRADE: 6 passed, 4 failed
```

**test_w_grain_run_live** (rc=1, 1136 s)
```
  [FAIL] [GR0] he stands at a stall with its card open
  [FAIL] [GR1] the price rises as he buys, and the card names it  -- 3 -> 3 over 0 measures; ''
  [FAIL] [GR2] the stall sells out for the day and says so  -- 0 of 60; {  }
  [FAIL] [GR3] 0 measures are one line in the journal  -- 0
  [FAIL] [GR2] the next day some of it is back, not all  -- 20
  [FAIL] [GR4] burning the granary is no trade: less than an honest day  -- bought 0 for 0; sold 0, the purse -300 since the fire, 300 owed yet: -600. not jailed; he came again at d36197 10:10 (+28h10), a stall kept: true; the fine first: { "ok": true, "guard": { "guard": 72057594037927960, "guard_key": "night_watch", "guard_name": "Watchman Jory Wick", "cause": 648518346341351429, "here": true }; no sale: stall true, clock d36197 10:20 (+28h20), card { "title": "Vela\'s Stall", "body": "“I know what I am asking for grain.”", "notice": "", "choices": [{ "id": "buy:cloth", "text": "Buy Cloth for 20 cp", "on": true, "hint": "18 left on the stall. Your purse holds 1500 cp." }, { "id": "buy_grain", "text": "Buy Grain for 42 cp", "on": true, "hint": "42 copper a measure; 48 left today." }, { "id": "buy:iron", "text": "Buy Iron for 33 cp", "on": true, "hint": "16 left on the stall. Your purse holds 1500 cp." }, { "id": "buy:luxury", "text": "Buy Luxury Goods for 104 cp", "on": true, "hint": "3 left on the stall. Your purse holds 1500 cp." }, { "id": "buy:meat_fish", "text": "Buy Meat and Fish for 8 cp", "on": true, "hint": "60 left on the stall, closed '', goal {  }
W_GRAIN_RUN: 3 passed, 6 failed
```

**test_w_haggle_live** (rc=1, 809 s)
```
  [FAIL] [HG0] he stands at a kept stall  -- d36196 07:37 (+1h37)
(tail)
   travel:counting_house                        w_travel     at (19,-34)  [@interact] Step up to the counting house
   travel:ferry_landing                         w_travel     at (-57,28)  [@interact] Hail the ferryman
   villains:board:                              life         at (10,-22)  [@interact] Read the wanted notices
   wayside:o:east_caravan_highroad:90:trace     life         at (90,1)  [@interact] Look at the burned camp
  [PASS] [HG7] no struck price can be bought at and sold at on the spot for a gain  -- []
  [FAIL] [HG0] he stands at a kept stall  -- d36196 07:37 (+1h37)
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_w_ledger_law** (rc=0, 368 s)
```
W LEDGER LAW: 14/14 passed
```

**test_w_no_money_loop** (rc=0, 131 s)
```
W NO MONEY LOOP: 64 passed, 0 failed
```

**test_w_own_trade_live** (rc=0, 473 s)
```
W_OWN_TRADE: 12 passed, 0 failed
```

**test_w_trade_felt** (rc=1, 370 s)
```
  [FAIL] [TF0] he stands at a kept stall  -- d36196 06:15 (+0h15)
(tail)
   town_sights:stone                            life         at (9,12)  [@interact] Read the milestone
   travel:counting_house                        w_travel     at (19,-34)  [@interact] Step up to the counting house
   travel:ferry_landing                         w_travel     at (-57,28)  [@interact] Hail the ferryman
   villains:board:                              life         at (10,-22)  [@interact] Read the wanted notices
   wayside:o:east_caravan_highroad:90:trace     life         at (90,1)  [@interact] Look at the burned camp
  [FAIL] [TF0] he stands at a kept stall  -- d36196 06:15 (+0h15)
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_w_trading_days_live** (rc=1, 489 s)
```
  [FAIL] [TD1] every evening a bed, and never an empty purse -- 0 beds, least 150
  [FAIL] [TD4] more than one place, more than one good -- ["Evebrook"]; [&"iron", &"timber", &"meat_fish"]
TRADING DAYS: 2 passed, 2 failed
```

**test_w_watch_comes** (rc=0, 198 s)
```
      dain_copper [topic] We stood in a line and passed buckets, and I didn't know half of them until then.
WATCH COMES: 9 passed, 0 failed
```

**test_walk_smooth** (rc=2, 1299 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

== test_walk_smooth ==
  [PASS] PLANTED smooth -- smooth                     walkers  1  walk    6.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.03
  [PASS] PLANTED clock stutter caught -- half-second clock          walkers  1  walk    6.0 s  lurch   11  stall  348 (longest 0.48 s)  back   0 (0.000 m)  pop 11  snap  0  foot_pop  22  worst jump 0.696 m  match 0.92  jitter 5.17  slide 0.03
  [PASS] PLANTED backward blip caught -- step back                  walkers  1  walk    6.0 s  lurch    8  stall    7 (longest 0.02 s)  back   7 (0.006 m)  pop  0  snap  0  foot_pop   0  worst jump 0.030 m  match 1.01  jitter 0.21  slide 0.03
  [PASS] PLANTED skating caught -- skating                    walkers  1  walk    6.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop  24  worst jump 0.000 m  match 1.00  jitter 0.00  slide 1.40
 -- crowds at 30 fps (82 s)
    NOTE settlement settlement_hamlet_1, 36 residents, most on the street at 10.33 h (6 walking)
    settlement on foot 0-6 m   walkers  3  walk   12.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.12
  [PASS] crowds@30 settlement on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement on foot 0-6 m feet -- the standing foot moves at 0.12 of the body's speed, 0 frames a foot jumps
    settlement on foot 6-18 m  walkers  6  walk   36.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.05
  [PASS] crowds@30 settlement on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement on foot 6-18 m feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    settlement on foot 18-33 m walkers  1  walk    6.1 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.02
  [PASS] crowds@30 settlement on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement on foot 18-33 m feet -- the standing foot moves at 0.02 of the body's speed, 0 frames a foot jumps
    settlement on foot 33-60 m walkers  1  walk    2.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.05
  [PASS] crowds@30 settlement on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement on foot 33-60 m feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 0-6 m walkers  2  walk    2.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.99  jitter 0.02  slide 0.08
  [PASS] crowds@30 settlement at a gallop 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement at a gallop 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement at a gallop 0-6 m stride -- covers 0.99 m for each metre the legs walk
  [PASS] crowds@30 settlement at a gallop 0-6 m feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 6-18 m walkers  6  walk   15.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   1  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.08
  [PASS] crowds@30 settlement at a gallop 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement at a gallop 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement at a gallop 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement at a gallop 6-18 m feet -- the standing foot moves at 0.08 of the body's speed, 1 frames a foot jumps
    settlement at a gallop 18-33 m walkers  7  walk   20.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.07
  [PASS] crowds@30 settlement at a gallop 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement at a gallop 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement at a gallop 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 33-60 m walkers  7  walk   27.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.08
  [PASS] crowds@30 settlement at a gallop 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement at a gallop 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement at a gallop 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement at a gallop 33-60 m feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 60-125 m walkers  6  walk    9.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.03
  [PASS] crowds@30 settlement at a gallop 60-125 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 settlement at a gallop 60-125 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 settlement at a gallop 60-125 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 settlement at a gallop 60-125 m feet -- the standing foot moves at 0.03 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 0-6 m    walkers  1  walk    6.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.01
  [PASS] crowds@30 Belorgard on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 Belorgard on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 Belorgard on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 Belorgard on foot 0-6 m feet -- the standing foot moves at 0.01 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 6-18 m   walkers  2  walk   18.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.00
  [PASS] crowds@30 Belorgard on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 Belorgard on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 Belorgard on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 Belorgard on foot 6-18 m feet -- the standing foot moves at 0.00 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 18-33 m  walkers  4  walk   18.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.09
  [PASS] crowds@30 Belorgard on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 Belorgard on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 Belorgard on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 Belorgard on foot 18-33 m feet -- the standing foot moves at 0.09 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 33-60 m  walkers  2  walk   11.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.04  slide 0.15
  [PASS] crowds@30 Belorgard on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@30 Belorgard on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@30 Belorgard on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@30 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.15 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 60-125 m walkers  0  walk    0.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.00  jitter 0.00  slide 0.00
    NOTE crowds at 30 fps done, engine physics 60/s, the tree's own interpolation off
 -- crowds at 60 fps (57 s)
    NOTE settlement settlement_hamlet_1, 36 residents, most on the street at 10.33 h (6 walking)
    settlement on foot 0-6 m   walkers  3  walk    9.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.04
  [PASS] crowds@60 settlement on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 0-6 m feet -- the standing foot moves at 0.04 of the body's speed, 0 frames a foot jumps
    settlement on foot 6-18 m  walkers  6  walk   38.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.06
  [PASS] crowds@60 settlement on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 6-18 m feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    settlement on foot 18-33 m walkers  1  walk    3.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.01
  [PASS] crowds@60 settlement on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 18-33 m feet -- the standing foot moves at 0.01 of the body's speed, 0 frames a foot jumps
    settlement on foot 33-60 m walkers  1  walk    5.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.08
  [PASS] crowds@60 settlement on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement on foot 33-60 m feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 0-6 m walkers  3  walk    2.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.18
  [PASS] crowds@60 settlement at a gallop 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 0-6 m feet -- the standing foot moves at 0.18 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 6-18 m walkers  6  walk   12.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   4  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.15
  [PASS] crowds@60 settlement at a gallop 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 6-18 m feet -- the standing foot moves at 0.15 of the body's speed, 4 frames a foot jumps
    settlement at a gallop 18-33 m walkers  7  walk   23.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.04
  [PASS] crowds@60 settlement at a gallop 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.04 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 33-60 m walkers  7  walk   28.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.05
  [PASS] crowds@60 settlement at a gallop 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 33-60 m feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 60-125 m walkers  7  walk   10.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.06
  [PASS] crowds@60 settlement at a gallop 60-125 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 settlement at a gallop 60-125 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 settlement at a gallop 60-125 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 settlement at a gallop 60-125 m feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 0-6 m    walkers  2  walk    9.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.00
  [PASS] crowds@60 Belorgard on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 Belorgard on foot 0-6 m feet -- the standing foot moves at 0.00 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 6-18 m   walkers  2  walk   23.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.00
  [PASS] crowds@60 Belorgard on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 Belorgard on foot 6-18 m feet -- the standing foot moves at 0.00 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 18-33 m  walkers  4  walk    8.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.13
  [PASS] crowds@60 Belorgard on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 Belorgard on foot 18-33 m feet -- the standing foot moves at 0.13 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 33-60 m  walkers  2  walk    9.6 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.18
  [PASS] crowds@60 Belorgard on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@60 Belorgard on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@60 Belorgard on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@60 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.18 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 60-125 m walkers  0  walk    0.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.00  jitter 0.00  slide 0.00
    NOTE crowds at 60 fps done, engine physics 60/s, the tree's own interpolation off
 -- crowds at 60 fps (54 s) PLANTED: feet that lag at every pose
  [PASS] PLANTED lagging feet caught -- Belorgard on foot 33-60 m, a standing foot at 0.26 of the body's speed
 -- crowds at 144 fps (64 s)
    NOTE settlement settlement_hamlet_1, 36 residents, most on the street at 10.33 h (6 walking)
    settlement on foot 0-6 m   walkers  2  walk    8.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.07
  [PASS] crowds@144 settlement on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 settlement on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 settlement on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 settlement on foot 0-6 m feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    settlement on foot 6-18 m  walkers  6  walk   38.1 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.07
  [PASS] crowds@144 settlement on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 settlement on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 settlement on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 settlement on foot 6-18 m feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    settlement on foot 18-33 m walkers  1  walk    2.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.01
  [PASS] crowds@144 settlement on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 settlement on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 settlement on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 settlement on foot 18-33 m feet -- the standing foot moves at 0.01 of the body's speed, 0 frames a foot jumps
    settlement on foot 33-60 m walkers  1  walk    5.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.08
  [PASS] crowds@144 settlement on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 settlement on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 settlement on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 settlement on foot 33-60 m feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 0-6 m walkers  3  walk    2.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.13
  [PASS] crowds@144 settlement at a gallop 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 settlement at a gallop 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 settlement at a gallop 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 settlement at a gallop 0-6 m feet -- the standing foot moves at 0.13 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 6-18 m walkers  6  walk   10.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   2  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.12
  [PASS] crowds@144 settlement at a gallop 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 settlement at a gallop 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 settlement at a gallop 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 settlement at a gallop 6-18 m feet -- the standing foot moves at 0.12 of the body's speed, 2 frames a foot jumps
    settlement at a gallop 18-33 m walkers  7  walk   22.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.05
  [PASS] crowds@144 settlement at a gallop 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 settlement at a gallop 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 settlement at a gallop 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 33-60 m walkers  7  walk   29.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.05
  [PASS] crowds@144 settlement at a gallop 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 settlement at a gallop 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 settlement at a gallop 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 settlement at a gallop 33-60 m feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    settlement at a gallop 60-125 m walkers  6  walk    9.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.02
  [PASS] crowds@144 settlement at a gallop 60-125 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 settlement at a gallop 60-125 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 settlement at a gallop 60-125 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 settlement at a gallop 60-125 m feet -- the standing foot moves at 0.02 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 0-6 m    walkers  2  walk   11.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.00
  [PASS] crowds@144 Belorgard on foot 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 Belorgard on foot 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 Belorgard on foot 0-6 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 Belorgard on foot 0-6 m feet -- the standing foot moves at 0.00 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 6-18 m   walkers  2  walk   24.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.00  slide 0.00
  [PASS] crowds@144 Belorgard on foot 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 Belorgard on foot 6-18 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 Belorgard on foot 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 Belorgard on foot 6-18 m feet -- the standing foot moves at 0.00 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 18-33 m  walkers  2  walk    6.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.13
  [PASS] crowds@144 Belorgard on foot 18-33 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 Belorgard on foot 18-33 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 Belorgard on foot 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 Belorgard on foot 18-33 m feet -- the standing foot moves at 0.13 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 33-60 m  walkers  2  walk    9.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.19
  [PASS] crowds@144 Belorgard on foot 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] crowds@144 Belorgard on foot 33-60 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] crowds@144 Belorgard on foot 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] crowds@144 Belorgard on foot 33-60 m feet -- the standing foot moves at 0.19 of the body's speed, 0 frames a foot jumps
    Belorgard on foot 60-125 m walkers  0  walk    0.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 0.00  jitter 0.00  slide 0.00
    NOTE crowds at 144 fps done, engine physics 60/s, the tree's own interpolation off
 -- actor at 30 fps (48 s)
    RigActor walk              walkers  1  walk    6.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.04  slide 0.15
  [PASS] actor@30 RigActor walk blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] actor@30 RigActor walk pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] actor@30 RigActor walk stride -- covers 1.00 m for each metre the legs walk
  [PASS] actor@30 RigActor walk feet -- the standing foot moves at 0.15 of the body's speed, 0 frames a foot jumps
    NOTE actor at 30 fps done, engine physics 60/s, the tree's own interpolation off
 -- actor at 60 fps (45 s)
    RigActor walk              walkers  1  walk    6.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.17
  [PASS] actor@60 RigActor walk blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] actor@60 RigActor walk pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] actor@60 RigActor walk stride -- covers 1.00 m for each metre the legs walk
  [PASS] actor@60 RigActor walk feet -- the standing foot moves at 0.17 of the body's speed, 0 frames a foot jumps
    NOTE actor at 60 fps done, engine physics 60/s, the tree's own interpolation off
 -- actor at 144 fps (44 s)
    RigActor walk              walkers  1  walk    6.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.18
  [PASS] actor@144 RigActor walk blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] actor@144 RigActor walk pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] actor@144 RigActor walk stride -- covers 1.00 m for each metre the legs walk
  [PASS] actor@144 RigActor walk feet -- the standing foot moves at 0.18 of the body's speed, 0 frames a foot jumps
    NOTE actor at 144 fps done, engine physics 60/s, the tree's own interpolation off
 -- horse at 30 fps (48 s)
    horse                      walkers  1  walk   14.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] horse@30 horse blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] horse@30 horse pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@30 horse stride -- covers 1.00 m for each metre the legs walk
    rider                      walkers  1  walk   14.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.017 m  match 1.00  jitter 0.03  slide 1.00
  [PASS] horse@30 rider blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.017 m
  [PASS] horse@30 rider pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@30 rider stride -- covers 1.00 m for each metre the legs walk
    NOTE horse at 30 fps done, engine physics 60/s, the tree's own interpolation off
 -- horse at 60 fps (45 s)
    horse                      walkers  1  walk   13.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] horse@60 horse blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] horse@60 horse pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@60 horse stride -- covers 1.00 m for each metre the legs walk
    rider                      walkers  1  walk   13.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.009 m  match 1.00  jitter 0.03  slide 1.00
  [PASS] horse@60 rider blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.009 m
  [PASS] horse@60 rider pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@60 rider stride -- covers 1.00 m for each metre the legs walk
    NOTE horse at 60 fps done, engine physics 60/s, the tree's own interpolation off
 -- horse at 144 fps (43 s)
    horse                      walkers  1  walk   13.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] horse@144 horse blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] horse@144 horse pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@144 horse stride -- covers 1.00 m for each metre the legs walk
    rider                      walkers  1  walk   13.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.004 m  match 1.00  jitter 0.03  slide 1.00
  [PASS] horse@144 rider blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.004 m
  [PASS] horse@144 rider pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] horse@144 rider stride -- covers 1.00 m for each metre the legs walk
    NOTE horse at 144 fps done, engine physics 60/s, the tree's own interpolation off
 -- hamlet at 30 fps (169 s)
    NOTE hamlet: 50 residents, 48 walking at day 0.83; day rate 0.00208
    hamlet 0-6 m               walkers 12  walk   41.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   1  worst jump 0.025 m  match 1.01  jitter 0.06  slide 0.15
  [PASS] hamlet@30 hamlet 0-6 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.025 m
  [PASS] hamlet@30 hamlet 0-6 m pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] hamlet@30 hamlet 0-6 m stride -- covers 1.01 m for each metre the legs walk
  [PASS] hamlet@30 hamlet 0-6 m feet -- the standing foot moves at 0.15 of the body's speed, 1 frames a foot jumps
    hamlet 6-18 m              walkers 32  walk  180.9 s  lurch    0  stall    5 (longest 0.03 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   1  worst jump 0.032 m  match 1.00  jitter 0.20  slide 0.21
  [PASS] hamlet@30 hamlet 6-18 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.032 m
  [PASS] hamlet@30 hamlet 6-18 m pauses -- longest pause in mid walk 0.03 s, 5 frames
  [PASS] hamlet@30 hamlet 6-18 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] hamlet@30 hamlet 6-18 m feet -- the standing foot moves at 0.21 of the body's speed, 1 frames a foot jumps
    hamlet 18-33 m             walkers 30  walk  166.1 s  lurch    0  stall    3 (longest 0.03 s)  back   1 (0.020 m)  pop  0  snap  0  foot_pop   0  worst jump 0.018 m  match 1.00  jitter 0.17  slide 0.16
        hh240_m0: back 0.020 at 4.30 s, (5.3, 3.57, 7.15)
  [PASS] hamlet@30 hamlet 18-33 m blips -- forward blips 0, backward steps 1, pops 0, worst jump 0.018 m
  [PASS] hamlet@30 hamlet 18-33 m pauses -- longest pause in mid walk 0.03 s, 3 frames
  [PASS] hamlet@30 hamlet 18-33 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] hamlet@30 hamlet 18-33 m feet -- the standing foot moves at 0.16 of the body's speed, 0 frames a foot jumps
    hamlet 33-60 m             walkers  4  walk   21.7 s  lurch    0  stall    1 (longest 0.03 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.007 m  match 1.00  jitter 0.06  slide 0.05
  [PASS] hamlet@30 hamlet 33-60 m blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.007 m
  [PASS] hamlet@30 hamlet 33-60 m pauses -- longest pause in mid walk 0.03 s, 1 frames
  [PASS] hamlet@30 hamlet 33-60 m stride -- covers 1.00 m for each metre the legs walk
  [PASS] hamlet@30 hamlet 33-60 m feet -- the standing foot moves at 0.05 of the body's speed, 0 frames a foot jumps
    NOTE hamlet at 30 fps done, engine physics 60/s, the tree's own interpolation off
 -- hamlet at 60 fps (158 s)
  [FAIL] hamlet@60 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

Killed

 -- hamlet at 144 fps (171 s)
  [FAIL] hamlet@144 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

Killed

 -- roads at 30 fps (51 s)
    carter, 2 people           walkers  2  walk   12.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.06
  [PASS] roads@30 carter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 carter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 carter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 carter, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    carter's beasts            walkers  2  walk   12.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 carter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 carter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 carter's beasts stride -- covers 1.00 m for each metre the legs walk
    farmer, 3 people           walkers  3  walk   19.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.06
  [PASS] roads@30 farmer, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 farmer, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 farmer, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 farmer, 3 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    farmer's beasts            walkers  1  walk    6.4 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 farmer's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 farmer's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 farmer's beasts stride -- covers 1.00 m for each metre the legs walk
    shepherd, 1 people         walkers  1  walk    6.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.03
  [PASS] roads@30 shepherd, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 shepherd, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 shepherd, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 shepherd, 1 people feet -- the standing foot moves at 0.03 of the body's speed, 0 frames a foot jumps
    shepherd's beasts          walkers 13  walk   81.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 shepherd's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 shepherd's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 shepherd's beasts stride -- covers 1.00 m for each metre the legs walk
    pedlar, 1 people           walkers  1  walk    6.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.07
  [PASS] roads@30 pedlar, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 pedlar, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 pedlar, 1 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 pedlar, 1 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    pedlar's beasts            walkers  1  walk    6.3 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 pedlar's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 pedlar's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 pedlar's beasts stride -- covers 1.00 m for each metre the legs walk
    pilgrim, 3 people          walkers  3  walk   18.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.06
  [PASS] roads@30 pilgrim, 3 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 pilgrim, 3 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 pilgrim, 3 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 pilgrim, 3 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    courier, 1 people          walkers  1  walk    7.0 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.012 m  match 1.02  jitter 0.06  slide 1.00
  [PASS] roads@30 courier, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.012 m
  [PASS] roads@30 courier, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 courier, 1 people stride -- covers 1.02 m for each metre the legs walk
    rider, 1 people            walkers  1  walk    6.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.009 m  match 1.04  jitter 0.05  slide 1.03
  [PASS] roads@30 rider, 1 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.009 m
  [PASS] roads@30 rider, 1 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 rider, 1 people stride -- covers 1.04 m for each metre the legs walk
    hunter, 2 people           walkers  2  walk   12.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.06
  [PASS] roads@30 hunter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 hunter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 hunter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 hunter, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    hunter's beasts            walkers  1  walk    6.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 hunter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 hunter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 hunter's beasts stride -- covers 1.00 m for each metre the legs walk
    monk, 2 people             walkers  2  walk   12.5 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.06
  [PASS] roads@30 monk, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 monk, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 monk, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 monk, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    minstrel, 2 people         walkers  2  walk   12.7 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.06
  [PASS] roads@30 minstrel, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 minstrel, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 minstrel, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 minstrel, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    family, 5 people           walkers  5  walk   31.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.02  slide 0.06
  [PASS] roads@30 family, 5 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 family, 5 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 family, 5 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 family, 5 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    family's beasts            walkers  1  walk    6.2 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.99
  [PASS] roads@30 family's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 family's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 family's beasts stride -- covers 1.00 m for each metre the legs walk
    patrol, 4 people           walkers  4  walk   25.9 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.07
  [PASS] roads@30 patrol, 4 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 patrol, 4 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 patrol, 4 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 patrol, 4 people feet -- the standing foot moves at 0.07 of the body's speed, 0 frames a foot jumps
    levy, 7 people             walkers  7  walk   44.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.03  slide 0.08
  [PASS] roads@30 levy, 7 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@30 levy, 7 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@30 levy, 7 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@30 levy, 7 people feet -- the standing foot moves at 0.08 of the body's speed, 0 frames a foot jumps
    NOTE roads at 30 fps done, engine physics 60/s, the tree's own interpolation off
 -- roads at 60 fps (52 s)
    carter, 2 people           walkers  2  walk   12.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 0.06
  [PASS] roads@60 carter, 2 people blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 carter, 2 people pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 carter, 2 people stride -- covers 1.00 m for each metre the legs walk
  [PASS] roads@60 carter, 2 people feet -- the standing foot moves at 0.06 of the body's speed, 0 frames a foot jumps
    carter's beasts            walkers  2  walk   12.8 s  lurch    0  stall    0 (longest 0.00 s)  back   0 (0.000 m)  pop  0  snap  0  foot_pop   0  worst jump 0.000 m  match 1.00  jitter 0.01  slide 1.00
  [PASS] roads@60 carter's beasts blips -- forward blips 0, backward steps 0, pops 0, worst jump 0.000 m
  [PASS] roads@60 carter's beasts pauses -- longest pause in mid walk 0.00 s, 0 frames
  [PASS] roads@60 carter's beasts stride -- covers 1.00 m for each metre the legs walk
```

**test_we_horse_e2e** (rc=0, 187 s)
```
SUMMARY 65/65
```

**Taken by GT8, 06:35 UTC: test_awareness_eye, test_city_hours, test_country_errand, test_crime_notice, test_fix_crime, test_key_by_the_look, test_life_bond, test_life_family_home, test_life_regard, test_life_regard_station, test_life_wanted, test_map_stall, test_n_city_e2e, test_n_family_e2e, test_n_own_bar, test_n_quarter_hours, test_n_village_day, test_n_villages_e2e, test_q6_morning_errand, test_siege_seen, test_sk_finesse, test_sk_magic_tutor, test_sk_presence, test_sk_wits, test_stall_window, test_taken_by_the_watch, test_text_fit_world_cards, test_theme_data, test_town_every_house, test_town_life_journey, test_town_market_day, test_town_services_gate, test_town_towns_journey, test_trade_met, test_two_cards_a_door, test_valley_matters, test_w_country_run_live, test_w_far_haggle_live, test_w_fix_trade_live, test_w_grain_run_live, test_w_haggle_live, test_w_ledger_law, test_w_no_money_loop, test_w_own_trade_live, test_w_trade_felt, test_w_trading_days_live, test_w_watch_comes, test_walk_smooth, test_we_horse_e2e, test_key_as_told.** What is not named here is free.

The fifth part of GT8's idle work on SK's join 070e4a28, behind every request: the suites that have to do with a stall or its goods and that no page of this join names, because there a stall opens its trade window at once, without a card, and three suites were red by it in part 4. test_key_as_told with them.

**Reds, one by one:**

**test_city_hours RED in three rows of 46, CH3 at 19:00 and 19:30: THE GAME'S (NATURE), and proved to one commit: 46b6dc2882 "In a large city the bread line and the curfew find people in time".** The named head 66d7fd8655 is green (46 of 46). With that commit alone put on it, it is red in four rows, letter for letter those GT10 saw twice on 5a72338a (0101_133118_n-drill). With only its city_day.gd half it is green: it is the half in settlement_crowd.gd. What one sees: at seven in the evening the temple, the hospital, the alchemist, the tailor or the guard tower of a large city stand open with nobody in them; those who serve there are all on the street (temple: the priest on her way home).
Cause, as I read it: `_prompt` counts the hour of going home under a curfew (here the realm's law) among the hours one is not late for, and `_plan` then sends him off for it ahead of time, out of a house that is still open.
Half a cure, tried on the head with the commit: in `_prompt`, not for him whose hour before is `work` (`and String((a.spots[a.by_hour[posmod(h - 1, 24)]] as Dictionary)["kind"]) != "work"`). test_city_hours is then green, 46 of 46, but N's test_n_city_day loses one row (CD4: one other about at ten and three at eleven under the curfew). So under a curfew either the houses shut earlier or another minds them: that is N's to choose.

**test_key_as_told RED in five rows of 19. Four are the test's:** KT5c (2) and KT5d (2) put Ser Aldric before the hero and want a bout from the key; since he has his yard until evening the key opens his talk and the bout is a row of it (6c63377010). The talk left open then hides the forge's words. With an open talk counted as his answer, and shut again, all four are green. At its stall the suite found nothing wrong.
**KT9 stays, red in both runs:** the words of a fighter who walks up come 213 and 226 ms after he is in reach; the row allows a tenth of a second and two of the longest frames (200 and 182). As I read it, the HUD now asks the world a piece a frame, five frames for the whole (valley_hud.gd), and that comes on top of the tenth of a second. Here, without a graphics card and beside another game, a frame is 33 to 50 ms; at 60 frames a second it would be some 80 ms more, not seen here. If that is meant so, the row wants five frames more.

**test_life_regard: stopped by me after 20 minutes (rc 143 or 124), RG3, RG3b, RG5 and RG4 red till then: known, the test's.** GT7 has settled it: RES_idle_0101_warden_gt7, two lines in the test, after which one row is left (RG12). He does not become a Warden at the hall, and the rows after that wait long for one. A whole run takes some 44 minutes. The cure is not in this join.

**test_sk_presence RED in two rows of 15, PRES1 and PRES3: the test's.** It opens a talk with any townsman and presses Charm; since the talk's new menu (7aeca29141) Charm stands there only where something is at stake, so there is no row to press. With `TalkMenu.planted = "all"` before the charm part (the menu's own switch for tests) the suite is green, 15 of 15 (230 s). The skill itself works: it is learnt and its choice counts. Then nobody watches here that a player meets Charm at a stake; a better cure is a talk in which there is one.

**test_text_fit_world_cards RED in one row at each of its four sizes, TC1 "pad X at a stall opens its card": the test's, the stall that opens its trade window without a card once more.** With `ValleyDeedsPresenter.stall_straight = false` at the head of `_stall` it is green, 944 rows, nothing cut. What the player sees at a stall now is the trade window; of the text-fit suites in tests/ui none names that window, so whether its words fit at the largest letters is, as far as I see, not watched there.

**test_town_life_journey RED in eleven rows of 24: the test's, and older than the join (the named head: six rows, the same cause).** It looks for a bed at the old door of Belorgard's inn. Since e9946dc1a8 (30 December) the Flagon is that inn wherever it has its hall in the town, and all that one wants of the house is asked at its bar (`TownLife.asked_at_its_bar`); at the door nothing answers, and he finds no word there from eight sides. So he never sleeps, it stays evening, and the shops are shut for the rest. With `TownLife.planted = "two_bars"` the suite is green, 24 of 24 (201 s). The better cure is to ask at the bar.

**test_taken_by_the_watch RED in two rows, TW3 and TW8, the same in two runs; the named head is green. The tests', as I read it.**
- TW3 "on his feet again he arrests": while the struck guard lies there, somebody comes up to the hero and begins a talk (seen: a talk open from about 28 s on, which the test did not ask for). Nobody closes it, the guard is up two seconds later, and while a talk is open he does not ask for the fine; after 75 s the test gives up. Cure: shut a talk that comes by itself in that loop. Who it is that comes was not looked at; whether someone should come for a chat to a man standing over a guard he has struck down is PEOPLE's to say.
- TW8, the planted round: the man he picks (tobble) is indoors when the blow falls, so he lives and the charge is assault. The round that is not planted is green.

**test_town_every_house RED in two rows, EHa2 and EHa4, both in Draamere (seed 3); the other places green. Not run on the head** (1774 s here).
- EHa2: at the door of the Sahani Bequest (library) the key is "Trade with Sahani Karo-piko", the keeper's own trade, and the house's card did not come, one door of 47; at another hour that day the same house was used (15:41). It looks like the kind I measured on 30 December (RES_1230_idle_z-r29-full_gt8, a stall before a door in Keliawyn), but I have not measured it here.
- EHa4: the bakery (04 to 14) and the cooper (07 to 18) were never used though open for part of the time he walked about. Not looked into.

**test_town_market_day RED in MD3 and MD4a (the rest not reached): the test's, the same silent door of Belorgard's inn.** It reads at the inn who comes to the market. With `TownLife.planted = "two_bars"` it is green, 12 of 12 (189 s). Better: ask at the Flagon's bar. Every test that goes to Belorgard's inn by its door wants this.

**test_town_towns_journey RED in one row, TTcA: arriving in Varaholt he is shown four notices, two are allowed.** "You are warm again.", "From up here you can see far across the valley.", "Temperate Meadow.", "Swallows hunt low over the grass. Rain soon.": each from another lane, and they come together by where he is set down and by the weather. The other rows are green. On the named head 66d7fd8655 this row is green. (For half a minute a line here said otherwise: wrong.) The head has another red, TT3, one keeper out of his people's names ("warehouse: Wynric Tanner"), which is green on the join. One run each; the notices hang on the weather and on where he is set down, so whether the join adds to them is not proved.

**test_town_services_gate: cut by the clock at 2700 s, 50 rows green and 14 red till then, every red in two places running, Ulilmund and Alargard (seed 6): one talk left open, and not steady.** Seed 5 and two places of seed 7 are green; the rest was not reached. The suite's own WHY line says what holds the key: from Ulilmund's first door on a talk with a townsman stands open ("talks false/true") that the test does not know of and never shuts, so no door opens a card any more until the next world is begun. Seed 6 alone, in a copy that shuts and prints any such talk: green, all three places, and no talk came. So who began it is not known. The same kind of run of reds from Ulilmund on stood on d5184c24 and 6b2a4c5a (GT10, 1231_192004), there with a house's card left open. Cure for the test: `_leave` and `_door` shut a talk that is open. With test_taken_by_the_watch this is the second suite here that stands still behind a talk it did not ask for. The suite wants its parts: in one piece it does not end within 2700 s.

**test_w_grain_run_live, test_w_fix_trade_live and test_w_haggle_live RED: the tests', and not by the stall's window. On this join a life taken over begins at first light, 06:00, and no longer at three in the afternoon** (`ValleyOwnLife.wake_hour`, main_menu.gd:1244; on the named head the merchant begins at 15:00). The keepers come at about eight, two of the five are away with the levy in this world, and the tests look for a kept stall at once; the grain run then sleeps "from evening to the next afternoon" by a fixed 1253 minutes and wakes at night.
- test_w_grain_run_live, six rows red of nine: with the clock put to 15:00 before the first step it is green, 10 of 10 (497 s), the stall's window and all.
- test_w_fix_trade_live: begun at 08:13 it is green, 10 of 10 (1131 s). test_w_trade_felt (TF0, before a shut stall at 06:15): begun at 15:12 it is green, 7 of 7.
- test_w_haggle_live: by day 8 of 9. HG4 (0.95 struck, 0.90 after the load) is the test's: GT6 has measured that the save keeps the deal to the copper and that his own purchase moves the board between the two looks.
- **GT6 found all of this before me (RES_0101_idle_sk-after-sweep_gt6, from 07:52 UTC), with the cure in two lines; my list had been made from an old copy of that page. These are second runs, and they agree.**
- Every test that plays A Merchant's Life, or another life taken over, and reckons from the afternoon wants a look. test_w_fix_luxury_live (part 3) plays the same life: its days are other days than on the head by this too.

**test_w_trading_days_live RED in TD1 and TD4: GT6 has it too and calls it the test's (beds at the Flagon's bar; green whole on 8fabf5d2).** In my run the beds fail elsewhere: he gets as far as Evebrook, and at The Ale Hall there the key is "[@interact] Trade with Hrafnvard Svartung" and no card of the house comes, ten evenings long. This copy of the test already asks at the Flagon's bar. So here it looks like a trader before the inn's door, or his window left open; not measured.

**test_walk_smooth RED in two rows of 465, "hamlet@60 rows" and "hamlet@144 rows, no measurement came back": my box's, no fault.** The suite starts a second game for each measurement; beside another suite there was no room, and the kernel killed it twice. That part alone with room: green, 52 of 52, all three rates. The suite wants some 8 GB.

**Part 5 is through, 12:55 UTC, 2 January: 50 suites, 33 green, 17 not.**
- The GAME'S, 1: test_city_hours (NATURE's 46b6dc2882).
- My box's, 1: test_walk_smooth.
- The tests', 11: key_as_told (its KT9 stays open), life_regard (GT7's cure), sk_presence, text_fit_world_cards, town_life_journey, town_market_day, taken_by_the_watch (read from the code and a probe, no cured run), w_fix_trade_live, w_grain_run_live, w_haggle_live, w_trade_felt.
- Seen, but not explained to the end, 4: town_every_house, town_services_gate (not steady), town_towns_journey (one row, green on the head), w_trading_days_live.

