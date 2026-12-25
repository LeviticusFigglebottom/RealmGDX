class_name ValleyGround
extends RefCounted
## Ground heights for the valley's legacy placement code (waystones, activity stations, road encounters,
## wilderness sites). docs/cloud/triage/GROUNDING.md.
##
## These four used to read `ValleyWorld.ground`, the legacy 768 x 768 voxel table. That table covers only
## [-24 m, +24 m] in x and z, so any position farther out read the table's edge column and was grounded at the
## edge's height (27.5 m wrong at the valley's corners). Inside it heights were quantized to 0.5 m blocks and
## floored at GROUND_Y. Here every height is `ValleyWorld.ground_y_at`, the one authoritative answer (bridge decks
## and jetties included; on the paged region it also answers outside Belorgard).


## How far above a deck (m) a foot may be and still stand on it (a stride lifts the foot; the probe adds 0.05 m).
const DECK_REACH_M := 0.6

## The footstep surface (VoxelPalette.Surface) of each ground material (VoxelTerrainField.Mat), in the surfaces the
## footstep sounds know (MaterialAudio.SURFACE_SFX): turf and moss as grass, beaten earth as soil, laid stone, rock and
## gravel as stone, silt and wet ground as mud. docs/slice/b1/READERS.md item 1.
const MAT_SURFACE := {
	VoxelTerrainField.Mat.MEADOW: VoxelPalette.Surface.GRASS,
	VoxelTerrainField.Mat.LUSH: VoxelPalette.Surface.GRASS,
	VoxelTerrainField.Mat.DRY: VoxelPalette.Surface.GRASS,
	VoxelTerrainField.Mat.FOREST: VoxelPalette.Surface.GRASS,
	VoxelTerrainField.Mat.VERGE: VoxelPalette.Surface.GRASS,
	VoxelTerrainField.Mat.STUBBLE: VoxelPalette.Surface.GRASS,
	VoxelTerrainField.Mat.MOSS: VoxelPalette.Surface.GRASS,
	VoxelTerrainField.Mat.DIRT: VoxelPalette.Surface.SOIL,
	VoxelTerrainField.Mat.RUT: VoxelPalette.Surface.SOIL,
	VoxelTerrainField.Mat.SOIL: VoxelPalette.Surface.SOIL,
	VoxelTerrainField.Mat.YARD: VoxelPalette.Surface.SOIL,
	VoxelTerrainField.Mat.SAND: VoxelPalette.Surface.SOIL,
	VoxelTerrainField.Mat.COBBLE: VoxelPalette.Surface.STONE,
	VoxelTerrainField.Mat.COBBLE_Z: VoxelPalette.Surface.STONE,
	VoxelTerrainField.Mat.FLAG: VoxelPalette.Surface.STONE,
	VoxelTerrainField.Mat.KERB: VoxelPalette.Surface.STONE,
	VoxelTerrainField.Mat.ROCK: VoxelPalette.Surface.STONE,
	VoxelTerrainField.Mat.SCREE: VoxelPalette.Surface.STONE,
	VoxelTerrainField.Mat.GRAVEL: VoxelPalette.Surface.STONE,
	VoxelTerrainField.Mat.SILT: VoxelPalette.Surface.MUD,
	VoxelTerrainField.Mat.MUD: VoxelPalette.Surface.MUD,
	VoxelTerrainField.Mat.WET: VoxelPalette.Surface.MUD,
}


## The surface (VoxelPalette.Surface) a foot at world position `at` stands on, by world position (any page, loaded or
## not): water when the foot is under the water's surface, Belorgard's stone bridge, a plank deck (the jetty, a region
## bridge), else the ground's own material (ValleyWorld.ground_mat_at). The dungeon and a swimmer are the caller's.
static func surface_at(world: ValleyWorld, at: Vector3) -> int:
	var zzt := Time.get_ticks_usec()
	if world == null or not at.is_finite():
		return VoxelPalette.Surface.SOIL
	zzt = LoadTrace.zz(zzt, "valley_ground.gd surface_at:51")
	var x := at.x
	zzt = LoadTrace.zz(zzt, "valley_ground.gd surface_at:52")
	var z := at.z
	zzt = LoadTrace.zz(zzt, "valley_ground.gd surface_at:53")
	var wy := world.query_water_y(at)
	zzt = LoadTrace.zz(zzt, "valley_ground.gd surface_at:54")
	if is_finite(wy) and at.y < wy:
		return VoxelPalette.Surface.SEEP
	zzt = LoadTrace.zz(zzt, "valley_ground.gd surface_at:56")
	if world.overworld != null and world.overworld.on_ice(at):
		return VoxelPalette.Surface.GLASS              # hard and clear underfoot
	zzt = LoadTrace.zz(zzt, "valley_ground.gd surface_at:58")
	var ls := world.landscape
	zzt = LoadTrace.zz(zzt, "valley_ground.gd surface_at:59")
	if ls != null and ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(x, z)):
		var by := ls.sample_bridge_deck_y(x, z)
		if is_finite(by) and at.y >= by - DECK_REACH_M:
			return VoxelPalette.Surface.STONE          # the three-arch stone bridge
		if ls.site_plan != null:
			for d: Dictionary in ls.site_plan.decks:
				if (d["rect"] as Rect2).has_point(Vector2(x, z)) and at.y >= float(d["y"]) - DECK_REACH_M:
					return VoxelPalette.Surface.WOOD   # the jetty's planks
	elif world.region != null and world.region.design != null:
		var dy := world.region.design.deck_y_at(x, z)
		if is_finite(dy) and at.y >= dy - DECK_REACH_M:
			return VoxelPalette.Surface.WOOD           # a region bridge: a plank deck on trestles
	zzt = LoadTrace.zz(zzt, "valley_ground.gd surface_at:71")
	return int(MAT_SURFACE.get(world.ground_mat_at(x, z), VoxelPalette.Surface.SOIL))


## Ground height (m) at world (x, z).
static func height_at(world: ValleyWorld, x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	if not is_instance_valid(world):
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_ground.gd height_at:78")
	return world.ground_y_at(x, z)


## The world position of the legacy voxel `vox` (x and z used, y ignored), standing on the ground there
## (ValleyWorld.ground_y_at). For anchors that used to sit at the fixed legacy height GROUND_Y + 1 (2.3125 m).
static func on_ground(world: ValleyWorld, vox: Vector3i) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p := world.world_pos(Vector3(float(vox.x), 0.0, float(vox.z)))
	zzt = LoadTrace.zz(zzt, "valley_ground.gd on_ground:85")
	return Vector3(p.x, world.ground_y_at(p.x, p.z), p.z)


## Grounds the legacy voxel `vox` (x and z used, y ignored) at the centre of its column.
## Returns {voxel: Vector3i (y = first air voxel above ground, as before), world_pos: Vector3 (y = exact ground),
## ground_y_vox: int (top solid voxel, as before)}.
static func grounded_voxel(world: ValleyWorld, vox: Vector3i) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if world == null:
		return {"voxel": Vector3i(vox.x, ValleyWorld.GROUND_Y + 1, vox.z), "world_pos": Vector3.ZERO, "ground_y_vox": ValleyWorld.GROUND_Y}
	zzt = LoadTrace.zz(zzt, "valley_ground.gd grounded_voxel:94")
	var centre := world.world_pos(Vector3(float(vox.x) + 0.5, 0.0, float(vox.z) + 0.5))
	zzt = LoadTrace.zz(zzt, "valley_ground.gd grounded_voxel:95")
	var h := world.ground_y_at(centre.x, centre.z)
	zzt = LoadTrace.zz(zzt, "valley_ground.gd grounded_voxel:96")
	var gy := roundi(h / ValleyWorld.S) - 1
	zzt = LoadTrace.zz(zzt, "valley_ground.gd grounded_voxel:97")
	return {
		"voxel": Vector3i(vox.x, gy + 1, vox.z),
		"world_pos": Vector3(centre.x, h, centre.z),
		"ground_y_vox": gy,
	}
