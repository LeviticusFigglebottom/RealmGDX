# Cloud Y: what is wrong in a town, found on coming into it (ledger G128)

Branch `claude/cloud-y-enter`. Linux headless; NOT GPU-verified. Only with the wide country on (`REALM_REGION=1`).

Until now a Situation was opened by the density director's own clock, in the five towns it had read when the journey began. What a
traveller found on entering another town did not depend on his coming, and what the director opened need not be true there.

## What a player meets

1. **He comes in**, on foot, in the saddle or set down by a trip. If the Chronicle has the town besieged, sick, burnt, hungry, at war
   or restless, one Situation of that is opened there. A calm town opens nothing.
2. **Somebody calls to him** in the street, one line ("Did you see the board? Torn down again.").
3. **Whoever he first talks to there** says what it is, and which keeper can tell more. The journal has it, the map a pin.
4. **That keeper's card** has the town's matter (lane CT, `TOWNS.md` 7): two sides, the next day a choice that costs coin or
   hours, the day after how it came out. Prices, shelves and friendships in the town follow from it for six days.
5. **Afterwards** the Situation is closed: resolved when it went well, settled without him or badly otherwise. The notice board says
   so, and the town's people speak of it.

## The rules

| What | Bound |
| --- | --- |
| How many | one opening at an entering, one open for a player at a time |
| How often | a town that opened one is left alone for 12 days; besides, the director's own caps and cooldowns hold |
| Which | the first of siege, plague, fire, famine, war, unrest that the town has **and** its people have a matter about |
| Off | `quests.director_strength` "off", or `quests.density` 0 |
| Truth | a town the director knows only by an entering is never drawn by its clock (`by_entry`): nothing is invented there |
| Edge | in at 14 m past the outermost house, out at 45 m, so nobody enters twice on the edge |

Nothing is drawn: which crisis, kind and words follow from the Chronicle, the town and the day.

## Where it is

`data/surfacing/entering.json` (rows, words, numbers); `game/world/wild/entering/place_troubles.gd` (the provider "entering" and the
rules), `entering_log.gd` (what a slot's save keeps). Outside lane Y's ground: `density_director.gd` `know_settlement` and one line in
`_pick_settlement_for_spawn`; `settlement_talk.gd` `_trouble`, one line where a talk opens.

A lair near by or a caravan that never came opens nothing yet: no town has a matter about them, and a trouble without an act would
be words only. A row in `entering.json` and a matter in CT's `matters.json` is all it needs.

## For the PC to photograph

Shattered Provinces, seed 5, country on: the first street of the restless town at noon, somebody calling out; the talk that follows.
