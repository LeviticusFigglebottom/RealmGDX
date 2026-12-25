class_name BelorgardPlaces
extends RefCounted
## Belorgard's schedule zones as world positions (AI spec 2.2, 2.6): anchors, seats with a reservation table, patrol
## loops and homes. Positions come from data/ai/belorgard_places.json as offsets from a landmark, turned by the
## building's yaw; the landmark itself is asked from the live world, so a moved building moves its anchors.

var doc: Dictionary = {}
var zones: Dictionary = {}       # zone -> {origin: Vector2, yaw: float, anchors: {name: Array}, tables: Array}
var seats: Dictionary = {}       # seat id -> {id, zone, pos: Vector2, yaw: float, kind, holder: String}
var seat_order: Dictionary = {}  # zone -> Array[String] seat ids in data order
var loops: Dictionary = {}       # loop -> PackedVector2Array
var homes: Dictionary = {}       # lot -> {door: Vector2, out: Vector2, seat: Vector2}
var activities: Dictionary = {}
var _world: Object = null
var _holder_seat: Dictionary = {}   # person key -> seat id


func _init() -> void:
	doc = AiData.load_doc("belorgard_places")
	activities = doc.get("activities", {}) as Dictionary


## `world` is the ValleyWorld (or null in a pure test: data positions and flat ground are used).
func setup(world: Object = null) -> void:
	var _qt := ValleyLife.QB()
	setup_q10(world)
	ValleyLife.QE("belorgard_places.setup", _qt)


func setup_q10(world: Object = null) -> void:
	_world = world if (world != null and is_instance_valid(world)) else null
	zones.clear()
	seats.clear()
	seat_order.clear()
	loops.clear()
	homes.clear()
	_holder_seat.clear()
	var landmarks: Dictionary = {}
	if _world != null and _world.has_method(&"get_landmarks"):
		landmarks = _world.call(&"get_landmarks") as Dictionary
	var zdoc: Dictionary = doc.get("zones", {}) as Dictionary
	for zk: String in zdoc.keys():
		var z: Dictionary = zdoc[zk] as Dictionary
		if z.get("pos", null) == null:
			continue
		var origin := AiData.v2(z["pos"])
		var lm := String(z.get("landmark", ""))
		if landmarks.has(lm) and landmarks[lm] is Vector3:
			origin = Vector2((landmarks[lm] as Vector3).x, (landmarks[lm] as Vector3).z)
		var yaw := float(z.get("frame_yaw_rad", 0.0))
		var out_anchors: Dictionary = {}
		var adoc: Variant = z.get("anchors", {})
		if adoc is Dictionary:
			for ak: String in (adoc as Dictionary).keys():
				var raw: Variant = adoc[ak]
				if not (raw is Array):
					continue
				var pts: Array = []
				for item: Variant in (raw as Array):
					if item is Array and (item as Array).size() == 2 and (item[0] is Array):
						pts.append([_to_world(origin, yaw, AiData.v2(item[0])), _to_world(origin, yaw, AiData.v2(item[1]))])
					else:
						pts.append(_to_world(origin, yaw, AiData.v2(item)))
				out_anchors[ak] = pts
		var tables: Array = []
		for t_v: Variant in (z.get("tables", []) as Array):
			var t := t_v as Dictionary
			tables.append({"pos": _to_world(origin, yaw, AiData.v2(t["offset"])), "size": AiData.v2(t.get("size", [2.0, 0.8])), "yaw": yaw})
		zones[zk] = {"origin": origin, "yaw": yaw, "anchors": out_anchors, "tables": tables}
		if String(z.get("furniture", "")) != "":
			# "world": the world's craft already has this zone's seats and tables (the Flagon's hall); see
			# ValleyResidents._world_furnished.
			(zones[zk] as Dictionary)["furniture"] = String(z["furniture"])
		var ids: Array[String] = []
		for s_v: Variant in (z.get("seats", []) as Array):
			var s := s_v as Dictionary
			var sid := String(s["id"])
			seats[sid] = {
				"id": sid,
				"zone": zk,
				"pos": _to_world(origin, yaw, AiData.v2(s["offset"])),
				"yaw": yaw + deg_to_rad(float(s.get("yaw_deg", 0.0))),
				"kind": String(s.get("kind", "bench")),
				"holder": "",
			}
			ids.append(sid)
		seat_order[zk] = ids
	var ldoc: Dictionary = doc.get("patrol_loops", {}) as Dictionary
	for lk: String in ldoc.keys():
		var pts := PackedVector2Array()
		for p_v: Variant in ((ldoc[lk] as Dictionary).get("posts", []) as Array):
			pts.append(AiData.v2(p_v))
		loops[lk] = pts
	_setup_homes(zdoc.get("homes", {}) as Dictionary)


static func _to_world(origin: Vector2, yaw: float, local: Vector2) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _to_world_q10(origin, yaw, local)
	ValleyLife.QE("belorgard_places._to_world", _qt)
	return _qr


static func _to_world_q10(origin: Vector2, yaw: float, local: Vector2) -> Vector2:
	# Same turn as Basis(Vector3.UP, yaw) applied to (local.x, 0, local.y).
	var c := cos(yaw)
	var s := sin(yaw)
	return origin + Vector2(local.x * c + local.y * s, -local.x * s + local.y * c)


func _setup_homes(hdoc: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_setup_homes_q10(hdoc)
	ValleyLife.QE("belorgard_places._setup_homes", _qt)


func _setup_homes_q10(hdoc: Dictionary) -> void:
	var door_by_name: Dictionary = {}
	var centre_by_name: Dictionary = {}
	if _world != null:
		var doors_v: Variant = _world.get(&"doors")
		if doors_v is Array:
			for d_v: Variant in (doors_v as Array):
				var d := d_v as Dictionary
				if d.get("pos") is Vector3:
					door_by_name[String(d.get("name", ""))] = Vector2((d["pos"] as Vector3).x, (d["pos"] as Vector3).z)
		var ls: Variant = _world.get(&"landscape")
		if ls != null and is_instance_valid(ls):
			var recs: Variant = (ls as Object).get(&"building_records")
			if recs is Array:
				for r_v: Variant in (recs as Array):
					var r := r_v as Dictionary
					if r.get("pos") is Vector3:
						centre_by_name[String(r.get("name", ""))] = Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
	var fallback: Dictionary = hdoc.get("fallback_doors", {}) as Dictionary
	for lot_v: Variant in (hdoc.get("lots", []) as Array):
		var lot := String(lot_v)
		var door: Vector2 = door_by_name.get(lot, AiData.v2(fallback.get(lot, [0, 0])))
		var out := Vector2(0, 1)
		if centre_by_name.has(lot):
			var c: Vector2 = centre_by_name[lot]
			if c.distance_to(door) > 0.1:
				out = (door - c).normalized()
		else:
			out = (Vector2.ZERO - door).normalized() if door.length() > 0.1 else Vector2(0, 1)
		var side := Vector2(-out.y, out.x)
		homes[lot] = {"door": door + out * 0.7, "out": out, "seat": door + out * 0.25 + side * 1.5, "side": side}
		# A stool by each door: the doorstep seat of "seated_home_door".
		var sid := "home_seat_" + lot
		seats[sid] = {"id": sid, "zone": "homes:" + lot, "pos": door + out * 0.25 + side * 1.5, "yaw": atan2(out.x, out.y), "kind": "stool", "holder": ""}
		seat_order["homes:" + lot] = [sid] as Array[String]


func ground_y(p: Vector2) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = ground_y_q10(p)
	ValleyLife.QE("belorgard_places.ground_y", _qt)
	return _qr


func ground_y_q10(p: Vector2) -> float:
	if _world != null and _world.has_method(&"ground_y_at"):
		return float(_world.call(&"stand_y_at" if _world.has_method(&"stand_y_at") else &"ground_y_at", p.x, p.y))
	return 0.0


func ground(p: Vector2) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = ground_q10(p)
	ValleyLife.QE("belorgard_places.ground", _qt)
	return _qr


func ground_q10(p: Vector2) -> Vector3:
	return Vector3(p.x, ground_y(p), p.y)


func has_anchor(zone: String, anchor: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_anchor_q10(zone, anchor)
	ValleyLife.QE("belorgard_places.has_anchor", _qt)
	return _qr


func has_anchor_q10(zone: String, anchor: String) -> bool:
	return zones.has(zone) and ((zones[zone] as Dictionary)["anchors"] as Dictionary).has(anchor)


func anchor_count(zone: String, anchor: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = anchor_count_q10(zone, anchor)
	ValleyLife.QE("belorgard_places.anchor_count", _qt)
	return _qr


func anchor_count_q10(zone: String, anchor: String) -> int:
	if not has_anchor(zone, anchor):
		return 0
	return (((zones[zone] as Dictionary)["anchors"] as Dictionary)[anchor] as Array).size()


## The idx-th point of an anchor list (wrapping); the zone's origin if the anchor does not exist.
func anchor(zone: String, name: String, idx: int = 0) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = anchor_q10(zone, name, idx)
	ValleyLife.QE("belorgard_places.anchor", _qt)
	return _qr


func anchor_q10(zone: String, name: String, idx: int = 0) -> Vector2:
	if not zones.has(zone):
		return Vector2.ZERO
	var z: Dictionary = zones[zone]
	var list: Array = (z["anchors"] as Dictionary).get(name, []) as Array
	if list.is_empty():
		return z["origin"] as Vector2
	var item: Variant = list[posmod(idx, list.size())]
	if item is Array:
		return (item as Array)[0] as Vector2
	return item as Vector2


## A two-point anchor (a field row): [start, end].
func anchor_pair(zone: String, name: String, idx: int = 0) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = anchor_pair_q10(zone, name, idx)
	ValleyLife.QE("belorgard_places.anchor_pair", _qt)
	return _qr


func anchor_pair_q10(zone: String, name: String, idx: int = 0) -> Array:
	if not has_anchor(zone, name):
		return []
	var list: Array = ((zones[zone] as Dictionary)["anchors"] as Dictionary)[name] as Array
	var item: Variant = list[posmod(idx, list.size())]
	return (item as Array) if item is Array else []


func zone_origin(zone: String) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = zone_origin_q10(zone)
	ValleyLife.QE("belorgard_places.zone_origin", _qt)
	return _qr


func zone_origin_q10(zone: String) -> Vector2:
	if zones.has(zone):
		return (zones[zone] as Dictionary)["origin"] as Vector2
	return Vector2.ZERO


func home(lot: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = home_q10(lot)
	ValleyLife.QE("belorgard_places.home", _qt)
	return _qr


func home_q10(lot: String) -> Dictionary:
	if homes.has(lot):
		return homes[lot] as Dictionary
	if not homes.is_empty():
		return homes[homes.keys()[0]] as Dictionary
	return {"door": Vector2.ZERO, "out": Vector2(0, 1), "seat": Vector2(1.5, 0), "side": Vector2(1, 0)}


func loop_posts(loop: String) -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = loop_posts_q10(loop)
	ValleyLife.QE("belorgard_places.loop_posts", _qt)
	return _qr


func loop_posts_q10(loop: String) -> PackedVector2Array:
	return loops.get(loop, PackedVector2Array()) as PackedVector2Array


# ------------------------------------------------------------------ seats (one person each, first to claim)

func seat_of(who: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = seat_of_q10(who)
	ValleyLife.QE("belorgard_places.seat_of", _qt)
	return _qr


func seat_of_q10(who: String) -> Dictionary:
	if _holder_seat.has(who):
		return seats[_holder_seat[who]] as Dictionary
	return {}


## Claims a free seat of `zone` for `who` (their current seat if they already hold one there). {} when all are taken.
func claim_seat(zone: String, who: String, near: Vector2 = Vector2.INF) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = claim_seat_q10(zone, who, near)
	ValleyLife.QE("belorgard_places.claim_seat", _qt)
	return _qr


func claim_seat_q10(zone: String, who: String, near: Vector2 = Vector2.INF) -> Dictionary:
	var held := seat_of(who)
	if not held.is_empty():
		if String(held["zone"]) == zone:
			return held
		release_seat(who)
	var best := ""
	var best_d := INF
	var order: Array = seat_order.get(zone, []) as Array
	for i in order.size():
		var sid := String(order[i])
		var s: Dictionary = seats[sid]
		if String(s["holder"]) != "":
			continue
		var d := float(i) if near == Vector2.INF else (s["pos"] as Vector2).distance_to(near)
		if d < best_d:
			best_d = d
			best = sid
	if best == "":
		return {}
	(seats[best] as Dictionary)["holder"] = who
	_holder_seat[who] = best
	return seats[best] as Dictionary


## Gives one named seat to `who` if nobody holds it (a player sitting down on it). False when it is held.
func take_seat(seat_id: String, who: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = take_seat_q10(seat_id, who)
	ValleyLife.QE("belorgard_places.take_seat", _qt)
	return _qr


func take_seat_q10(seat_id: String, who: String) -> bool:
	if not seats.has(seat_id) or String((seats[seat_id] as Dictionary)["holder"]) != "":
		return false
	release_seat(who)
	(seats[seat_id] as Dictionary)["holder"] = who
	_holder_seat[who] = seat_id
	return true


func release_seat(who: String) -> void:
	var _qt := ValleyLife.QB()
	release_seat_q10(who)
	ValleyLife.QE("belorgard_places.release_seat", _qt)


func release_seat_q10(who: String) -> void:
	if _holder_seat.has(who):
		(seats[_holder_seat[who]] as Dictionary)["holder"] = ""
		_holder_seat.erase(who)


## A seat the player has taken is held under the name "player:<slot>" so residents route to another (spec 2.6).
func seats_held() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = seats_held_q10()
	ValleyLife.QE("belorgard_places.seats_held", _qt)
	return _qr


func seats_held_q10() -> int:
	return _holder_seat.size()


func double_booked() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = double_booked_q10()
	ValleyLife.QE("belorgard_places.double_booked", _qt)
	return _qr


func double_booked_q10() -> int:
	var seen: Dictionary = {}
	var bad := 0
	for who: String in _holder_seat.keys():
		var sid := String(_holder_seat[who])
		if seen.has(sid):
			bad += 1
		seen[sid] = true
	return bad
