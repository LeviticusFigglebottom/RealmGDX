# A day at home, and the same day in a town elsewhere (N, 1 January 2027)

Order: the owner, 1 January: what is good must reach every town, by kinds, never by a place's name. Branch `claude/cloud-n-drill`, on `claude/prod-worldgen-five`.

## 1. What a town elsewhere lacks, the worst first (read in the code, not seen on a card)
| No. | At home | In a town elsewhere | Whose | State |
| --- | --- | --- | --- | --- |
| 1 | the smith strikes at his anvil, the baker and the clerk have their things in hand (42 kinds of doing) | **everybody at work stood before their door with empty, idle hands, in all 40 and more kinds of house** | N | **done on this branch** |
| 2 | Ser Aldric and his recruits in the yard | the yard was empty | N | **done on this branch** |
| 3 | on their bench by the well, before their doors, at a quarrel, at cards | a bench on the square is used by whoever's lot falls on it; nobody sits before his door, nobody quarrels | N | open |
| 4 | the watch goes two loops with lanterns; the change of the watch is said | the night watch went its round without a light and its hands hung | N | **done:** of each two one has the lantern, one the spear. The change of the watch is not said |
| 5 | children play about the well and the green | a town's children stood like the grown | N | **done:** they run to and fro beside their places |
| 6 | people say a line of their own in passing | silent until spoken to. AU has the order that there is to be less, not more: asked, not done | AU, N | open |
| 7 | a cart is loaded, a mule hitched at the granary | nobody loads anything at warehouse, mill or quay. Sacks are in the hands now (1); nothing is carried from place to place | N, W | open |
| 8 | an evening at the Flagon, the bell, the market, the feast | there: TownEvening, TownCity, TownRhythm | | level |

## 2. The drill
- **Who:** the barracks' hands but the one who keeps its door, then the second half of the watch's roll, who until now had nothing to do but under a curfew. Two at least; five in a town, eight in a city, nine at most. The first leads, the rest stand in a line before him or at the three straw men; one or two who live near look on from outside the rail.
- **When:** three hours of the morning, in summer an hour sooner, in winter an hour later; some peoples have hours of their own (`by_people`). Not at night, on a day of rest or a feast, in a siege, a plague or a fire, nor under a curfew for trouble. In rain yes, in a cloudburst no.
- **Where:** the record's `yard` (WORLDGEN, 19b49d40fc): every place with a watch has one. A place without one: nobody.
- **In time:** the second half of the watch's roll is chosen among those who live nearest to the yard, and who lives far sets out the sooner.
- **The lesson:** who leads can be asked to teach, as the house of the yard's school can: one school, one tally of lessons.
- Numbers: `data/world/city_day.json`, `drill` and `hands`. Rules: `game/world/settlement/drill_yard.gd`, `CityDay.hands_at`.
