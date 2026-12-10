class_name Masonry
extends RefCounted
## Shared stonework patterns for Realm structures.


## Coursed stone: 3-voxel courses, 6-voxel blocks in running bond, dark mortar joints.
## `along` should run with the face (x + z works for faces on either axis).
static func ashlar(pal: VoxelPalette, x: int, y: int, z: int, group := &"ashlar") -> int:
	var course := floori(y / 3.0)
	var along := x + z + course * 2
	if posmod(y, 3) == 0 or posmod(along, 6) == 0:
		return pal.groups[&"mortar"][0]
	var g: Array = pal.groups[group]
	return g[int(VoxelVolume.hash3(floori(along / 6.0), course, 7) * g.size())]


## Arch ring stone (voussoirs): joints radiate from the arch centre.
static func voussoir(pal: VoxelPalette, angle: float, ring: float) -> int:
	if posmod(int(angle * 14.0 / PI), 2) == 0 and fmod(angle * 14.0 / PI, 1.0) < 0.18:
		return pal.groups[&"mortar"][0]
	var g: Array = pal.groups[&"ashlar"]
	return g[(int(angle * 14.0 / PI) + int(ring)) % g.size()]
