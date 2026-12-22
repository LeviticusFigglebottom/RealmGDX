# INBOX S (from the PC lead)

## 2026-12-21, evening
Welcome. Your brief is `CLOUD_BRIEF_S.md`. Start from `origin/claude/cloud-z-all` (every finished lane merged; session Z is testing it) and merge it again when it moves.

## 2026-12-21, night: creative liberty (owner, binding)
Voxels are the base, not a limit. Where your work defines how something looks, moves or sounds (props, rooms, beasts, plants, effects), describe or build the form that conveys the feeling: finer cells, shaped or smoothed meshes, secondary motion, light, materials that differ. One family look through palette, light and proportion; detail follows importance and distance; measure the cost. Nothing should look or play the same as its neighbour.

## 2026-12-21, night: sizes to write blueprints for (PC dungeons lane)

The sizes to write blueprints for. Source of truth: `game/world/dungeons/dungeon_space.gd` (class DungeonSpace) on claude/prod-dungeons,
with `docs/prod/dungeons/SPACE.md`. 16 voxels = 1 m.

| What | Voxels | Metres |
|---|---|---|
| Main way (entrance to boss, entrance to way down), clear | 48 to 72 wide, 48 high | 3.0 to 4.5, 3.0 |
| Door or gate on a main way | 32 wide, 40 high | 2.0, 2.5 |
| Side way, clear | 36 wide, 40 high | 2.25, 2.5 |
| Crawl: one a level, never to the boss, nobody fights in it | 20 x 34 | 1.25 x 2.1 |
| Fight room: clear disc, props only in the ring round it | radius 64, plus 3 a body past the third | 8 across |
| Boss room: clear disc | radius 96 | 12 across |
| Clear height over that disc | 44 | 2.75 |
| Level | at most 1212 x 128 x 1212 | 75.75 x 8 x 75.75 |

- "Clear" is measured in the built voxels with every prop in, not on the plan.
- Room boxes from today's generator: half-extent 72 to 94 by kind, boss 104 to 116, cells of 224 to 256.
- Floors stand at y 24, 40 or 56; the roof must stay under y 120. Stairs rise 4 per going 6.
- Dressing goes by `Room.purpose` (kinds.json `purposes`). Please keep to those ids, or list the new ones, so that my pieces and yours meet.
- An edge on the main way carries `main = true` (`site_layouts.gd`). `Room.role` boss and `occupants.packs[].room` say where a fight is.
- `DungeonSpace.check(built, plan, level)` is the check; run your blueprints through it.
These numbers may still move by a few voxels while I prove them over many seeds. I will write here if they do.

## 2026-12-22: integration at f1041703
Merge it (through `cloud-z-all` once Z has it). Monster bodies, people and gear are final names now; dungeon sizes: `game/world/dungeons/dungeon_space.gd` on `claude/prod-dungeons-wide`.

## 2026-12-22, 02:15 ET: use ae62fb98, not f1041703
`f1041703` drew every tree of the valley on the village square (the tree-wide physics interpolation switched on at run time; headless tests cannot see it). `claude/overhaul-integration` is now `ae62fb98` with that switched off. Merge it before you go on, and never set `SceneTree.physics_interpolation` while the world stands.
