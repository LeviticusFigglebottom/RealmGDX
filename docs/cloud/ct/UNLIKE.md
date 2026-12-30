# What makes this place unlike the last one of its size (cloud CT, 30 December)

The lead's order: "A table per size: what makes THIS place unlike the last one of its size (niche, form, landmark, one custom, one person, one
sight). No two alike in one country." And the table CT owes: the names of quarters (section 6).

## 1. The six things, and where each comes from
`PlaceCharacter` (`game/world/townlife/place_character.gd`, pure) invents no place, person or thing. It reads what stands there, settles the
repeats, and makes one sentence of it. Words: `data/themes/fantasy/towns/characters.json`.

| Slot | Read from | How a repeat is settled |
| --- | --- | --- |
| Niche | `TownNiches` on the place's record (what it lives by) | never changed; see form |
| Form | a village's shape (`village_shapes.json`), else the net its streets were drawn in, else the older pattern | two of one size with the same niche and form: the later is told with something that stands in its middle and not in the other's (a wall, rune stones, a fountain, a fold) |
| Landmark | the pride on its square (`TownPride`) | already none twice in a country |
| Custom | seven new small ones (section 3), kept by the place's own people | none twice in a country |
| Person | a keeper who lives there, with the quirk `HamletPeople` gives them in talk | no two of a country are told by the same quirk |
| Sight | the nearest place of the country within 2.6 km (`ValleyPlaces`) | no kind twice in a country; not the farmstead, the camps, dens and robbers |

`TownIdentity`, `TownPride` and `TownNiches` are untouched and still decide what is theirs. No house, road, person or place moves.

## 2. Measured
Tool: `game/world/townlife/tools/unlike_table.gd` (`raw=1` for "before", `keep=DIR` lays each country once). The near country a player gets
who begins in the menu. Measured: 24 countries, 76 places (six presets, seeds 1 to 4): 8 hamlets, 38 villages, 23 towns, 7 cities. The checker
also went over seeds 5 to 8 of the first four presets, laid by an earlier state of the tool: none alike there either.

"Before" for custom, person and sight means: what each place would name if it asked nobody. The game itself said none of the three, so to the
player every country place was without them: 76 of 76.

Pairs of places in one country that are alike (84 pairs; of one size 32: 1 of hamlets, 19 of villages, 11 of towns, 1 of cities):

| Slot | Any two, before | after | Villages, before | after | Towns, before | after | Hamlets and cities, before | after | Places without, before | after |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Niche | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Form alone | 12 | 12 | 0 | 0 | 10 of 11 | 10 of 11 | 1 (hamlets) | 1 | 0 | 0 |
| Niche and form together | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Landmark | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Custom | 16 | 0 | 4 | 0 | 3 | 0 | 0 | 0 | 76 in the game | 0 |
| Person's trait | 6 | 0 | 1 | 0 | 2 | 0 | 0 | 0 | 76 in the game | 0 |
| Sight | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 76 in the game | 0 |

**What the table shows plainly:** the towns of one country look alike in plan. 20 of 23 are strung out along a road, and 10 of 11 pairs of
towns have one form. Their niche tells them apart, not their shape. That is laid by worldgen (one street net to a people); it is not cured
here, only said. The rule "niche and form together" never had to call on a square's middle in these 76 places.

The measuring tool lays the country as the game does. Of four places compared with the running game one sight differed (Corarmere: the game
says the witch's hut, the tool the boots that stayed). The three places of the default start agree in all six.

## 3. The customs
Each lasts two hours, by daylight (people need up to half an hour for the way through a town). Up to eight neighbours who keep no shop and
live within 90 m come and stand there, children too. The key joins them, once a day. What it gives is small: a little name, a little friendship with the house that keeps the pride, or
a bite to eat. No coin is earned.

| Hour | Custom | Where | The deed |
| --- | --- | --- | --- |
| 7 | the neighbours count each other | at the well (only where one stands) | say the next number |
| 9 | they sweep together, and nobody speaks of money | the middle | take a broom, half an hour |
| 10 | each brings one thing and carries another home | bench, stall or board | a copper for a warm bun |
| 12 | they stand still for whoever is on the road | a half ring in the middle | stand with them |
| 13 | they eat out of doors, each from another's bowl | bench, tree or well | eat |
| 14 | the old ones tell lies, the best is kept a year | bench, tree or board | tell one; four in ten are kept |
| 15 | whoever has quarrelled shakes hands | the middle | shake a hand |

Not held in siege, plague or fire (sweeping, lies and hands not in unrest either, the meal not in famine). A little rain breaks up none, hard
weather does. A matter that calls somebody, or a word given to the player, goes first (`SettlementCrowd.keep_customs` lies behind `call_out`
and `ask_out`); who is on the road, at market or dead is not there. After taking part the well, bench or board answers the key first again.

## 4. Where the player meets it
- **The board** of a country square: one sentence under its first line. Many squares have no board; there only the keepers say it.
- **"Ask about ..."** at any keeper's: the same sentence, in place of the old first line (known for this, and for that). Nothing was added to
  the length of the page but the sentence's own second half.
- **The custom itself**, seen and joined at its hour. Nothing is announced: no toast, no journal line, no mark.
- Kept in the save (`town_life`, part `character`): custom, person and sight stay while they are there; what is gone is chosen anew, and nobody
  else's turns with it. A journey begun before this has its places given on the first look, by its seed.

## 5. The table per size
What may tell a place of each size, and what every one of them has (checked: `test_place_character`).

| Size | Niche | Form | Landmark | Custom | Person | Sight | Seen |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Hamlet** (7 to 13 houses, 3 to 5 keepers) | one of the sixteen, seldom market | the net its lanes were drawn in: along its road, scattered, grown together | pride on its yard | all but the well's where it has no well | one of its few keepers | nearest place of the country | the people at their hour are most of whom one meets |
| **Village** (some 20 to 35) | the same | nine shapes: green, street, ring, steps, quay, under a keep, green by the water, street with a keep, huddled | pride on its square | all | a keeper | the same | shape from the road |
| **Town** (some 45 to 90) | market and crafts more often | net, and its wall | pride; often clock, wall, bell | all | a keeper of some twenty to thirty | the same | wall |
| **City** (from some 110) | wood, fishing, market, orchard in what was measured | net, and its wall | pride | all | a keeper of forty and more | the same | wall; its quarters have names (6) |
| **Seat of a realm** | as a city; the near country of a new journey holds none as a class of its own today | as a city | the castle comes with worldgen's number 5; the pride until then | all | a keeper | the same | castle, garrison, foreign, noble and games quarters have their names ready |

## 6. The names of quarters
`data/themes/fantasy/lands/quarter_names.json` (CT keeps it, MQ goes over the words; `data/themes/prehistoric/lands/` has its own), read by
`QuarterNames` alone (`game/world/settlement/quarter_names.gd`; no branch had one).

- `QuarterNames.of(rec, quarter)`: "The Market", "Thorne Row". For the map and the plate.
- `QuarterNames.at(rec, quarter)`: "in the Market", "under the wall", "at Mill End". For speech and goal lines; nobody joins a preposition to a name.
- `quarter` is the entry of `rec["quarters"]` or its id. `of_building(rec, building)` gives both strings for where a house stands.
- `QuarterNames.outlying(village, kind, names already given)`: "Draunbrook Mill". Worldgen's own lists, word for word, so nothing said today is lost.
- A third argument is the country's seed. Without it, it is the seed of the country being walked, which `SettlementCrowd.setup` tells it.
  Whoever asks before the crowd stands (a map drawn while loading) passes `design.seed_val`.

Rules: names of at most 18 letters; never one twice in a place; the same on every load. "{clan} Row" bears the family of the first house of
that quarter in the plan's order whose family no other quarter took, by plan and seed without notables, and a burnt house counts as it was laid.
Homes and the poor go by what they lie at: `by` on the quarter (river, mill, wall, gate, hill, wood, field, bridge, road, green, outside; a word
or a list), else worldgen's `lies`. A place that is one quarter, and an outlying hamlet, go by the place's own name.

**Asked of others:** WORLDGEN: put `by` on a town's quarters (wall, gate and bridge cannot be read out of `lies`), and call `outlying` in
`Quarter.name_it`. INTERFACE: the map, the plate and the boards do not ask for the names yet; no country a player gets has more than one quarter
in a place today. MQ: go over the words.

## 7. Proof
| What | Suite | Result |
| --- | --- | --- |
| None alike, none without, everything said is there, kept, plan untouched | `test_place_character` (in CI: each preset, one seed; by hand with `seeds=` and `keep=`) | 19 places of 6 countries laid on the joined head, and 76 of 24 kept from just before it. Planted: nobody asked what is taken; places without a custom; people asked nobody where they live; no record |
| By the player's keys from New Journey, seed 1: Draunbrook, Ithenholt, Fenothas | `test_town_unlike_journey` (`only=a`, `b`, `c`) | 8 of 8 each: board or keeper says it, nothing to join before the hour, four stand there at it, joined, paid, done for the day, the person's quirk in the game's own talk, the sight's direction, F5 and F9, held again the next day. Planted: nobody comes; no record |
| A hamlet: Frontier Colonies, seed 1, Corarmere | the same, `preset=frontier_colonies only=a` | 8 of 8, before the last change (children come too) and before the join with the seats |
| Names of quarters | `test_quarter_names` | all; 240 made-up places, two themes, planted faults |
| The tables | `town_lint` U01 to U08, V01 to V04 | clean, 23 planted faults |
| Prides unhurt | `test_town_pride` | all; and `test_town_pride_journey` by keys, seed 1, 17 of 17 |

Red before this work and left: `test_n_village_day` VD3 and VD4, the same two lines word for word on the base 2bf9daad44; not run again after the join with the seats.

## 8. For the PC's camera
New Journey, first preset, seed 1, the near country as it stands. Nobody has seen any of this drawn.
Coordinates are the middle of the place (x, z). Come half an hour after the hour, so that they stand together.

| Where | Hour | Do | To be seen |
| --- | --- | --- | --- |
| Draunbrook (280, -520), fishing village round a long green | 07:40 | walk to the well on the green, then `[@interact]` "Be counted" | four or more people in a loose ring, facing the well; the card "The counting"; after it nobody offers it again and the well gives water |
| Ithenholt (140, 560), bridge village up a slope | 13:45 | the well on the square, "Eat with them" | the ring at the well, on a slope: does anybody stand in a wall or in the air? |
| Ithenholt | 11:00 | read the board | the one sentence under the first line: does it fit without a scroll bar, at the largest text size too? |
| Fenothas (-540, 240), woodcutters' city | 10:50 | the stalls of the square, "Look at what they've brought" | that the gathering can be told from the ordinary crowd at the stalls |
| Any keeper, "Ask about ..." | open hours | read the page | the sentence stands first, once |
| Frontier Colonies, seed 1: Corarmere, orchard hamlet | 13:45 | the well, "Eat with them" | whether four people look like a custom or like chance in so small a place |

Open for the eye: nobody holds a bowl, a broom or a jug at any custom. They stand and look at the middle (at noon with bowed heads). If that reads
as nothing, hand props are the next step, and DG's.
