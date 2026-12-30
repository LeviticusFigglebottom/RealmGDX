class_name RealmArms
extends RefCounted
## The arms of the realm whose land it is, seen in the country (cloud CT, docs/cloud/ct/REALM.md): a standing banner on every road into a
## country town, and two at each border post, one for either land, each turned to whoever comes out of the other. The arms are the
## Codex's own (HeraldryGenerator.generate_for_faction), the owner is the Chronicle's of now: after a conquest another banner stands there.
##
##   arms_of     pure: a realm's arms
##   gates       pure of the design: where a banner stands by each road into each country town (RegionRoadside.verge_spot: off the road,
##               the houses, the stones and the places of the wild)
##   at_post     pure: the two of a border post, on the far verge from the guard's hut
##   standard    the banner as a node (one mesh a coat of arms), for whoever wants one: the realm's hall in Belorgard asks too
##
## ValleyLife provider "realm_arms", for the frame alone. Nothing is saved, nothing is drawn by lot; nothing that stood before moves.

const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const S := 1.0 / 16.0
const NEAR_M := 170.0
const POLL_S := 1.0
const GATE_M: Array[float] = [12.0, 20.0, 30.0, 42.0, 60.0, 80.0]        # past the town's edge
const PAST_M: Array[float] = [10.0, 18.0, 28.0, 40.0, 60.0, 80.0]  # past the crossroads a short way to the town leads from
const RADIUS_M := 0.75
const POST_ALONG_M := 6.0
const PAD := HeraldryGenerator.BANNER_PAD_DEPTH

var _meshes: Dictionary = {}                           # digest -> ArrayMesh (not static: a mesh must not outlive the renderer)
static var _arms: Dictionary = {}
var _baking: Dictionary = {}                           # digest -> [task, [mesh]]
static var planted := ""                               # tests only: "blue": one banner for all; "stale": the first owner's for good

var rows: Array = []                                   # {id, at: Vector2, face: Vector2, town} or {.., realm} at a post
var up: Dictionary = {}                                # id -> {realm, node}
var built_ms := 0.0                                    # the longest a banner took
var _t := 0.0
var _gates_of := 0
var _gates: Array = []


# ------------------------------------------------------------------ whose arms

## Kept a realm, a name and a seat of it: the rules of its people are read from a file each time they are asked.
static func arms_of(ch: Object, realm: Dictionary) -> Dictionary:
	var key := "%d|%d|%s|%d" % [int(ch.call(&"get_seed")), int(realm.get("id", 0)), String(realm.get("name", "")), int(realm.get("capital", 0))]
	if not _arms.has(key):
		if _arms.size() > 64:
			_arms.clear()
		_arms[key] = _arms_new(ch, realm)
	return _arms[key]


static func _arms_new(ch: Object, realm: Dictionary) -> Dictionary:
	var cul := ""
	if int(realm.get("capital", 0)) != 0 and ch.has_method(&"get_site_descriptor"):
		var sd: Variant = ch.call(&"get_site_descriptor", int(realm["capital"]))
		if sd is Dictionary and (sd as Dictionary).has("culture"):
			cul = HeraldryGenerator.culture_id_from_index(int((sd as Dictionary)["culture"]))
	return HeraldryGenerator.generate_for_faction(realm, int(ch.call(&"get_seed")), cul)


## The banner's mesh is made on a worker (it is thirty milliseconds of work); true once it is there.
func ready(arms: Dictionary) -> bool:
	_claim()
	var key := HeraldryGenerator.arms_digest(arms)
	if not _meshes.has(key) and not _baking.has(key):
		var out: Array = []
		_baking[key] = [WorkerThreadPool.add_task(_bake_into.bind(out, arms)), out]
	return _meshes.has(key)


## Takes what the workers have done.
func _claim() -> void:
	for key: String in _baking.keys():
		if WorkerThreadPool.is_task_completed(int(_baking[key][0])):
			WorkerThreadPool.wait_for_task_completion(int(_baking[key][0]))
			if _meshes.size() > 24:
				_meshes.clear()
			_meshes[key] = _baking[key][1][0]
			_baking.erase(key)


## A task nobody claims keeps its mesh past the renderer's end. (Here the object calls nothing of its own: it is going.)
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for b: Array in _baking.values():
			WorkerThreadPool.wait_for_task_completion(int(b[0]))


func mesh_of(arms: Dictionary) -> ArrayMesh:
	var key := HeraldryGenerator.arms_digest(arms)
	if not _meshes.has(key):
		_meshes[key] = _bake(arms)
	return _meshes[key]


static func _bake_into(out: Array, arms: Dictionary) -> void:
	out.append(_bake(arms))


static func _bake(arms: Dictionary) -> ArrayMesh:
	var lot := HeraldryGenerator.BANNER_LOT_SIZE
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 2, lot.y + PAD + 2, lot.z + 2))
	HeraldryGenerator.build_voxel_banner(arms, vol, Vector3i(1, PAD, 1), {"mount_mode": "standard"})
	vol.fill_box(Vector3i.ZERO, Vector3i(lot.x + 1, PAD - 1, lot.z + 1), 0)          # its foot alone, not the paving of a hall
	return vol.build_mesh(Vector2i.ZERO, Vector2i(lot.x + 2, lot.z + 2), S, Vector3(-19.0, -float(PAD) - 1.0, -11.0))


## The banner of `realm` (a row of get_realms) as a node; its cloth looks to +Z.
func standard(ch: Object, realm: Dictionary) -> Node3D:
	var arms := arms_of(ch, realm)
	var n := MeshInstance3D.new()
	n.name = "Standard"
	n.mesh = mesh_of(arms)
	for i in n.mesh.get_surface_count():
		n.set_surface_override_material(i, RigBake.material())
	n.set_meta(&"realm", int(realm["id"]))
	n.set_meta(&"blazon", String(arms["blazon"]))
	return n


# ------------------------------------------------------------------ where

static func gates(rs: RegionRoadside, towns: Dictionary) -> Array:
	var out: Array = []
	var nodes: Array = rs.places.keys()
	nodes.sort()
	for node: String in nodes:
		var pl: Dictionary = rs.places[node]
		if not towns.has(int(pl["settlement_id"])) or String(pl["hamlet"]) == "hub":
			continue
		for e: Array in _ends(rs, node):
			var l := float(rs.road_rec[e[0]]["length_m"])
			var got := false
			for more: float in GATE_M:
				got = got or (float(pl["radius"]) + more <= l - 4.0 and _gate(rs, out, e, float(pl["radius"]) + more, int(pl["settlement_id"])))
			if got or l > float(pl["radius"]) + 90.0:
				continue
			for on: Array in _ends(rs, String(e[2])):             # a short way to the crossroads: by each road beyond it
				if on[0] == e[0]:
					continue
				for m: float in PAST_M:
					if m < float(rs.road_rec[on[0]]["length_m"]) * 0.5 and _gate(rs, out, on, m, int(pl["settlement_id"])):
						break
		if not out.any(func(r: Dictionary) -> bool: return int(r["town"]) == int(pl["settlement_id"])):
			_in_town(rs, out, node, pl)
	return out


## A town whose ways out are all taken (another town's ground, a bridge, stones): the banner stands within it, by its road, between houses.
static func _in_town(rs: RegionRoadside, out: Array, node: String, pl: Dictionary) -> void:
	var sid := int(pl["settlement_id"])
	var rec := {}
	for q: Dictionary in rs.design.settlement_recs:
		if int(q.get("settlement_id", 0)) == sid:
			rec = q
	if rec.is_empty():
		return
	var solids := TownPride.solids_of(rs.design, rec)
	for e: Array in _ends(rs, node):
		var l := float(rs.road_rec[e[0]]["length_m"])
		var m := minf(l, float(pl["radius"]))
		while m > 14.0:
			var o := rs.road_at(String(e[0]), m if bool(e[1]) else l - m)
			var tg := (o[1] as Vector2) * (1.0 if bool(e[1]) else -1.0)
			for off: float in [1.2, -1.2, 2.4, -2.4, 4.0, -4.0]:
				var at := (o[0] as Vector2) + Vector2(-tg.y, tg.x) * (off + signf(off) * float(rs.road_rec[e[0]]["half_width"]))
				if _free(rs, rec, solids, at):
					out.append({"id": "gate:%d:%s:in" % [sid, e[0]], "at": at, "face": tg, "town": sid})
					return
			m -= 4.0


static func _free(rs: RegionRoadside, rec: Dictionary, solids: Array, at: Vector2) -> bool:
	return rs.design._query_road_info(at.x, at.y).x >= RADIUS_M and rs.design._query_river_info(at.x, at.y).x >= 3.0 and ValleyLawTowns._clear_of(rec, at, RADIUS_M) \
		and not solids.any(func(q: Vector3) -> bool: return Vector2(q.x, q.y).distance_to(at) < q.z + RADIUS_M + 0.4) \
		and not (rec["buildings"] as Array).any(func(b: Dictionary) -> bool: return (b.get("door", b["pos"]) as Vector2).distance_to(at) < 3.0) \
		and not (rec.get("streets", []) as Array).any(func(st: Dictionary) -> bool: return SettlementPlanner.poly_dist(at, st["points"]) < float(st.get("half_width", 1.5)) + 0.4) \
		and not rs.items.any(func(q: Dictionary) -> bool: return (q["pos"] as Vector2).distance_to(at) < float(q["radius"]) + 2.5)


## The banners of a realm's seat, where its record has places for them (rec["compounds"], SeatPlan: `arms` [[Vector2, quarter turns], ..]).
static func at_seats(recs: Array, towns: Dictionary) -> Array:
	var out: Array = []
	for rec: Dictionary in recs:
		if towns.has(int(rec.get("settlement_id", 0))):
			for c: Dictionary in rec.get("compounds", []):
				for a: Array in c.get("arms", []):
					out.append({"id": "seat:%d:%d" % [int(rec["settlement_id"]), out.size()], "at": a[0], "face": SitePlan.turn(int(a[1]), Vector2(0, 1)), "town": int(rec["settlement_id"])})
	return out


## The roads that end in `node`: [road, whether it starts there, the node at its other end].
static func _ends(rs: RegionRoadside, node: String) -> Array:
	var out: Array = []
	var roads: Array = rs.road_rec.keys()
	roads.sort()
	for id: String in roads:
		var rd: Dictionary = rs.road_rec[id]
		if String(rd["from"]) == node or String(rd["to"]) == node:
			out.append([id, String(rd["from"]) == node, String(rd["to"] if String(rd["from"]) == node else rd["from"])])
	return out


## One banner by the road `e` (_ends' row), `m` metres from its near end, its cloth to whoever comes down it; false where the verge has no room.
static func _gate(rs: RegionRoadside, out: Array, e: Array, m: float, town: int) -> bool:
	var side := 1.0 if bool(e[1]) else -1.0
	var spot := rs.verge_spot(String(e[0]), m if bool(e[1]) else float(rs.road_rec[e[0]]["length_m"]) - m, side, RADIUS_M, 0.6)
	if spot.is_empty() or out.any(func(r: Dictionary) -> bool: return (r["at"] as Vector2).distance_to(spot[0]) < 12.0):
		return false
	out.append({"id": "gate:%d:%s:%s" % [town, e[0], "a" if bool(e[1]) else "b"], "at": spot[0], "face": (rs.road_at(String(e[0]), float(spot[2]))[1] as Vector2) * side, "town": town})
	return true


## `post`: WarPlaces' row; `r`: its road's record; `first`: which of its two realms' land the road starts in; `clear`: Callable(Vector2) -> bool.
static func at_post(post: Dictionary, r: Dictionary, first: int, clear: Callable) -> Array:
	var out: Array = []
	var p := Vector2((post["pos"] as Vector3).x, (post["pos"] as Vector3).z)
	var pts: PackedVector2Array = r["pts"]
	var s := 0.0
	var best := INF
	var at := 0.0
	for i in range(1, pts.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])
		if q.distance_to(p) < best:
			best = q.distance_to(p)
			s = at + q.distance_to(pts[i - 1])
		at += pts[i].distance_to(pts[i - 1])
	var a := int(post["site"]["realm"])
	var b := int(post["site"]["other"])
	for k: float in [-1.0, 1.0]:                       # the land the road comes from, and the land it goes to
		var realm := first if k < 0.0 else (b if first == a else a)
		for more: float in [0.0, 3.0, 6.0, 10.0]:
			var o := WarPlaces._point(r, clampf(s + k * (POST_ALONG_M + more), 0.0, float(r["len"])))
			var d: Vector2 = o[1]
			var right := Vector2(-d.y, d.x)
			if right.dot(p - (o[0] as Vector2)) > 0.0:
				right = -right                               # across the road from the hut
			var done := false
			for off: float in [3.6, 4.6, 5.6]:
				var spot := (o[0] as Vector2) + right * off
				if bool(clear.call(spot)):
					out.append({"id": "%s:%s" % [post["id"], "a" if k < 0.0 else "b"], "at": spot, "face": -d * k, "realm": realm})
					done = true
					break
			if done:
				break
	return out


# ------------------------------------------------------------------ the frame

func on_loaded(_lv: Node) -> void:
	_clear()
	rows = []
	_gates_of = 0


func _clear() -> void:
	for id: String in up:
		if is_instance_valid(up[id]["node"]):
			(up[id]["node"] as Node).queue_free()
	up = {}


func on_valley_tick(lv: Node, dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = POLL_S
	stand(lv)


func stand(lv: Node) -> void:
	var a: Variant = lv.get(&"player_actor")
	var w: Object = lv.get(&"world")
	var region: Object = w.get(&"region") if w != null else null
	var h := RealmHere.of(lv)
	if not (a is Node3D) or not is_instance_valid(a) or not (a as Node3D).is_inside_tree() or region == null or region.get(&"design") == null or h == null:
		return
	var rs := region.get(&"roadside") as RegionRoadside
	var f := h.now(lv)
	if rs == null or (f["towns"] as Dictionary).is_empty():
		return
	if _gates_of != rs.get_instance_id():
		_gates_of = rs.get_instance_id()
		_clear()
		for sid: int in f["towns"]:                       # as the country opens, not at the first step toward a banner
			if (f["realms"] as Dictionary).has(int(f["towns"][sid]["owner"])):
				ready(arms_of((lv.get(&"session") as Object).get(&"chronicle"), f["realms"][int(f["towns"][sid]["owner"])]))
		_gates = gates(rs, f["towns"]) + at_seats((region.get(&"design") as RegionDesign).settlement_recs, f["towns"])
	_claim()
	rows = _gates + _posts(lv, w, region, f)
	var p := Vector2((a as Node3D).global_position.x, (a as Node3D).global_position.z)
	var want := {}
	for r: Dictionary in rows:
		var realm := int(r["realm"]) if r.has("realm") else int((f["towns"].get(int(r["town"]), {}) as Dictionary).get("owner", 0))
		if planted == "stale" and up.has(r["id"]):
			realm = int(up[r["id"]]["realm"])
		if (r["at"] as Vector2).distance_to(p) < NEAR_M and (f["realms"] as Dictionary).has(realm):
			want[r["id"]] = [r, realm]
	for id: String in up.keys():
		if not want.has(id) or int(want[id][1]) != int(up[id]["realm"]) or not is_instance_valid(up[id]["node"]):
			if is_instance_valid(up[id]["node"]):
				(up[id]["node"] as Node).queue_free()
			up.erase(id)
	for id: String in want:
		if up.has(id):
			continue
		var t0 := Time.get_ticks_usec()
		var ch: Object = (lv.get(&"session") as Object).get(&"chronicle")
		var realm: Dictionary = f["realms"][int(want[id][1]) if planted != "blue" else (f["realms"] as Dictionary).keys()[0]]
		if not ready(arms_of(ch, realm)):
			continue
		var n := standard(ch, realm)
		var r: Dictionary = want[id][0]
		var at: Vector2 = r["at"]
		n.name = "RealmStandard_" + id.replace(":", "_").replace("-", "_")
		n.top_level = true
		lv.add_child(n)
		n.global_transform = Transform3D(Basis(Vector3.UP, atan2((r["face"] as Vector2).x, (r["face"] as Vector2).y)), StandIns.low_ground(w, Vector3(at.x, 0.0, at.y), 0.4))
		up[id] = {"realm": int(want[id][1]), "node": n}
		built_ms = maxf(built_ms, float(Time.get_ticks_usec() - t0) / 1000.0)


func _posts(lv: Node, w: Object, region: Object, f: Dictionary) -> Array:
	var out: Array = []
	var posts := BorderDesk.posts(lv)
	if posts.is_empty():
		return out
	var rl := ValleyLife.of(lv).provider("roadlife") as RoadLife
	var roads := rl.roads(lv)
	var t := WildCountry.RegionTerrain.new(region.get(&"design"), w.get(&"hamlet_places") if w.get(&"hamlet_places") is Array else [])
	var clear := func(q: Vector2) -> bool: return t.road_edge(q.x, q.y) > RADIUS_M and t.river_edge(q.x, q.y) > 1.5 and t.building_clear(q.x, q.y)
	for r: Dictionary in posts:
		if roads.has(r["road"]):
			var rec: Dictionary = roads[r["road"]]
			var first := int((RealmHere.of(lv).at(lv, (rec["pts"] as PackedVector2Array)[0]) as Dictionary).get("realm", 0))
			if first in [int(r["site"]["realm"]), int(r["site"]["other"])]:
				out.append_array(at_post(r, rec, first, clear))
			else:
				out.append_array(at_post(r, rec, int(f["towns"][int(String(r["id"]).get_slice(":", 2).get_slice("-", 0))]["owner"]), clear))
	return out
