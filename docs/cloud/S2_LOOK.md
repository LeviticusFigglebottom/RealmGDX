# S2: what the PC looks at

Everything the cloud lanes built was only ever seen headless. This is every "the PC must look at" list of their
STATUS files and of `z/PHOTOS.md` in one, in the order it is photographed. The table is written from the scripts
(`python -I game/tools/visual_audit/play_review/s2/make_list.py`): what is not here is not photographed.

One script is one start of the game of under five minutes:
`godot --path game --script res://tools/visual_audit/play_review.gd -- script=res://tools/visual_audit/play_review/s2/<name>.txt out=<dir>`
(`dry=1` with `--headless`: every step, prompt and card in the log, no pictures). "Where" is the script's own command:
`at x z looking-at-x z`, `use x z words of the prompt`, `scene line stage`; metres of the valley.

## People and the first hour

### `a1_first_hour` People and the first hour: from the arrival at three in the afternoon to the dead of night

Start: `seed=11 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| arrival |  | 15 | the first sight of the game: the square at 15:00, stalls open, people about; 29 shadows lit |
| square_market | at 0 -9 -6 -22 | 15 | stalls open, their keepers behind them, buyers before them |
| board_cluster | at 6.5 -12 6.5 -22.5 | 15 | board, wanted post, Maren and Vespera: four things in 13 m, none in another |
| board_card | use 6.5 -22.5 notice board | 15 | the board's card |
| wanted_card | use 9.5 -22.5 wanted | 15 | the wanted card |
| maren_card | use 10 -19 maren | 15 | Sister Maren's card, "join" open, faces and hands at arm's length |
| vespera_card | use 2.5 -19.5 vespera | 15 | Vespera's card: "Hear her out" first |
| talk_any | talk any 1.6 | 15 | a talk: the face fills its frame, the menu fits |
| talk_any_1 | talk any 1.6 | 15 | a line spoken, the mouth's owner looks at you |
| flagon_step | find -23 -17.5 enter the sunken flagon | 15 | the step says "Enter the Sunken Flagon" |
| flagon_rest | find -23 -14.5 rest at the tavern | 15 | one pace back: "Rest at the tavern" |
| forecourt | at -22 -6 -22 -18 | 18.75 | forecourt at evening: Hilda, Alden, dice, barrel, hound, cat, a crowd; nobody inside anybody |
| hilda | at -29 -11.5 -29 -16.8 | 18.75 | Hilda by the door |
| hilda_card | use -29 -16.8 hilda / hearthguard / brennick | 18.75 |  |
| dice_card | use -17.5 -14.5 dice | 18.75 | the dice card |
| barrel | find -18.4 -14.1 barrel | 18.75 | the performer's barrel, case and hat beside it |
| barrel_card | find -18.4 -14.1 barrel | 18.75 |  |
| hound | find -19 -9 hound / stray / dog | 18.75 | the stray hound |
| fence | at -27 -34 -28.2 -28.6 | 21 | the hooded man: he stands, faces the Flagon, holds a lantern |
| fence_card | use -28.2 -28.6 hooded / alley / whisper | 21 |  |
| square_night | at 0 6 -6 -20 | 21 | the square at 21:00: lamps, windows, who is still out |
| square_midnight | at -14 2 6 -20 | 23.5 |  |

### `a2_companions` Companions: joined, followed, armed, camped with; the crowd before the ruin; hard times

Start: `seed=11 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| vespera_heard | use 2.5 -19.5 vespera | 15 | a companion's card after the first answer |
| bram_card | use 28.75 11.5 bram | 15 | Bram's card: terms, "join" and why it is shut or open |
| band_front | at 0 -6 0 -20 | 15 | those who joined behind you: beside, not in, one another |
| follower_card | talk maren 1.8 | 15 |  |
| weapon_given | talk maren 1.8 | 15 | a weapon given |
| band_walking | walk 40 -6 14 | 15 | they trail to the side on the road |
| camp | talk maren 1.6 | 21 | a fire ahead of you and the party round it |

### `a3_fall_and_growth` A defeat, the fade and the waking; then a night that brings a choice of skill

Start: `seed=11 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| fall_fight | use 157 -10 toll / speak / stand / road | 17 | beaten on the road: the fight as it goes wrong, the hero standing still (film of 6) |
| fall_fade | use 157 -10 toll / speak / stand / road | 17 |  (film of 16) |
| fall_awake | use 157 -10 toll / speak / stand / road | 17 | awake again: where, with what words, no black frame left |
| fall_journal | key open_journal | 17 |  |
| healer_hurt | use -22.5 11.5 edyth / healer | 17 | the healer sees to wounds |
| perk_card | at -23 -13 -23 -18 | 17 | "Thinking Over the Days": two perks and their words, "Decide later" |

### `a4_needs` Needs at full: hunger, thirst, the hatch, the well

Start: `seed=11 knobs=player.needs:full quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| needs_hud | at -2 -4 -8.5 6.5 | 12 | noon after a night: the HUD's hunger and thirst line |
| well | use -8.5 6.5 well / drink | 12 | drink from the well |
| hatch_card | use -26 -14.5 hatch / serving / meal | 12 | the serving hatch three metres left of the door: meal, ale, room |
| starving | use -26 -14.5 hatch / serving / meal | +20 h | a day without food: the words and the bars |

## Towns, their keepers and trades

### `b1_trades` Belorgard's own trades: seven businesses, the bank, the hall, the kitchen, the wise-woman, by day and shut

Start: `seed=11 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| shop_shut | find 0.5 -23 shop / shut | 18.4 | the general shop shut at dusk: shutters, a lamp |
| shop_open_card | use 0.5 -23 shop | 8 | the shop open: a front with a sign, a keeper |
| shop_open | at 0.5 -17 0.5 -23 | 8 |  |
| smith_counter | find 17.5 11 smith / counter | 8 | the smith's counter: must not read as the forge |
| smith_card | find 17.5 11 smith / counter | 8 |  |
| bakery | find 23 -22.5 baker / bread | 8 | bread by the granary, smoke in the morning |
| bakery_card | find 23 -22.5 baker / bread | 8 |  |
| forge_card | use 23.2 13.6 forge | 8 | the forge's card; the farrier's anvil is 2.6 m off |
| kitchen_card | use -13.8 -24.2 kitchen / cook | 8 | table, barrel, crate and bench on the ground, read as a kitchen |
| kitchen | at -10 -19 -13.8 -24.2 | 8 |  |
| wise_card | use -22 15 bench / wise / herb | 8 | the wise-woman's bench by the cottage |
| healer_wise | at -17 17 -22 13.5 | 8 | healer and wise-woman 3.5 m apart |
| healer_card | use -22.5 11.5 edyth / healer | 8 |  |
| bank_hall | at 4.2 -26 10 -31 | 8 | counting house and the realm hall's banner side by side: neither in the other |
| bank_card | use 10 -31 counting / bank | 8 |  |
| hall | go hall 5 | 8 | the hall's door with pole and red banner |
| hall_card | go hall 1.3 | 8 |  |
| stable_card | use 106 18 stable | 8 | the farmland's stable: hay, trough, a horse |
| temple_card | use 88 -13 shrine / temple / pray | 8 | the shrine: candles, a box, somebody by it |
| watch_card | use 39 10 watch / tower | 8 | the watch post |
| watch_night | find 39 10 watch / tower | 21 | the post by night: a brazier |

### `b2_towns_city` The country's largest town with its keepers at their doors, by day

Start: `seed=5 region=1 knobs=world.generator:v2,settlement.size_distribution:few_large quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| city_square | town 0 | 11 | the square of the biggest town: its landmark, people, no house on another |
| city_square_clean | town 0 | 11 |  |
| city_NN_trade | town 0 | 11 | each open house's keeper at the door, then the card (up to 9 houses) |
| city_evening | town 0 | 20.5 | the same square in the evening |

### `b3_towns_more` Two smaller places of other peoples: do they differ at a glance?

Start: `seed=5 region=1 knobs=world.generator:v2,settlement.size_distribution:few_large quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| town1_square | town 1 | 10 | the second town: another people's building, another trade |
| town1_NN_trade | town 1 | 10 | each open house's keeper at the door, then the card (up to 5 houses) |
| town2_square | town 2 | 10 | the third place, a village |
| town2_NN_trade | town 2 | 10 | each open house's keeper at the door, then the card (up to 5 houses) |

### `b4_villages` Other towns with the country off (docs/cloud/y/VILLAGES.md): each has its own people

Start: `seed=11 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| zanigard_arrival | ride zanigard | 10 | the arrival card |
| zanigard_woodreeve | at -38 3 -33 6 | 12 | Zanigard's woodreeve with the staff |
| zanigard_stalls | at 0 -8 -6 -22 | 12 |  |
| wilimere_warden | at -15 -10 -20 -14 | 12 | Wilimere's pit-warden |
| wilimere_stalls | at 0 -8 -6 -22 | 12 | five stalls, five strangers behind them |
| uloholt_elder | at -2 18 -6 14 | 7.25 | Uloholt's ferry-elder with the pail, clear of the well |
| uloholt_square | at 6 -14 2 -20 | 12 | no Vespera here |
| uloholt_yard | at 27 12 34 16 | 12 | the drill yard: no Ser Aldric, no recruits in a line |
| uloholt_stable | at 9 34 12 40 | 12 | the stable: no Maud, no prompt |

### `b5_hard_times` A town besieged, hungry, burnt: what the square shows of it

Start: `seed=1 exp=war quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| plain_square | at -22 -8 6 -8 | 9.5 | the square on an ordinary morning, for comparison |
| ruin_crowd | at -17 13 -17 21.5 | 11 | a crowd before the ruin |
| granary | at 24 -12 24.25 -19.75 | 11 | the granary's door |
| square_after | at 6 -14 4 -22 | 11 | talk and quarrels on the square after the fire |
| board_after | go board 1.6 | 11 |  |
| talk_after | talk any | 11 | the town's trouble in a resident's mouth |

## Pages

### `c1_menus` Every page before the game, at 16:9 and 21:9

Start: `menu=1 seed=11 quit_s=270`

| picture | where | hour | what it has to show |
|---|---|---|---|
| title |  | title | the title |
| settings | click settings | title | settings as they open |
| settings_display | click display | title | display: interface scale and the line under it |
| settings_controls | click controls | title | controls: presets, reset, the moving group |
| settings_controls_low | click controls | title |  |
| settings_access | click accessib | title |  |
| mods | click ModsLinkButton | title | the mods page |
| nj_ways | click NewGameButton | title | New Journey: the ways to begin |
| nj_way_war | click Experience_war | title |  |
| nj_crowns | click Experience_ruler | title | the crowns to choose from, and the line above them |
| nj_crowns_low | click Experience_ruler | title |  |
| nj_crowns_wide | click Experience_ruler | title | the same at 21:9 |
| nj_rules | click AdvancedWorldRulesButton | title | the rules: "The places below", needs, encounters |
| nj_rules_2 | click AdvancedWorldRulesButton | title |  |
| nj_rules_3 | click AdvancedWorldRulesButton | title |  |
| nj_prehistoric | click prehistoric | title | the second theme chosen |

### `c2_pages` Every page of the game from its own key, 16:9

Start: `seed=11 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| sheet_skills | key open_character | 15 |  |
| pack | key open_inventory | 15 |  |
| journal | key open_journal | 15 |  |
| map | key open_map | 15 |  |
| crafting | key open_crafting | 15 |  |
| market | key open_market | 15 |  |
| companions | key open_companions | 15 |  |
| council | key open_council | 15 |  |
| crime | key open_crime | 15 |  |
| travel | key open_travel | 15 |  |
| chronicle | key open_chronicle | 15 |  |
| book | key open_chronicle_book | 15 |  |
| worldline | key open_worldline | 15 |  |
| ledger | key open_ledger | 15 |  |
| help | key toggle_help | 15 |  |
| spells | key spell_radial | 15 |  |
| pause |  | 15 |  |
| lessons | use 43.5 17.4 drill | 15 | the drill-master's lessons |
| drillmaster | at 45 20 43.5 17.4 | 15 | he stands in his ring |
| signpost | use 23.5 -7.75 signpost | 15 | the signpost's words |
| waystone | use waystone_wayfarer waystone | 15 | the waystone while the country is off says why no trip is offered |

### `c3_pages_wide` The same pages at 21:9

Start: `seed=11 res=2560x1080 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| sheet_wide | key open_character | 15 |  |
| pack_wide | key open_inventory | 15 |  |
| journal_wide | key open_journal | 15 |  |
| map_wide | key open_map | 15 |  |
| ledger_wide | key open_ledger | 15 |  |
| council_wide | key open_council | 15 |  |
| board_wide | use 6.5 -22.5 notice board | 15 |  |

### `c4_pages_large` The pages with the text at its largest

Start: `seed=11 text=1.75 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| hud_large |  | 15 | the HUD with the largest text |
| sheet_large | key open_character | 15 |  |
| pack_large | key open_inventory | 15 |  |
| journal_large | key open_journal | 15 |  |
| map_large | key open_map | 15 |  |
| ledger_large | key open_ledger | 15 |  |
| crafting_large | key open_crafting | 15 |  |
| travel_large | key open_travel | 15 |  |
| board_large | use 6.5 -22.5 notice board | 15 |  |
| talk_large | talk any | 15 |  |
| pause_large | talk any | 15 |  |

### `c5_scale_mods` Interface scale at its highest, a mod turned on, New Journey's own pages at large text

Start: `menu=1 seed=11 quit_s=270`

| picture | where | hour | what it has to show |
|---|---|---|---|
| scale_row | click display | title | interface scale: the slider and the line under it |
| scale_settings_125 | click display | title | the title at 1.25 |
| title_125 | click back / close / done | title |  |
| nj_125 | click NewGameButton | title |  |
| nj_075 | click NewGameButton | title |  |
| mods_list | click ModsLinkButton | title | the heathland kit in the list, and what its button says |
| mods_on | click heath | title |  |

## Dungeons: the mouths

### `d1_mouths` Dungeon mouths as the player meets them, by day and at dusk, and a first room behind two of them

Start: `seed=1 region=1 quit_s=290`

| picture | where | hour | what it has to show |
|---|---|---|---|
| mouth0 | mouth 0 9 | 15 | a mouth from the road: does it draw the eye; the prompt's reading of its danger |
| mouth0_prompt | mouth 0 2.2 | 15 |  |
| inside0 | mouth 0 2.2 | 15 | the entry room with a lantern; the toast on arrival |
| mouth1 | mouth 1 9 | 15 |  |
| mouth2 | mouth 2 9 | 15 |  |
| mouth3 | mouth 3 9 | 15 |  |
| mouth4 | mouth 4 9 | 15 |  |
| mouth5_dusk | mouth 5 9 | 19.5 | at dusk: waymark cairns, the cairn lamps |
| mouth6_dusk | mouth 6 9 | 19.5 |  |
| mouth7_dusk | mouth 7 9 | 19.5 |  |

## Magic

### `e1_magic` Spells in the training yard and before the law (docs/cloud/sk/reach/magic_*.md)

Start: `seed=11 disc=hybrid quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| table | find -19 15 writing / write / table | 10 | the writing table |
| table_card | find -19 15 writing / write / table | 10 | the table's card: schools, shapes, what is shut and why |
| table_rule | find -19 15 writing / write / table | 10 |  |
| staff_tp | at 34 17.2 34 13.3 | 10 | staff in hand before the posts, third person |
| flame_tp | at 34 17.2 34 13.3 | 10 |  (film of 6) |
| tide_tp | at 34 17.2 34 13.3 | 10 |  (film of 6) |
| storm_tp | at 34 17.2 34 13.3 | 10 |  (film of 6) |
| flame_fp | at 34 17.2 34 13.3 | 10 |  (film of 6) |
| touch_fp | at 34 17.2 34 13.3 | 10 |  (film of 5) |
| cast_in_square | at 0 -9 -6 -22 | 10 | a spell on the square by day: the warning on the feedback line |
| cast_again | at 0 -9 -6 -22 | 10 | the second time: seen casting without a licence |
| crime_magic | key open_crime | 10 |  |
| shrine_vigil | use 88 -14.4 shrine / kneel | 10 | the shrine's card with the vigil |
| alley_rot | use -30.8 -28.6 alley / rot / page | 20 | the stained pages by the alley |

### `e2_magic_fight` Spells against men who strike back: the road and the crag (docs/cloud/sk/reach/magic_bodies.md, magic_foes.md)

Start: `seed=11 disc=hybrid quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| road_foes | stage highwaymen | 10 | toll-takers, a hedge-caster among them if the draw gives one |
| road_windup | use 157 -10 toll / speak / stand / road | 10 |  (film of 8) |
| road_flame | use 157 -10 toll / speak / stand / road | 10 |  (film of 5) |
| road_tide | use 157 -10 toll / speak / stand / road | 10 |  (film of 5) |
| road_storm_fp | use 157 -10 toll / speak / stand / road | 10 |  (film of 5) |
| road_after | use 157 -10 toll / speak / stand / road | 10 |  (film of 4) |
| crag | at -34 166 -34 176 -0.1 | 10 | the crag's fire, tower and men |
| crag_flame | at -34 166 -34 176 -0.1 | 10 |  (film of 6) |
| crag_touch | at -34 166 -34 176 -0.1 | 10 |  (film of 6) |

## War, siege and crowns

### `f1_crown_beset` A crown's war lost: the beset crown (docs/cloud/u/WAR.md 0, SIEGE.md 6)

Start: `seed=11 menu=1 quit_s=290`

| picture | where | hour | what it has to show |
|---|---|---|---|
| crowns | click Experience_ruler | title | three crowns to choose from |
| crown_beset | click Crown_beset | title | the seal on "A Beset Crown" |
| ruler_arrival | click Crown_beset | title | the ruler's arrival: the card "Your Place" |
| table | use -33.5 -24 map table / council / study | title | the war-council table's card |
| decrees | use -33.5 -24 map table / council / study | title | the decrees, and what a war costs in numbers |
| declared | use -33.5 -24 map table / council / study | title | the declaration's card |
| march_card | use -33.5 -24 map table / council / study | +1 h | the march card at eight |
| on_the_march | use -33.5 -24 map table / council / study | +1 h |  |
| terms | use -33.5 -24 map table / council / study | +1 h | after the battle: the envoy's terms |
| camp_at_home | tosiege 7 | +24 h | the camp before your own town |
| sally_card | tosiege 1.4 | +24 h | sally, or man the walls |
| square_besieged | at 0 -6 -6 -22 | +24 h | the square under siege |

### `f2_crown_great` The great crown attacks: the host, the battle, the siege of Ulengard (docs/cloud/u/SIEGE.md)

Start: `seed=11 menu=1 quit_s=290`

| picture | where | hour | what it has to show |
|---|---|---|---|
| plots | use -33.5 -24 map table / council / study | title | the plots page |
| decrees | use -33.5 -24 map table / council / study | title |  |
| levy | at 4 0 6 8 | title | the levy on the green |
| declared | use -33.5 -24 map table / council / study | title |  |
| march_card | use -33.5 -24 map table / council / study | +1 h |  |
| battle_open | use -33.5 -24 map table / council / study | +1 h | the battle as it opens round you |
| battle | use -33.5 -24 map table / council / study | +1 h |  (film of 10) |
| terms | use -33.5 -24 map table / council / study | +1 h |  |
| siege_card | use -33.5 -24 map table / council / study | +6 h |  |
| siege_works | tosiege 7 | +6 h | the camp, the works, the engines before Ulengard |
| siege_choice | tosiege 1.4 | +6 h |  |
| storm | tosiege 1.4 | +6 h |  (film of 10) |

### `f3_enlist` War for one who rules nothing: the serjeant, the drum, the sally by night (docs/cloud/u/ENLIST.md); sellswords and the muster

Start: `seed=7 exp=war quit_s=290`

| picture | where | hour | what it has to show |
|---|---|---|---|
| serjeant | at 47 22 51 25.5 | 15 | the serjeant, the banner, the prompt |
| serjeant_card | use 51 25.5 serjeant / recruit | 15 | banners that take men, each with its war in a line |
| terms | use 51 25.5 serjeant / recruit | 15 | six facts and four buttons fit |
| signed | use 51 25.5 serjeant / recruit | 15 |  |
| captain_card | use 25 23.5 captain / sellsword | 15 | the sellswords' camp |
| sellswords | at 28 30 25 23 | 15 |  |
| muster_card | use muster_rail hire / swords / muster / war band / levy | 15 | the muster card: wages, owed |
| call | use muster_rail hire / swords / muster / war band / levy | 21 | the call |
| night_battle | use muster_rail hire / swords / muster / war band / levy | 21 | can the two sides be told apart in the dark? |
| night_fight | use muster_rail hire / swords / muster / war band / levy | 21 |  (film of 10) |
| after_battle | use muster_rail hire / swords / muster / war band / levy | 21 |  |

## Trades, home, land and rule

### `g1_home` A homestead built, day by day (docs/cloud/n/reach/home.md); the wedding on the green

Start: `seed=11 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| agent_card | use 9 50 land agent / plot / agent | 10 | the agent's card: a plot, a plan, a price |
| plan_card | use 9 50 land agent / plot / agent | 10 |  |
| plot | at 3 47 15 55 | 10 | the plot bought: stakes, the table clear of them |
| build_1 | at 3 47 15 55 | 9 | the plinth: no float, no sink |
| build_2 | at 3 47 15 55 | +24 h |  |
| build_3 | at 3 47 15 55 | +24 h |  |
| build_done | at 3 47 15 55 | 9 | the finished house faces the road and is of the town's own stuff |
| build_done_back | at 9 62 15 55 | 9 |  |
| home_card | use 9 50 land agent / plot / agent / home / door | 9 |  |
| home_night | at 3 47 15 55 | 21 | the door by night |

### `g2_water` Boats, the ferry, the race, the swim (docs/cloud/n/reach/water.md)

Start: `seed=1 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| ferry | at -55 21 -60 23 | 14 | the ferry's landing by day |
| ferry_card | use -60 23 ferry / cross | 14 |  |
| wade_card | use -55 28.4 wade / boat / hire | 17 | Wade's Boats |
| skiff | at -66 30 -71 30.3 -0.2 | 17 | the skiff off the jetty's head |
| aboard | at -69.1 30.25 -71.3 30.25 -0.3 | 17 |  |
| rowing | at -69.1 30.25 -71.3 30.25 -0.3 | 17 | the rower, side on, with empty hands (film of 6) |
| race | land fishing 1.6 | 17 | pail and basket on the bank |
| cast | land fishing 1.6 | 17 |  |
| ferry_night | at -55 21 -60 23 | 21 | the ferry tied up |

### `g3_property_land` A house bought and furnished, the farm strip, the pens, the quarry, the buyer of produce

Start: `seed=11 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| sale_card | use 29.55 -11.75 for sale / eastgate / buy | 16 | the sale card |
| bought | use 29.55 -11.75 for sale / eastgate / buy | 16 |  |
| furnished_1 | at 24 -11.75 30 -11.75 | 16 | bench and planter against the front wall |
| home_card | use 29.55 -11.75 home / eastgate | 16 |  |
| furnished_2 | at 24 -11.75 30 -11.75 | 19.3 | lamp post lit, a barrel |
| buyer_card | use -4.6 -18.4 produce / buyer | 19.3 | the buyer of produce, his crate and basket |
| strip | land field 3 | 10 | the rented strip: hoe and sack |
| strip_card | land field 3 | 10 |  |
| pen | land pen 3 | 10 | the pen gate |
| pen_card | land pen 3 | 10 |  |
| quarry | land quarry 3 | 10 | the old quarry face: hammer and crate |

### `g4_lordship` A ruler's peace: decrees that show in the town, the court, the stocks

Start: `seed=11 exp=ruler quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| decrees | use -33.5 -24 map table / council / study | 17 | the decrees' page |
| crier | at -12 -28 -16 -33 | 10 | the crier's notice post near the market |
| scaffold | at -36 -42 -42 -48 | 10 | the scaffold at the town's edge |
| court_card | use 13.4 -8.3 court / bench / assize | 10 | the day's cases |
| case_card | use 13.4 -8.3 court / bench / assize | 10 |  |
| stocks | at -8 8 -11.1 12.8 | 10 | the sentenced behind the board: kneeling? |
| wall_done | at -36 -42 -42 -48 | 9 | the wall and tower, finished, in the same place |

## Great quest scenes

### `h1_scenes_a` The great lines' set pieces 1 (docs/cloud/mq/SETPIECES.md): each stood at its stage, its card open, at its own hour

Start: `seed=11 quit_s=290`

| picture | where | hour | what it has to show |
|---|---|---|---|
| past_tie | scene past s1 | 18.5 | PAST the tie at the door: the Flagon's lit door behind, dusk |
| past_tie_card | scene past s1 | 18.5 | its words and choices |
| crown_petition | scene crown petition | 20 | CROWN the petition outside the Flagon |
| guilds_flagon | scene guilds g4 | 21.5 | GUILDS behind the Flagon: lamp and barrels, night |
| guilds_flagon_card | scene guilds g4 | 21.5 |  |
| crown_feast | scene crown feast | 21.5 | CROWN the night of the feast: rebels by the mill, the hall's lights far off |
| guilds_lane | scene guilds g6 | 21.5 | GUILDS the back-lane fight: window light on the blade |
| guilds_lane_card | scene guilds g6 | 21.5 |  |
| war_eve | scene war eve | 21.5 | WAR eve of battle: the captain at the map, fires on two ridges |
| war_eve_card | scene war eve | 21.5 |  |
| crown_last | scene crown last | 23.5 | CROWN the last door: the king alone, one candle |
| below_deep | scene below s8 | 23.5 | BELOW the barrow |
| below_deep_card | scene below s8 | 23.5 |  |
| faith_basket | scene faith f2 | 6 | FAITH the basket at the shrine: grey dawn, a hungry crowd |
| past_bridge | scene past s6 | 6 | PAST on the bridge: morning mist, the hunter's back to the rail |
| past_bridge_card | scene past s6 | 6 |  |

### `h2_scenes_b` The great lines' set pieces 2

Start: `seed=11 quit_s=290`

| picture | where | hour | what it has to show |
|---|---|---|---|
| wild_axe_day | scene wild w9 | 8 | WILD axe day: carts of axes, the woodfolk silent at the green's edge |
| war_deserter | scene war hunted | 8 | WAR the deserter's bridge: the sergeant on the parapet |
| war_deserter_card | scene war hunted | 8 |  |
| past_collector | scene past s2 | 12 | PAST the collector eating an apple on the fountain's rim |
| guilds_noon | scene guilds g12 | 12 | GUILDS noon on the green: the ledger read aloud |
| crown_cage | scene crown cage | 12 | CROWN the hand and the boy: a cage, flat light |
| crown_cage_card | scene crown cage | 12 |  |
| past_names | scene past s7 | 15 | PAST both names: the elder clapping, a slow crowd |
| faith_cart | scene faith f5n | 15 | FAITH the cart on the shrine path |
| war_granary | scene war siege | 18.5 | WAR behind the granary in the siege: bread-days notched on a frame |
| war_granary_card | scene war siege | 18.5 |  |
| faith_granary | scene faith f6 | 18.5 | FAITH the granary door: a crowd with axes |
| faith_granary_card | scene faith f6 | 18.5 |  |
| wild_stones | scene wild w3 | 19 | WILD the stones at dusk: a white stag, three starlings |
| wild_flood | scene wild w6 | 20.5 | WILD the mill flood: knee-deep with a goat |
| below_back | scene below s5 | 20.5 | BELOW the one who came back |

## Roads and wild country

### `i1_wayside` Roads and wayside as they live (docs/cloud/u/TRAFFIC.md, WAYSIDE.md, RUMOURS.md)

Start: `seed=11 quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| flock | at 10 -60 12 -90 | 7 | shepherd and flock on the quarry road |
| highroad | at 135 -10 170 -13 | 10 | the highroad at ten: two or three parties |
| highroad_later | at 135 -10 170 -13 | 10 |  |
| fields | at 92 6 100 24 | 10 | fields worked by the scarecrow corner |
| woodcutters | at -120 28 -150 38 | 10 | charcoal clearing or woodcutters |
| gallows | at 116 36 122 43 | 10 | the gallows crossroads |
| reeds | at -40 30 -62 50 | 10 | the reeds |
| lookout | at -214 -206 -100 -100 0.0 | 10 | from the valley's highest ground |
| fair | at 100 -14 88 -6 | 10 | a fair on day three |
| camp | at 36 70 38 76 | 21.5 | a camp at night: fire and travellers |
| road_camp | at 140 -4 170 -13 | 21.5 | parties camped off the highroad |

### `i2_country` The open country: wild places on the pages between towns, the road out

Start: `seed=11 region=1 quit_s=290`

| picture | where | hour | what it has to show |
|---|---|---|---|
| out_of_town | at 140 -11 170 -13 | 16 |  |
| c0 | country 0 10 | 16 | a country place from the way to it: does its marker read as a thing or as a post |
| c0_card | country 0 2 | 16 |  |
| c1 | country 1 10 | 16 |  |
| c2 | country 2 10 | 16 |  |
| c3 | country 3 10 | 16 |  |
| c4 | country 4 10 | 16 |  |
| c5 | country 5 10 | 16 |  |
| c6 | country 6 10 | 18.5 |  |
| c7 | country 7 10 | 18.5 |  |
| c8 | country 8 10 | 18.5 |  |
| country_map | key open_map | 18.5 |  |

## The second theme

### `j1_prehistoric` The second theme (docs/cloud/t/REACH_THEME.md)

Start: `seed=9 theme=prehistoric knobs=player.needs:light quit_s=285`

| picture | where | hour | what it has to show |
|---|---|---|---|
| wide_first | at 30 10 -40 25 | 15 | the green west at first sight: does it read as one place? |
| hearth_night | at -58 16 -66 24 | 22 | the hearth-ring by night |
| barter_ring | at -17 39 -26 30 | 10 | the barter ring: posts, bone caps, hides; it sits on the ground |
| barter_card | use -26 30 barter / ama | 10 |  |
| lodge | at -36 8 -44 14 | 10 | mammoth-bone lodge |
| pit | at -32 34 -40 40 | 10 | winter pit-dwelling |
| hearth_day | at -58 16 -66 24 | 10 |  |
| stone_card | use 6.5 -22.5 stone / read | 10 | the speaking stone |
| nira_card | use -44 14 nira / clan / lodge | 10 |  |
| journal | key open_journal | 10 |  |
| square | at 0 -9 -6 -22 | 10 |  |

## By the other tools

- **Dungeons by kind** (`dungeon_kind_frames.gd`, region on, seed 1): all 25 kinds, up to three a start: entry, hall, fight, trap, loot, pool, boss, way out.
- **Bosses** (the same tool, `shots=bossface`): each kind's boss from the hero's own lens: wind-ups at full health, then in its later phases.
- **The six hand-made ones**, once their branch is in the tree: `kinds=<id> shots=entry,hall,fight,loot,boss,out rows`; the twenty views that must work are in `db/HANDMADE.md`.
- **Scripts that were there before**, run as they are: solo, caught, siege, plot, roads, places, villains.

## Not photographed by any script

- The pad's own lists (`t/CONTROLS_PAD.md`, `t/REACH_B9.md` 1 to 5 and 8): they need a pad in the hand.
- An old playtest's save on the shelf (`t/REACH_B9.md` 9): needs the fixture unpacked by hand.
- Set pieces that wait for days of the war (`w/reach/war.md` 5 and 7: about 82 days in), and the fair and the hanging unless their day falls so.
- The perks' own effects (`sk/reach/*`): numbers, proved by tests; only the choice card is photographed.
- The twelve new entrance pieces side by side (`db/KINDS.md` 1): `site_entrance_frames.gd`, no window needed.
- What `y/ONWARD.md` asks: on a branch that is not in the tree this list was made on.

316 pictures and films in 29 starts by script, besides the kinds, the bosses and the older scripts.
