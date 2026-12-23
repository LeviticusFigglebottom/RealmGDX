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


## Brickwork: 1-voxel courses of 4-voxel bricks in stretcher bond (each brick its own tone, J4), a mortar
## head joint between bricks; a darker over-burnt brick now and then. At 1/16 m a brick is ~1 x 4 voxels.
static func brick(pal: VoxelPalette, x: int, y: int, z: int, group := &"brick") -> int:
	var along := x + z + posmod(y, 2) * 2
	if posmod(along, 4) == 0:
		return pal.groups[&"mortar"][0]
	var g: Array = pal.groups[group]
	var n := VoxelVolume.hash3(floori(along / 4.0), y, 11)
	return g[g.size() - 1] if n > 0.9 else g[int(n / 0.9 * (g.size() - 1))]


## Knapped flint: dark nodules in pale lime mortar, courses of 2, nodules ~3 long, a third of the face mortar.
static func flint(pal: VoxelPalette, x: int, y: int, z: int, group := &"flint") -> int:
	var along := x + z + floori(y / 2.0) * 3
	var n := VoxelVolume.hash3(floori(along / 3.0), floori(y / 2.0), 13)
	if (posmod(y, 2) == 0 and VoxelVolume.hash3(x + z, y, 5) < 0.45) or (posmod(along, 3) == 0 and n < 0.5):
		return pal.groups[&"plast"][1] if pal.groups.has(&"plast") else pal.groups[&"mortar"][0]
	var g: Array = pal.groups[group]
	return g[int(n * g.size())]


## Arch ring stone (voussoirs): joints radiate from the arch centre.
static func voussoir(pal: VoxelPalette, angle: float, ring: float) -> int:
	if posmod(int(angle * 14.0 / PI), 2) == 0 and fmod(angle * 14.0 / PI, 1.0) < 0.18:
		return pal.groups[&"mortar"][0]
	var g: Array = pal.groups[&"ashlar"]
	return g[(int(angle * 14.0 / PI) + int(ring)) % g.size()]


## Mismatched rough-coursed rubble stonework (goblin warrens / subterranean dug-in halls).
static func rubble(pal: VoxelPalette, x: int, y: int, z: int, group := &"dcobble") -> int:
	var course := floori(y / 3.0)
	var jitter := int(VoxelVolume.hash3(x / 3, course, z / 3) * 3.0)
	var along := x + z + course * 3 + jitter
	if (posmod(y + jitter, 4) == 0 and VoxelVolume.hash3(x, y, z) < 0.55) or posmod(along, 5) == 0:
		# a joint is the stone's own shade gone darker; only stonework under ground has black ones
		if group in [&"cobble", &"stone", &"dstone", &"granite", &"ashlar"] and pal.groups.has(&"dstone"):
			var dj: Array = pal.groups[&"dstone"]
			return dj[dj.size() - 1]
		return pal.groups[&"dark"][0] if pal.groups.has(&"dark") else pal.groups[&"mortar"][0]
	var n := VoxelVolume.hash3(floori(along / 5.0), course, 29)
	if n < 0.25 and pal.groups.has(&"drock"):
		var dr: Array = pal.groups[&"drock"]
		return dr[int(VoxelVolume.hash3(x, y, z) * dr.size())]
	if n > 0.78 and pal.groups.has(&"dstone"):
		var ds: Array = pal.groups[&"dstone"]
		return ds[int(VoxelVolume.hash3(x, y, z) * ds.size())]
	var g: Array = pal.groups[group] if pal.groups.has(group) else pal.groups[&"stone"]
	return g[int(VoxelVolume.hash3(floori(along / 5.0), y / 2, 17) * g.size())]
