# REACH: what of the game reaches a player who does not begin in Belorgard

Z, 1 January, fourth edition (12:57 UTC). Head 66d7fd8655, New Journey with the country on. **The work list for "home anywhere"; WORLDGEN's five steps (`HOME_ANYWHERE.md`) are the way there.** Worst first.

**How a row is known:** **P** played by the page's buttons, feet and keys; **R** read in the code, with the calls that lead there, not seen in play; **r** inferred from part of the code. So far a village (Fenarbrook) and a town (Evorias, 233 people), both of seed 5, are played from evening to noon of the next day; a town and a village in more worlds and an existing life are being played now, and their rows come in here. The column "home" is Belorgard and is taken from the suites of the head.
Marks: **works**, **poorer**, **silent** (it is not there), **wrong** (it says or does something false).

## The three causes behind most rows
1. **Nothing keeps where the journey's home is.** `start.place` moves the body and no more; `session_config.settlement_id` stays Belorgard's, and `AwayTown.home_of()` answers Belorgard (`world/wild/villages/away_town.gd` 37). WORLDGEN's step 2 (`HomePlace.of`) is the cure.
2. **`AwayTown.is_away()` is always false when the country is on** (same file, 47). Every guard written with it is dead in today's game: whoever relies on it, look again.
3. **The town he stands in IS followed** (`ValleyEconomyBinding.follow_place`). Systems that take the name from there and the places or people from Belorgard say the right name of the wrong thing. Most of the "wrong" rows are this mixture.

## Wrong: a player meets a falsehood, or stands in the wrong place
| system | home | other town | village | existing life there | what happens, and the file that ties it | owner | known |
|---|---|---|---|---|---|---|---|
| **arriving** | works | wrong | wrong | wrong | every journey stood before the Flagon, whatever was chosen: `valley_arrival.gd` `_stand()`. **Cured on `cloud-z-p4-reach`** | Z | P |
| **an existing life in another place** | works | wrong | wrong | wrong | the page lists **Belorgard's** people under the other town's name: `main_menu.gd` 2946, 2998 give `sel_sid`, which stays the hub's. His duty, his shop (`town_own.gd` 700, `towns()[0]`) and his master are then in Belorgard, and he is missed there. Seen on the page: Evorias pressed, twelve lives offered, the same as for Belorgard. **First help on `cloud-z-p4-reach`:** for another place the page shows no lives and says where they are to be had | WORLDGEN, X | P (page), R |
| **a taken life's goal** | works | wrong | (not played) | wrong | Njal of Fenunwyn, "noble of Belorgard" by the page's own words, begun in Evorias: **the goal line is empty**, the first evening, the next morning and at the next noon; he sleeps in a let room though he is a lord; the journal says "Your mare Bramble is stabled with Maud Harrow" (`first_hour.gd` `goal`). On `cloud-z-p4-reach` the page no longer offers it | QUESTS, X | P |
| **the first line and the goal** | works | wrong | wrong | escapes it | "Find a bed for the night at the Sunken Flagon" the whole evening and the next morning, with pin and compass; a night in his own inn does not end it. While it runs it **holds back** the town's errands, its goal lines, stories and news for two days: `valley_orientation.gd` `_apply_journey_road`, `_should_offer`; `one_voice.gd` 30; `valley_hamlets.gd` 344. **First help on `cloud-z-p4-reach`:** the line waits for him in Belorgard, as in the open world | QUESTS (step 3) | P |
| **the first card** | works | wrong | wrong | poorer | "This is Belorgard ..."; open world and war speak of the market cross, the yard and Maud Harrow's mare (`orientation.json` `offer_ways`, `horse`). First help in the same branch: a card with the town's own name | QUESTS | P (guided), R |
| **marching with the host** | works | wrong | wrong | wrong | "You fall in with the levy at the edge of the town", and he stands at Belorgard's board: `valley_muster_field.gd` 16, 83; `valley_war_campaign.gd` 901 sets the body without the world's own teleport, so the ground may not be there | W | R |
| **the council's chamber** | works | wrong | (no hall) | wrong | he goes down in his own town's hall and comes up at a door in Belorgard: `council_hall.gd` 89 `step` | W | R |
| **his past and his kin** | works | wrong | wrong | wrong | the ties of the maker are always people of Belorgard "here" (`journey_start.gd` 191); a caller comes only within 110 m of the map's middle (`town_kin.gd` 293) and after three days has "gone home" offended | PEOPLE | R |
| **the heir after his death** | works | wrong | wrong | wrong | stands up at the Flagon's door: `valley_family.gd` 1245 | N | R |
| **the levy's news** | works | wrong | wrong | wrong | the town's name with the names of Belorgard's people: `realm_watch.gd` 524 to 606 | W | R |
| **the page "Where you begin"** | works | wrong in part | wrong in part | wrong | "You come in by its road at dusk": it is three in the afternoon (Belorgard's line too; **both said right on `cloud-z-p4-reach`**). Once another place is pressed, the page's own lines name it rightly (P); the guided way's "You come to Belorgard on foot" (`experiences.json`); realm and ruler beside the place are the hub's realm (`main_menu.gd` 2894) | INTERFACE, WORLDGEN | P, R |
| **the near map** | works | wrong in part | wrong in part | wrong in part | only Belorgard is marked as a town and only its houses are drawn: `known_land_page.gd` 160 | INTERFACE | R |
| **war's first goal** | works | wrong | wrong | poorer | "signs men on by the training yard": the serjeant is Belorgard's (`first_hour.gd` `war_goal`) | QUESTS, W | R |
| **the way to the realm's hall** | works | wrong | wrong | wrong | "under the banner by the square"; the banner hangs in Belorgard alone: `rank_privileges.json` 119 | W | R |
| **a neglected horse** | works | wrong | wrong | wrong | walks "home to Harrow's Stable", and shoes are had there: `mounts.json` `keep.words` | N | R |
| **the night's thief** | works | silent | silent | silent | Belorgard's sleepers are sent toward another town's fence, unseen, and the night's affair is spent: `valley_night_life.gd` 508, 612 | N | R |

## Silent: it is only in Belorgard
| system | what there is instead | the file that ties it | owner |
|---|---|---|---|
| **paid work on the board** | a board stands in the square and tells of market, law, feast, crisis and empty houses; it has **no work** | `valley_deeds_presenter.gd` 284, `valley_quest_board.gd` 54, `town_board.gd` | MQ, QUESTS |
| **friends who come along** | none found | `valley_companion_life.gd` 237; the country's talk never asks | PEOPLE, X |
| **courting, a wedding, children** | talk offers courting from the second talk on (`settlement_talk.gd` 265); wedding and home not found. To be played | `valley_family.gd` | N, PEOPLE |
| **sellswords** | none | the camp is Belorgard's yard: `valley_sellswords.gd` 86 | W |
| **quarrels in the street, runners, signs by the road** | the town's own matter in three beats, and the village's | `valley_matters.gd` 607, 921; `valley_onward.gd` 92 | QUESTS |
| **fairs, visiting traders, elections** | feast days, market days and bells of its own | `town_fair.gd` 200, `town_visitors.gd` 76, `town_election.gd` 149 | N |
| **caravans to guard or to rob on foot** | pedlars and carters to talk to; guarding as an event of a journey | `valley_caravan_parties.gd` | W |
| **picking a pocket, a strongbox** | theft from stalls and houses works | `valley_thief_life.gd` 78 | X |
| **realm's hall and guilds in a village** | only from a town upward; the village has no way to ask | `tier_min` in `towns/kinds` | W, GUILDS' owner |
| **"Ask about the ways down"** | the people tell of the nearest dungeon at the first talk; no goal leads there | `valley_ways_down.gd` 561 | DB |

## Poorer
| system | other town | village | why | owner |
|---|---|---|---|---|
| **a horse** | 3 on market day | 2 on market day, none in a hamlet | the livery sells oats and shoes and no horse (P); all other days there is none to be had, and no loan (`town_horses.gd`) | N |
| **teachers** | up to 7, in a city 12 | 1 or 2, perhaps none for weapons | `schools.json` | SK |
| **work** | rows on the houses' cards, orders of the neighbours, the town's matter | the same, the village's matter (P) | no board, and the goal line is taken by the first line | MQ |
| **a dungeon** | the nearest is told of | the same | no goal, no list | DB |
| **the town's trouble** | prices, hours, fire, people | the same | his mood falls on Belorgard's people: `valley_deeds.gd` 431 | W |
| **the ferry** | one far town only | | `valley_road_travel.gd` 1738 | W |
| **the siege** | works: banner, lines, prices | works | bunting and stalls are changed in Belorgard meanwhile: `valley_siege_look.gd` 195 | W |

## Works, and was played (P)
**Fenarbrook, a village, and Evorias, a town:** bed at dusk and waking at seven, meals, smith with forge and lessons, healer or hospital, temple, tower, tavern and its games, stable, hall; in the village quay, quarry, mill, brewery and a lord's house, in the town gaol and courthouse; buying, leasing or robbing each; people about, each with troubles of their own; the village's matter as the morning's goal; save and load to the same spot.
**Evorias, the next noon:** a supper for 15 coppers; the inn tells what the town is known for, what it lacks, whose granary is barred and that it is market day; the temple teaches; the hall's notices speak of Evorias; the watch looks him up in its roll by the keeper's own name. **Caught with the smith's tools** he is put out, no longer served, and has a bounty of 22 in that realm. **The nearest dungeon**, Evorias Grange, lies 288 m off; the mouth says how hard and how long it is; down, and up again at the same mouth.
**No card of a house, no shelf and no person said a word of Belorgard's inn or people.** All the while the goal read "Find a bed for the night at the Sunken Flagon."
**Fenarbrook once more, with the first help in (the line waits in Belorgard):** the first goal is "Fenarbrook has work for willing hands, at The Green Jar: Gather simples for the apothecary"; in the morning "ask Agith about the stone, after eight"; that matter stands in the journal and on the map, and the goal tells him the way home when he is out at the dungeon. Nothing on his screen speaks of the Flagon any more. So **behind the first line the villages' own day was there already; it was only held back.** What is left of Belorgard: the map says "Fenarbrook. 610 paces east of Belorgard" (INTERFACE: for him the other way round), his sword is "made by Sigrid Coal-Browed of Belorgard", and a caravan's news.

**By reading (R):** curfew, judge, cell and fence; houses to buy; crafts; rumours; prices and caravans as trade; waking after a defeat; the road post.

## The order I would take
1. In the next build: the arrival and the first help for the first line (`cloud-z-p4-reach`), **and the list of lives on the page: another place's own people, or no list there.**
2. `HomePlace.of`, and behind it kin, heir, shop, duty, takeover.
3. Muster field and chamber: they set the player down in the wrong town.
4. Paid work on every town's board; then friends, sellswords, a horse on any day.
