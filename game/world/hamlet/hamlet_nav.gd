class_name HamletNav
extends RefCounted
## Full-hamlet VoxelNav builder, road-network router & landmark stand resolver for the integrated M3 hamlet.
## Registers every building's doors (OPEN / CLOSED) and multi-storey stairs plus bedding VOX_NOSTAND
## across the entire stamped hamlet VoxelVolume. Also builds a deterministic road/lane/green centerline
## graph so outdoor commutes stay along graded roads/lanes instead of cutting diagonally across lawns,
## and enforces stand separation + stair/stall clearance. Zero singletons, deterministic, thread-safe.

const INVALID_STAND := Vector3i(-2147483648, -2147483648, -2147483648)


static func build_for_hamlet(hamlet: Dictionary, threads := 4, body := {}) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var vol: VoxelVolume = hamlet.volume
	var pal: VoxelPalette = hamlet.palette
	var sz := Vector3i(int(hamlet.nx), int(hamlet.ny), int(hamlet.nz))

	var nav := VoxelNav.new()
	nav.setup(Vector3i.ZERO, sz, body)
	nav.set_non_walkable_materials(NavHelpers.bedding_material_ids(pal))
	nav.load_volume(vol, Vector3i.ZERO, sz, Vector3i.ZERO)

	# Mark straw-pallet blankets non-stand inside occupied dwellings without blocking floor rugs.
	if pal.groups.has(&"straw"):
		var straw_lut := PackedByteArray()
		straw_lut.resize(256)
		for sid: int in pal.groups[&"straw"]:
			if sid >= 0 and sid < 256:
				straw_lut[sid] = 1
		for rec: Dictionary in hamlet.placed:
			var info: Dictionary = rec.get("info", {})
			if info.is_empty():
				continue
			var fp: Rect2i = info.get("footprint", Rect2i())
			var floors: Array = info.get("floors", [])
			for fl: Dictionary in floors:
				var fy := int(fl.get("y", 0))
				if fy <= 0 or fy >= sz.y:
					continue
				var x0 := maxi(0, fp.position.x)
				var z0 := maxi(0, fp.position.y)
				var x1 := mini(sz.x, fp.end.x)
				var z1 := mini(sz.z, fp.end.y)
				for z in range(z0, z1):
					for x in range(x0, x1):
						if straw_lut[vol.get_voxel(x, fy, z)] == 1:
							nav.set_nostand(Vector3i(x, fy, z), true)
							if fy + 1 < sz.y:
								nav.set_nostand(Vector3i(x, fy + 1, z), true)

	nav.build(threads)

	var doors: Array[Dictionary] = []
	var door_boxes: Array[Dictionary] = []
	var stairs: Array[Dictionary] = []
	var door_by_slot := {}
	var stair_by_slot := {}

	for rec: Dictionary in hamlet.placed:
		var slot := int(rec.slot)
		var info: Dictionary = rec.get("info", {})
		if info.is_empty():
			continue
		var btype := String(rec.get("type", ""))
		if btype in ["well", "wayside_shrine"]:
			continue
		var st: Dictionary = rec.get("state", {})
		var kind: StringName = st.get("kind", &"standing")
		if kind in [&"cleared", &"ruin"]:
			continue
		var anchors: Dictionary = info.get("anchors", {})
		var is_occupied := not bool(st.get("abandoned", false)) and btype != "barn"

		# Register all doors (front doors of occupied dwellings are CLOSED -> agents open them & emit door links).
		var raw_doors: Array = anchors.get(&"doors", [])
		for di in raw_doors.size():
			var d: Dictionary = raw_doors[di]
			if not d.has("at") or not d.has("n"):
				continue
			var db := NavHelpers.door_box(d)
			var did := 1000 + slot * 16 + di
			var dstate := VoxelNav.CLOSED if (is_occupied and d.get("kind", &"front") == &"front") else VoxelNav.OPEN
			nav.add_door(did, db.from, db.to, dstate, 0)
			var drec := {id = did, slot = slot, kind = d.get("kind", &"front"), box = db, state = dstate, at = d.at, n = d.n}
			doors.append(drec)
			door_boxes.append(db)
			if not door_by_slot.has(slot):
				door_by_slot[slot] = []
			(door_by_slot[slot] as Array).append(drec)

		# Register all stairs on multi-storey buildings.
		var floors: Array = info.get("floors", [])
		var raw_stairs: Array = anchors.get(&"stairs", [])
		if floors.size() >= 2 and not raw_stairs.is_empty():
			var gy := int(floors[0].y)
			var uy := int(floors[1].y)
			for si in raw_stairs.size():
				var s: Dictionary = raw_stairs[si]
				if s.is_empty() or not s.has("path"):
					continue
				var sb := NavHelpers.stair_box(s, gy, uy)
				var st_id := 5000 + slot * 16 + si
				nav.add_stair(st_id, sb.from, sb.to)
				var srec := {id = st_id, slot = slot, box = sb, ground_y = gy, upper_y = uy}
				stairs.append(srec)
				if not stair_by_slot.has(slot):
					stair_by_slot[slot] = []
				(stair_by_slot[slot] as Array).append(srec)

	var prop_avoid_rects := collect_prop_avoid_rects(hamlet)
	var road_graph := build_road_graph(hamlet, nav, prop_avoid_rects)

	return {
		nav = nav,
		doors = doors,
		door_boxes = door_boxes,
		door_by_slot = door_by_slot,
		stairs = stairs,
		stair_by_slot = stair_by_slot,
		prop_avoid_rects = prop_avoid_rects,
		road_graph = road_graph,
		stats = nav.get_stats(),
		hash = nav.get_graph_hash(),
		build_ms = Time.get_ticks_msec() - t0,
	}


## Build keep-clear 2D rects around market stalls, signposts, lantern posts, and well structure
## so idle/market stands and road nodes never clip visual props.
static func collect_prop_avoid_rects(hamlet: Dictionary) -> Array[Rect2i]:
	var rects: Array[Rect2i] = []
	var anchors: Dictionary = hamlet.get("anchors", {})
	for sr: Variant in anchors.get("stall_rects", []):
		if sr is Rect2i:
			rects.append((sr as Rect2i).grow(6))
	for sp: Variant in anchors.get("signs", []):
		if sp is Vector3i:
			var v: Vector3i = sp
			rects.append(Rect2i(v.x - 8, v.z - 8, 17, 17))
	for lp: Variant in anchors.get("green_lanterns", []):
		if lp is Vector3i:
			var v: Vector3i = lp
			rects.append(Rect2i(v.x - 7, v.z - 7, 16, 15))
	for bp: Variant in anchors.get("benches", []):
		if bp is Vector3i:
			var v: Vector3i = bp
			rects.append(Rect2i(v.x - 16, v.z - 16, 33, 33))
	for rec: Dictionary in hamlet.get("placed", []):
		if String(rec.get("type", "")) == "well":
			var fp: Rect2i = rec.get("info", {}).get("footprint", Rect2i())
			if fp.size != Vector2i.ZERO:
				rects.append(fp.grow(5))
	return rects


static func _stand_allowed(p: Vector3, exclude_pts: Array, min_sep: float, avoid_rects: Array) -> bool:
	var p2 := Vector2i(floori(p.x), floori(p.z))
	for r: Variant in avoid_rects:
		if r is Rect2i and (r as Rect2i).has_point(p2):
			return false
	if min_sep > 0.0 and not exclude_pts.is_empty():
		var sep2 := min_sep * min_sep
		for ep_v: Variant in exclude_pts:
			if not (ep_v is Vector3):
				continue
			var ep: Vector3 = ep_v
			if absf(p.y - ep.y) > 8.0:
				continue
			var dx := p.x - ep.x
			var dz := p.z - ep.z
			if dx * dx + dz * dz < sep2:
				return false
	return true


static func _stair_clear_pts(info: Dictionary, fy: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for sl: Dictionary in info.get("stair_links", []):
		for k: String in ["from", "to"]:
			if sl.has(k) and sl[k] is Vector3i:
				var v: Vector3i = sl[k]
				if absi(v.y - fy) <= 5:
					pts.append(Vector2(float(v.x) + 0.5, float(v.z) + 0.5))
	var anchors: Dictionary = info.get("anchors", {})
	for st: Dictionary in anchors.get(&"stairs", []):
		var spath: Array = st.get("path", [])
		if not spath.is_empty():
			for end_v: Variant in [spath[0], spath[spath.size() - 1]]:
				if end_v is Vector3i:
					var v: Vector3i = end_v
					if absi(v.y - fy) <= 6:
						pts.append(Vector2(float(v.x) + 0.5, float(v.z) + 0.5))
	return pts


static func _near_stair(p: Vector3, stair_pts: Array[Vector2], radius := 12.0) -> bool:
	if stair_pts.is_empty():
		return false
	var r2 := radius * radius
	var p2 := Vector2(p.x, p.z)
	for sp: Vector2 in stair_pts:
		if p2.distance_squared_to(sp) < r2:
			return true
	return false


## Find a guaranteed valid, reachable VoxelNav stand inside a building on `floor_idx` (0=ground, 1=upper),
## verified reachable from `hub_pos`, avoiding stair landings (unless fallback) and respecting `exclude_pts`
## minimum separation so multiple residents never stack on the same floor.
static func pick_building_stand(nav: VoxelNav, rec: Dictionary, floor_idx: int, hub_pos: Vector3,
		variant := 0, agent := {open_doors = true, climb = true}, exclude_pts: Array = [],
		min_sep := 0.0, avoid_stairs := true) -> Vector3:
	var info: Dictionary = rec.get("info", {})
	if info.is_empty():
		return Vector3.INF
	var floors: Array = info.get("floors", [])
	var btype := String(rec.get("type", ""))

	# Well / wayside shrine / outdoor landmarks: pick a clear stand beside the monument/approach.
	if btype in ["well", "wayside_shrine"]:
		return pick_exterior_stand(nav, rec, hub_pos, variant, agent, exclude_pts, min_sep)

	var fi := clampi(floor_idx, 0, maxi(0, floors.size() - 1))
	var fy := int(floors[fi].y) if fi < floors.size() else int(rec.pad_h) + 1
	var stair_pts := _stair_clear_pts(info, fy) if avoid_stairs else ([] as Array[Vector2])
	var cands_clear: Array[Vector3] = []
	var cands_stair: Array[Vector3] = []
	var seen := {}
	var add_cand := func(v: Vector3) -> void:
		var st := nav.nearest_stand(v, 6)
		if st == INVALID_STAND or absi(st.y - fy) > 2:
			return
		var key := "%d,%d,%d" % [st.x, st.y, st.z]
		if seen.has(key):
			return
		var p := Vector3(float(st.x) + 0.5, float(st.y), float(st.z) + 0.5)
		if not nav.capsule_clear(p):
			return
		seen[key] = true
		if _near_stair(p, stair_pts, 12.0):
			cands_stair.append(p)
		else:
			cands_clear.append(p)

	# 1. Prefer furniture use points on the target floor (beds, tables, hearth, counter, forge).
	var anchors: Dictionary = info.get("anchors", {})
	for u: Dictionary in anchors.get(&"uses", []):
		if cands_clear.size() >= 28:
			break
		if absi(int(u.get("y", -999)) - fy) <= 2:
			for pt: Variant in u.get("at", []):
				if pt is Vector2i:
					add_cand.call(Vector3(float(pt.x) + 0.5, float(fy), float(pt.y) + 0.5))
				elif pt is Vector3i:
					add_cand.call(Vector3(float(pt.x) + 0.5, float(pt.y), float(pt.z) + 0.5))
				if cands_clear.size() >= 28:
					break

	# 2. Sample the walkable room bbox on the target floor so 3-4 kin always get spaced stands clear of stairs.
	if cands_clear.size() < 24 and fi < floors.size():
		var bbox: Rect2i = floors[fi].walkable_cells_bbox
		var step := 6
		for z in range(bbox.position.y + 4, bbox.end.y - 3, step):
			if cands_clear.size() >= 36:
				break
			for x in range(bbox.position.x + 4, bbox.end.x - 3, step):
				add_cand.call(Vector3(float(x) + 0.5, float(fy), float(z) + 0.5))
				if cands_clear.size() >= 36:
					break

	# 3. Also try just inside the front door on ground floor.
	if fi == 0 and cands_clear.size() < 12 and info.has("door_world_pos") and info.has("door_facing"):
		var dw: Vector3i = info.door_world_pos
		var df: Vector3i = info.door_facing
		for dist: int in [14, 18, 22, 10]:
			var ip := dw - df * dist
			add_cand.call(Vector3(float(ip.x) + 0.5, float(fy), float(ip.z) + 0.5))

	# 4. Last resort for upper floor: stair arrival stand (kept in cands_stair so avoided whenever room floor exists).
	if fi >= 1 and cands_clear.is_empty():
		for sl: Dictionary in info.get("stair_links", []):
			if sl.has("to"):
				var t: Vector3i = sl.to
				add_cand.call(Vector3(float(t.x) + 0.5, float(t.y), float(t.z) + 0.5))

	var local_start := hub_pos
	if info.has("street"):
		var sv: Vector3i = info.street
		var ssn := nav.nearest_stand(Vector3(float(sv.x) + 0.5, float(sv.y), float(sv.z) + 0.5), 10)
		if ssn != INVALID_STAND:
			local_start = Vector3(float(ssn.x) + 0.5, float(ssn.y), float(ssn.z) + 0.5)
	var local_agent := agent.duplicate()
	local_agent["max_expand"] = 60000
	var hub_ok := local_start == hub_pos or bool(nav.find_path(hub_pos, local_start, agent).get("ok", false))
	if not hub_ok:
		local_start = hub_pos

	# Pass A: prefer stair-clear stands respecting full min_sep; Pass B: stair-clear with relaxed sep; Pass C: stair fallback.
	var passes := [
		[cands_clear, min_sep],
		[cands_stair, min_sep],
		[cands_clear, min_sep * 0.78],
		[cands_stair, min_sep * 0.78],
	]
	for p_spec: Array in passes:
		var pool: Array[Vector3] = p_spec[0]
		var req_sep: float = float(p_spec[1])
		if pool.is_empty():
			continue
		var n := pool.size()
		for k in n:
			var idx := posmod(variant * 5 + k, n)
			var cand := pool[idx]
			if not _stand_allowed(cand, exclude_pts, req_sep, []):
				continue
			var chk := nav.find_path(local_start, cand, local_agent)
			if bool(chk.get("ok", false)):
				return cand
	return Vector3.INF


## Pick a meaningful interior/exterior point for an idle resident to face (hearth, table, bed, shrine, well, or room centre).
static func find_facing_target(rec: Dictionary, floor_idx: int, stand_pos: Vector3) -> Vector3:
	if rec.is_empty():
		return stand_pos + Vector3(0.0, 0.0, 10.0)
	var btype := String(rec.get("type", ""))
	var info: Dictionary = rec.get("info", {})
	if btype in ["well", "wayside_shrine"]:
		var c := (rec.lot as Rect2i).get_center()
		return Vector3(float(c.x) + 0.5, stand_pos.y, float(c.y) + 0.5)
	var anchors: Dictionary = info.get("anchors", {})
	var best := Vector3.INF
	var best_score := -1e9
	var hearth_v: Variant = anchors.get(&"hearth", null)
	if hearth_v is Array and not (hearth_v as Array).is_empty():
		hearth_v = (hearth_v as Array)[0]
	if floor_idx == 0 and (hearth_v is Vector3i or hearth_v is Vector3):
		var hv := (Vector3(hearth_v) + Vector3(0.5, 0.0, 0.5)) if hearth_v is Vector3i else (hearth_v as Vector3)
		var hd := Vector2(hv.x - stand_pos.x, hv.z - stand_pos.z).length()
		if hd >= 5.0 and hd <= 72.0:
			best = hv
			best_score = 40.0 - hd * 0.3
	for u: Dictionary in anchors.get(&"uses", []):
		if absf(float(u.get("y", -999)) - stand_pos.y) > 4.0:
			continue
		var kind := String(u.get("kind", ""))
		var bonus := 28.0 if kind in ["hearth", "table", "counter", "forge", "bench"] else 16.0
		var b_rect: Variant = u.get("box", null)
		var pt := Vector3.INF
		if b_rect is Rect2i:
			var bc := (b_rect as Rect2i).get_center()
			pt = Vector3(float(bc.x) + 0.5, stand_pos.y, float(bc.y) + 0.5)
		else:
			var at_arr: Array = u.get("at", [])
			if not at_arr.is_empty():
				var a0: Variant = at_arr[0]
				if a0 is Vector2i:
					pt = Vector3(float(a0.x) + 0.5, stand_pos.y, float(a0.y) + 0.5)
				elif a0 is Vector3i:
					pt = Vector3(float(a0.x) + 0.5, stand_pos.y, float(a0.z) + 0.5)
		if pt == Vector3.INF:
			continue
		var d := Vector2(pt.x - stand_pos.x, pt.z - stand_pos.z).length()
		if d < 3.5 or d > 64.0:
			continue
		var sc := bonus - d * 0.35
		if sc > best_score:
			best_score = sc
			best = pt
	if best != Vector3.INF:
		return best
	var fp: Rect2i = info.get("footprint", rec.get("lot", Rect2i()))
	if fp.size != Vector2i.ZERO:
		var fc := fp.get_center()
		var fp3 := Vector3(float(fc.x) + 0.5, stand_pos.y, float(fc.y) + 0.5)
		if Vector2(fp3.x - stand_pos.x, fp3.z - stand_pos.z).length() >= 3.0:
			return fp3
	return stand_pos + Vector3(0.0, 0.0, 12.0)


## Pick a valid exterior stand near a building's street approach, well plaza, or shrine sanctuary,
## respecting `exclude_pts` separation and `avoid_rects` prop keep-clear boxes.
static func pick_exterior_stand(nav: VoxelNav, rec: Dictionary, hub_pos: Vector3, variant := 0,
		agent := {open_doors = true, climb = true}, exclude_pts: Array = [], min_sep := 0.0,
		avoid_rects: Array = []) -> Vector3:
	var info: Dictionary = rec.get("info", {})
	if info.is_empty():
		return Vector3.INF
	var btype := String(rec.get("type", ""))
	var cands: Array[Vector3] = []
	if btype == "well":
		var c := (rec.lot as Rect2i).get_center()
		var py := float(int(rec.pad_h) + 1)
		for rad: float in [20.0, 30.0, 42.0]:
			for k in 16:
				var ang := float(k + variant * 3) * (TAU / 16.0)
				var px := float(c.x) + cos(ang) * rad
				var pz := float(c.y) + sin(ang) * rad
				cands.append(Vector3(px, py, pz))
	else:
		var st_v: Vector3i = info.get("street", Vector3i.ZERO)
		var fdir: Vector3i = info.get("door_facing", Vector3i(0, 0, 1))
		var lat := Vector3i(absi(fdir.z), 0, absi(fdir.x))
		var raw_offs: Array[Vector2i] = [
			Vector2i(0, 0), Vector2i(0, 10), Vector2i(12, 0), Vector2i(-12, 0),
			Vector2i(12, 12), Vector2i(-12, 12), Vector2i(24, 0), Vector2i(-24, 0),
			Vector2i(0, 22), Vector2i(24, 14), Vector2i(-24, 14), Vector2i(14, -10), Vector2i(-14, -10),
			Vector2i(34, 8), Vector2i(-34, 8), Vector2i(0, 34),
		]
		var n := raw_offs.size()
		for k in n:
			var off: Vector2i = raw_offs[posmod(variant * 3 + k, n)]
			var p := st_v + lat * off.x + fdir * off.y
			cands.append(Vector3(float(p.x) + 0.5, float(p.y), float(p.z) + 0.5))
	var seen := {}
	for c: Vector3 in cands:
		var sn := nav.nearest_stand(c, 8)
		if sn == INVALID_STAND:
			continue
		var key := "%d,%d,%d" % [sn.x, sn.y, sn.z]
		if seen.has(key):
			continue
		seen[key] = true
		var p := Vector3(float(sn.x) + 0.5, float(sn.y), float(sn.z) + 0.5)
		if not nav.capsule_clear(p):
			continue
		if not _stand_allowed(p, exclude_pts, min_sep, avoid_rects):
			continue
		var chk := nav.find_path(hub_pos, p, agent)
		if bool(chk.get("ok", false)):
			return p
	return Vector3.INF


## Pick a reachable stand near any arbitrary voxel point (e.g. market stall, spawn road, patrol waypoint),
## respecting `exclude_pts` separation and `avoid_rects` prop keep-clear boxes.
static func pick_near_point(nav: VoxelNav, target: Vector3i, hub_pos: Vector3, radii := [0, 8, 16, 24],
		agent := {open_doors = true, climb = true}, exclude_pts: Array = [], min_sep := 0.0,
		avoid_rects: Array = [], variant := 0) -> Vector3:
	var seen := {}
	for r: int in radii:
		var offsets: Array[Vector2i] = []
		if r == 0:
			offsets = [Vector2i.ZERO]
		else:
			offsets = [
				Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r),
				Vector2i(r, r), Vector2i(-r, r), Vector2i(r, -r), Vector2i(-r, -r),
				Vector2i(r, r / 2), Vector2i(-r, r / 2), Vector2i(r / 2, r), Vector2i(r / 2, -r),
			]
		var n := offsets.size()
		for k in n:
			var o: Vector2i = offsets[posmod(variant * 3 + k, n)]
			var sn := nav.nearest_stand(Vector3(float(target.x + o.x) + 0.5, float(target.y), float(target.z + o.y) + 0.5), 8)
			if sn == INVALID_STAND:
				continue
			var key := "%d,%d,%d" % [sn.x, sn.y, sn.z]
			if seen.has(key):
				continue
			seen[key] = true
			var p := Vector3(float(sn.x) + 0.5, float(sn.y), float(sn.z) + 0.5)
			if not nav.capsule_clear(p):
				continue
			if not _stand_allowed(p, exclude_pts, min_sep, avoid_rects):
				continue
			var chk := nav.find_path(hub_pos, p, agent)
			if bool(chk.get("ok", false)):
				return p
	return Vector3.INF


# ================================================================== Road-Network Routing Graph

static func _seg_intersect_t(a1: Vector2, b1: Vector2, a2: Vector2, b2: Vector2) -> Vector2:
	var r := b1 - a1
	var s := b2 - a2
	var denom := r.x * s.y - r.y * s.x
	if absf(denom) < 1e-5:
		return Vector2(-1.0, -1.0)
	var qp := a2 - a1
	var t := (qp.x * s.y - qp.y * s.x) / denom
	var u := (qp.x * r.y - qp.y * r.x) / denom
	if t >= -0.02 and t <= 1.02 and u >= -0.02 and u <= 1.02:
		return Vector2(clampf(t, 0.0, 1.0), clampf(u, 0.0, 1.0))
	return Vector2(-1.0, -1.0)


static func _project_t(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-5:
		return 0.0
	return clampf((p - a).dot(ab) / l2, 0.0, 1.0)


static func _building_gate_portal(rec: Dictionary) -> Vector2:
	var lot: Rect2i = rec.lot
	var info: Dictionary = rec.get("info", {})
	var facing: StringName = rec.get("facing", &"south")
	var fdir: Vector3i = HamletPlanAdapter.FACING_DIRS.get(facing, Vector3i(0, 0, 1))
	var dw: Vector3i = info.get("door_world_pos", Vector3i(lot.get_center().x, int(rec.pad_h) + 1, lot.get_center().y))
	var out_push := 16.0
	match facing:
		&"south":
			return Vector2(float(dw.x), float(lot.end.y) + out_push)
		&"north":
			return Vector2(float(dw.x), float(lot.position.y) - out_push)
		&"east":
			return Vector2(float(lot.end.x) + out_push, float(dw.z))
		&"west":
			return Vector2(float(lot.position.x) - out_push, float(dw.z))
	return Vector2(float(dw.x + fdir.x * 24), float(dw.z + fdir.z * 24))


## Build a deterministic road/lane/green centerline waypoint graph over `hamlet.road_segs` and building portals.
static func build_road_graph(hamlet: Dictionary, nav: VoxelNav, prop_avoid_rects: Array = []) -> Dictionary:
	var nx := int(hamlet.nx)
	var nz := int(hamlet.nz)
	var ground: PackedInt32Array = hamlet.ground
	var surf: PackedByteArray = hamlet.get("surface_kind", PackedByteArray())
	var raw_segs: Array = hamlet.get("road_segs", [])
	var gc_v: Vector3i = hamlet.anchors.get("green_centre", Vector3i(nx / 2, 48, nz / 2))
	var gc2 := Vector2(float(gc_v.x), float(gc_v.z))

	# Collect building ground footprints so road nodes & shortcut edges never cut through buildings.
	var bldg_fps: Array[Rect2i] = []
	for rec: Dictionary in hamlet.placed:
		var info: Dictionary = rec.get("info", {})
		var fp: Rect2i = info.get("ground_footprint", info.get("footprint", Rect2i()))
		if fp.size != Vector2i.ZERO:
			bldg_fps.append(fp.grow(5))

	var in_bldg := func(p2: Vector2i) -> bool:
		for fp: Rect2i in bldg_fps:
			if fp.has_point(p2):
				return true
		return false

	var segs: Array[Dictionary] = []
	for s: Dictionary in raw_segs:
		var a: Vector2 = s.a
		var b: Vector2 = s.b
		a = Vector2(clampf(a.x, 18.0, float(nx - 19)), clampf(a.y, 18.0, float(nz - 19)))
		b = Vector2(clampf(b.x, 18.0, float(nx - 19)), clampf(b.y, 18.0, float(nz - 19)))
		if a.distance_to(b) >= 12.0:
			segs.append({a = a, b = b, hw = float(s.get("hw", 9.0)), main = bool(s.get("main", false)), ts = [0.0, 1.0]})

	# 1. Subdivide each road segment every ~56 vox and at every segment-segment crossing / T-junction.
	for i in segs.size():
		var si: Dictionary = segs[i]
		var a: Vector2 = si.a
		var b: Vector2 = si.b
		var L := a.distance_to(b)
		var n_sub := maxi(1, roundi(L / 56.0))
		for k in range(1, n_sub):
			(si.ts as Array).append(float(k) / float(n_sub))
		for j in range(i + 1, segs.size()):
			var sj: Dictionary = segs[j]
			var tu := _seg_intersect_t(a, b, sj.a, sj.b)
			if tu.x >= 0.0:
				(si.ts as Array).append(tu.x)
				(sj.ts as Array).append(tu.y)
			# Near-T-junction snaps (lane endpoint meeting road or lane within 34 vox).
			for ep: Vector2 in [sj.a, sj.b]:
				var ti := _project_t(ep, a, b)
				if ep.distance_to(a.lerp(b, ti)) <= 34.0:
					(si.ts as Array).append(ti)
			for ep: Vector2 in [a, b]:
				var tj := _project_t(ep, sj.a, sj.b)
				if ep.distance_to((sj.a as Vector2).lerp(sj.b, tj)) <= 34.0:
					(sj.ts as Array).append(tj)

	# 2. Split road segments at every building's front-gate road portal so villagers enter/exit at their own gate!
	var slot_gate_pos := {}
	for rec: Dictionary in hamlet.placed:
		var slot := int(rec.slot)
		if String(rec.get("type", "")) == "well":
			continue
		var g2 := _building_gate_portal(rec)
		g2 = Vector2(clampf(g2.x, 18.0, float(nx - 19)), clampf(g2.y, 18.0, float(nz - 19)))
		slot_gate_pos[slot] = g2
		var best_si := -1
		var best_d := 72.0
		var best_t := 0.0
		for i in segs.size():
			var si: Dictionary = segs[i]
			var t := _project_t(g2, si.a, si.b)
			var d := g2.distance_to((si.a as Vector2).lerp(si.b, t))
			if d < best_d:
				best_d = d
				best_si = i
				best_t = t
		if best_si >= 0:
			(segs[best_si].ts as Array).append(best_t)
			slot_gate_pos[slot] = (segs[best_si].a as Vector2).lerp(segs[best_si].b, best_t)

	# 3. Snap unique road graph nodes onto verified VoxelNav clear stands.
	var nodes: Array[Vector3] = []
	var adj: Array = []

	var add_node := func(v2: Vector2, merge_r := 16.0) -> int:
		var mr2 := merge_r * merge_r
		for ni in nodes.size():
			var np := nodes[ni]
			var dx := np.x - v2.x
			var dz := np.z - v2.y
			if dx * dx + dz * dz <= mr2:
				return ni
		var cx := clampi(roundi(v2.x), 8, nx - 9)
		var cz := clampi(roundi(v2.y), 8, nz - 9)
		var base_y := float(ground[cz * nx + cx] + 1)
		var try_offs: Array[Vector2i] = [
			Vector2i.ZERO, Vector2i(6, 0), Vector2i(-6, 0), Vector2i(0, 6), Vector2i(0, -6),
			Vector2i(10, 0), Vector2i(-10, 0), Vector2i(0, 10), Vector2i(0, -10),
		]
		for off: Vector2i in try_offs:
			var tx := clampi(cx + off.x, 8, nx - 9)
			var tz := clampi(cz + off.y, 8, nz - 9)
			var sn := nav.nearest_stand(Vector3(float(tx) + 0.5, base_y, float(tz) + 0.5), 6)
			if sn == INVALID_STAND:
				continue
			var p := Vector3(float(sn.x) + 0.5, float(sn.y), float(sn.z) + 0.5)
			if not nav.capsule_clear(p):
				continue
			if in_bldg.call(Vector2i(sn.x, sn.z)):
				continue
			if not _stand_allowed(p, [], 0.0, prop_avoid_rects):
				continue
			# Re-check merge after snap.
			for ni in nodes.size():
				var np := nodes[ni]
				var dx := np.x - p.x
				var dz := np.z - p.z
				if dx * dx + dz * dz <= mr2:
					return ni
			nodes.append(p)
			adj.append([])
			return nodes.size() - 1
		return -1

	var add_edge := func(u: int, v: int, w: float) -> void:
		if u < 0 or v < 0 or u == v:
			return
		var au: Array = adj[u]
		for e: Array in au:
			if int(e[0]) == v:
				e[1] = minf(float(e[1]), w)
				return
		au.append([v, w])
		(adj[v] as Array).append([u, w])

	for i in segs.size():
		var si: Dictionary = segs[i]
		var ts: Array = si.ts
		ts.sort()
		var prev := -1
		var mult := 0.88 if bool(si.main) else 1.0
		for t_v: Variant in ts:
			var p2: Vector2 = (si.a as Vector2).lerp(si.b, float(t_v))
			var ni: int = add_node.call(p2, 16.0)
			if ni >= 0:
				if prev >= 0 and prev != ni:
					var d := Vector2(nodes[ni].x - nodes[prev].x, nodes[ni].z - nodes[prev].z).length()
					if d <= 160.0:
						add_edge.call(prev, ni, d * mult)
				prev = ni

	# 4. Village green cobblestone ring (radius 36 around central well).
	var ring_ids: Array[int] = []
	for k in 8:
		var ang := float(k) * (TAU / 8.0)
		var rp := gc2 + Vector2(cos(ang), sin(ang)) * 36.0
		var ri: int = add_node.call(rp, 14.0)
		if ri >= 0:
			ring_ids.append(ri)
	for k in ring_ids.size():
		var u := ring_ids[k]
		var v := ring_ids[(k + 1) % ring_ids.size()]
		var d := Vector2(nodes[u].x - nodes[v].x, nodes[u].z - nodes[v].z).length()
		add_edge.call(u, v, d * 0.94)

	# 5. Stitch road intersections, green spokes, and adjacent junction nodes cleanly.
	var n_nodes := nodes.size()
	for i in n_nodes:
		var pi := nodes[i]
		for j in range(i + 1, n_nodes):
			var pj := nodes[j]
			var d := Vector2(pi.x - pj.x, pi.z - pj.z).length()
			if d > 68.0:
				continue
			var mx := clampi(roundi((pi.x + pj.x) * 0.5), 0, nx - 1)
			var mz := clampi(roundi((pi.z + pj.z) * 0.5), 0, nz - 1)
			if in_bldg.call(Vector2i(mx, mz)):
				continue
			var mid_on_road := true
			if d > 30.0 and not surf.is_empty():
				var sk := surf[mz * nx + mx]
				var near_green := Vector2(float(mx) - gc2.x, float(mz) - gc2.y).length() <= 115.0
				mid_on_road = (sk in [1, 2, 3, 4, 8]) or near_green
			if mid_on_road:
				add_edge.call(i, j, d * 1.04)

	# 6. Map every building slot to its road portal node (adding green-edge portals for lots facing the green).
	var portal_by_slot := {}
	for slot_v: Variant in slot_gate_pos.keys():
		var slot := int(slot_v)
		var g2: Vector2 = slot_gate_pos[slot]
		var best_ni := -1
		var best_d := 88.0
		for ni in nodes.size():
			var d := Vector2(nodes[ni].x - g2.x, nodes[ni].z - g2.y).length()
			if d < best_d:
				best_d = d
				best_ni = ni
		if best_ni < 0:
			var ni: int = add_node.call(g2, 14.0)
			if ni >= 0:
				# Connect standalone green-facing portal to up to 2 nearest road/green nodes within 140 vox.
				var cands_n: Array = []
				for oi in nodes.size():
					if oi == ni:
						continue
					var d := Vector2(nodes[oi].x - nodes[ni].x, nodes[oi].z - nodes[ni].z).length()
					if d <= 140.0:
						cands_n.append([d, oi])
				cands_n.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
				for k in mini(2, cands_n.size()):
					add_edge.call(ni, int(cands_n[k][1]), float(cands_n[k][0]) * 1.05)
				best_ni = ni
		if best_ni >= 0:
			portal_by_slot[slot] = best_ni

	return {
		nodes = nodes,
		adj = adj,
		portal_by_slot = portal_by_slot,
	}


static func _nearest_road_node(nodes: Array[Vector3], pos: Vector3, max_d := 150.0) -> int:
	var best := -1
	var best_d2 := max_d * max_d
	for i in nodes.size():
		var np := nodes[i]
		var dx := np.x - pos.x
		var dz := np.z - pos.z
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best = i
	return best


## Compute deterministic intermediate road-centerline waypoints between `from_pos` and `to_pos`.
## Returns `[]` for short local trips or when no connected road path exists.
static func plan_road_waypoints(road_graph: Dictionary, from_pos: Vector3, to_pos: Vector3,
		from_slot := -1, to_slot := -1) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if road_graph.is_empty():
		return out
	var nodes: Array[Vector3] = road_graph.get("nodes", [])
	var adj: Array = road_graph.get("adj", [])
	var portals: Dictionary = road_graph.get("portal_by_slot", {})
	var n := nodes.size()
	if n == 0:
		return out

	var d_direct := Vector2(to_pos.x - from_pos.x, to_pos.z - from_pos.z).length()
	if d_direct < 75.0:
		return out

	var u := -1
	if from_slot >= 0 and portals.has(from_slot):
		var pu := int(portals[from_slot])
		if pu >= 0 and pu < n and Vector2(nodes[pu].x - from_pos.x, nodes[pu].z - from_pos.z).length() <= 165.0:
			u = pu
	if u < 0:
		u = _nearest_road_node(nodes, from_pos, 150.0)

	var v := -1
	if to_slot >= 0 and portals.has(to_slot):
		var pv := int(portals[to_slot])
		if pv >= 0 and pv < n and Vector2(nodes[pv].x - to_pos.x, nodes[pv].z - to_pos.z).length() <= 165.0:
			v = pv
	if v < 0:
		v = _nearest_road_node(nodes, to_pos, 150.0)

	if u < 0 or v < 0:
		return out
	if u == v:
		if Vector2(nodes[u].x - from_pos.x, nodes[u].z - from_pos.z).length() > 24.0 \
				and Vector2(nodes[u].x - to_pos.x, nodes[u].z - to_pos.z).length() > 24.0:
			out.append(nodes[u])
		return out

	# Deterministic O(V^2) Dijkstra (V ~ 60..140 -> <0.05 ms, strict index tie-breaking).
	var dist := PackedFloat32Array()
	dist.resize(n)
	dist.fill(1e20)
	var prev := PackedInt32Array()
	prev.resize(n)
	prev.fill(-1)
	var used := PackedByteArray()
	used.resize(n)
	dist[u] = 0.0

	for _iter in n:
		var cur := -1
		var cur_d := 1e19
		for i in n:
			if used[i] == 0 and dist[i] < cur_d:
				cur_d = dist[i]
				cur = i
		if cur < 0 or cur == v:
			break
		used[cur] = 1
		for e: Array in adj[cur]:
			var nb := int(e[0])
			var nd := cur_d + float(e[1])
			if nd < dist[nb] - 1e-4:
				dist[nb] = nd
				prev[nb] = cur

	if dist[v] > 1e18:
		return out
	var total_trip := Vector2(nodes[u].x - from_pos.x, nodes[u].z - from_pos.z).length() + dist[v] + Vector2(nodes[v].x - to_pos.x, nodes[v].z - to_pos.z).length()
	if total_trip > d_direct * 2.9 + 140.0:
		return out

	var chain: Array[int] = []
	var c := v
	while c >= 0:
		chain.append(c)
		c = prev[c]
	chain.reverse()

	# Keep portal endpoints, every bend (heading delta > 14 deg), and intermediate road markers (~72 vox)
	# so A* follows the road/lane centerline instead of cutting diagonals across lawns.
	var last_kept := from_pos
	for idx in chain.size():
		var p := nodes[chain[idx]]
		if Vector2(p.x - from_pos.x, p.z - from_pos.z).length() < 20.0:
			continue
		if Vector2(p.x - to_pos.x, p.z - to_pos.z).length() < 20.0:
			continue
		var is_end := idx == 0 or idx == chain.size() - 1
		var is_bend := false
		if not is_end:
			var pa := nodes[chain[idx - 1]]
			var pb := nodes[chain[idx + 1]]
			var d1 := Vector2(p.x - pa.x, p.z - pa.z).normalized()
			var d2 := Vector2(pb.x - p.x, pb.z - p.z).normalized()
			if d1.dot(d2) < 0.965:
				is_bend = true
		var spacing := Vector2(p.x - last_kept.x, p.z - last_kept.z).length()
		if is_end or is_bend or spacing >= 68.0:
			out.append(p)
			last_kept = p
	return out


## Stitch consecutive VoxelNav path segment results into a single unified path dict valid under NavHelpers.validate_path().
static func stitch_path_segments(seg_results: Array) -> Dictionary:
	if seg_results.is_empty():
		return {ok = false, why = "no_segments"}
	if seg_results.size() == 1:
		return seg_results[0]
	var pts := PackedVector3Array()
	var raw := PackedVector3Array()
	var links: Array = []
	var total_cost := 0

	for si in seg_results.size():
		var r: Dictionary = seg_results[si]
		if not bool(r.get("ok", false)):
			return {ok = false, why = "seg_%d_failed: %s" % [si, str(r.get("why", ""))]}
		var s_pts: PackedVector3Array = r.get("points", PackedVector3Array())
		var s_raw: PackedVector3Array = r.get("raw_points", PackedVector3Array())
		if s_pts.is_empty() or s_raw.is_empty():
			return {ok = false, why = "seg_%d_empty" % si}
		total_cost += int(r.get("cost", 0))
		if si == 0:
			pts = s_pts.duplicate()
			raw = s_raw.duplicate()
			for lk: Dictionary in r.get("links", []):
				links.append(lk.duplicate())
		else:
			# Verify exact stand continuity across segment join before dropping the duplicated joint point.
			var prev_raw := raw[raw.size() - 1]
			var next_raw := s_raw[0]
			if absf(prev_raw.x - next_raw.x) > 1.05 or absf(prev_raw.z - next_raw.z) > 1.05 or absf(prev_raw.y - next_raw.y) > 2.05:
				return {ok = false, why = "seg_%d_discontinuity" % si}
			var base_pt_idx := pts.size() - 1
			for k in range(1, s_pts.size()):
				pts.append(s_pts[k])
			for k in range(1, s_raw.size()):
				raw.append(s_raw[k])
			for lk: Dictionary in r.get("links", []):
				var d := lk.duplicate()
				d["from"] = int(lk.from) + base_pt_idx
				d["to"] = int(lk.to) + base_pt_idx
				links.append(d)

	return {
		ok = true,
		why = "",
		points = pts,
		raw_points = raw,
		links = links,
		cost = total_cost,
	}
