class_name ValleyMatterSite
extends RefCounted
## One valley building on MatterSim (WS6, MAGIC.md, M2 gates GAME_PLAN:737-738): the Belorgard cottage that the
## valley draws (the same CottageGrammar plan and CottageCondition the VoxelCraft job grows for that site's seed),
## stood on a dirt yard with a water butt, inside its own MatterRegion at 1/16 m. It carries the whole Bubble
## matter stack the inn uses: MatterActors (bodies), MatterDeeds (deed resolver), MatterWatch (the front door as an
## opening, the house as a footprint, fires) and FireResponse (owner decision 8: residents fight fires).
##
## Frames. "local" is the prefab frame of the building in metres: origin at the footprint centre at ground level,
## +Z = the front (VoxelCraft.finish_structure's `off2`). The region's cell->metre mapping is that local frame (its
## voxel_offset is set so), so every MatterSim, MagicSystem and FireResponse position is local. `xf` maps local to
## the valley's world frame (the site's position, ground height and quarter-turn); to_local/to_world convert.
##
## Nothing here is a player singleton: bodies are keyed by actor id; the caster (ValleySpellCaster) maps actor ids to
## player slots.

const YARD_FRONT := 48        # voxels of open yard added in front (+Z) of the prefab's own pad (3 m)
const MARGIN_X := 4           # voxels added either side (the prefab has its own verge pad)
const HEADROOM := 10          # voxels kept above the highest prefab voxel (the region is cropped there)
const BUTT := Vector3i(14, 7, 9)   # the water butt's outer size (x, y, z) in voxels

var site_id := ""
var kind := "cottage"
var plan_seed := 22
var xf := Transform3D.IDENTITY      # local (m) -> world (m)
var pal: VoxelPalette
var vol: VoxelVolume
var builder: CottageBuilder
var region: MatterRegion
var actors: MatterActors
var deeds: MatterDeeds
var watch: MatterWatch
var fire: FireResponse
var door := {}                      # {from, to} cells of the front door leaf
var footprint := {}                 # {from, to} cells of the house
var butt := Vector3.ZERO            # local m: the water butt (the fire crew's water source)
var ground_y := 0                   # first open cell row above the yard
var build_ms := 0
var timings := {}                   # build stage -> ms
var opening_name := &""
var footprint_name := &""


## Builds the site. opts: {id, kind ("cottage"), seed, xf (Transform3D local->world), biome, culture,
## registry (MatterRegistry, shared), owner (Chronicle id of the building, for deeds), focus_radius_m}.
func build(opts: Dictionary = {}) -> ValleyMatterSite:
	var t0 := Time.get_ticks_msec()
	site_id = String(opts.get("id", "cottage_n"))
	kind = String(opts.get("kind", "cottage"))
	plan_seed = int(opts.get("seed", 22))
	xf = opts.get("xf", Transform3D.IDENTITY)
	var ctx := {culture = String(opts.get("culture", "hearthfolk")), biome = String(opts.get("biome", "temperate_meadow"))}
	# The same plan the valley's VoxelCraft.grow_structure makes for a cottage site (voxel_craft.gd: plan_for, then a
	# refused plan falls back to a plain cottage), built by the same prefab path.
	var plan := CottageGrammar.plan_for({type = kind, plan_seed = plan_seed}, ctx)
	if CottageGrammar.plan_refused(plan) != "":
		plan = CottageGrammar.plan_for({type = "cottage", plan_seed = plan_seed}, ctx)
	var pf: Dictionary = CottageGrammar.prefab(plan)
	timings["prefab"] = Time.get_ticks_msec() - t0
	pal = pf.pal
	builder = pf.c
	var pvol: VoxelVolume = pf.vol
	var psz: Vector3i = pf.size
	var lo: Vector3i = pf.lo
	var hi: Vector3i = pf.hi
	var y0 := int(pf.y0)
	ground_y = y0
	_shut_front_door(pvol)
	var size := Vector3i(psz.x + 2 * MARGIN_X, mini(psz.y, hi.y + HEADROOM), psz.z + YARD_FRONT)
	vol = VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	var tc := Time.get_ticks_msec()
	_compose(pvol, psz, size, y0)
	timings["compose"] = Time.get_ticks_msec() - tc
	_find_door(MARGIN_X)
	var shift := Vector3i(MARGIN_X, 0, 0)
	footprint = {from = Vector3i(builder.x0, builder.y0 - 6, builder.z0) + shift,
		to = Vector3i(builder.x1, int(builder.anchors.get("apex", builder.y0 + 60)), builder.z1) + shift}
	# the water butt: a plank tub in the yard, off to the side of the door (water is painted after import)
	var plank: Array = pal.groups.get(&"plank", pal.groups.get(&"wood", [1]))
	var door_mid_x := int((door.from.x + door.to.x) / 2) if not door.is_empty() else size.x / 2
	var bx := clampi(door_mid_x + 40, 2, size.x - BUTT.x - 2)
	if bx + BUTT.x >= size.x - 2:
		bx = clampi(door_mid_x - 40 - BUTT.x, 2, size.x - BUTT.x - 2)
	var bz := size.z - BUTT.z - 10
	vol.fill_box(Vector3i(bx, y0, bz), Vector3i(bx + BUTT.x - 1, y0 + BUTT.y - 1, bz + BUTT.z - 1), int(plank[0]))
	vol.fill_box(Vector3i(bx + 1, y0 + 1, bz + 1), Vector3i(bx + BUTT.x - 2, y0 + BUTT.y - 1, bz + BUTT.z - 2), 0)
	region = MatterRegion.new()
	# local metres = (cell + voxel_offset) * S  ==  prefab voxel * S + off2  (VoxelCraft.finish_structure)
	var off2 := Vector3(-float(lo.x + hi.x + 1) * 0.5, -float(y0), -float(lo.z + hi.z + 1) * 0.5)
	region.voxel_offset = off2 - Vector3(MARGIN_X, 0, 0)
	region.focus_radius_m = float(opts.get("focus_radius_m", 24.0))
	var tr := Time.get_ticks_msec()
	region.create_from_local(vol, pal, opts.get("registry", null))
	timings["region"] = Time.get_ticks_msec() - tr
	region.paint_box(0, Vector3i(bx + 1, y0 + 1, bz + 1), Vector3i(bx + BUTT.x - 2, y0 + BUTT.y - 2, bz + BUTT.z - 2), "water", false)
	butt = region.cell_to_world(Vector3(bx + BUTT.x * 0.5, y0 + 3, bz + BUTT.z * 0.5))
	var ts := Time.get_ticks_msec()
	region.settle(int(opts.get("settle_ticks", 60)))
	timings["settle"] = Time.get_ticks_msec() - ts
	actors = MatterActors.new(region)
	deeds = MatterDeeds.new()
	deeds.watch_harm(actors)
	watch = MatterWatch.new(region, deeds)
	var owner := int(opts.get("owner", 0))
	opening_name = StringName("%s.front_door" % site_id)
	footprint_name = StringName(site_id)
	if not door.is_empty():
		# the leaf plus the doorway's open cell row in front of it (a box that is all leaf reads as all sill)
		watch.watch_opening(opening_name, door.from, door.to + Vector3i(0, 0, 1), owner)
	watch.watch_footprint(footprint_name, footprint.from, footprint.to, owner)
	fire = FireResponse.new(region, watch, actors, deeds)
	# the stand point: the yard side of the butt, toward the house
	fire.add_water_source(butt, butt + Vector3(0, 0, -(BUTT.z * 0.5 + 6.0) * region.voxel_m) - Vector3(0, 3.0 * region.voxel_m, 0))
	build_ms = Time.get_ticks_msec() - t0
	timings["watch_fire"] = build_ms - int(timings.values().reduce(func(acc: int, v: int) -> int: return acc + v, 0))
	return self


## Ground everywhere below the prefab's ground line (dirt, grass on top), the prefab copied in whole rows over it.
## Rows are appended whole (native copies); only prefab rows below the ground line with footings are merged per voxel.
func _compose(pvol: VoxelVolume, psz: Vector3i, size: Vector3i, y0: int) -> void:
	var dirt: Array = pal.groups.get(&"dirt", pal.groups.get(&"soil", [1]))
	var grass: Array = pal.groups.get(&"grass", dirt)
	var pdata := pvol.get_data()
	var zeros := PackedByteArray()
	zeros.resize(size.x)
	var margin := PackedByteArray()
	margin.resize(MARGIN_X)
	var data := PackedByteArray()
	for y in size.y:
		var g := PackedByteArray()
		if y < y0:
			g.resize(size.x)
			g.fill(int(grass[0]) if y == y0 - 1 else int(dirt[0]))
		for z in size.z:
			if y >= psz.y or z >= psz.z:
				data.append_array(g if y < y0 else zeros)
				continue
			var sb := psz.x * (z + psz.z * y)
			var row := pdata.slice(sb, sb + psz.x)
			if y >= y0:
				data.append_array(margin)
				data.append_array(row)
				data.append_array(margin)
			elif row.count(0) == psz.x:
				data.append_array(g)
			else:
				# footings below the ground line: the prefab's solids over the ground
				var merged := g.duplicate()
				for k in psz.x:
					if row[k] != 0:
						merged[MARGIN_X + k] = row[k]
				data.append_array(merged)
	vol.set_data(data)


## The cottage grammar stands the front door open (CottageBuilder._v2_openings: the leaf swung 90 degrees into the
## room on its hinge jamb). A house at night is shut: swing the leaf (and its iron straps) closed across the doorway,
## the same voxels turned about the hinge, so the door is a door that has to burn before the way is open.
func _shut_front_door(pvol: VoxelVolume) -> void:
	var doors: Array = builder.anchors.get(&"doors", [])
	var front := {}
	for d: Dictionary in doors:
		if StringName(d.get("kind", &"")) == &"front":
			front = d
	if front.is_empty() or not bool(front.get("open", false)):
		return
	var hinge: Vector3i = front.hinge
	var w := int(front.w)
	var h := int(front.h)
	var a := hinge.x
	var z1 := hinge.z + 1
	var keep := {}
	for g: StringName in [builder._m.door, &"iron"]:
		for id: int in pal.groups.get(g, []):
			keep[id] = true
	var moved := []
	for j in range(1, w + 1):
		for y in range(hinge.y, hinge.y + h + 1):
			for dx in range(-1, 2):
				var v := pvol.get_voxel(a + dx, y, z1 - j)
				if v != 0 and keep.has(v):
					moved.append([Vector3i(a + dx, y, z1 - j), Vector3i(a + j, y, z1 - 1 - dx), v])
	for m: Array in moved:
		pvol.set_voxel(m[0].x, m[0].y, m[0].z, 0)
	for m: Array in moved:
		if pvol.get_voxel(m[1].x, m[1].y, m[1].z) == 0:
			pvol.set_voxel(m[1].x, m[1].y, m[1].z, m[2])
	front.open = false


## The front door leaf: the door group's voxels in the south (+Z) wall's door bay (matter/tests/fixture.gd).
func _find_door(shift_x: int) -> void:
	var c := builder
	var bay := c.plan.door_bay()
	var bw: int = c._bay if c._bay > 0 else CottageBuilder.BAY
	var door_g: StringName = c._m.door
	var planks: Array = pal.groups.get(door_g, pal.groups.get(&"plank", []))
	var a := c.x0 + maxi(bay, 0) * bw + 2
	var b := a + bw - 3
	if bay < 0:
		a = c.x0
		b = c.x1
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for z in range(c.z1 - 3, c.z1 + 2):
		for y in range(c.y0 - 2, c.y0 + 48):
			for x in range(a + 1, b):
				if vol.get_voxel(x + shift_x, y, z) in planks:
					lo = lo.min(Vector3i(x + shift_x, y, z))
					hi = hi.max(Vector3i(x + shift_x, y, z))
	door = {} if hi.x < lo.x else {from = lo, to = hi}


# ------------------------------------------------------------------ frames

func to_local(world_p: Vector3) -> Vector3:
	return xf.affine_inverse() * world_p


func to_world(local_p: Vector3) -> Vector3:
	return xf * local_p


func dir_to_local(world_d: Vector3) -> Vector3:
	return xf.basis.inverse() * world_d


## Local point at the door leaf's centre.
func door_centre() -> Vector3:
	return region.cell_to_world(Vector3(door.from + door.to) * 0.5 + Vector3(0.5, 0.5, 0.5))


## Local point on the yard ground, dx/dz metres from the door centre (+z = out into the yard).
func yard(dx: float, dz: float, up := 0.0) -> Vector3:
	var c := door_centre()
	return Vector3(c.x + dx, region.cell_to_world(Vector3(0, ground_y, 0)).y + up, c.z + dz)


## True when a local point lies inside the simulated box (a spell landing outside it has no matter effect).
func contains_local(p: Vector3) -> bool:
	return region.inside_world(p)


## Steps sim + bodies + watches + fire response once (1/30 s).
func step_once(dt := 1.0 / 30.0) -> void:
	region.step_once()
	actors.step(dt)
	watch.step()
	fire.step(dt)
	deeds.tick = region.tick


## Burning cells right now (the fire measure the fire-crew gate compares): sum of hot-spot weights / 0.6, the
## estimate MagicSystem's burning caps use.
func burning_estimate() -> float:
	var n := 0.0
	for h: Dictionary in region.hot_spots(256):
		n += float(h.w) / 0.6
	return n
