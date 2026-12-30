# Result 1230_idle_z-r29-reds_gt4 (final)
- branch: claude/cloud-z-r29; run on 8622dc8d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 7 pass, 8 not green; SCRIPT ERROR 1

**Nobody asked for this; any request goes before it.** GT4's reds of its rows of 1229_222413_lead-core, on the newest claude/cloud-z-r29 (8622dc8d): cured or not? First the four new ones (the watch, the horse at the rail, the fixtures, the river), then the old ones. **Taken by GT4: test_w_watch_comes, test_pad_first_hour, test_data_packs, test_sk_river_keys, test_news_has_words, test_pack_preset_off_e2e, test_world_key_receivers_saddle, test_town_own_card, test_pack_story_play, test_wild_country_nests, test_war_preset_old, test_valley_memory_journey, test_ws3_talk, test_war_brought.**
- **CURED: test_w_watch_comes (the watch comes again), test_sk_river_keys, test_news_has_words, test_town_own_card.**
- test_ws3_talk T3 is still red, the same two rows as in batch 10 (old).
- **test_data_packs: down from 29 red rows to the one the bake cures** (cache.no_pack_still_hits_the_shipped_files, inn key 32476c30).
- **CURED too: test_pack_preset_off_e2e.** Ulilmund's court (test_town_services_gate, seed 6 place 2) is green here as on 86ae59887d: the missing bench on perf's 4e7fda67 is not in the join.
- **test_world_key_receivers_saddle: dig_tool is cured, but the suite falls out differently each time.** First run: KR1 red (the sprint key also turned pitch and yaw) and KR3 red (call_horse was answered: "take it off the list"). Second run: KR1 and KR3 green, KR2 red (the pad's lock-on turned pitch beside yaw, the action yaw alone). In both the odd part is the camera's pitch and yaw moving by itself while he sits on the horse; so a look at the camera in the saddle at that moment, or a small tolerance in the test. On 6cde8006 KR1 and KR2 were green, one run. Before call_horse comes off the list, know that it was unanswered in the second run.
- **test_wild_country_nests still stands for ever at line 218** (stats["ms"], then stats["tried"]: neither is written any more); stopped by me. With `stats.get("ms", 0.0)` and `stats.get("tried", 0)` it was 8 of 8 on 6cde8006. In the core list it costs a runner his whole clock every time.
- test_pack_story_play M1: still red, the test counts eight story lines, there are twelve.
- **test_war_preset_old [OLD]: the fault looks to be the test's, not the game's.** Its finder picks daggerfall_classic, seed 8, crown "beset". I ran that one world three ways on 8622dc8d: when the crown is chosen it is at peace, and the card says so; run on to the opening day the way the finder does it, with nobody joined, a war has broken out (166 days old, terms acceptable); run on with the player joined on that crown, as the real journey does, it is still at peace. So the finder should call player_join before it opens the world. The same seed's "great" crown is at war all three ways and fits the finder's own terms, so there is a world for the test to use. One seed looked at; the test itself I have not changed or rerun.
- test_valley_memory_journey MJ3: still red, the same row as in the core list (old; the book opens at another year than the stone's event).
- test_war_brought [LATE]: still red, 24 of 25, the same row (old). The test's: the herald reaches the ruler at the inn's door, the key there means "Hear the herald", so the rest is never asked for and the hours do not pass. Whether the card opens by itself after three hours is still not shown, right or wrong.

**FINAL. All 14 have been run.** Green now: watch_comes, sk_river_keys, news_has_words, town_own_card, pad_first_hour, pack_preset_off_e2e. Still red: ws3_talk, data_packs (needs the bake), world_key_receivers_saddle (differs from run to run), wild_country_nests (hangs), pack_story_play, war_preset_old, valley_memory_journey, war_brought. In this list I saw no red that is new on this join.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_sk_river_keys | - | PASS | 65 | 3.0 | 0 | - | 8622dc8d |
| test_w_watch_comes | - | PASS | 185 | 4.3 | 0 | - | 8622dc8d |
| test_news_has_words | - | PASS | 60 | 3.0 | 0 | - | 8622dc8d |
| test_town_own_card | - | PASS | 57 | 3.0 | 0 | - | 8622dc8d |
| test_ws3_talk | - | RED (exit 1) | 66 | 3.1 | 0 | - | 8622dc8d |
| test_data_packs | - | RED (exit 1) | 214 | 3.2 | 0 | - | 8622dc8d |
| test_pad_first_hour | - | PASS | 355 | 5.2 | 0 | - | 8622dc8d |
| test_pack_preset_off_e2e | - | PASS | 245 | 4.6 | 0 | - | 8622dc8d |
| test_town_services_gate, seed 6 place 2 (Ulilmund) | - | PASS | 492 | 5.0 | 0 | - | 8622dc8d |
| test_world_key_receivers_saddle | - | RED (exit 2) | 413 | 5.1 | 0 | - | 8622dc8d |
| test_pack_story_play | - | RED (exit 2) | 951 | 6.1 | 0 | - | 8622dc8d |
| test_world_key_receivers_saddle, once more | - | RED (exit 1) | 394 | 5.1 | 0 | - | 8622dc8d |
| test_war_preset_old | - | RED (exit 1) | 690 | 4.8 | 1 | - | 8622dc8d |
| test_valley_memory_journey | --fixed-fps 60 | RED (exit 1) | 551 | 4.7 | 0 | - | 8622dc8d |
| test_war_brought | - | RED (exit 1) | 1094 | 5.1 | 0 | - | 8622dc8d |

test_ws3_talk, the failing lines:
```
CHECK FAIL T3 the clerk's request hook names the work on the board and offers to take it Bad Blood at Draidor
CHECK FAIL T3 "I'll take it on" accepts it via accept_from_hook into the journal ["errand_guild_timber", ""]
```

test_data_packs, the failing lines:
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='32476c30'
```

test_town_services_gate, seed 6 place 2 (Ulilmund), the lines asked for:
```
PASS Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): court  [The Long Watch, plea heard ]
| Seed | Place | People | Tier | healer | watch | gaol | court | stable | homes | river | witness |
```

test_world_key_receivers_saddle, the failing lines:
```
  FAIL: KR1 each of 70 default keys does what its own action does (sprint (KEY_SHIFT) does [camera distance, do look, do move, do move sprint, horse goes, pitch, yaw], the action does [camera distance, do look, do move, do move sprint, horse goes])
  FAIL: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_right, steal, companion_order (call_horse is answered now: take it off the list)
WORLD_KEY_RECEIVERS_SUMMARY: passed=4 failed=2
```

test_pack_story_play, the failing lines:
```
FAIL M1 without the mod the game's eight lines (PR's halls is the eighth)  [["beams", "below", "count", "crown", "drum", "faith", "guilds", "halls", "past", "petition", "war", "wild"]]
FAIL M1 with it one more  [[["beams", "below", "count", "crown", "drum", "faith", "guilds", "halls", "last_dry_peat", "past", "petition", "war", "wild"], {  }]]
```

test_world_key_receivers_saddle, once more, the failing lines:
```
  FAIL: KR2 each of 68 pad routes does what its own action does (lock_on (JOY_BUTTON_RIGHT_STICK) does [pitch, yaw], the action does [yaw])
WORLD_KEY_RECEIVERS_SUMMARY: passed=5 failed=1
```

test_world_key_receivers_saddle, once more, the lines asked for:
```
  PASS: KR1 each of 70 default keys does what its own action does ()
  FAIL: KR2 each of 68 pad routes does what its own action does (lock_on (JOY_BUTTON_RIGHT_STICK) does [pitch, yaw], the action does [yaw])
  PASS: KR3 every other action does something of its own; unseen, with a reason: lock_on_switch_right, dig_tool, call_horse, steal, companion_order ()
  PASS: KR4 planted: photo mode on the next-spell key is caught (does [card, photo mode], the action does [line, spell])
```

test_war_preset_old, the failing lines:
```
FAIL [OLD] the crown's card said it is at war  (A Beset Crown / The Duchy of Loreric, under Odo of Caelarstead / One town, 1,166 people, 1,154 in the treasury. / One neighbour outweighs you: the Kingdom of Caelowick can call out 290 men to your 116. If war comes, be ready to pay for peace: you have no land to give.)
FAIL [OLD] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 0 m off, alone true, opened by itself false, card '', state '', pending [])
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
```

test_valley_memory_journey, the failing lines:
```
FAIL MJ3 the book opens at the leaf where the same event stands under its year  [The Chronicle of Pellaemund / The Empire of Osuric · 17 Ciderfall, Year 5 · 1,277 souls / The treasury holds 30,790 · taxes at 2 in the hundred · no host in the field · at peace /  / Written by Yvain of Halilwyn, scholar of Pellaemund: hard, and proud of it. Holds with the Empire of Osuric. / 25 Leafshed, Year 2 / The missing caravan at Pellaemund came to nothing. May all our troubles learn from it. / Because of this: Leafshed, Year 2 — A missing caravan reaches Pellaemund / 25 Leafshed, Year 2 / A missing caravan
VALLEY MEMORY JOURNEY: 10/11 passed
```

test_war_brought, the failing lines:
```
FAIL [LATE] a herald nobody hears for three hours: his card opens by itself, and nothing is lost  (after 6 h, card '', ["brought leaving at (-24.63626, 3.0, -12.33264)"])
```
