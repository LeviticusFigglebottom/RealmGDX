# Reach: rumours and the map (cloud U parts 4/5)

Key: **W** reached in the world by walking up / a prompt; **P** a panel only; **H** headless only; **D** debug only;
**-** missing. Path in: Title -> New Journey (`MainMenu.launch_new_world` -> `RealmLauncher.start_world_from_config`
-> `living_valley.tscn`, Belorgard's valley, region off) -> walk -> `interact` (E) -> `LivingValley`'s interact
candidates (ValleyTalk for residents, ValleyLife providers for the rest).

## Before (base `80a2a866`)

| What | Before | Where |
| --- | --- | --- |
| Rumours from residents | W (words only) | `DialogueService._topic_rumours`: deeds and Situations the speaker knows, as lines; nothing to follow, no place, no map |
| Rumour list per slot | H / P | `PlayerQuestLog.record_rumor` (Y's places and encounters write to it); shown in the journal, never on a map |
| Rumours about places, true / exaggerated / false by teller | - | |
| A direction, a landmark, a mark in the teller's words, confirmed on arrival | - | |
| Innkeeper (Marta) | W (talk) | ValleyTalk; the rumour topic as above |
| Signposts | W (look only) | RoadTraffic's travellers stop at junction signposts (none in seed 11); the town's waypost opens F7 travel, no reading |
| Maps for sale | - | `CartographySim.bind_trade_map` / `sell_trade_map` exist in the HUD's atlas model, unreached in the valley |
| Books that reveal | - | |
| High places reveal | H | `CartographySim` vantage bonus (atlas only, Chronicle tiles) |
| Fog of war for the walked valley | P (atlas) | `AtlasCompassOverlay` over `CartographySim` (64 m Chronicle tiles, not saved by the valley) |
| Roads by quality on the map | - | |
| Danger as last heard | - | |
| Player's own notes and pins | P | atlas pins (CartographySim); `add_map_pin` for the game's own pins |
| Map pins drawn in the default valley | - | `_map_world_pins` fed only with the region on |

## After (`claude/cloud-u-rumours`)

| What | After | Proof |
| --- | --- | --- |
| A resident tells of a real place: true / exaggerated / false by teller kind | W | `test_rumours_journey` RJ3-RJ4; teller table `test_rumours_model` RM1 |
| The way there (distance, bearing, the road) and a map mark in the teller's words | W | RJ4, RJ4b |
| Per teller per day; the slot's open rumours regulated about a mean | W / H (soak) | RJ5; RM4, PF2 |
| Walking there confirms or corrects it (journal, toast, mark reworded) | W | RJ6 |
| Unfollowed rumours fade; followed ones retire | H | RM5 |
| Innkeeper sells the valley's map (coin, roads and band revealed) and a book of tales | W | RJ8 |
| Reading a signpost names its roads and places, on the map | W | RJ7 |
| High places reveal around | W (on the frame; not in the journey test) | `ValleyRumours._look_out`; MK1 for the reveal |
| Fog revealed by walking; roads by class, known walked / told / sign / map | W | RJ2, RJ7, RJ8; MK1, MK3a |
| Danger as last heard, fading | W (written) / H (fading) | MK2, PF4 |
| Notes and pins of the player's own | H (API; no UI calls it) | MK3 |
| Filters and `snapshot` for the UI | H (the PC lane draws) | MK3 |
| Marks on the map screen (world pins), region on or off | P (drawn as plain pins today) | RJ9 |
| Saved per slot, corrupt saves refused | W (quick save / load) | RJ10; MK4, MK5 |
| Parts 1/2 tellers and sightings (`tell`, `hear_event`) | H (contract ready, their branches call it) | RM1b (innkeeper repeats sightings) |

## Region on (`REALM_REGION=1`)

Not tested end to end. What carries over: the provider reads roads from `ai_director.traffic.roads` and places from
Y's `ValleyPlaces` plan, both of which are the valley's (Y's places are not placed in the region's other country,
PLACES.md "Not done"), so with the region on rumours tell of the same Belorgard-valley places and the map works in
the same -1000..1000 m frame; other towns' country carries no subjects until Y's planner runs there. The map
screen's pins are fed in both modes.
