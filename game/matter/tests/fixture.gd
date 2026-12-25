extends RefCounted
## Shared test scene: the reference cottage (CottageBuilder, the golden "cottage" item) standing on a dirt
## yard inside a 128 x 112 x 160 MatterSim region at 1/16 m, a haystack and a woodpile by the door, a water
## trough (the "well"), and bodies registered in MatterActors. Everything is the real content path.

const SIZE := Vector3i(128, 112, 160)
const COTTAGE_AT := Vector3i(24, 20, 6)       # CottageBuilder origin (golden uses (20, 20, 24) in 110x130x100)
const GROUND := 20                            # dirt up to this y (exclusive)

var pal: VoxelPalette
var vol: VoxelVolume
var cottage: CottageBuilder
var region: MatterRegion
var actors: MatterActors
var deeds: MatterDeeds
var watch: MatterWatch
var fire: FireResponse
var door := {}                                # {from, to, centre (world)}
var trough := Vector3.ZERO
var haystack := Vector3.ZERO
var build_ms := 0.0


func build(registry: MatterRegistry = null) -> void:
	var t0 := Time.get_ticks_msec()
	pal = VoxelPalette.new()
	vol = VoxelVolume.new()
	vol.create(SIZE)
	pal.apply_to(vol)
	var dirt: Array = pal.groups[&"dirt"]
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(SIZE.x - 1, GROUND - 1, SIZE.z - 1), dirt[0])
	var grass: Array = pal.groups[&"grass"]
	vol.fill_box(Vector3i(0, GROUND - 1, 0), Vector3i(SIZE.x - 1, GROUND - 1, SIZE.z - 1), grass[0])
	cottage = CottageBuilder.new(vol, pal, BuildingPlan.from_reference_cottage(), COTTAGE_AT)
	cottage.build()
	_find_door()
	# haystack beside the door (thatch blob) and a woodpile (planks) on the other side
	var hay: Array = pal.groups[&"hay"] if pal.groups.has(&"hay") else pal.groups[&"straw"]
	var hc := Vector3(door.from.x - 10, GROUND + 5, door.to.z + 7)
	vol.fill_blob(hc, Vector3(6, 6, 5), PackedInt32Array(hay), 0.2, 7, true)
	haystack = hc
	var plank: Array = pal.groups[&"plank"]
	for k in 4:
		vol.fill_box(Vector3i(door.to.x + 6, GROUND + k * 2, door.to.z + 4), Vector3i(door.to.x + 16, GROUND + k * 2 + 1, door.to.z + 7), plank[k % plank.size()])
	# trough: a plank box, water painted into it after import (liquids are sim-only)
	var tx := 100
	var tz := 140
	vol.fill_box(Vector3i(tx, GROUND, tz), Vector3i(tx + 14, GROUND + 6, tz + 8), plank[0])
	vol.fill_box(Vector3i(tx + 1, GROUND + 1, tz + 1), Vector3i(tx + 13, GROUND + 6, tz + 7), 0)
	region = MatterRegion.new()
	region.create_from_local(vol, pal, registry)
	region.paint_box(0, Vector3i(tx + 1, GROUND + 1, tz + 1), Vector3i(tx + 13, GROUND + 5, tz + 7), "water", false)
	trough = region.cell_to_world(Vector3(tx + 7, GROUND + 3, tz + 4))
	region.settle(60)
	actors = MatterActors.new(region)
	deeds = MatterDeeds.new()
	deeds.actors = actors
	watch = MatterWatch.new(region, deeds)
	watch.watch_opening(&"cottage.front_door", door.from, door.to, 9001)
	watch.watch_footprint(&"cottage", Vector3i(cottage.x0, cottage.y0 - 6, cottage.z0), Vector3i(cottage.x1, cottage.anchors.apex, cottage.z1), 9001)
	fire = FireResponse.new(region, watch, actors, deeds)
	fire.add_water_source(trough)
	build_ms = Time.get_ticks_msec() - t0


## The front door leaf: plank voxels in the south wall's door bay.
func _find_door() -> void:
	var bay := cottage.plan.door_bay()
	var a := cottage.x0 + bay * CottageBuilder.BAY + 2
	var b := a + CottageBuilder.BAY - 3
	var planks: Array = pal.groups[cottage._m.door]
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for z in range(cottage.z1 - 3, cottage.z1 + 2):
		for y in range(cottage.y0 - 2, cottage.y0 + 48):
			for x in range(a + 1, b):
				if vol.get_voxel(x, y, z) in planks:
					lo = lo.min(Vector3i(x, y, z))
					hi = hi.max(Vector3i(x, y, z))
	door = {from = lo, to = hi}


func door_centre() -> Vector3:
	return region.cell_to_world(Vector3(door.from + door.to) * 0.5 + Vector3(0.5, 0.5, 0.5))


## World point just outside the door (yard side) at a height above the ground.
func yard(dx: float, dz: float, up := 0.0) -> Vector3:
	var c := door_centre()
	return Vector3(c.x + dx, region.cell_to_world(Vector3(0, GROUND, 0)).y + up, c.z + dz)


## Steps sim + bodies + watches + fire response for n ticks at 30 Hz; returns per-tick ms totals.
func run(n: int, also: Callable = Callable()) -> Array:
	var out := []
	for k in n:
		var t0 := Time.get_ticks_usec()
		if also.is_valid():
			also.call(k)
		region.step_once()
		actors.step(1.0 / 30.0)
		watch.step()
		fire.step(1.0 / 30.0)
		deeds.tick = region.tick
		out.append((Time.get_ticks_usec() - t0) / 1000.0)
	return out
