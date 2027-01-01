# The lords' halls in new journeys

**30 December 2026.** Journeys of country number 3 on (`LordHalls.FROM`; `NEW_JOURNEYS` is still 2). No place of an older journey changes by a voxel
(`test_db_lord_halls` LH3, `test_site_kept`, `test_country_kept`). Built and tested headless; **nobody has seen these halls**.

| What | How | Held by |
|---|---|---|
| Every lord has air for his body on 95 of a hundred of his floor: he stands, walks, reels, falls, shows what he shows | `geometry.lord_fit` in `site_rules.json` (height by kind, width); the builder keeps it however the rock swells | `test_lord_rooms` 1185, `test_lord_roofs` 588, LH8 |
| One place of every such journey is the pillar troll's, near a village, with his four pillars | `LordHalls.choose`, `LordPieces.square` | LH1 to LH7 |
| One is the great dragon's, tier 3 to 5, some 700 m from a village that speaks of her; her roost, her three stones, her own body | `LordHalls._choose_hers`, `_roost` | LH9, `test_db_lord_roost`, `test_dungeon_roost` |
| The land about her mouth shows it: burnt trees, bones of the herd, a fence given up, within 90 m, seen from 260 m | `SiteMouthSigns.land`, `mouth_signs.json` `land`, `tools/ai_props/aip_lair.py` | `test_db_mouths` MO10 |
| Who lives in water has some: serpent and flood a lake, the naga a pool | `lord_fit.wants` | LH10 |
| The hierophant sees his altar from the whole floor he is fought on | `lord_fit.wants`, `SiteDressingRooms.his_altar` | LH11 |

Not begun: the queen's quays in new worlds (asked of the lead); living trees and cattle about the roost (NATURE).

## To be photographed on the PC
1. A new journey (country 3): the way from the nearest village to the dragon's mouth by day, from 200 m, 60 m and 10 m.
2. Her roost from the way in, and from the middle upwards; her shadow before she lands.
3. The hierophant's hall from its door: the altar straight ahead between two lights.
4. The troll: a pillar breaks (the stone on him, the dust), then the other stones, one after another; a boss's room where stones fall and one where the
   ground burns (`BossSigns`): is the spot seen at once, in the dark as well?
