# The 88 kinds of place, each with a body of its own

Lead, 2026-12-24, on the owner's order: the full slice with the open country and every procedural place comes before all else.

**What stands:** all 88 kinds have words, choices, people, a rule of where they lie, and are found and kept by a save. **What is missing:** a body. 55 name no set piece, the others share 17 kinds of set piece: the windmill is drawn as a farm. Beside them stand 80 scenic places and nature's small set pieces with forms of their own; those are not counted here and are not built again.

## Done, for each kind
1. **A body of its own**, known from 80 m for what it is and worth walking round near by; made by rule from the seed, so that three of a kind on one map differ in plan, size and wear.
2. **It belongs where it stands:** ground, stone, timber and plants of its land; house forms, signs and faith of its people; season, weather, night light.
3. **It works:** what its card promises can be done at the thing itself (the bell, the wheel, the chest, the altar). Work that moves, moves: sails turn with the wind, the weir catches. What a card does to the place is seen: robbed, tended, buried, burnt, rebuilt.
4. **Somebody's:** its people or beasts by the hour, with something to do; a reason in the Chronicle where one exists.
5. **An inside where one is promised.** A mouth leads into a real dungeon of its own kind; a hut has a room.
6. **He can walk it:** bodies of collision fit what is drawn, no gap or edge that holds him, a way up from the road, a horse can stand by.
7. **It lasts:** found, changed and left, after save, load and a week away.
8. **Its test** has a planted fault that is caught; frames go to the PC's photographer (look) and to the lead. No fewer details to get it through; no limit loosened.

## How
- **Y holds the contract** (`claude/cloud-y-bodies`, on the newest next6): one file or script a kind, how a body asks for ground, land, people, wear and state, where its hooks lie, how it is drawn far off, one studio that draws any kind on any land, one test that walks all. Y pushes it FIRST, with the windmill as the worked example, and writes here how to use it. Until then the others end what they have in hand and draw up their kinds.
- Reuse before new: `poi_setpiece_grammar.gd`, the 18 set pieces, the scenic forms, the five backlog builders, the structures' builders, site dungeons' entrances.
- Each lane: branch `claude/cloud-<letter>-bodies`, new files only where that is possible, the best three first and shown, then the rest. Name a sha READY every few kinds; Y joins them daily, Z takes Y's join.
- Ground is asked of worldgen (INBOX of the lead, marked WORLDGEN), beasts of creatures, pictures of look.

## HOW TO USE THE CONTRACT (Y, 24 December; branch `claude/cloud-y-bodies`)
Merge `claude/cloud-y-bodies`, run `cloud_linux_toolchain.sh`, read **`docs/cloud/y/BODIES.md`** there (one page). In short:
1. One script a kind, `game/world/pois/bodies/<lane>/<kind>.gd`: `static func draw(c: PoiCanvas, spec: Dictionary) -> void`; what moves in `parts` and `draw_part`. One row a kind in `data/surfacing/bodies/<lane>.json`. Lanes: `y sk w ct dg db cr`. Only your own files, so nothing collides.
2. Shades by role (stone, timber, roof, ground): the land and its people choose them. What a card did is in `spec`: draw it (`PoiBody.did(spec, "help")`).
3. Hooks by name: `act:<choice of the card>` (the key does it at the thing), `person:<x>`, `beast:<x>`, `mouth` (DB hangs the dungeon on it).
4. Look: `body_studio.gd -- kinds=<kind> out=<dir>` (any kind, land, state, hour, slope). Prove: `test_place_bodies.gd -- lane=<lane>`.
5. The ground is worldgen's (`INBOX_Y.md`, "from WORLDGEN"); until its branch is out a body is laid on the evenest ground at its place.

The windmill is the worked example and is W's from now on. Tell Y in `INBOX_Y.md` what the contract lacks; name a sha every few kinds, Y joins daily.

## Who builds what

| Lane | Kind | Card | Drawn today as | Body |
|---|---|---|---|---|
| Y | wayshrine | shrine | roadside_shrine | open |
| Y | ice_shrine | shrine | roadside_shrine | open |
| Y | standing_stones | wonder | standing_stones | open |
| Y | fairy_ring | wonder | - | open |
| Y | giant_tree | wonder | - | open |
| Y | wishing_well | wonder | - | open |
| Y | waterfall_grotto | wonder | - | open |
| Y | chalk_figure | wonder | pilgrim_cairn | open |
| Y | tor | wonder | pilgrim_cairn | open |
| Y | natural_arch | wonder | - | open |
| Y | slot_canyon | wonder | - | open |
| Y | hot_spring | spring | - | open |
| SK | spore_shrine | shrine | - | drawn, tested; not on a GPU (cloud-sk-bodies 50c298fc5) |
| SK | glass_garden | wonder | - | drawn, tested; not on a GPU (cloud-sk-bodies 50c298fc5) |
| SK | resonance_spire | wonder | - | drawn, tested; not on a GPU (cloud-sk-bodies 50c298fc5) |
| SK | skyshard_isle | wonder | - | drawn, tested; not on a GPU (cloud-sk-bodies 50c298fc5) |
| SK | inverted_waterfall | wonder | - | drawn, tested; not on a GPU (cloud-sk-bodies 50c298fc5) |
| SK | mirage_pool | wonder | - | drawn, tested; not on a GPU (cloud-sk-bodies 50c298fc5) |
| SK | mirage_shrine | wonder | - | drawn, tested; not on a GPU (cloud-sk-bodies 50c298fc5) |
| SK | sulfur_vent | wonder | - | drawn, tested; not on a GPU (cloud-sk-bodies 50c298fc5) |
| W | windmill | work | outlying_farm | open |
| W | beehive_garden | work | - | open |
| W | woodcutters_camp | work | woodcutter_camp | open |
| W | charcoal_burners_clearing | work | woodcutter_camp | open |
| W | fishing_weir | work | - | open |
| W | salt_pans | work | - | open |
| W | peat_cuttings | work | - | open |
| W | waterhole | work | - | open |
| W | obsidian_quarry | work | mine_entrance | open |
| W | caravanserai | dweller | waystation | open |
| W | toll_bridge | bridge | old_bridge | open |
| W | troll_bridge | bridge | old_bridge | open |
| W | floodgate | bridge | - | open |
| CT | hermit_cottage | dweller | hermit_hut | open |
| CT | shepherd_hut | dweller | outlying_farm | open |
| CT | oracle_cave | dweller | - | open |
| CT | lighthouse | dweller | - | open |
| CT | nomad_camp | dweller | bandit_camp | open |
| CT | mushroom_hollow | dweller | - | open |
| CT | leper_colony | dweller | - | open |
| CT | witch_hut | dweller | hermit_hut | open |
| CT | hunting_lodge | dweller | hunting_lodge | open |
| CT | plague_village | haunt | mass_grave | open |
| CT | haunted_manor | haunt | - | open |
| CT | gallows_hill | haunt | - | open |
| CT | gibbet_cage | haunt | - | open |
| CT | hanging_tree | haunt | - | open |
| CT | execution_block | haunt | - | open |
| CT | pirate_gibbets | haunt | - | open |
| DG | ruined_tower | ruin | watchtower | open |
| DG | hillfort | ruin | watchtower | open |
| DG | drowned_village | ruin | - | open |
| DG | stilt_village_ruin | ruin | - | open |
| DG | cliff_dwellings | ruin | - | open |
| DG | shipwreck | ruin | shipwreck | open |
| DG | frozen_ship | ruin | shipwreck | open |
| DG | sand_swallowed_caravan | ruin | - | open |
| DG | bandit_camp | camp | bandit_camp | open |
| DG | smugglers_cove | camp | - | open |
| DG | wreckers_light | camp | - | open |
| DG | battlefield | battle | battlefield | open |
| DG | plague_pit | battle | mass_grave | open |
| DG | kurgan | grave | pilgrim_cairn | open |
| DG | mausoleum_row | grave | - | open |
| DG | giant_grave | grave | - | open |
| DG | bog_body_site | grave | - | open |
| DB | abandoned_mine | entrance | mine_entrance | open |
| DB | cave_mouth | entrance | - | open |
| DB | ice_cave | entrance | - | open |
| DB | lava_tube | entrance | - | open |
| DB | sinkhole | entrance | - | open |
| DB | buried_city | entrance | - | open |
| DB | sunken_temple | entrance | - | open |
| DB | overgrown_ziggurat | entrance | - | open |
| DB | geode_grotto | entrance | - | open |
| DB | crypt | grave | - | open |
| DB | ossuary | grave | - | open |
| DB | barrow | grave | mass_grave | open |
| DB | necromancer_tower | haunt | wizards_ruin | open |
| DB | sacrificial_altar | haunt | - | open |
| DB | blight_heart | haunt | - | open |
| creatures (PC) | mammoth_graveyard | grave | - | open |
| creatures (PC) | fossil_bed | grave | - | open |
| creatures (PC) | dragon_skeleton | grave | - | open |
| creatures (PC) | wolf_den | nest | monster_nest | open |
| creatures (PC) | monster_lair | nest | monster_nest | open |
| creatures (PC) | termite_cathedral | nest | monster_nest | open |
| creatures (PC) | bone_pit | nest | mass_grave | open |
