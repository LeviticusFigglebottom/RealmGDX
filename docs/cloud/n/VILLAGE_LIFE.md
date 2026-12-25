# The villages by the hour (N, 25 December 2026)

Order: lead, 24 December 20:10 ET ("a village must feel different from the city, not like a small copy"). Branch `claude/cloud-n-keepers`. For every place of tier farmstead, hamlet or village, by its record; no name, no fixed coordinate. Rules `game/world/settlement/village_day.gd`, numbers `data/world/village_day.json`.

## The day
1. **06:00 to 08:00** One of each household is at the well.
2. **06:00 or 07:00 to 12:00** The fields: by the season, about two thirds of those who work the land in summer, nearly all at harvest (the old too), hardly any in winter. Each has his own strip and a hoe or a scythe. Whoever fetches the water keeps the house, so that a door has somebody behind it.
3. **10:00 to 12:00** The old on the green.
4. **12:00** Everybody eats at home.
5. **13:00 to 18:00** The fields again; **14:00 to 17:00** the children on the green.
6. **17:00** The well once more.
7. **18:00 to 21:00** The one tavern; an open fire on the green has a few by it until ten.
8. **22:00 to 05:00** Nobody is abroad but the last table on its way home at eleven, and in a village (no smaller place) one man with a lantern: from nine to two he goes from door to door, the inn's first, a door an hour, and sleeps into the morning (`claude/cloud-n-lantern`). No bell, no crier.

## What makes it no small city
| | City (`CityDay`) | Village (`VillageDay`) |
|---|---|---|
| Work | the hours of the house, by its kind | the season and the light |
| The square | market days, visitors, a crier | the well, the children, one or two stalls |
| Night | a watch from gate to gate | nobody |
| Feast | half the town | nearly the whole place, no field worked after noon |
| Sorrow | none | when the Chronicle has somebody of the place die, they stand together at ten before the holy house or on the green; no field before noon; half to the tavern after |

## For others
`SettlementCrowd.of_world(world).everybody(settlement_id, hour)` and `.whereabouts(settlement_id, who, hour)` say who is where and what he does, in a village and in a city. MQ's `bidden` calls somebody away from his day.

## Stalls, everywhere
A stall is laid out and lit while its own keeper stands behind it (8 to 17), else a cloth lies over the board (`SettlementStall`). At most 14 of the 28 people drawn are kept free for keepers.

## Not done
A mill or a smithy keeps one span of hours in every village. No carts to the fields, no beasts driven out. The PC has not looked: people with tools in the fields, the covered stall at dusk.
