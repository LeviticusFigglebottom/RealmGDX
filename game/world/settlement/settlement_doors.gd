class_name SettlementDoors
extends RefCounted
## The door contract of the outlying settlements' buildings (docs/slice/b1/SETTLEMENTS.md section 16), region on only.
##
## `doors_of(design, rec, kit)` -> one door per building of a settlement record:
##   {id (building id), settlement (rec id), role, kind: house | inn | work | landmark, interior_id, walk_in,
##    door: Vector3 (the doorway's centre on its sill, world), out_dir: Vector3, yaw_out, outside: Vector3 (a step out,
##    at the building's ground), inside: Vector3 (a step in, on the floor), threshold: Vector3, width, height,
##    floor_y, ground_y, source: "prefab" | "plan", room: two corners of the floor, looks: [{kind, floor, pos, yaw}] (world; only
##    of a grown house to own, ValleyHomesCountry)}
## The doorway is the grown prefab's own (CottageBuilder's front door, an M4/M5 builder's `door_world_pos`, carried by
## VoxelCraft.finish_structure as `front_door` / `door`), turned and placed as RegionSites.build places the part; before
## that prefab has grown (or without a region kit: tests, far settlements) the planner's door on the footprint edge.
## Prefabs are only read, never grown here: `learn(part, pf)` or the region's kit (RegionPager.sites_kit) supplies them.
## `open_for(door, cast, hour, who)` says whether the door opens to `who` (a resident id, "" for a stranger) at that
## hour, by role and the cast's schedules; the hours are `doors` in data/world/settlement_rules.json.
## Pure apart from the learnt-doorway cache (keyed like the craft cache: same part, same doorway on every machine).

const _CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const PROF_M := 0.0625                 # `profile_of`: a voxel
const STEPS_MAX_M := 6.0
const KIND_BY_ROLE := {"home": "house", "inn": "inn", "work": "work", "landmark": "landmark"}

static var _local := {}              # craft key -> {at: Vector3 (prefab space), n: Vector3, w, h}
static var _mutex := Mutex.new()


static func cfg() -> Dictionary:
	var d: Variant = SettlementPlanner.rules().get("doors", {})
	return d if d is Dictionary else {}


## The prefab key of a part as RegionSites.prefab grows it: a dressed house grows with its look (SettlementDress._styles)
## in place of its style, so its key is the look's. Keyed on the raw part, a dressed house's door was never found and
## fell back to the plan's (walk_in false).
static func key_of(part: Dictionary) -> String:
	if part.has("look"):
		var cp := part.duplicate()
		cp["style"] = part["look"]
		return _CraftJob.key_of(cp)
	return _CraftJob.key_of(part)


## Remembers a grown prefab's doorway (prefab space). Returns it ({} when the prefab has none).
static func learn(part: Dictionary, pf: Dictionary) -> Dictionary:
	var loc := doorway_of(pf)
	if not loc.is_empty():
		loc["profile"] = profile_of(pf, loc)
		if pf.has("room") and pf.has("looks"):           # a house to own (OwnRoom): its floor, and what is used in it
			loc["room"] = pf["room"]
			loc["looks"] = pf["looks"]
		if pf.has("spots"):                              # where its people's own things stand (HomeSpots)
			loc["spots"] = pf["spots"]
		_mutex.lock()
		_local[key_of(part)] = loc
		_mutex.unlock()
	return loc


static func clear_cache() -> void:
	_mutex.lock()
	_local.clear()
	_mutex.unlock()


## A prefab's doorway in prefab space: the cottage's front door, else an M4/M5 builder's door; {} when it has neither.
static func doorway_of(pf: Dictionary) -> Dictionary:
	if pf.get("front_door") is Dictionary:
		var fd: Dictionary = pf["front_door"]
		return {"at": fd["at"], "n": Vector3(0, 0, 1), "w": float(fd.get("w", 0.75)), "h": float(fd.get("h", 2.0))}
	if pf.get("door") is Vector3:
		var n: Vector3 = pf.get("door_n", Vector3(0, 0, 1))
		return {"at": pf["door"], "n": n if n.length() > 0.5 else Vector3(0, 0, 1), "w": 1.0, "h": 2.0}
	return {}


## What a foot stands on before the doorway, from the house's own collision: the height over its ground every PROF_M metres out from
## the door's plane, along its middle; as long as there is a doorstep, a deck or steps (empty when the ground begins at the door).
static func profile_of(pf: Dictionary, loc: Dictionary) -> PackedFloat32Array:
	var at: Vector3 = loc["at"]
	var n := Vector2((loc["n"] as Vector3).x, (loc["n"] as Vector3).z).normalized()
	var side := Vector2(-n.y, n.x)
	var col: PackedVector3Array = pf.get("col", PackedVector3Array())
	var out := PackedFloat32Array()
	out.resize(int(STEPS_MAX_M / PROF_M) + 1)
	var last := -1
	for i in range(0, col.size() - 2, 3):
		var q: Array[Vector2] = []
		for k in 3:
			var r := Vector2(col[i + k].x - at.x, col[i + k].z - at.z)
			q.append(Vector2(r.dot(n), r.dot(side)))
		if minf(q[0].y, minf(q[1].y, q[2].y)) > 0.0 or maxf(q[0].y, maxf(q[1].y, q[2].y)) < 0.0:
			continue
		var area := (q[1] - q[0]).cross(q[2] - q[0])
		var o1 := maxf(q[0].x, maxf(q[1].x, q[2].x))
		if absf(area) < 0.000001 or o1 < 0.0:
			continue
		for m in range(maxi(int(ceil(minf(q[0].x, minf(q[1].x, q[2].x)) / PROF_M)), 0), mini(int(o1 / PROF_M), out.size() - 1) + 1):
			var v := Vector2(m * PROF_M, 0.0) - q[0]
			var u1 := v.cross(q[2] - q[0]) / area
			var u2 := (q[1] - q[0]).cross(v) / area
			if u1 < -0.0001 or u2 < -0.0001 or u1 + u2 > 1.0001:
				continue
			var y := col[i].y + (col[i + 1].y - col[i].y) * u1 + (col[i + 2].y - col[i].y) * u2
			if y > 0.06 and y < at.y + 0.3 and y > out[m]:
				out[m] = y
				last = maxi(last, m)
	return out.slice(0, last + 1)


## The craft part that grows building `b` (the planner gives part and building the same id).
static func part_of(design: Object, b: Dictionary) -> Dictionary:
	if design == null:
		return {}
	var bid := String(b["id"])
	for st: Dictionary in design.get(&"sites"):
		if String(st.get("kind", "")) != "settlement":
			continue
		for p: Dictionary in st.get("parts", []):
			if String(p["id"]) == bid:
				return p
	return {}


## The doorway of `part` known so far: learnt, or read from the region's kit when it has grown it ({} otherwise).
static func known(part: Dictionary, kit: Object = null) -> Dictionary:
	if part.is_empty():
		return {}
	var key := key_of(part)
	_mutex.lock()
	var hit: Variant = _local.get(key)
	_mutex.unlock()
	if hit is Dictionary:
		return hit
	if not is_instance_valid(kit) or not is_instance_valid(kit):
		return {}
	var m: Variant = kit.get(&"_mutex")
	var all: Variant = kit.get(&"_prefabs")
	if not (m is Mutex) or not (all is Dictionary):
		return {}
	(m as Mutex).lock()
	var pf: Variant = (all as Dictionary).get(key)
	(m as Mutex).unlock()
	return learn(part, pf) if pf is Dictionary else {}


## One building's door (see the class notes). `part` may be {} (no craft part found: the planner door).
static func door_of(rec: Dictionary, b: Dictionary, part: Dictionary, kit: Object = null) -> Dictionary:
	var c := cfg()
	var pos: Vector2 = b["pos"]
	var gy := float(b["y"])
	var loc := known(part, kit)
	var at2: Vector2
	var n2: Vector2
	var floor_y := gy
	var w := 1.0
	var h := 2.0
	var src := "plan"
	if loc.is_empty():
		at2 = b["door"]
		n2 = SettlementPlanner.in_world(b, Vector2(0, 1))
	else:
		var at: Vector3 = loc["at"]
		var n: Vector3 = loc["n"]
		at2 = pos + SettlementPlanner.in_world(b, Vector2(at.x, at.z))
		n2 = SettlementPlanner.in_world(b, Vector2(n.x, n.z)).normalized()
		floor_y = gy + at.y
		w = float(loc["w"])
		h = float(loc["h"])
		src = "prefab"
	var kind := String(KIND_BY_ROLE.get(String(b.get("role", "")), "house"))
	var out3 := Vector3(n2.x, 0.0, n2.y)
	var room: Array = []
	var looks: Array[Dictionary] = []
	for c3: Vector3 in loc.get("room", []):
		var c2 := pos + SettlementPlanner.in_world(b, Vector2(c3.x, c3.z))
		room.append(Vector3(c2.x, gy + c3.y, c2.y))
	for l: Dictionary in loc.get("looks", []):
		var lp: Vector3 = l["pos"]
		var way: Vector3 = l.get("way", Vector3(0, 0, 1))
		var l2 := pos + SettlementPlanner.in_world(b, Vector2(lp.x, lp.z))
		var w2 := SettlementPlanner.in_world(b, Vector2(way.x, way.z))
		looks.append({"kind": String(l["kind"]), "floor": String(l["floor"]), "pos": Vector3(l2.x, gy + lp.y, l2.y), "yaw": atan2(w2.x, w2.y)})
	var spots: Array[Dictionary] = []
	for sp: Dictionary in loc.get("spots", []):
		var sp2 := pos + SettlementPlanner.in_world(b, Vector2((sp["pos"] as Vector3).x, (sp["pos"] as Vector3).z))
		var sw := SettlementPlanner.in_world(b, Vector2((sp["way"] as Vector3).x, (sp["way"] as Vector3).z))
		var by: Vector3 = sp.get("by", Vector3.INF)
		var by2 := pos + SettlementPlanner.in_world(b, Vector2(by.x, by.z)) if by.is_finite() else Vector2.ZERO
		spots.append({"slot": String(sp["slot"]), "pos": Vector3(sp2.x, gy + (sp["pos"] as Vector3).y, sp2.y), "yaw": atan2(sw.x, sw.y),
			"by": Vector3(by2.x, gy + by.y, by2.y) if by.is_finite() else Vector3.INF})
	# (the step before the door is the ground at the foot of the house's own steps, not the mud under its deck nor a stair)
	var prof: PackedFloat32Array = loc.get("profile", PackedFloat32Array())
	var o_m := maxf(float(c.get("out_step_m", 1.15)), prof.size() * PROF_M + 0.4 if not prof.is_empty() else 0.0)
	var i_m := float(c.get("in_step_m", 1.05))
	var t_m := float(c.get("threshold_m", 0.3))
	var walk: Array = c.get("walk_in", ["house", "inn"])
	var prefix := "settlement_inn" if kind == "inn" else "settlement_" + kind
	return {
		"id": String(b["id"]), "settlement": String(rec["id"]), "role": String(b.get("role", "")), "kind": kind,
		"interior_id": "%s:%s:%s" % [prefix, String(rec["id"]), String(b["id"])],
		"walk_in": src == "prefab" and walk.has(kind),
		"door": Vector3(at2.x, floor_y, at2.y), "out_dir": out3, "yaw_out": atan2(-n2.x, -n2.y),
		"outside": Vector3(at2.x + n2.x * o_m, gy, at2.y + n2.y * o_m),
		"inside": Vector3(at2.x - n2.x * i_m, floor_y, at2.y - n2.y * i_m),
		"threshold": Vector3(at2.x + n2.x * t_m, gy, at2.y + n2.y * t_m),
		"width": w, "height": h, "floor_y": floor_y, "ground_y": gy, "source": src, "profile": prof, "room": room, "looks": looks, "spots": spots,
	}


## The height under a foot at (x, z) on the doorstep, the deck or the steps before a door; -INF where they are not.
static func step_y(dr: Dictionary, at: Vector2) -> float:
	var prof: PackedFloat32Array = dr.get("profile", PackedFloat32Array())
	if prof.is_empty():
		return -INF
	var door: Vector3 = dr["door"]
	var od: Vector3 = dr["out_dir"]
	var v := at - Vector2(door.x, door.z)
	var o := v.dot(Vector2(od.x, od.z))
	if o < -1.5 or o > prof.size() * PROF_M + 0.1 or absf(v.dot(Vector2(-od.z, od.x))) > 0.9:
		return -INF
	var best := 0.0
	for m in range(maxi(ceili((o - 0.1) / PROF_M), 0), mini(floori((o + 0.1) / PROF_M), prof.size() - 1) + 1):      # a foot's length
		best = maxf(best, prof[m])
	return float(dr["ground_y"]) + best if best > 0.0 else -INF


## Every building's door of settlement record `rec`. `kit`: the region's RegionSites (RegionPager.sites_kit) or null.
static func doors_of(design: Object, rec: Dictionary, kit: Object = null) -> Array:
	var parts := {}
	if is_instance_valid(design):
		for st: Dictionary in design.get(&"sites"):
			if String(st.get("settlement", "")) != String(rec["id"]):
				continue
			for p: Dictionary in st.get("parts", []):
				parts[String(p["id"])] = p
	var out: Array = []
	for b: Dictionary in rec.get("buildings", []):
		out.append(door_of(rec, b, parts.get(String(b["id"]), {}), kit))
	return out


## The door with that building id or interior id over all the design's settlements ({} when none).
static func find(design: Object, id: String, kit: Object = null) -> Dictionary:
	if design == null:
		return {}
	for rec: Dictionary in design.get(&"settlement_recs"):
		for b: Dictionary in rec["buildings"]:
			var d := door_of(rec, b, part_of(design, b), kit)
			if String(d["id"]) == id or String(d["interior_id"]) == id:
				return d
	return {}


# ------------------------------------------------------------------ open or locked

## Where a resident is at `hour` (SettlementPlaces.where's rule: the last schedule entry from that hour or before).
static func place_at(r: Dictionary, hour: int) -> Array:
	var cur: Array = ["home", "home", String(r.get("home", ""))]
	for e: Array in r.get("schedule", []):
		if int(e[0]) <= hour:
			cur = e
	return [String(cur[1]), String(cur[2])]


## Whether the door opens to `who` (a resident id of the cast, "" for a stranger such as a player) at `hour` (0..23):
## {open: bool, why: String}. The household, the keeper's household or the building's workers have the key; a
## stranger finds a home open by day while one of its household is in, an inn while a keeper is at the inn, a work
## building while one of its workers is at work there, a landmark by day.
static func open_for(door: Dictionary, cast: Dictionary, hour: int, who := "") -> Dictionary:
	var c := cfg()
	var bid := String(door["id"])
	var kind := String(door["kind"])
	var day := hour >= int(c.get("day_from", 6)) and hour < int(c.get("night_from", 21))
	var residents: Array = cast.get("residents", [])
	if who != "":
		for r: Dictionary in residents:
			if String(r["id"]) == who and (String(r.get("home", "")) == bid or String(r.get("work", "")) == bid):
				return {"open": true, "why": "key"}
	match kind:
		"landmark":
			return {"open": day, "why": "day" if day else "night"}
		"house":
			if not day:
				return {"open": false, "why": "night"}
			for r: Dictionary in residents:
				if String(r.get("home", "")) == bid and place_at(r, hour) == ["home", bid]:
					return {"open": true, "why": "someone_home"}
			return {"open": false, "why": "nobody_home"}
		"inn":
			for r: Dictionary in residents:
				if String(r.get("role", "")) == "innkeep" and place_at(r, hour) == ["inn", bid]:
					return {"open": true, "why": "keeper_in"}
			return {"open": false, "why": "keeper_out"}
		_:
			for r: Dictionary in residents:
				if String(r.get("work", "")) == bid and place_at(r, hour) == ["work", bid]:
					return {"open": true, "why": "at_work"}
			return {"open": false, "why": "nobody_at_work"}
