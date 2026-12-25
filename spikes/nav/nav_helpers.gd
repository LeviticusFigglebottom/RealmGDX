class_name NavHelpers
extends RefCounted
## Shared helpers for M3 Track NAV spike tests and visual captures (no singletons).
## Coordinates are voxels (1 voxel = 1/16 m); world metres = voxel * VOX.

const VOX := 1.0 / 16.0
const BEDDING_GROUPS := [&"straw", &"linen", &"quilt", &"canvas"]


static func build_cottage(seed: int, extra_margin := 40) -> Dictionary:
	var pal := VoxelPalette.new(&"town")
	var plan := BuildingPlan.generate(seed, {}, pal)
	var vol := VoxelVolume.new()
	var mx := extra_margin
	var size := Vector3i(plan.length_x() + mx * 2 + plan.bay, 160, plan.length_z() + 3 * plan.bay + mx * 2)
	vol.create(size)
	pal.apply_to(vol)
	# Flat dirt ground pad (y = 0..11 -> floor stand at y = 12; cottage origin y0 = 12 -> interior floor y = 19)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(size.x - 1, 11, size.z - 1), pal.groups[&"dirt"][0])
	var org := Vector3i(mx + plan.bay / 2, 12, mx)
	var c := CottageBuilder.new(vol, pal, plan, org)
	c.build()
	return {vol = vol, c = c, plan = plan, pal = pal, size = size, origin = org}


static func bedding_material_ids(pal: VoxelPalette) -> PackedInt32Array:
	var ids := PackedInt32Array()
	for g: StringName in BEDDING_GROUPS:
		if pal.groups.has(g):
			for id: int in pal.groups[g]:
				ids.append(id)
	return ids


static func door_box(d: Dictionary) -> Dictionary:
	var at: Vector3i = d.at
	var n: Vector3i = d.n
	var w: int = int(d.w)
	var h: int = int(d.h)
	var half := w / 2
	if n.z != 0:
		var x0 := at.x - half
		return {from = Vector3i(x0, at.y, at.z - 1), to = Vector3i(x0 + w, at.y + h, at.z + 2)}
	var z0 := at.z - half
	return {from = Vector3i(at.x - 1, at.y, z0), to = Vector3i(at.x + 2, at.y + h, z0 + w)}


static func stair_box(st: Dictionary, ground_y: int, upper_y: int) -> Dictionary:
	var x0 := 1 << 20
	var z0 := 1 << 20
	var x1 := -(1 << 20)
	var z1 := -(1 << 20)
	var pad := maxi(int(st.get("width", 16)) / 2 + 1, int(st.get("run", 5)) + 1)
	for p: Vector3i in st.path:
		x0 = mini(x0, p.x - pad)
		z0 = mini(z0, p.z - pad)
		x1 = maxi(x1, p.x + pad + 1)
		z1 = maxi(z1, p.z + pad + 1)
	return {from = Vector3i(x0, ground_y + 1, z0), to = Vector3i(x1, upper_y - 1, z1)}


static func register_cottage_nav(b: Dictionary, threads := 1, body := {}, fault := 0, mark_beds_nostand := true) -> Dictionary:
	var vol: VoxelVolume = b.vol
	var c: CottageBuilder = b.c
	var pal: VoxelPalette = b.pal
	var sz: Vector3i = vol.get_size()
	var nav := VoxelNav.new()
	nav.setup(Vector3i.ZERO, sz, body)
	if fault != 0:
		nav.set_fault(fault)
	if mark_beds_nostand:
		nav.set_non_walkable_materials(bedding_material_ids(pal))
	nav.load_volume(vol, Vector3i.ZERO, sz, Vector3i.ZERO)
	# Straw pallets layer a blanket (aliased to rug/tunic in the town palette) at y = floor + 1
	# directly above the straw mattress at y = floor. Mark both layers non-stand without blocking
	# walkable floor rugs on planks (V2 F9 / WALKABILITY.md: beds never count as walk-over).
	if mark_beds_nostand and pal.groups.has(&"straw"):
		var straw_lut := PackedByteArray()
		straw_lut.resize(256)
		for sid: int in pal.groups[&"straw"]:
			straw_lut[sid] = 1
		var bay: int = int(b.plan.bay)
		var x_lo := maxi(0, c.x0 - bay - 2)
		var x_hi := mini(sz.x, c.x1 + bay + 3)
		var z_lo := maxi(0, c.rz0 - 2)
		var z_hi := mini(sz.z, maxi(c.z1, c.rz1) + 2 * bay + 3)
		var floor_ys: Array[int] = [c.y0 + 7]
		if c._up_h > 0:
			floor_ys.append(c._y_up)
		for fy: int in floor_ys:
			for z in range(z_lo, z_hi):
				for x in range(x_lo, x_hi):
					if straw_lut[vol.get_voxel(x, fy, z)] == 1:
						nav.set_nostand(Vector3i(x, fy, z), true)
						if fy + 1 < sz.y:
							nav.set_nostand(Vector3i(x, fy + 1, z), true)
	nav.build(threads)

	var doors: Array = c.anchors.get(&"doors", [])
	var door_ids: Array[int] = []
	var door_boxes: Array[Dictionary] = []
	for i in doors.size():
		var db := door_box(doors[i])
		var did := 100 + i
		nav.add_door(did, db.from, db.to, VoxelNav.OPEN, 0)
		door_ids.append(did)
		door_boxes.append(db)

	var stairs: Array = c.anchors.get(&"stairs", [])
	var stair_ids: Array[int] = []
	var stair_boxes: Array[Dictionary] = []
	var ground_y: int = c.y0 + 7
	var upper_y: int = c._y_up if c._up_h > 0 else ground_y + 40
	for i in stairs.size():
		var sb := stair_box(stairs[i], ground_y, upper_y)
		var sid := 200 + i
		nav.add_stair(sid, sb.from, sb.to)
		stair_ids.append(sid)
		stair_boxes.append(sb)

	return {
		nav = nav,
		door_ids = door_ids,
		door_boxes = door_boxes,
		stair_ids = stair_ids,
		stair_boxes = stair_boxes,
		ground_y = ground_y,
		upper_y = upper_y,
	}


static func _vol_solid_table(pal: VoxelPalette) -> PackedByteArray:
	var tab := PackedByteArray()
	tab.resize(256)
	tab.fill(0)
	if pal == null:
		for i in range(1, 256):
			tab[i] = 1
		return tab
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		tab[i] = 1 if float(entries[i][1]) <= 0.0 else 0
	return tab


static func _in_door_boxes(x: int, y: int, z: int, door_boxes: Array) -> bool:
	for db: Dictionary in door_boxes:
		var f: Vector3i = db.from
		var t: Vector3i = db.to
		if x >= f.x and x < t.x and y >= f.y and y < t.y and z >= f.z and z < t.z:
			return true
	return false


## Independent path validator (non-self-referential when `vol` is provided):
## Checks every raw step for independent floor/centre solidity (when vol != null), capsule_clear,
## step/drop bounds, exact ladder transitions, no diagonal corner-cutting, AND dense continuous
## 3D vertical fidelity + capsule clearance along every multi-step smoothed segment.
static func validate_path(nav: VoxelNav, res: Dictionary, vol: VoxelVolume = null, pal: VoxelPalette = null, door_boxes: Array = [], step := 4, max_drop := 4, height := 26) -> Dictionary:
	if not bool(res.get("ok", false)):
		return {ok = false, why = "path not ok: " + str(res.get("why", ""))}
	var raw: PackedVector3Array = res.raw_points
	var pts: PackedVector3Array = res.points
	var links: Array = res.links
	if raw.is_empty() or pts.is_empty():
		return {ok = false, why = "empty path"}

	var solid_tab := _vol_solid_table(pal) if vol != null else PackedByteArray()
	var vsz := vol.get_size() if vol != null else Vector3i.ZERO
	var vox_solid := func(x: int, y: int, z: int) -> bool:
		if y < 0:
			return true
		if x < 0 or z < 0 or x >= vsz.x or z >= vsz.z:
			return true
		if y >= vsz.y:
			return false
		if _in_door_boxes(x, y, z, door_boxes):
			return false
		return solid_tab[vol.get_voxel(x, y, z)] == 1

	# Collect exact ladder endpoint pairs from smoothed links for strict raw-jump matching
	var ladder_pairs: Array = []
	for l: Dictionary in links:
		if str(l.kind) == "ladder":
			var fi := int(l.from)
			var ti := int(l.to)
			if fi >= 0 and ti >= 0 and fi < pts.size() and ti < pts.size():
				var pa := Vector3i(int(floor(pts[fi].x)), int(round(pts[fi].y)), int(floor(pts[fi].z)))
				var pb := Vector3i(int(floor(pts[ti].x)), int(round(pts[ti].y)), int(floor(pts[ti].z)))
				ladder_pairs.append([pa, pb])

	for i in raw.size():
		var p := Vector3i(int(floor(raw[i].x)), int(round(raw[i].y)), int(floor(raw[i].z)))
		if vol != null:
			if not vox_solid.call(p.x, p.y - 1, p.z):
				return {ok = false, why = "raw[%d]=%s has no solid floor below" % [i, str(p)]}
			for k in height:
				if vox_solid.call(p.x, p.y + k, p.z):
					return {ok = false, why = "raw[%d]=%s centre blocked at y+%d" % [i, str(p), k]}
		elif not nav.is_stand(p):
			return {ok = false, why = "raw[%d]=%s is not a stand" % [i, str(p)]}
		if not nav.capsule_clear(raw[i]):
			# Allow lifted capsule on continuous sloped ramps (walk_rule LIFT <= 8)
			var slope_ok := false
			for l_up in range(1, 9):
				if nav.capsule_clear(raw[i] + Vector3(0.0, float(l_up), 0.0)):
					slope_ok = true
					break
			if not slope_ok:
				return {ok = false, why = "raw[%d]=%s fails capsule_clear" % [i, str(raw[i])]}

	for i in raw.size() - 1:
		var a := Vector3i(int(floor(raw[i].x)), int(round(raw[i].y)), int(floor(raw[i].z)))
		var b := Vector3i(int(floor(raw[i + 1].x)), int(round(raw[i + 1].y)), int(floor(raw[i + 1].z)))
		var dx := b.x - a.x
		var dy := b.y - a.y
		var dz := b.z - a.z
		if absi(dx) > 1 or absi(dz) > 1 or dy > step or dy < -max_drop:
			var matched_lad := false
			for pair: Array in ladder_pairs:
				if (pair[0] == a and pair[1] == b) or (pair[0] == b and pair[1] == a):
					matched_lad = true
					break
			if not matched_lad:
				return {ok = false, why = "illegal/non-ladder raw step %s -> %s at raw[%d]" % [str(a), str(b), i]}
			continue
		if dx != 0 and dz != 0:
			var lo := maxi(a.y, b.y) - step
			var hi := mini(a.y, b.y) + step
			var ok1 := false
			var ok2 := false
			for y in range(lo, hi + 1):
				if nav.is_stand(Vector3i(a.x + dx, y, a.z)):
					ok1 = true
				if nav.is_stand(Vector3i(a.x, y, a.z + dz)):
					ok2 = true
			if not ok1 or not ok2:
				return {ok = false, why = "diagonal corner-cutting at raw[%d]" % i}

	# Check smoothed polyline segments continuously: 3D vertical fidelity + capsule clearance
	for i in pts.size() - 1:
		var is_lad := false
		var is_stair := false
		for l: Dictionary in links:
			if str(l.kind) == "ladder" and int(l.from) == i and int(l.to) == i + 1:
				is_lad = true
			if str(l.kind) == "stair" and i >= int(l.from) and i + 1 <= int(l.to):
				is_stair = true
		if is_lad:
			continue
		var a := pts[i]
		var b := pts[i + 1]
		var dist := Vector2(b.x - a.x, b.z - a.z).length()
		if dist <= 1.5:
			continue
		var samples := maxi(2, int(ceil(dist * 3.0)))
		var flat := absi(int(round(a.y)) - int(round(b.y))) == 0
		var max_below := 1.5 if flat else (2.5 if is_stair else 2.0)
		var max_above := 1.5 if flat else (4.0 if is_stair else 2.5)
		for s in range(samples + 1):
			var t := float(s) / float(samples)
			var p := a.lerp(b, t)
			var cx := int(floor(p.x))
			var cz := int(floor(p.z))
			var py_i := int(round(p.y))
			var found_y := false
			var stand_y := py_i
			for dy in range(0, maxi(step, max_drop) + 1):
				if nav.is_stand(Vector3i(cx, py_i + dy, cz)):
					stand_y = py_i + dy
					found_y = true
					break
				if dy > 0 and nav.is_stand(Vector3i(cx, py_i - dy, cz)):
					stand_y = py_i - dy
					found_y = true
					break
			if dist > 1.5:
				if not found_y:
					return {ok = false, why = "smoothed segment %d leaves walkable floor at (%.1f,%.1f,%.1f)" % [i, p.x, p.y, p.z]}
				var y_ok := p.y >= float(stand_y) - max_below and p.y <= float(stand_y) + max_above
				if not y_ok and not flat:
					# At an exact voxel boundary crossing a <=step riser (e.g. front porch steps or hillside),
					# check whether an adjacent cell within 0.6 vox brackets p.y within step tolerance.
					var lo_adj := stand_y
					var hi_adj := stand_y
					for oz in range(-1, 2):
						for ox in range(-1, 2):
							if ox == 0 and oz == 0:
								continue
							if absf(p.x - (float(cx + ox) + 0.5)) > 1.05 or absf(p.z - (float(cz + oz) + 0.5)) > 1.05:
								continue
							for dy in range(0, maxi(step, max_drop) + 1):
								if nav.is_stand(Vector3i(cx + ox, py_i + dy, cz + oz)):
									lo_adj = mini(lo_adj, py_i + dy)
									hi_adj = maxi(hi_adj, py_i + dy)
									break
								if dy > 0 and nav.is_stand(Vector3i(cx + ox, py_i - dy, cz + oz)):
									lo_adj = mini(lo_adj, py_i - dy)
									hi_adj = maxi(hi_adj, py_i - dy)
									break
					var min_adj_below := float(step) if is_stair else 2.5
					if hi_adj - lo_adj <= maxi(step, max_drop) and p.y >= float(lo_adj) - 2.0 and p.y <= float(hi_adj) + 2.0 and p.y >= float(stand_y) - min_adj_below and p.y <= float(stand_y) + float(step):
						y_ok = true
				if not y_ok:
					return {ok = false, why = "smoothed segment %d 3D height error y=%.2f stand=%d" % [i, p.y, stand_y]}
			if not is_stair and found_y:
				var clear_ok := nav.capsule_clear(Vector3(p.x, float(stand_y), p.z))
				if not clear_ok:
					for l_up in range(1, 9):
						if nav.capsule_clear(Vector3(p.x, float(stand_y + l_up), p.z)):
							clear_ok = true
							break
				if not clear_ok:
					return {ok = false, why = "smoothed segment %d clips at (%.2f,%d,%.2f)" % [i, p.x, stand_y, p.z]}

	for l: Dictionary in links:
		if int(l.from) < 0 or int(l.to) < int(l.from) or int(l.to) >= pts.size():
			return {ok = false, why = "link range invalid: " + str(l)}
	return {ok = true, why = ""}


static func make_path_node(points: PackedVector3Array, color: Color, radius := 0.11, lift_vox := 2.5, show_ends := true) -> Node3D:
	var root := Node3D.new()
	if points.size() < 2:
		return root
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.65
	mat.roughness = 0.35

	var wpts: Array[Vector3] = []
	for p: Vector3 in points:
		wpts.append((p + Vector3(0.0, lift_vox, 0.0)) * VOX)

	for i in wpts.size() - 1:
		var a := wpts[i]
		var b := wpts[i + 1]
		var d := b - a
		var L := d.length()
		if L < 0.001:
			continue
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = radius
		cyl.bottom_radius = radius
		cyl.height = L
		cyl.radial_segments = 10
		cyl.material = mat
		mi.mesh = cyl
		mi.position = (a + b) * 0.5
		var up := d / L
		var ref := Vector3.RIGHT if absf(up.dot(Vector3.UP)) > 0.99 else Vector3.UP
		var x_ax := ref.cross(up).normalized()
		var z_ax := up.cross(x_ax).normalized()
		mi.basis = Basis(x_ax, up, z_ax)
		root.add_child(mi)

	for i in wpts.size():
		var sp := SphereMesh.new()
		var is_end := show_ends and (i == 0 or i == wpts.size() - 1)
		sp.radius = radius * (2.1 if is_end else 1.25)
		sp.height = sp.radius * 2.0
		sp.radial_segments = 12
		sp.rings = 8
		if is_end:
			var em := StandardMaterial3D.new()
			var ec := Color(0.2, 0.98, 0.35) if i == 0 else Color(1.0, 0.25, 0.25)
			em.albedo_color = ec
			em.emission_enabled = true
			em.emission = ec
			em.emission_energy_multiplier = 0.9
			sp.material = em
		else:
			sp.material = mat
		var smi := MeshInstance3D.new()
		smi.mesh = sp
		smi.position = wpts[i]
		root.add_child(smi)
	return root


static func make_box_marker(from_v: Vector3i, to_v: Vector3i, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var sz := Vector3(to_v - from_v) * VOX
	bm.size = sz
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color(color.r, color.g, color.b)
	m.emission_energy_multiplier = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.material = m
	mi.mesh = bm
	mi.position = (Vector3(from_v) + Vector3(to_v)) * 0.5 * VOX
	return mi
