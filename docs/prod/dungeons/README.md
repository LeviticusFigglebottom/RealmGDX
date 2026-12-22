# Lane `dungeons`: site dungeons, spells in the world, the vault (branch `claude/prod-dungeons`, Stage 4)

## Site dungeons: what sets a kind apart
A level is built as before (plan, builder, walk lint). This lane added what the eye reads:

- **Mood** (`data/themes/fantasy/dungeons/moods.json`, read by `SiteDungeonPlanner.mood`): per kind the ambient light, fog, a soft fill
  light per room, the colour of each kind of lamp, a pull on the culture's own stone (72%), the water's colour, the flame's colour
  (spire violet, temple green, flooded depth blue), what hangs in the air, and the line under the name on the banner.
  `AtmosphereRig.interior_mood` puts it on while a player is in the level.
- **Shape** (`site_dressing_rooms.gd`): great halls raised 22 voxels with a blind gallery, stepped lantern roofs, collapsed
  corners, walled shafts to look down, rivers of fire, last camps, litter.
- **Pieces** (`site_dressing.gd` chooses, `site_dressing_kit.gd` draws): barrow: ship burial, spiral stones, corpse-lights. Catacomb:
  skull piers, painted processions, biers. Cave: sky shafts, joined columns, crystals. Mine: windlass, lanterns, ore, veins.
  Hideout: tents, cages, cook fires, banners. Temple: seated idol and altar, eye murals, urns, creepers. Hold: wardens, fire
  bowls, key-fret. Spire: moonlit windows, brass star, crystal lamps. Sewer: running culverts, street shafts. Warren: great
  mushrooms, trophy poles, roots. Flooded: broken columns, boats, lit weed. Lava: falls, obsidian, fissures. Lair: ribs, skulls.
- **Motion** (`valley_site_dungeon_fx.gd`): flames in one MultiMesh, flicker, beams, falling water, sparks, motes.
- **Foes**: every pack stands in the room it was planned for (`ValleySiteDungeons.layout_of`; the barrow's placer had put each species
  in one room) and has a body: the creature kit's (`data/creatures/<id>.json`, docs/prod/creatures/README.md), one draw call a species.
  Before it bandits, wights, cults, trolls and golems fought **unseen**. (This lane's own stand-ins, `MonsterForms`, are gone.)
- **Traps bite** (`LivingValley.SITE_TRAPS`): a tread springs the plate; the interact key makes it safe. Open lava burns. Neither kills.
- The level is drawn in 128-voxel pieces of merged mesh: about half the vertices, what is behind the lens is not drawn, and an opened
  lock redraws one piece.

## Spells
`SpellFormVfx` + `spell_cubes.gdshader` + `data/magic/form_looks.json`: seven forms by seven schools. One cast is one draw call moved
on the GPU, one unshadowed light, a patch left on the ground for 14 s. Each school has a 9 x 9 mark set in its runes, wards and auras.
Runes and wards are drawn from the bridge's records (`sync_standing`), so a loaded game shows them. A rune now stays armed for the 600 s
`forms.json` says (it was 600 steps, 20 s) and a ward 60 s. Sound: `staged` drives the audio bridge's spell cues.
`LivingValley.action_cast_composed(index)` casts from the spellbook; the composer's screen is the UI lane's (requests/ui-review.md).

Fire and smoke (`matter_gas*.gdshader`) are squares on the voxel grid instead of soft discs. Fire crews carry a bucket and throw water.

## The vault
Its skeletons were finished but only tools and tests mounted them. They are now part of a player's session
(`Dungeon._mount_hero`). The bones' places no longer depend on a lamp's flicker.

## Tools (all under `game/tools/visual_audit/`)
`dungeon_kind_frames.gd` (every kind in the living valley; `walk=<s>` walks a level by real input, `kinds=home` the barrow),
`spell_form_frames.gd`, `s10_spell_frames.gd`, `scenes_lane_frames.gd playthrough play_s=<s>`.

## Release check
The exported flow probe has a `player_keys` step: no developer key on Controls, F12 silent.

## Room to fight (12-22; sizes and reasons in `SPACE.md`)
- `DungeonSpace` holds the sizes and the check. The site kinds take theirs from `kinds.json` (pitch, room_half, corridor_w) and
  `site_rules.json` (side_w, boss_half, max_level_xz); `SiteLayouts` marks the main way (`edge.main`), lines the boss's room up with it, and
  keeps one crawl a level. `BarrowHalls.widen` gives the Hollowbone Barrow the same sizes. Its flooded crypt has an island to fight on.
- Props, water, lava and columns keep off `rm.clear`, the floor a room is fought on; two columns always leave a man room between them.
- Square rooms are laid in whole stones before the ways are cut (`_lay_room`): a voxel at a time this was most of a level's build.
- Levels are built ahead: from 180 m off a mouth, and behind the ways out of the level he is in (`ValleySiteDungeons.look_ahead`).
- Light grows with the room (`SiteDungeonLights`): tuned from frames of the widened rooms.
- Saves: barrow schema 4 sends its creatures to their places in the new halls; a player saved where there is no floor now stands at the entrance.

## Softer than voxels
Banners are cloth, chains are links, webs are spun (`dungeon_soft.gdshader`, `ValleySiteDungeonFx`). Each spell school has a body of its own
(`SpellBody`): flame, ice, lightning, water, stone, tendrils, light; the cubes are what flies off it.

## Pictures
`frames/`: `kinds_a.jpg`, `kinds_b.jpg` (the thirteen kinds), `spell_forms_moving.jpg`, `spell_forms_standing.jpg` (columns: the seven
schools), `s10_sheet.jpg` (the burning house and the composed casts), `walk_barrow_and_home.jpg`, `vault_playthrough.jpg`.

## Known wrong
- Burnt remains keep their volume in MatterSim; charred beams, wall pieces and boards lie over and out of them (`FireHeap`). The bare ash between them still steps like a terrace close up.
- Residents sit calmly beside a burning house (people lane).
- The vault's hall has 7.9 m clear in its voxels, but the altar, a scene of its own, stands in that floor. At the altar the two pillars frame the lens.
- The gaol approach is 1.6 m wide: the hall's wall and the collapsed tunnel are right behind its sides.
- The interior view's cut-away took a whole wall in one frame (camera lane, requests/weapons.md).
- Houses have about 2 m of clear floor (worldgen lane, requests/worldgen.md).
- A level that was not built ahead takes some 2 to 9 s on a loaded PC; lava and flooded depths are the slowest (requests/perf.md).
