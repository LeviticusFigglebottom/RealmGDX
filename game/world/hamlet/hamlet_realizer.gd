class_name HamletRealizer
extends RefCounted
## Turns a BuildingPlan into voxels in its own scratch volume (plan frame: the front faces +z, the ground line
## at y = OY), then applies the history pass the building's state asks for (STYLE_RULES §8 damage is a pass
## over a finished building: structural ops, never per-voxel noise deletion):
##   rebuilt   older sooted foundation stone at the base, fresh contrasting material band above the mid-rail,
##             fresh timber and stepped-up roof covering
##   ruin      the frame survives as char; plaster & plank infill panels burn cleanly away between bay posts;
##             glass, thatch and furnishings go; continuous charred rafters stay on the bay lines (snapped
##             cleanly by bay); the ground floor turns to ash with low charred rubble off the door keep-clear
##             zone; masonry is sooted. A 6-connected ground-support BFS prune guarantees 0 floating voxels.
##   abandoned lights boarded or broken, the hearth and lamps out, roof holes and moss, damp streaks at the
##             foot of the walls, flower boxes gone to seed, unfurnished interior. 6-connected prune ensures
##             0 floating voxels.
##   cleared   natural robbed stone footings (gapped courses 0..3 vox proud), hearth/chimney stone base pad,
##             low scattered fallen rubble mounds, and clumped weeds/tufts (never uniform salt-and-pepper).
##
## `stamp()` rotates the scratch into `world` strictly inside `plan.lot` (matching docs/COTTAGE_GRAMMAR.md §1.3)
## and returns world-space door/floor/stair/footprint/anchor info plus SHA-256 64-bit hash. Pure function of
## (plan, state, palette): no world seed, no global RNG.

const OX := 36
const OY := 16
const OZ := 28
const SETBACK := 20
const MARGIN := 6

const ROOF := ["thatch", "straw", "reedthatch", "ridge", "ligger", "shingle", "slate", "tile", "sridge", "hay",
		"turf", "slab", "freshthatch"]
const INFILL := ["plast", "whitewash", "ochre", "rosewash", "bluewash", "canvas", "sand", "daub"]
const TIMBER := ["oak", "doak", "goak", "freshoak", "wood", "trunk", "bark", "logwall", "plank", "dplank",
		"dpaint", "rpaint", "paint"]
const STONE := ["ashlar", "cobble", "found", "brick", "flint", "mortar", "pot", "stone", "dstone", "drystone",
		"basalt", "rubble", "soot"]
const GONE := ["pane", "glass", "lamp", "ember", "flower", "leaf", "linen", "quilt", "rug", "lead", "rope",
		"tuft", "fern", "soil", "crop", "wheat", "moss", "skin", "hair", "tunic", "belt", "trous", "boot", "eye"]

var pal: VoxelPalette
var _group := PackedStringArray()      # id -> group name
var _solid := PackedByteArray()        # id -> 1 if solid (sway <= 0)


func _init(palette: VoxelPalette) -> void:
	pal = palette
	_group.resize(256)
	for g: StringName in pal.groups:
		for id: int in pal.groups[g]:
			_group[id] = String(g)
	_solid.resize(256)
	_solid.fill(0)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		_solid[i] = 1 if float(entries[i][1]) <= 0.0 else 0


static func _seed32(s: int) -> int:
	return int((s ^ (s >> 31)) & 0x7FFFFFFF)


## -> {vol, size, y0, lo, hi, ground: Rect2i, all: Rect2i, top, bottom, door, kind, log, plan, builder?, hash}
func realize(plan: BuildingPlan, st: BuildingState) -> Dictionary:
	var r: Dictionary
	match plan.type:
		&"well":
			r = _well(plan)
		&"wayside_shrine":
			r = _shrine(plan)
		_:
			r = _cottage(plan, st)
	_measure(r)
	r.hash = fnv64((r.vol as VoxelVolume).get_data())
	return r


# ------------------------------------------------------------------ cottages, farmsteads, barns

func _cottage(plan: BuildingPlan, st: BuildingState) -> Dictionary:
	var up := int(plan.upper.get("h", 0)) + 8 if plan.storeys > 1.0 else 0
	var wing_d := int(plan.wing.get("depth", 0)) * plan.bay if not plan.wing.is_empty() else 0
	var span := plan.length_z() + plan.jetty_s() + plan.jetty_n() + 2 * plan.eave
	var roof_h := ceili(float(span) * 0.5 * plan.pitch) + 28
	var size := Vector3i(plan.length_x() + 2 * OX, OY + plan.plate + up + roof_h, plan.length_z() + OZ + wing_d + 32)
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	var log: Array = []
	if st.kind == &"cleared":
		_footings(vol, plan)
		log.append("cleared: robbed stone footings, hearth base, rubble and clumped weeds")
		var cx := OX + plan.length_x() / 2
		var cz := OZ + plan.length_z()
		return {vol = vol, size = size, y0 = OY,
				door = {at = Vector3i(cx, OY, cz), w = 16, has_door = false},
				kind = &"cleared", log = log, plan = plan}
	var build_pal := VoxelPalette.new(&"cottage")
	build_pal.apply_to(vol)
	var saved_interior: Dictionary = plan.interior.duplicate(true)
	var c := CottageBuilder.new(vol, build_pal, plan, Vector3i(OX, OY, OZ))
	c.build()
	plan.interior = saved_interior
	# Remap cottage palette IDs -> HamletPalette IDs so furniture & walls match self.pal 1:1.
	var remap := HamletPalette.build_remap(build_pal, pal)
	var vdata := vol.get_data()
	for i in vdata.size():
		var vv := vdata[i]
		if vv != 0:
			vdata[i] = remap[vv]
	vol.set_data(vdata)
	pal.apply_to(vol)
	c.pal = pal
	var door := {}
	for d: Dictionary in c.anchors.get(&"doors", []):
		if str(d.kind) == "front":
			var at: Vector3i = d.at
			door = {at = at, w = int(d.w), steps = c._steps_depth(), has_door = true}
	if plan.type == &"barn":
		_barn_interior(vol, c)
		log.append("barn: living interior cleared, hay and stores")
	if st.kind == &"rebuilt":
		_rebuilt_band(vol, c, st)
		log.append("rebuilt: era %d band over sooted plinth" % st.era)
	if st.kind == &"ruin":
		_burn(vol, c, door)
		log.append("ruin: burned open timber skeleton and ash floor")
	elif st.abandoned or st.worn:
		_decay(vol, c)
		log.append("abandoned/worn: boarded lights, moss and damp")
	return {vol = vol, size = size, y0 = OY, door = door, kind = st.kind, log = log, plan = plan, builder = c}


## A barn: clear the full interior margin-to-margin (x0+1..x1-1, z0+1..z1-1), reset stale living anchors,
## and dress hay mounds and canvas sacks cleanly against the rear and gable wall.
func _barn_interior(vol: VoxelVolume, c: CottageBuilder) -> void:
	var y1 := c.y0 + c.plan.plate - 1
	vol.fill_box(Vector3i(c.x0 + 1, c.y0 + 7, c.z0 + 1), Vector3i(c.x1 - 1, y1, c.z1 - 1), 0)
	c.anchors[&"uses"] = []
	c.anchors[&"pieces"] = []
	c.anchors[&"candles"] = []
	c.anchors[&"hearth"] = []
	c.anchors[&"lamps"] = []
	var s32 := _seed32(c.plan.seed)
	var hay := PackedInt32Array(pal.groups[&"hay"])
	var n := maxi(2, (c.x1 - c.x0) / 28)
	for i in n:
		var hx := c.x0 + 10 + (c.x1 - c.x0 - 20) * (i + 0.5) / n
		vol.fill_blob(Vector3(hx, c.y0 + 9, c.z0 + 9), Vector3(9, 7, 6), hay, 0.2, s32 + i, true)
	for k in 3:                                          # sacks against the west gable
		var sx := c.x0 + 4
		var sz := c.z0 + 14 + k * 7
		vol.fill_box(Vector3i(sx, c.y0 + 7, sz), Vector3i(sx + 4, c.y0 + 11, sz + 4), pal.groups[&"canvas"][k % 3])


## The cleared plot: robbed stone footing courses (0..3 vox proud, organically broken), a surviving stone
## hearth pad with ash traces on the east gable, scattered low rubble mounds, and clumped weeds/grass tufts.
func _footings(vol: VoxelVolume, plan: BuildingPlan) -> void:
	var x1 := OX + plan.length_x()
	var z1 := OZ + plan.length_z()
	var s32 := _seed32(plan.seed) & 0xFFFF
	var stone_g: StringName = &"drystone" if pal.groups.has(&"drystone") else &"found"
	var rub_g: StringName = &"rubble" if pal.groups.has(&"rubble") else &"cobble"
	# 1. Robbed foundation wall perimeter (3 voxels wide, varied broken courses 0..3 proud via smooth noise).
	for z in range(OZ, z1 + 1):
		for x in range(OX, x1 + 1):
			var edge := x <= OX + 2 or x >= x1 - 2 or z <= OZ + 2 or z >= z1 - 2
			if edge:
				var wn := VoxelVolume.value_noise(float(x) / 11.0, float(z) / 11.0, s32 + 13)
				var corner := (x <= OX + 5 or x >= x1 - 5) and (z <= OZ + 5 or z >= z1 - 5)
				var h := -1
				if corner or wn > 0.34:
					h = 0 if wn < 0.52 else (1 if wn < 0.72 else 2)
					if corner and wn > 0.62:
						h = 3
				vol.fill_column(x, z, OY - 3, OY + h, pal.pick(stone_g, x, h, z))
				# Moss cap on surviving low stones.
				if h >= 0 and VoxelVolume.value_noise(float(x) / 7.0, float(z) / 7.0, s32 + 29) > 0.66:
					vol.set_voxel(x, OY + h, z, pal.pick(&"moss", x, h, z))
			else:
				var sn := VoxelVolume.value_noise(float(x) / 14.0, float(z) / 14.0, s32 + 5)
				var g_mat: StringName = &"dirt" if sn < 0.35 else (&"moss" if sn > 0.78 else &"soil")
				vol.fill_column(x, z, OY - 3, OY - 1, pal.pick(g_mat, x, 0, z))
				# Natural clumped weeds & tall tufts (thresholded smooth noise patches, zero uniform pixel stippling).
				var clump := VoxelVolume.value_noise(float(x) / 10.0, float(z) / 10.0, s32 + 41)
				if clump > 0.62:
					var h3 := VoxelVolume.hash3(x, 7, z)
					if h3 < (clump - 0.58) * 1.45:
						var tall := 1 + int(VoxelVolume.hash3(x, 19, z) * 3.0)
						var wg: StringName = &"weed" if h3 < 0.35 else &"tuft"
						for yy in range(0, tall):
							vol.set_voxel(x, OY + yy, z, pal.pick(wg, x, yy + 1, z))
	# 2. Surviving stone hearth & chimney base stump on the east gable end (walkable low stone slab + ash).
	var hz := (OZ + z1) / 2
	for z in range(hz - 7, hz + 8):
		for x in range(x1 - 7, x1 + 2):
			var back := x >= x1 - 2 or z <= hz - 6 or z >= hz + 6
			var top_h := 2 if back else 0
			vol.fill_column(x, z, OY - 3, OY + top_h, pal.pick(stone_g if back else &"ashlar", x, top_h, z))
			if not back and VoxelVolume.hash3(x, 3, z) < 0.65:
				vol.set_voxel(x, OY, z, pal.pick(&"ash", x, 0, z))
	# 3. Scattered low fallen rubble mounds near corners (height <= 3, walkable).
	var rub_ids := PackedInt32Array((pal.groups[rub_g] as Array) + (pal.groups[&"found"] as Array))
	var mounds := [
		Vector3(float(OX + 7), float(OY), float(OZ + 7)),
		Vector3(float(x1 - 7), float(OY), float(z1 - 7)),
		Vector3(float(OX + 8), float(OY), float(z1 - 8)),
	]
	for i in mounds.size():
		vol.fill_blob(mounds[i], Vector3(4.2, 2.2, 3.8), rub_ids, 0.32, s32 + 70 + i, true)


## Rebuilt: older fire-sooted stone plinth preserved at the base, contrasting fresh newer material band above
## the mid-rail (STYLE_RULES §8, STRUCTURES §8.6, COTTAGE_GRAMMAR.md).
func _rebuilt_band(vol: VoxelVolume, c: CottageBuilder, st: BuildingState) -> void:
	var size := vol.get_size()
	var data := vol.get_data()
	var sx := size.x
	var sxz := size.x * size.z
	var soot_g: StringName = &"soot" if pal.groups.has(&"soot") else &"dstone"
	var dst: Array = pal.groups[soot_g]
	var band_g: StringName = &"whitewash" if str(c.plan.materials.plaster) != "whitewash" else &"ochre"
	if c.plan.type == &"barn":
		band_g = &"freshoak" if pal.groups.has(&"freshoak") else &"oak"
	var band_ids: Array = pal.groups.get(band_g, pal.groups[&"whitewash"])
	var band_y := c.y0 + (34 if c.plan.storeys < 2.0 else c.plan.plate + 3)
	for y in range(maxi(0, c.y0 - 4), size.y):
		for z in size.z:
			var row := y * sxz + z * sx
			for x in sx:
				var id := data[row + x]
				if id == 0:
					continue
				var g := _group[id]
				var h := VoxelVolume.hash3(x, y, z)
				if y <= c.y0 + 5 and g in STONE:
					# Surviving old fire-darkened stone footing below the new sill.
					if h < 0.55:
						data[row + x] = dst[int(h * float(dst.size())) % dst.size()]
				elif y >= band_y and y <= c.wall_top and g in INFILL:
					# Newer rebuilt material band above the mid-rail / upper storey.
					data[row + x] = band_ids[(x / 3 + y / 3 + st.era) % band_ids.size()]
	vol.set_data(data)


## Burned: STYLE_RULES §8 "Burnt" — structural burn ops (NEVER per-voxel confetti noise!):
##   - Bay posts, corner posts, sill beam, and wall plate survive as charred timber.
##   - Plaster AND weatherboarded plank infill panels between bay posts burn cleanly away into open air
##     (checking post alignment along each wall's TANGENT axis only, so exterior barn walls actually open up!).
##   - Roof covering burns away, leaving continuous charred rafters on the bay lines (optionally snapped cleanly
##     above a per-bay collapse height while remaining rooted at the wall plate).
##   - Upper floors/furniture/glass/curtains burn away to an ash floor with low charred rubble off the D4 door zone.
##   - 6-connected ground-support BFS prune guarantees ZERO floating voxels or floating iron door hinges.
func _burn(vol: VoxelVolume, c: CottageBuilder, door: Dictionary) -> void:
	var metal := String(pal.made_of(&"metal"))
	var char_ids: Array = pal.groups[&"char"]
	var ash_ids: Array = pal.groups[&"ash"]
	var soot_g: StringName = &"soot" if pal.groups.has(&"soot") else &"dstone"
	var dst: Array = pal.groups[soot_g]
	var size := vol.get_size()
	var data := vol.get_data()
	var sx := size.x
	var sxz := size.x * size.z
	var floor_y := c.y0 + 6
	var bay := maxi(1, c.plan.bay)
	var s32 := _seed32(c.plan.seed)

	# Precompute deterministic per-bay rafter survival cap (whole rafter sections, never per-voxel noise!).
	var n_bays := maxi(1, c.plan.bays_x + 2)
	var rafter_cap := PackedInt32Array()
	rafter_cap.resize(n_bays + 1)
	for bi in range(n_bays + 1):
		var rh := VoxelVolume.hash3(s32 & 0xFFFF, bi * 13 + 5, 71)
		if bi == 0 or bi == n_bays:
			rafter_cap[bi] = c.wall_top + 44                # gable frames stand tallest
		elif rh < 0.25:
			rafter_cap[bi] = c.wall_top + 14                # collapsed mid-span rafter
		elif rh < 0.60:
			rafter_cap[bi] = c.wall_top + 26                # half-burned rafter
		else:
			rafter_cap[bi] = c.wall_top + 44                # full charred rafter to ridge

	for y in range(maxi(0, c.y0 - 8), size.y):
		for z in size.z:
			var row := y * sxz + z * sx
			for x in sx:
				var id := data[row + x]
				if id == 0:
					continue
				var g := _group[id]
				var h := VoxelVolume.hash3(x, y, z)
				var nid := id
				var in_main := x > c.x0 + 1 and x < c.x1 - 1 and z > c.z0 + 1 and z < c.z1 - 1
				# Check bay-post alignment along each exterior wall's TANGENT axis only!
				var on_x_wall := x <= c.x0 + 1 or x >= c.x1 - 1
				var on_z_wall := z <= c.z0 + 1 or z >= c.z1 - 1
				var near_post := false
				if on_x_wall and on_z_wall:
					near_post = true
				elif on_x_wall:
					near_post = posmod(z - c.z0, bay) <= 1 or (c.z1 - z) <= 1
				elif on_z_wall:
					near_post = posmod(x - c.x0, bay) <= 1 or (c.x1 - x) <= 1
				else:
					near_post = posmod(x - c.x0, bay) <= 1 and posmod(z - c.z0, bay) <= 1

				var at_sill := y <= floor_y + 2
				var at_plate := y >= c.wall_top - 2 and y <= c.wall_top + 1
				# Weatherboarded barn plank panels between bay posts burn out cleanly into open air!
				var is_panel_plank := g == "plank" and y > floor_y and (
						(not near_post and not at_sill and not at_plate) or y > c.wall_top + 1)

				if g in ROOF:
					# Continuous charred rafters on bay lines, clipped cleanly at per-bay survival height.
					var on_bay := posmod(x - c.x0, bay) <= 1 and x >= c.x0 - 1 and x <= c.x1 + 1
					var bi := clampi((x - c.x0 + 1) / bay, 0, n_bays)
					if on_bay and y <= rafter_cap[bi]:
						nid = char_ids[(x + y) % char_ids.size()]
					else:
						nid = 0
				elif g in INFILL or is_panel_plank:
					# Burn away plaster & weatherboarded plank infill panels cleanly, keeping only low sill-attached stubs.
					var low_stub := y <= floor_y + 3 and ((posmod(x + z, 7) < 4) or near_post)
					nid = char_ids[(x + y + z) % char_ids.size()] if low_stub else 0
				elif g in GONE:
					nid = 0
				elif g in TIMBER:
					if y == floor_y:
						nid = ash_ids[(x + z) % ash_ids.size()]
					elif y > floor_y and in_main:
						nid = 0                           # upper floors, stairs and interior wood burned through
					elif y > c.wall_top + 1 and not near_post:
						nid = 0                           # gable infill boards burned away, keep corner/bay framing
					else:
						nid = char_ids[(x + y + z) % char_ids.size()]
				elif g in STONE:
					nid = dst[(x + y + z) % dst.size()] if y > c.y0 + 3 and h < 0.52 else id
				elif g == metal:
					# Keep the metal only if not floating inside burned-out door/lamp openings (final BFS prune guarantees 0 floaters).
					nid = 0 if (y > floor_y + 2 and not near_post) else id
				else:
					nid = 0
				if nid != id:
					data[row + x] = nid
	vol.set_data(data)

	# Charred rubble on the floor (low: <= 3, a step), away from the doorway keep-clear zone.
	var dz := c.z1 - 22
	var door_x := float((door.at as Vector3i).x) if door.has("at") else float((c.x0 + c.x1) / 2)
	for i in 5:
		var rx := c.x0 + 6 + int(VoxelVolume.hash3(s32, i, 1) * maxi(1, c.x1 - c.x0 - 12))
		var rz := c.z0 + 6 + int(VoxelVolume.hash3(s32, i, 2) * maxi(1, c.z1 - c.z0 - 12))
		if absf(rx - door_x) < 15.0 and rz > dz:
			continue
		vol.fill_blob(Vector3(rx, floor_y + 1.0, rz), Vector3(4.5, 2.0, 3.5), PackedInt32Array(char_ids + ash_ids), 0.3, s32 + i, true)

	# 6-connected ground-support BFS prune: removes ANY disconnected rafter tip, iron hinge, or charred speck.
	_prune_floating(vol, OY)

	# Clear stale living-room anchors on burned ruins.
	c.anchors[&"uses"] = []
	c.anchors[&"pieces"] = []
	c.anchors[&"stairs"] = []
	c.anchors[&"lamps"] = []
	c.anchors[&"candles"] = []
	c.anchors[&"hearth"] = []


## Abandoned / worn: boarded and broken lights, the fire and lamps out, holes and moss in the roof, damp at the
## foot of the walls, flower boxes gone to seed. 6-connected prune ensures roof holes leave zero floating specks.
func _decay(vol: VoxelVolume, c: CottageBuilder) -> void:
	var size := vol.get_size()
	var data := vol.get_data()
	var sx := size.x
	var sxz := size.x * size.z
	var plank: Array = pal.groups[&"plank"]
	var moss: Array = pal.groups[&"moss"]
	var mud: Array = pal.groups[&"mud"]
	var ash: Array = pal.groups[&"ash"]
	var iron: Array = pal.groups[pal.made_of(&"metal")]
	var weed: Array = pal.groups[&"weed"]
	var s16 := _seed32(c.plan.seed) & 0xFFFF
	for y in range(maxi(0, c.y0 - 8), size.y):
		for z in size.z:
			var row := y * sxz + z * sx
			for x in sx:
				var id := data[row + x]
				if id == 0:
					continue
				var g := _group[id]
				var nid := id
				var h := VoxelVolume.hash3(x, y, z)
				match g:
					"pane":
						var w := VoxelVolume.hash3(x / 4, y / 6, z / 4)
						nid = plank[(y / 2) % plank.size()] if w < 0.45 else (0 if w < 0.7 else id)
					"lamp":
						nid = iron[0]
					"ember":
						nid = ash[int(h * 3.0) % ash.size()]
					"flower":
						nid = weed[int(h * 3.0) % weed.size()]
					_:
						if g in ROOF:
							var patch := VoxelVolume.value_noise(x / 9.0, z / 9.0, s16)
							if patch < 0.12 and y > c.wall_top + 4:
								nid = 0
							elif patch > 0.62 and h < 0.55:
								nid = moss[int(h * 3.0) % moss.size()]
						elif g in INFILL and y < c.y0 + 18 and h < 0.35:
							nid = mud[int(h * 3.0) % mud.size()]
				if nid != id:
					data[row + x] = nid
	vol.set_data(data)
	_prune_floating(vol, OY)


## 6-connected ground-support BFS prune: keeps only voxels 6-connected to grounded solid voxels (`y <= ground_y`).
## Swaying walk-through voxels (`_solid[id] == 0`) sitting directly on top of a kept voxel are preserved too.
func _prune_floating(vol: VoxelVolume, ground_y: int) -> int:
	var sz := vol.get_size()
	var sx := sz.x
	var sy := sz.y
	var szz := sz.z
	var sxz := sx * szz
	var data := vol.get_data()
	var total := data.size()
	var keep := PackedByteArray()
	keep.resize(total)
	var queue := PackedInt32Array()
	# Seed from all grounded non-air voxels at y <= ground_y.
	var max_seed_y := mini(sy - 1, ground_y)
	for y in range(0, max_seed_y + 1):
		var by := y * sxz
		for i in range(by, by + sxz):
			if data[i] != 0 and _solid[data[i]] == 1:
				keep[i] = 1
				queue.append(i)
	var head := 0
	while head < queue.size():
		var idx := queue[head]
		head += 1
		var y := idx / sxz
		var rem := idx - y * sxz
		var z := rem / sx
		var x := rem - z * sx
		if x > 0:
			var n := idx - 1
			if keep[n] == 0 and data[n] != 0 and _solid[data[n]] == 1:
				keep[n] = 1; queue.append(n)
		if x + 1 < sx:
			var n := idx + 1
			if keep[n] == 0 and data[n] != 0 and _solid[data[n]] == 1:
				keep[n] = 1; queue.append(n)
		if z > 0:
			var n := idx - sx
			if keep[n] == 0 and data[n] != 0 and _solid[data[n]] == 1:
				keep[n] = 1; queue.append(n)
		if z + 1 < szz:
			var n := idx + sx
			if keep[n] == 0 and data[n] != 0 and _solid[data[n]] == 1:
				keep[n] = 1; queue.append(n)
		if y > 0:
			var n := idx - sxz
			if keep[n] == 0 and data[n] != 0 and _solid[data[n]] == 1:
				keep[n] = 1; queue.append(n)
		if y + 1 < sy:
			var n := idx + sxz
			if keep[n] == 0 and data[n] != 0 and _solid[data[n]] == 1:
				keep[n] = 1; queue.append(n)
	# Also keep non-solid swaying decor (e.g. flower box weeds) sitting on top of kept solid voxels.
	var removed := 0
	for y in range(max_seed_y + 1, sy):
		var by := y * sxz
		for i in range(by, by + sxz):
			var id := data[i]
			if id == 0:
				continue
			if _solid[id] == 1:
				if keep[i] == 0:
					data[i] = 0
					removed += 1
			else:
				if keep[i - sxz] == 1 or (y > 1 and data[i - sxz] != 0 and _solid[data[i - sxz]] == 0):
					keep[i] = 1
				else:
					data[i] = 0
					removed += 1
	if removed > 0:
		vol.set_data(data)
	return removed


# ------------------------------------------------------------------ well and wayside shrine (kit builders)

## The green's well: a stone ring, dark water two below the coping inside a filled shaft (no open pit to fall
## into), full-height timber posts solidly connected to the gable roof & ridge beam, windlass, rope and bucket.
func _well(plan: BuildingPlan) -> Dictionary:
	var size := Vector3i(64, OY + 60, 64)
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	var cx := 32
	var cz := 32
	var y := OY
	# Stone curb ring + filled dark shaft.
	for yy in range(y - 4, y + 10):
		for oz in range(-8, 9):
			for ox in range(-8, 9):
				var d := sqrt(ox * ox + oz * oz)
				if d <= 7.5 and d > 4.6:
					vol.set_voxel(cx + ox, yy, cz + oz, Masonry.ashlar(pal, cx + ox, yy, cz + oz) if yy < y + 9 else pal.groups[&"ashlar"][3])
				elif d <= 4.6 and yy <= y + 6:
					vol.set_voxel(cx + ox, yy, cz + oz, pal.groups[&"mud"][2] if yy < y + 6 else pal.groups[&"slate"][3])
	# Two 2x2 oak posts rising from the stone curb (y+8) ALL the way up into the ridge beam (y+35), 100% 6-connected!
	for px: int in [cx - 8, cx + 7]:
		for yy in range(y + 8, y + 36):
			for k in 4:
				vol.set_voxel(px + (k & 1), yy, cz + (k >> 1), pal.pick(&"oak", px, yy / 5, cz))
		# Tie beam spanning across the gable under the eaves (z = cz-7..cz+8 at y+28..29) so both slopes rest solidly on posts!
		for oz in range(-7, 9):
			vol.set_voxel(px, y + 28, cz + oz, pal.pick(&"oak", px, 28, cz + oz))
			vol.set_voxel(px + 1, y + 28, cz + oz, pal.pick(&"oak", px + 1, 28, cz + oz))
	# Windlass axle spanning between the two posts.
	for x in range(cx - 8, cx + 9):
		vol.set_voxel(x, y + 24, cz, pal.pick(&"oak", x / 5, 24, cz))
	# Solid ridge beam connecting the two post tops along x.
	for x in range(cx - 11, cx + 12):
		vol.set_voxel(x, y + 35, cz, pal.pick(&"oak", x / 4, 35, cz))
		vol.set_voxel(x, y + 34, cz, pal.pick(&"oak", x / 4, 34, cz))
	# Pitched plank roof (2 voxels thick in y so diagonal courses are strictly 6-connected, zero gaps!).
	for k in 9:
		for x in range(cx - 11, cx + 12):
			var edge_x := x == cx - 11 or x == cx + 11
			var vid := pal.pick(&"oak", x, k, cz) if edge_x else pal.pick(&"plank", x, k, cz)
			for zs: int in [cz - 8 + k, cz + 8 - k]:
				vol.set_voxel(x, y + 27 + k, zs, vid)
				vol.set_voxel(x, y + 28 + k, zs, vid)
	# Rope & wooden bucket hanging from the windlass (6-connected from y+24 down to bucket at y+10..13).
	for yy in range(y + 14, y + 24):
		vol.set_voxel(cx, yy, cz, pal.groups[&"rope"][yy % 2])
	for yy in range(y + 10, y + 14):
		for oz in range(-2, 3):
			for ox in range(-2, 3):
				if absi(ox) + absi(oz) <= 3:
					vol.set_voxel(cx + ox, yy, cz + oz, pal.groups[pal.made_of(&"metal")][0] if yy == y + 13 else pal.pick(&"plank", ox, yy, oz))
	return {vol = vol, size = size, y0 = OY,
			door = {at = Vector3i(cx, y, cz + 10), w = 16, steps = 0, has_door = false},
			kind = &"standing", log = ["well"], plan = plan}


## A wayside shrine: a stepped stone base, a carved oak post extending solidly into its gabled shingle hood
## (100% 6-connected, zero floating roof!), an offering bowl, a candle and flowers. Front (+z) is where you kneel.
func _shrine(plan: BuildingPlan) -> Dictionary:
	var size := Vector3i(64, OY + 70, 64)
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	var cx := 32
	var cz := 30
	var y := OY
	for yy in range(y - 4, y + 3):                       # two low courses (rises 3 + 3), the top 12 x 10
		var ext := 9 if yy < y + 1 else 6
		for z in range(cz - ext, cz + ext + 1):
			for x in range(cx - ext - 2, cx + ext + 3):
				vol.set_voxel(x, yy, z, Masonry.ashlar(pal, x, yy, z))
	# Central 4x4 oak post rising ALL the way up into the hood apex (y+3..y+34) so hood is solidly supported!
	for yy in range(y + 3, y + 35):
		for k in 16:
			vol.set_voxel(cx - 2 + (k & 3), yy, cz - 2 + (k >> 2), pal.pick(&"oak", k & 3, yy / 4, k >> 2))
	# Timber bracket & fascia framing the hood underside (y+28..y+29, connects post to eaves solidly!).
	for x in range(cx - 6, cx + 6):
		for z in range(cz - 5, cz + 5):
			if x >= cx - 2 and x <= cx + 1:
				vol.set_voxel(x, y + 29, z, pal.pick(&"oak", x, 29, z))
			if z >= cz - 2 and z <= cz + 1:
				vol.set_voxel(x, y + 29, z, pal.pick(&"oak", x, 29, z))
				vol.set_voxel(x, y + 34, z, pal.pick(&"oak", x, 34, z))
	for yy in range(y + 18, y + 26):                     # the niche, cut into the post's front
		for x in range(cx - 1, cx + 1):
			vol.set_voxel(x, yy, cz + 1, 0)
	vol.set_voxel(cx - 1, y + 18, cz + 1, pal.groups[&"lamp"][0])   # a candle in the niche
	# Gabled shingle hood (2 voxels thick in y so diagonal courses are strictly 6-connected to ridge & bracket!).
	for k in 7:
		for x in range(cx - 6, cx + 6):
			for zs: int in [cz - 6 + k, cz + 5 - k]:
				vol.set_voxel(x, y + 29 + k, zs, pal.pick(&"shingle", x, k, zs))
				vol.set_voxel(x, y + 30 + k, zs, pal.pick(&"shingle", x, k + 1, zs))
	for x in range(cx - 4, cx + 4):                      # an offering bowl and flowers on the top course
		vol.set_voxel(x, y + 3, cz + 5, pal.groups[&"pot"][x % 2])
	for x: int in [cx - 5, cx + 4]:
		vol.set_voxel(x, y + 3, cz + 4, pal.groups[&"flower"][(x / 3) % 4])
		vol.set_voxel(x, y + 4, cz + 4, pal.groups[&"flower"][(x / 2) % 4])
	return {vol = vol, size = size, y0 = OY,
			door = {at = Vector3i(cx, y, cz + 12), w = 20, steps = 0, has_door = false},
			kind = &"standing", log = ["wayside shrine"], plan = plan}


# ------------------------------------------------------------------ rotation & stamping (COTTAGE_GRAMMAR.md §1.3)

## Local (prefab) column -> rotated column for a facing; W, D = the local bbox size (x, z).
## Identical convention to CottageGrammar.rot (front = +z -> south).
static func rot(facing: StringName, lx: int, lz: int, W: int, D: int) -> Vector2i:
	match facing:
		&"north":
			return Vector2i(W - 1 - lx, D - 1 - lz)
		&"east":
			return Vector2i(lz, W - 1 - lx)
		&"west":
			return Vector2i(D - 1 - lz, lx)
	return Vector2i(lx, lz)


static func rot_dir(facing: StringName, d: Vector3i) -> Vector3i:
	var a := rot(facing, d.x, d.z, 1, 1) - rot(facing, 0, 0, 1, 1)
	return Vector3i(a.x, d.y, a.y)


## Fast deterministic 64-bit hash over prefab bytes via native SHA-256 (first 8 bytes LE).
static func fnv64(data: PackedByteArray) -> int:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(data)
	var d := hc.finish()
	var h := 0
	for i in 8:
		h |= (int(d[i]) << (i * 8))
	return h


## Stamp a realized prefab into `world` strictly inside `plan.lot`, rotated to `plan.facing`.
## origin = (lot_x0, ground_y, lot_z0) where ground_y = first air voxel above solid terrain.
## Returns the docs/COTTAGE_GRAMMAR.md §1.3 dictionary.
func stamp(plan: BuildingPlan, r: Dictionary, world: VoxelVolume, origin: Vector3i, opts := {}) -> Dictionary:
	var vol: VoxelVolume = r.vol
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var W := maxi(1, hi.x - lo.x + 1)
	var D := maxi(1, hi.z - lo.z + 1)
	var facing: StringName = StringName(opts.get("force_facing", CottageGrammar.plan_facing(plan)))
	var lot_r := CottageGrammar.plan_lot(plan)
	var lot_sz := lot_r.size if lot_r.size != Vector2i.ZERO else Vector2i(224, 224)
	var lot := Rect2i(origin.x, origin.z, lot_sz.x, lot_sz.y)
	var RW := W if facing in [&"south", &"north"] else D
	var RD := D if facing in [&"south", &"north"] else W
	var is_small := plan.type == &"well" or plan.type == &"wayside_shrine"
	var deep_avail := lot.size.y if facing in [&"south", &"north"] else lot.size.x
	var want_sb := 0 if plan.type == &"well" else (SETBACK if not is_small else mini(SETBACK, maxi(4, (mini(lot.size.x, lot.size.y) - maxi(RW, RD)) / 2)))
	var setback := mini(want_sb, maxi(1, (deep_avail - (RD if facing in [&"south", &"north"] else RW)) / 2))
	var base := Vector2i.ZERO
	if plan.type == &"well":
		base = Vector2i(lot.position.x + (lot.size.x - RW) / 2, lot.position.y + (lot.size.y - RD) / 2)
	else:
		match facing:
			&"south":
				base = Vector2i(lot.position.x + (lot.size.x - RW) / 2, lot.end.y - setback - RD)
			&"north":
				base = Vector2i(lot.position.x + (lot.size.x - RW) / 2, lot.position.y + setback)
			&"east":
				base = Vector2i(lot.end.x - setback - RW, lot.position.y + (lot.size.y - RD) / 2)
			&"west":
				base = Vector2i(lot.position.x + setback, lot.position.y + (lot.size.y - RD) / 2)
	# Clamp strictly inside lot so no voxel can ever escape the lot boundary.
	base.x = clampi(base.x, lot.position.x, maxi(lot.position.x, lot.end.x - RW))
	base.y = clampi(base.y, lot.position.y, maxi(lot.position.y, lot.end.y - RD))
	var dy := origin.y - int(r.y0)
	var L := func(p: Vector3i) -> Vector3i:
		var q := rot(facing, p.x - lo.x, p.z - lo.z, W, D)
		return Vector3i(base.x + q.x, p.y + dy, base.y + q.y)
	var fdir := rot_dir(facing, Vector3i(0, 0, 1))
	var door_info: Dictionary = r.door
	var door_l: Vector3i = door_info.get("at", Vector3i((lo.x + hi.x) / 2, int(r.y0), hi.z))
	var door_w: Vector3i = L.call(door_l)
	var foot := Rect2i(base, Vector2i(RW, RD)).intersection(lot)
	# Ground pad guarantee (matches CottageGrammar.stamp): solid >= 10 deep under footprint & approach, clear above.
	var pad := foot.grow(4).intersection(lot)
	var lat := Vector3i(absi(fdir.z), 0, absi(fdir.x))
	var appr := Rect2i(Vector2i(door_w.x, door_w.z) - Vector2i(lat.x, lat.z) * 10, Vector2i.ONE).expand(
			Vector2i(door_w.x, door_w.z) + Vector2i(lat.x, lat.z) * 10 + Vector2i(fdir.x, fdir.z) * (setback + RD))
	appr = appr.intersection(lot)
	var ground_id: int = int(opts.get("ground_id", pal.groups[&"dirt"][0]))
	var wsz := world.get_size()
	var clear_top := mini(wsz.y - 1, origin.y + (hi.y - int(r.y0)) + 4)
	for rect: Rect2i in [pad, appr]:
		var rx0 := maxi(0, rect.position.x)
		var rz0 := maxi(0, rect.position.y)
		var rx1 := mini(wsz.x, rect.end.x) - 1
		var rz1 := mini(wsz.z, rect.end.y) - 1
		if rx1 < rx0 or rz1 < rz0:
			continue
		if origin.y <= clear_top:
			world.fill_box(Vector3i(rx0, origin.y, rz0), Vector3i(rx1, clear_top, rz1), 0)
		var y_bot := maxi(0, origin.y - 10)
		for z in range(rz0, rz1 + 1):
			for x in range(rx0, rx1 + 1):
				if world.get_voxel(x, origin.y - 1, z) == 0:
					world.fill_column(x, z, y_bot, origin.y - 1, ground_id)
	# Blit rotated prefab into world (strictly inside lot).
	var data := vol.get_data()
	var size: Vector3i = r.size
	var sx := size.x
	var sz := size.z
	for y in range(lo.y, hi.y + 1):
		var wy := y + dy
		if wy < 0 or wy >= wsz.y:
			continue
		for z in range(lo.z, hi.z + 1):
			var row := sx * (z + sz * y)
			for x in range(lo.x, hi.x + 1):
				var id := data[row + x]
				if id != 0:
					var q := rot(facing, x - lo.x, z - lo.z, W, D)
					var wx := base.x + q.x
					var wz := base.y + q.y
					if wx >= lot.position.x and wx < lot.end.x and wz >= lot.position.y and wz < lot.end.y:
						world.set_voxel(wx, wy, wz, id)
	# Compute rotated ground footprint (clamped strictly inside lot).
	var gr_l: Rect2i = r.ground
	var ground_fp := foot
	if gr_l.size.x > 0 and gr_l.size.y > 0:
		var ga: Vector3i = L.call(Vector3i(gr_l.position.x, int(r.y0), gr_l.position.y))
		var gb: Vector3i = L.call(Vector3i(gr_l.end.x - 1, int(r.y0), gr_l.end.y - 1))
		ground_fp = Rect2i(Vector2i(mini(ga.x, gb.x), mini(ga.z, gb.z)),
				Vector2i(absi(ga.x - gb.x) + 1, absi(ga.z - gb.z) + 1)).intersection(lot)
	# Floors, stair_links, anchors (matching COTTAGE_GRAMMAR.md §1.3).
	var floors: Array = []
	var stair_links: Array = []
	var world_anchors := {}
	if r.has("builder") and is_instance_valid(r.builder):
		var c: CottageBuilder = r.builder
		var G := c.y0 + 7
		var rooms := _room_rects(plan, c)
		var g_rect := Rect2i()
		for k: String in rooms:
			if k != "up":
				g_rect = rooms[k] if g_rect.size == Vector2i.ZERO else g_rect.merge(rooms[k])
		var levels: Array = [[G, g_rect]]
		if float(c._up_h) > 0 and str(r.kind) != "ruin":
			levels.append([c._y_up, rooms.up])
		for lv: Array in levels:
			var lr: Rect2i = lv[1]
			var a: Vector3i = L.call(Vector3i(lr.position.x, 0, lr.position.y))
			var bq: Vector3i = L.call(Vector3i(lr.end.x - 1, 0, lr.end.y - 1))
			floors.append({y = int(lv[0]) + dy,
					walkable_cells_bbox = Rect2i(Vector2i(mini(a.x, bq.x), mini(a.z, bq.z)),
							Vector2i(absi(a.x - bq.x) + 1, absi(a.z - bq.z) + 1))})
		if str(r.kind) != "ruin":
			for s: Dictionary in c.anchors.get(&"stairs", []):
				if s.is_empty():
					continue
				var f0: Vector2i = s.foot[0]
				var t0: Vector2i = s.top
				stair_links.append({from = L.call(Vector3i(f0.x, G, f0.y)), to = L.call(Vector3i(t0.x, c._y_up, t0.y))})
		world_anchors = _world_anchors(c.anchors, L, facing)
	else:
		floors.append({y = origin.y, walkable_cells_bbox = ground_fp})
	var step_dist := int(door_info.get("steps", 12)) + 12
	var street: Vector3i = door_w + fdir * step_dist
	street.y = origin.y
	street.x = clampi(street.x, lot.position.x + 1, lot.end.x - 2)
	street.z = clampi(street.z, lot.position.y + 1, lot.end.y - 2)
	return {
		door_world_pos = door_w,
		door_facing = fdir,
		facing = facing,
		has_door = bool(door_info.get("has_door", false)),
		floors = floors,
		stair_links = stair_links,
		street = street,
		footprint = foot,
		ground_footprint = ground_fp,
		lot = lot,
		hash = r.hash,
		anchors = world_anchors,
		kind = r.kind,
		state = CottageGrammar.plan_state_info(plan),
		log = r.log,
	}


static func _room_rects(plan: BuildingPlan, c: CottageBuilder) -> Dictionary:
	var rooms := {main = Rect2i(c.x0 + 1, c.z0 + 1, c.x1 - c.x0 - 1, c.z1 - c.z0 - 1)}
	if not plan.wing.is_empty():
		var wl: int = int(plan.wing.bays) * plan.bay
		var wx0 := c.x0 + CottageGrammar.wing_bay0(plan) * plan.bay
		rooms.wing = Rect2i(wx0 + 1, c.z1 + 2, wl - 1, int(plan.wing.depth) * plan.bay - 2)
	if not plan.lean_to.is_empty():
		var l: Dictionary = plan.lean_to
		var dep: int = int(l.depth)
		var xlo := c.x1 if str(l.side) == "east" else c.x0 - dep
		var lz0 := c.z0 + int(l.z_lo_bays) * plan.bay
		rooms.lean = Rect2i(xlo + 1, lz0 + 1, dep - 1, c.z1 - lz0 - 1)
	if c._up_h > 0:
		rooms.up = Rect2i(c.x0 + 1, c.rz0 + 1, c.x1 - c.x0 - 1, c.rz1 - c.rz0 - 1)
	return rooms


static func _world_anchors(a: Dictionary, L: Callable, facing: StringName) -> Dictionary:
	var out := {}
	var tv := func(p: Variant) -> Variant:
		if p is Vector3i:
			return L.call(p)
		if p is Vector2i:
			var q: Vector3i = L.call(Vector3i(p.x, 0, p.y))
			return Vector2i(q.x, q.z)
		return p
	for k: StringName in a:
		var v: Variant = a[k]
		match k:
			&"doors":
				out[k] = (v as Array).map(func(d: Dictionary) -> Dictionary:
					var e := d.duplicate()
					e.at = L.call(d.at)
					e.n = rot_dir(facing, d.n)
					if d.has("hinge"):
						e.hinge = L.call(d.hinge)
					return e)
			&"uses":
				out[k] = (v as Array).map(func(u: Dictionary) -> Dictionary:
					var e := u.duplicate()
					e.at = (u.at as Array).map(tv)
					return e)
			&"stairs":
				out[k] = (v as Array).map(func(s: Dictionary) -> Dictionary:
					if s.is_empty():
						return s
					var e := s.duplicate()
					e.foot = (s.foot as Array).map(tv)
					e.top = tv.call(s.top)
					e.path = (s.get("path", []) as Array).map(tv)
					return e)
			&"windows":
				out[k] = (v as Array).map(func(wv: Array) -> Array: return [L.call(wv[0]), rot_dir(facing, wv[1])])
			&"pieces":
				out[k] = (v as Array).map(func(pc: Dictionary) -> Dictionary:
					var e := pc.duplicate()
					if pc.has("o") and pc.o is Vector3i:
						e.o = L.call(pc.o)
					if pc.has("a") and pc.a is Vector3i:
						e.a = rot_dir(facing, pc.a)
					if pc.has("d") and pc.d is Vector3i:
						e.d = rot_dir(facing, pc.d)
					return e)
			_:
				if v is Vector3i:
					out[k] = L.call(v)
				elif v is Array:
					out[k] = (v as Array).map(tv)
				else:
					out[k] = v
	return out


# ------------------------------------------------------------------ measuring

## ground = xz box of everything at or below the ground line (plinth, footings, steps' footing, well ring):
## the pad must carry all of it. all = xz box of every voxel (eaves and verges included). top = highest voxel.
func _measure(r: Dictionary) -> void:
	var vol: VoxelVolume = r.vol
	var size: Vector3i = r.size
	var data := vol.get_data()
	var sx := size.x
	var sz := size.z
	var sxz := sx * sz
	var y_start := maxi(0, OY - 10)
	var g0 := Vector2i(1 << 30, 1 << 30)
	var g1 := Vector2i(-1, -1)
	var a0 := Vector2i(1 << 30, 1 << 30)
	var a1 := Vector2i(-1, -1)
	var top := -1
	var bot := 1 << 30
	for y in range(y_start, size.y):
		var base_y := y * sxz
		var any := false
		for z in sz:
			var row := base_y + z * sx
			for x in sx:
				if data[row + x] != 0:
					any = true
					if x < a0.x: a0.x = x
					if x > a1.x: a1.x = x
					if z < a0.y: a0.y = z
					if z > a1.y: a1.y = z
					if y <= OY:
						if x < g0.x: g0.x = x
						if x > g1.x: g1.x = x
						if z < g0.y: g0.y = z
						if z > g1.y: g1.y = z
		if any:
			top = y
			if y < bot:
				bot = y
	r.ground = Rect2i(g0, g1 - g0 + Vector2i.ONE) if g1.x >= 0 else Rect2i()
	r.all = Rect2i(a0, a1 - a0 + Vector2i.ONE) if a1.x >= 0 else Rect2i()
	r.lo = Vector3i(a0.x, bot, a0.y) if a1.x >= 0 else Vector3i.ZERO
	r.hi = Vector3i(a1.x, top, a1.y) if a1.x >= 0 else Vector3i.ZERO
	r.top = top
	r.bottom = bot
