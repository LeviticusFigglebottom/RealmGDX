# The places war makes in the open country (cloud U)

Order of the lead, 24 December 2026. Branch `claude/cloud-u-country`. The country has 88 kinds of place that lie where they lie; these four come
and go with what the Chronicle's realms and hosts do. **No place without its cause**, and none is staged.

| Place | Where | While | His card |
| --- | --- | --- | --- |
| `border_post` | on the road, half way between two neighbouring towns of different realms | always; at war the bar is down and the guard doubled | whose land this is and how the two stand; who came through |
| `war_camp` | beside the road out of the town at which a host lies | as long as the host lies there | whose host, how many, from where, where to; carry wood and water for the cooks (6 copper); what the scouts saw |
| `siege_lines` | before the gate of a besieged town, the bank toward the walls | as long as the Chronicle says besieged | whose men, how many, how long; dig for a day (8 copper and a scratch); what lies round about |
| `battlefield` | where two hosts met, as far from the town as the Chronicle has it | 60 days | the kind's own card: the dead, both sides, bury, drive looters off, search |

At most eight at once, 60 m apart, never on Belorgard's own page (the walked siege and the valley's war have that), never where one of the
country's own places stands.

## How it is made
- `game/world/realm/war_places.gd` (`WarPlaces`, pure): `read` takes what is needed out of the Chronicle, `plan` makes rows of the shape of
  `WildCountry`'s. `ValleyPlaces.ensure_plan` adds them once a day, so prompt, card, finding, rumours and the map work as for any other place.
- Cards: `data/surfacing/war_places.json`, joined as the nature acts are (`WildPlaces.whole`). `{lore_text}` is the row's own story.
- Bodies: `game/world/pois/bodies/u/*.gd`, `data/surfacing/bodies/u.json`, on Y's contract (`docs/cloud/y/BODIES.md`). They are laid by a `ground` row,
  since they must face their road or turn their back to the walls. The battlefield is DG's body.
- Roads and hosts: `RoadRoutes` (`docs/cloud/u/TRAFFIC.md`, "Between the towns").

## Tests
`game/tests/war/test_war_places.gd` (pure, planted faults), `game/tests/wild/test_place_bodies.gd -- lane=u`, `test_place_bodies_walk.gd -- lane=u`.

## Not done
- To fight in the lines of another town than his own (ValleySiege is the home town's).
- A host on the march has no camp of its own by day: it is met on the road, and at night RoadLife lays it beside the road.
- No picture has been judged on a GPU.
