# A realm as a whole (cloud CT)

Order of the lead, 30 December 2026: what tells a traveller that he has crossed into another kingdom. Branch `claude/cloud-ct-realm`.
Everything here is read from the Chronicle as it is now. Nothing is made up beside it: the realms have no coin of their own in it, so
none is shown.

## How often there is a border to cross (measured first)

`game/world/realm/here/measure_borders.gd`: the near country of a New Journey (Belorgard and three country towns), 8 seeds a preset, the
Chronicle grown as New Journey grows it. Journeys of 8 whose walked towns belong to more than one realm; each of them has a border on a road.

| Preset | at the opening | 5 years on | 20 years on | with a border at war (opening / 5 / 20) |
| --- | --- | --- | --- | --- |
| The Old Empire (default) | 2 | 2 | 5 | 0 / 0 / 0 |
| The Shattered Provinces | 6 | 6 | 7 | 0 / 0 / 0 |
| Free Cities | 7 | 7 | 7 | 1 / 0 / 0 |
| Dark Age | 5 | 5 | 6 | 0 / 0 / 0 |
| Frontier Colonies | 8 | 8 | 8 | 0 / 1 / 0 |
| Daggerfall Classic | 7 | 5 | 6 | 2 / 1 / 1 |
| all | 35 of 48 | 33 of 48 | 39 of 48 | 3 / 2 / 1 |

So: in the default preset three journeys of four have no border near by at first, everywhere else most have. A war across a walked border
is rare. Therefore what every journey meets (the banner by the roads, the hall's arms, the true ruler in the people's mouths) was built
as well as the border itself.

## The nine signs

| Sign | Existed | Built now | Missing | Whose |
| --- | --- | --- | --- | --- |
| Border post and toll | the post half way between two towns of two realms, its card, the bar down in war (U) | the guard hails, asks the toll of the land behind the bar by its own law, tax, treasury and wars, and says why; pay, talk past him (charm, once a day), go round by the fields; walk past and it is written down with a deed; in war no coin opens the bar | guards who run after him; goods turned out and taken (`"every load is turned out"` is only said) | CT; the search X (law) |
| Arms and colours | arms in the Codex and on memorials; one blue banner for every realm at the hall | the realm's own banner by the roads into each country town, two at each border post, at the hall in Belorgard, and at a seat whose record has places for it; another owner, another banner | the two painted shields on the post's board, the watch's tabards, the siege's banner are still nobody's colours | shields U; clothes people lane; siege N |
| House forms | by people (culture), not by realm: a border inside one people shows none, and that is true to the Chronicle | nothing | - | L, N |
| Roads kept or broken | milestones in the people's style; danger thins the traffic (U) | nothing | a road that shows the treasury: the Chronicle has no upkeep of roads, only `road_danger` of a town and the realm's treasury, and the ground of a journey must not change. If wanted: wheel ruts and fallen stones as props by `road_danger`, never the bed | L (roadside), U |
| Patrols | the watch on patrol on every road (U) | nothing | they do not say or show whose they are | U |
| Law read out | four to six laws a realm, on the notice board; a change cried in the town (U) | over the border one short sentence: the first law that is other there and touches a stranger | - | - |
| Coin and prices | prices by town from the Chronicle; the trade laws move them | nothing (a harder or lighter tax is said at the crossing when no law differs) | a realm's own coin: not in the Chronicle | nobody: not to be invented |
| What people say of their ruler | Belorgard's people only; in the country a notable of the village stood in the ruler's place | country people know their true realm and ruler, and "What do you make of the rulers here?" is on their menu: who rules, the war or a law or whether the crown holds, by the Chronicle | - | - |
| War or peace on the land | camps, siege lines, fresh battlefields, the shut bar (U) | the line over the border says the war; the guard turns away whoever comes from the enemy | villages burnt or emptied are not drawn | N, U |

The old weighted set piece `data/themes/fantasy/lands/pois/border_post.json` is not placed by anything a player plays (only the pictures'
tools read that folder), so no border post stands where no border runs.

## How it works

- `game/world/realm/here/realm_here.gd` (`RealmHere`): `realm_at` gives the land to the nearest town's owner, by road for whoever is within
  30 m of one, and ends it where the border post stands. He is held in the land he was in until the other is 24 m nearer (twelve metres past
  the bar). A crossing is told once; the same border is a border again when he has been 160 m into either land. A town taken under his feet is
  no crossing. The notice is ValleyFirstHour's (`tell`, kind `realm_border`): in the first hour, and when others have just spoken, it waits;
  if he goes back first it is never said.
- `game/world/realm/here/border_desk.gd` (`BorderDesk`): the guard. The place and its body are U's `WarPlaces`; its card is `ValleyPlaces`',
  to which this adds its rows; the sum, the purse and what is owed are `RealmCollectors`' (`toll_quote(slot, realm)`, `border_*`). A deed is
  the bridge's own (Trespass, in the realm's ledger). He sees 26 m, less far when one goes low (`ValleyStealth.share`). Whoever is sworn to
  the realm, or has a letter that makes `RealmCollectors._waiver` answer, is waved through, in war too.
- `game/world/realm/here/realm_arms.gd` (`RealmArms`): where the banners stand and whose. The cloth is `HeraldryGenerator`'s standing banner,
  made on a worker. Nothing that stood before moves.
- `SettlementTalk._true_realm`: at each talk the country's people get `TownWorld.refresh` for their own town; what is only Belorgard's (its
  guilds' quarrel, its serjeant) is taken out. In a village only the first he talks to brings the rulers up unasked (`world.away`).
- Words: `data/themes/fantasy/realm/border_words.json`.
- Saved: the slot's `border` in `realm_collectors` (passed today, asked today, owed by realm). An older save has none and needs none.

## Tests

| Suite | What |
| --- | --- |
| `world/realm/tests/test_realm_here.gd` | the land, holding, crossing, words, the toll by law and tax, owed and paid, saved (pure) |
| `world/realm/tests/test_realm_arms.gd` | where the banners stand on the lands of four seeds, the cloth, the post, the seat (pure) |
| `tests/war/test_realm_crossed.gd` | from New Journey: hail, card, pay, cross, back unpaid, by the fields, war (SETUP), banners, a town taken (SETUP), people |

`test_realm_crossed.gd -- plant=blind`, `free`, `deaf`, `council`, `blue` must each fail (RC3, RC1, RC2, RC6, RC5).

## For the PC to photograph

New Journey, The Shattered Provinces, seed 3, a newcomer in the largest town. By day, 10:00 to 15:00, clear weather.

1. The hall in Belorgard from its door, 6 m off: the banner beside the door shows arms (green, a white anvil), it clears the eaves and the door.
2. The west side of the country, the road to the village Halorholt: the border post lies at (-369, 249), measured. Come down the road from Belorgard's side (north, from about (-385, 74)) and stop
   16 m before the bar: the guard's words on the screen, two banners across the road from the hut, the nearer (green, white anvil: your own land's) with its back to you, the further (blue and green, gold crescent) facing you.
3. E at the hut: the card with the toll, its reasons and the three ways. Do the lines fit without scrolling at 16:9?
4. Walk 15 m past the bar: the line that says whose land it is. Is it too long for one notice at 1080p?
5. The way into each of the three villages: the banner by the road, 10 to 80 m before the first house. Does its foot stand in the ground on a slope? Is any in a
   tree or a hedge? (Trees were not asked: see below.)
6. The seat of a small realm in a village (cloud CT's seats): do the banners at its gate stand clear of its wall?
7. A closer look at one cloth, from 3 m, in sun and at dusk: is it readable, is it too clean beside the village?

## Not done, and what may be wrong

- No picture has been judged on a GPU.
- The toll is small: 3 to 6 copper in the worlds measured. It is the bridge's own knob (`politics.toll_base_cp`); it was not raised.
- Of the owner's list, roads kept or broken, whose the patrols are and house forms by realm were not built (the table says why).
- The banners ask for roads, water, houses, stones and wild places, not for single trees: one may stand in a bush.
- A banner has no body: he walks through it.
- The post is planned once a day (U): after a conquest the banners change within seconds, the post the next morning.
- Off the roads the land ends half way as the crow flies, by the road where the bar is; between the two the line can lie some metres apart.
