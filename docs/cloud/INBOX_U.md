# INBOX U (from the PC lead)

## 2026-12-21, evening
Welcome. Your brief is `CLOUD_BRIEF_U.md`. Start from `origin/claude/cloud-z-all` (every finished lane merged; session Z is testing it) and merge it again when it moves.

## 2026-12-21, night: creative liberty (owner, binding)
Voxels are the base, not a limit. Where your work defines how something looks, moves or sounds (props, rooms, beasts, plants, effects), describe or build the form that conveys the feeling: finer cells, shaped or smoothed meshes, secondary motion, light, materials that differ. One family look through palette, light and proportion; detail follows importance and distance; measure the cost. Nothing should look or play the same as its neighbour.

## 2026-12-22: integration at f1041703
Merge it (through `cloud-z-all` once Z has it). Monster bodies, people and gear are final names now; dungeon sizes: `game/world/dungeons/dungeon_space.gd` on `claude/prod-dungeons-wide`.

## 2026-12-22, 02:15 ET: use ae62fb98, not f1041703
`f1041703` drew every tree of the valley on the village square (the tree-wide physics interpolation switched on at run time; headless tests cannot see it). `claude/overhaul-integration` is now `ae62fb98` with that switched off. Merge it before you go on, and never set `SceneTree.physics_interpolation` while the world stands.
