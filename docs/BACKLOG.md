# Backlog: verifier findings carried forward (2026-12-10)

## Rig (merge into game/ at M2)
- Overhead and axe-heavy swings skip past the head in one 1/60 s tick, and hitstop freezes the blade 0.24–0.28 m short of the hurtbox. Hits register, but visibly miss. Fix: sub-step the swing arc and freeze at the actual contact pose.
- The pose sheet still has village NPCs in frame. Capture the poses in an empty yard.

## Content
- The region fern classifier accepts up to about 300 stray floating fern voxels, and its distance rule rejected a genuine oracle run (603 > 564). Tighten it with a floating-voxel check and recalibrate the distance bound across all oracle pairs.
- The dungeon scene sun (`dungeon.gd:180`), the chapel light lean (`dungeon_chapel.gd:211`) and the FY/GALLERY_Y constants in the set pieces, dungeon.gd and dungeon_life.gd still read constants. Lift them before generating dungeons (M5).
- The back-view cottage sheet camera (about 57°) is steeper than the roof pitch, so it can't be used to judge ridges. Use elevation ≤ 0.3 for back sheets.
- New cottage interiors are empty shells with floors only. They need furnishing kits (M3/M4).
- `game/scenes/dungeon/dungeon.gd:134` sets `backface_collision = true`, but this hasn't been tested in the game yet.
