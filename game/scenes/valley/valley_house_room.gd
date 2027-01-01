class_name ValleyHouseRoom
extends RefCounted
## Cloud X, A39: the room behind the door of a house the player owns in the walked town. The house itself, its doorway and
## the pieces that came with it (bed, chest, hearth, pegs) are the town's own cottage (ValleyWorld.home_inside, a row with
## `own` in towns/homes.json); in and out he goes as into any home (HomeVisits.set_down). This keeps what is his in it:
##   - the furniture he bought (ValleyHomes: `pieces` stand, `store` is put by): one mesh and one solid box a piece;
##   - the piece in his arms: it goes where he looks, turned as he stands, and is set down only where it fits (the
##     walls, the other pieces, the way to the door, the places one stands at to use the bed, the chest and the hearth);
##   - the leaf that shuts a doorway he has no right to walk through (for sale, or a repossession notice);
##   - his spouse and children, standing in the room while he is in it and they are at home.
## ValleyHomesLife (the provider) asks and acts; nothing here is saved: a piece in his arms is still in the store.
## Per player slot (lv.local_slot). No RNG.

const ROOT_NODE := "ValleyHouseRoom"
const GRID_M := 1.0 / 16.0
const HOLD_GAP_M := 0.45             # the near edge of a carried piece is this far before him
const FLOOR_STEP_M := 0.35
const CELL_M := 0.25                 # the floor is read in squares so wide (_read_floor)
const READ_AT: Array[float] = [1.7, 0.9]      # over the tables, or under a slope of the roof
const READ_AGAIN_MS := 500          # a house whose walls did not stand yet is asked again
const S := 1.0 / 16.0

## The piece in his arms ("" none) and the house it belongs to.
var held := ""
var held_bid := 0
## Resident key -> where they stand in the room; the children: [{key, name, person, pos}].
var within: Dictionary = {}
var kids: Array = []

var _frames: Dictionary = {}         # site -> frame, of the world `_frames_of`
var _frames_of := 0
var _root: Node3D = null
var _nodes: Dictionary = {}          # site -> {sig, node}
var _leaves: Dictionary = {}         # site -> Node3D
var _ghost: Node3D = null
var _ghost_kind := ""
var _child_bodies: StandIns = null


# ------------------------------------------------------------------ the house in the world

## {door (the sill), out, side, looks, centre, half, w, h} of the house at `site`; {} for one without an inside here. A house of the
## country's towns stands at any angle: its floor is `box` (along the wall, inward), and `outside` the step before its door.
func frame(lv: Node, site: String) -> Dictionary:
	var w := lv.get(&"world") as ValleyWorld if lv != null else null
	if w == null or w.landscape == null or w.landscape.site_plan == null:
		return {}
	if _frames_of != w.get_instance_id():
		_frames.clear()
		_frames_of = w.get_instance_id()
	if _frames.has(site):
		var kept: Dictionary = _frames[site]
		if not kept.has("box") and not kept.has("floor") and Time.get_ticks_msec() >= int(kept.get("read_again", 0)):
			_read_floor(lv, kept)
		return kept
	if site.contains(":"):
		return _country_frame(lv, site)
	var h: Dictionary = w.home_inside(site)
	if h.is_empty():
		return {}
	for st: Dictionary in w.landscape.site_plan.sites:
		if String(st.get("id", "")) == site:
			HomeVisits.footprint(h, st)
			var o: Vector3 = h["out"]
			h["side"] = Vector3(-o.z, 0.0, o.x)
			_frames[site] = h
			_read_floor(lv, h)
			return h
	return {}


## What of a house of the walked town lies within its walls: `floor`, the squares one comes to from its door (and by its pieces) without
## going through a wall, and `up`, those of the floor over it. The plan's `half` is the plot, eaves and all, half a metre past the wall:
## asked by that, the street beside the house was a room to furnish. Read once, off what stands there; left out when the walls do not.
func _read_floor(lv: Node, f: Dictionary) -> void:
	f["read_again"] = Time.get_ticks_msec() + READ_AGAIN_MS
	var w := lv.get(&"world") as ValleyWorld
	if w == null or not w.is_inside_tree():
		return
	var pc := lv.get(&"player_actor") as CollisionObject3D
	var space := w.get_world_3d().direct_space_state
	var out: Array[Dictionary] = [{}, {}]
	for up in 2:
		var from: Array[Vector3] = []
		if up == 0:
			from.append(Vector3(0.0, 0.0, 0.7))
		for lk: Dictionary in f["looks"]:
			var q := to_house(f, lk["pos"])
			if (q.y > HomeVisits.FLOOR_H_M) == (up == 1):
				from.append(q)
		for s: Vector3 in from:
			for high: float in READ_AT:
				if not _flood(f, space, pc, s, high, out[up]):
					return
	if out[0].is_empty():
		return
	f["floor"] = out[0]
	f["up"] = out[1]


## Adds the squares one comes to from `s` (house space), looking `high` over its floor; false when that leads past the house: a wall is
## wanting. Each height by itself: a square in the light of a window is wall at the height of the table, and out of a wall a ray goes free.
static func _flood(f: Dictionary, space: PhysicsDirectSpaceState3D, pc: CollisionObject3D, s: Vector3, high: float, into: Dictionary) -> bool:
	var c0 := _square(s)
	var open := func(a: Vector3, b: Vector3) -> bool:
		var q := PhysicsRayQueryParameters3D.create(a, b, 1)
		if pc != null:
			q.exclude = [pc.get_rid()]
		var hit := space.intersect_ray(q)
		return hit.is_empty() or hit["collider"] is CharacterBody3D
	var seen := {}
	var centre: Vector2 = f["centre"]
	var most: Vector2 = (f["half"] as Vector2) + Vector2.ONE * HomeVisits.ANNEX_M
	seen[c0] = true
	var todo: Array[Vector2i] = [c0]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		var a := to_world(f, Vector3((float(c.x) + 0.5) * CELL_M, s.y + high, (float(c.y) + 0.5) * CELL_M))
		if absf(a.x - centre.x) > most.x or absf(a.z - centre.y) > most.y:
			return false
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if seen.has(n) or ((float(n.y) + 0.5) * CELL_M < 0.2 and absf(float(n.x) + 0.5) * CELL_M < float(f["w"]) * 0.5 + CELL_M):
				continue                     # not out by the doorway; a wing may stand forward of it (Alden's Cottage)
			if open.call(a, to_world(f, Vector3((float(n.x) + 0.5) * CELL_M, s.y + high, (float(n.y) + 0.5) * CELL_M))):
				seen[n] = true
				todo.append(n)
	into.merge(seen)
	return true


static func _square(q: Vector3) -> Vector2i:
	return Vector2i(floori(q.x / CELL_M), floori(q.z / CELL_M))


## The same for a house in a town of the country, once it has grown (ValleyHomesCountry, OwnRoom).
func _country_frame(lv: Node, site: String) -> Dictionary:
	var h := ValleyHomes.of(lv.get(&"session") as Object)
	var d: Dictionary = h.house(site).get("inside", {}) if h != null else {}
	if d.is_empty() or not ["bed", "chest"].all(func(k: String) -> bool: return look_at_kind(d, k).is_finite()):
		return {}
	var o: Vector3 = d["out_dir"]
	var f := {"door": d["door"], "out": o, "side": Vector3(-o.z, 0.0, o.x), "looks": d["looks"], "w": d["width"], "h": d["height"], "outside": d["outside"]}
	var a := to_house(f, d["room"][0])
	var b := to_house(f, d["room"][1])
	f["box"] = Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(a.x - b.x), absf(a.z - b.z)))
	var mid := to_world(f, Vector3((f["box"] as Rect2).get_center().x, 0.0, (f["box"] as Rect2).get_center().y))
	f["centre"] = Vector2(mid.x, mid.z)
	_frames[site] = f
	return f


## Along the wall, up, inward (m) from the sill, and back.
static func to_house(f: Dictionary, p: Vector3) -> Vector3:
	var d := p - (f["door"] as Vector3)
	return Vector3(d.dot(f["side"] as Vector3), d.y, -d.dot(f["out"] as Vector3))


static func to_world(f: Dictionary, q: Vector3) -> Vector3:
	return (f["door"] as Vector3) + (f["side"] as Vector3) * q.x + Vector3(0.0, q.y, 0.0) - (f["out"] as Vector3) * q.z


## `p` stands inside the walls, not merely beside the house.
static func in_house(f: Dictionary, p: Vector3) -> bool:
	if f.is_empty():
		return false
	if f.has("box"):
		var q := to_house(f, p)
		return q.z > 0.1 and q.y > -1.2 and q.y < 6.0 and (f["box"] as Rect2).grow(0.1).has_point(Vector2(q.x, maxf(q.z, (f["box"] as Rect2).position.y)))
	if f.has("floor"):
		var q2 := to_house(f, p)
		var at := _square(q2)
		return q2.y > -1.2 and q2.y < 6.0 and ((f["floor"] as Dictionary).has(at) or (q2.y > 1.2 and (f["up"] as Dictionary).has(at)))
	var c: Vector2 = f["centre"]
	var half: Vector2 = f["half"]
	if to_house(f, p).z > 0.2 and absf(p.x - c.x) < half.x and absf(p.z - c.y) < half.y:
		return true
	for lk: Dictionary in f["looks"]:
		var lp: Vector3 = lk["pos"]
		if Vector2(lp.x - p.x, lp.z - p.z).length() < 1.0 and absf(lp.y - p.y) < HomeVisits.FLOOR_H_M and to_house(f, p).z > 0.2:
			return true
	return false


## The place a man stands at to use the piece that came with the house: "bed", "chest", "hearth" (INF: none).
static func look_at_kind(f: Dictionary, kind: String) -> Vector3:
	for lk: Dictionary in f.get("looks", []):
		if HomeVisits.plain_kind(String(lk["kind"])) == kind:
			return lk["pos"]
	return Vector3.INF


## Through the doorway, as into any home of the town.
func step(lv: Node, site: String, inward: bool) -> bool:
	var f := frame(lv, site)
	if f.is_empty():
		return false
	HomeVisits.set_down(lv, f["door"], f["out"], inward)
	if not inward and f.has("outside"):
		HomeVisits.before_steps(lv, f["outside"])
	return true


# ------------------------------------------------------------------ the piece in his arms

func hold(bid: int, kind: String) -> void:
	held = kind
	held_bid = bid


func has_ghost() -> bool:
	return _ghost != null and is_instance_valid(_ghost)


func let_go() -> void:
	held = ""
	held_bid = 0


static func piece_size(kind: String) -> Vector3:
	return AiVoxelModels.size_m(String(ValleyHomes.piece_def(kind).get("model", "")))


## Where the carried piece would stand now: {at: Vector3i (cm from the sill), turn, fits, why ("" | "room" | "door")}.
func spot(lv: Node, f: Dictionary, kind: String) -> Dictionary:
	var pc := lv.get(&"player_actor") as RigActor
	if pc == null or f.is_empty() or kind == "":
		return {"fits": false, "why": "room"}
	var p := pc.global_position
	var fwd := KeyChoice.look_in(lv, pc)
	var look := Vector2(fwd.dot(f["side"] as Vector3), -fwd.dot(f["out"] as Vector3))    # along the wall, inward
	# Its long side across his arms: a quarter turn when he looks along the front wall.
	var turn := (1 if look.x > 0.0 else 3) if absf(look.x) > absf(look.y) else (0 if look.y > 0.0 else 2)
	var size := piece_size(kind)
	var half := Vector2(size.x, size.z) * 0.5 if (turn & 1) == 0 else Vector2(size.z, size.x) * 0.5
	var here := to_house(f, p)
	var reach := HOLD_GAP_M + (half.x if (turn & 1) == 1 else half.y)
	var q := Vector2(here.x, here.z) + look.normalized() * reach
	q = Vector2(snappedf(q.x, GRID_M), snappedf(q.y, GRID_M))
	var out := {"at": Vector3i(roundi(q.x * 100.0), roundi(here.y * 100.0), roundi(q.y * 100.0)), "turn": turn, "fits": false, "why": "room"}
	if q.y - half.y < ValleyHomes.room_num("way_in_m", 1.5) and absf(q.x) - half.x < float(f["w"]) * 0.5 + 0.1:
		out["why"] = "door"
		return out
	var at := to_world(f, Vector3(q.x, here.y, q.y))
	if not in_house(f, at):
		return out
	var space := pc.get_world_3d().direct_space_state
	# The floor under its middle, level with his own.
	var down := PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 0.9, 0.0), at - Vector3(0.0, 0.6, 0.0), 1, [pc.get_rid()])
	var hit := space.intersect_ray(down)
	if hit.is_empty() or absf((hit["position"] as Vector3).y - p.y) > FLOOR_STEP_M:
		return out
	at.y = (hit["position"] as Vector3).y
	out["at"] = Vector3i(roundi(q.x * 100.0), roundi((at.y - (f["door"] as Vector3).y) * 100.0), roundi(q.y * 100.0))
	# No wall between him and it.
	var way := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 1.2, 0.0), Vector3(at.x, p.y + 1.2, at.z), 1, [pc.get_rid()])
	if not space.intersect_ray(way).is_empty():
		return out
	# The spots one stands at to use what is in the house stay free.
	var clear := ValleyHomes.room_num("use_clear_m", 0.35)
	for lk: Dictionary in f["looks"]:
		var l := to_house(f, lk["pos"])
		if absf(l.y - here.y) < HomeVisits.FLOOR_H_M:
			var gap := Vector2(maxf(absf(l.x - q.x) - half.x, 0.0), maxf(absf(l.z - q.y) - half.y, 0.0)).length()
			if gap < clear:
				return out
	var box := BoxShape3D.new()
	box.size = Vector3(size.x - 0.04, maxf(size.y - 0.08, 0.1), size.z - 0.04)
	var over := PhysicsShapeQueryParameters3D.new()
	over.shape = box
	over.transform = Transform3D(_basis(f, turn), at + Vector3(0.0, size.y * 0.5 + 0.04, 0.0))
	over.collision_mask = 1
	over.exclude = [pc.get_rid()]
	if not space.intersect_shape(over, 1).is_empty():
		return out
	out["fits"] = true
	out["why"] = ""
	return out


## A piece's own +X along the front wall and +Z toward the door, then its quarter turns.
static func _basis(f: Dictionary, turn: int) -> Basis:
	var o: Vector3 = f["out"]
	return Basis(Vector3.UP, atan2(o.x, o.z) + float(turn) * PI * 0.5)


static func _piece_xf(f: Dictionary, row: Dictionary) -> Transform3D:
	return Transform3D(_basis(f, int(row["t"])), to_world(f, Vector3(float(row["x"]), float(row["y"]), float(row["z"])) * 0.01))


## The standing piece `pos` is beside, nearest first: [{i, kind, at, reach}].
func pieces_near(f: Dictionary, rows: Array, pos: Vector3) -> Array:
	var out: Array = []
	var here := to_house(f, pos)
	for i in rows.size():
		var r: Dictionary = rows[i]
		var size := piece_size(String(r["k"]))
		var half := Vector2(size.x, size.z) * 0.5 if (int(r["t"]) & 1) == 0 else Vector2(size.z, size.x) * 0.5
		var c := Vector3(float(r["x"]), float(r["y"]), float(r["z"])) * 0.01
		if absf(c.y - here.y) > 1.0:
			continue
		var gap := Vector2(maxf(absf(c.x - here.x) - half.x, 0.0), maxf(absf(c.z - here.z) - half.y, 0.0)).length()
		if gap <= ValleyHomes.room_num("reach_m", 1.6) - 0.7:
			out.append({"i": i, "kind": String(r["k"]), "at": to_world(f, c), "reach": gap + half.length() + 1.0})
	return out


# ------------------------------------------------------------------ the frame

## Every frame: the piece in his arms follows him; he who walks out of the house with it has put it by.
func carry(lv: Node, f: Dictionary) -> void:
	var pc := lv.get(&"player_actor") as RigActor
	if held != "" and (pc == null or not in_house(f, pc.global_position)):
		let_go()
	if held == "" or pc == null:
		if _ghost != null and is_instance_valid(_ghost):
			_ghost.queue_free()
		_ghost = null
		_ghost_kind = ""
		return
	if _ghost == null or not is_instance_valid(_ghost) or _ghost_kind != held:
		if _ghost != null and is_instance_valid(_ghost):
			_ghost.queue_free()
		_ghost = AiVoxelModels.make(String(ValleyHomes.piece_def(held).get("model", "")), true)
		_ghost_kind = held
		if _ghost == null:
			return
		_ghost.name = "InHisArms"
		_root_of(lv).add_child(_ghost)
	var s := spot(lv, f, held)
	var at: Vector3i = s.get("at", Vector3i.ZERO)
	_ghost.global_transform = _piece_xf(f, {"x": at.x, "y": at.y + (0 if bool(s["fits"]) else 35), "z": at.z, "t": int(s.get("turn", 0))})


func _root_of(lv: Node) -> Node3D:
	if _root == null or not is_instance_valid(_root):
		_root = lv.get_node_or_null(ROOT_NODE) as Node3D
		if _root == null:
			_root = Node3D.new()
			_root.name = ROOT_NODE
			lv.add_child(_root)
		_nodes.clear()
		_leaves.clear()
	return _root


## Four times a second: the furniture of each house as it is kept, the shut doors, and who is at home.
func sync(lv: Node, h: ValleyHomes) -> void:
	var slot := int(lv.get(&"local_slot"))
	var pc := lv.get(&"player_actor") as Node3D
	var world_id := (lv.get(&"world") as Object).get_instance_id() if lv.get(&"world") != null else 0
	var home := {}
	var home_site := ""
	for site: String in h.site_ids():
		var f := frame(lv, site)
		if f.is_empty():
			continue
		var bid := int(h.house(site)["bid"])
		var owner := h.owner_of(bid)
		var rows: Array = h.pieces_of(owner, bid) if owner >= 0 else []
		var sig := "%d:%s" % [world_id, str(rows)]
		if String((_nodes.get(site, {}) as Dictionary).get("sig", "")) != sig or _root == null or not is_instance_valid(_root):
			_build(lv, site, f, rows, sig)
		var inside := pc != null and is_instance_valid(pc) and in_house(f, pc.global_position)
		_shut(lv, site, f, not h.door_open_for(slot, bid) and not inside and h.standing_at_door(slot, bid) != "held")      # his who lives there is on the latch
		if inside and h.door_open_for(slot, bid):
			home = f
			home_site = site
	_family(lv, slot, home, home_site)


func _build(lv: Node, site: String, f: Dictionary, rows: Array, sig: String) -> void:
	var root := _root_of(lv)
	if _nodes.has(site):
		((_nodes[site] as Dictionary)["node"] as Node).free()
	var g := Node3D.new()
	g.name = "Room_" + site
	root.add_child(g)
	_nodes[site] = {"sig": sig, "node": g}
	for i in rows.size():
		var r: Dictionary = rows[i]
		var n := Node3D.new()
		n.name = "Piece_%d" % i
		g.add_child(n)
		n.global_transform = _piece_xf(f, r)
		var mi := AiVoxelModels.make(String(ValleyHomes.piece_def(String(r["k"])).get("model", "")), true)
		if mi != null:
			n.add_child(mi)
		var size := piece_size(String(r["k"]))
		n.add_child(_solid(size, Vector3(0.0, size.y * 0.5, 0.0)))


static func _solid(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = at
	body.add_child(cs)
	return body


## The pieces standing in the room of `site` (tests and the photo list read it).
func piece_count(site: String) -> int:
	return ((_nodes[site] as Dictionary)["node"] as Node).get_child_count() if _nodes.has(site) else 0


func is_shut(site: String) -> bool:
	return _leaves.has(site)


## A leaf across the doorway while it is not his to walk through.
func _shut(lv: Node, site: String, f: Dictionary, shut: bool) -> void:
	var root := _root_of(lv)
	if shut == _leaves.has(site):
		return
	if not shut:
		(_leaves[site] as Node).queue_free()
		_leaves.erase(site)
		return
	var w := float(f["w"])
	var hgt := float(f["h"])
	var leaf := Node3D.new()
	leaf.name = "Shut_" + site
	root.add_child(leaf)
	leaf.global_transform = Transform3D(_basis(f, 0), (f["door"] as Vector3) - (f["out"] as Vector3) * 0.03)
	leaf.add_child(_solid(Vector3(w, hgt, 0.12), Vector3(0.0, hgt * 0.5, 0.0)))
	_leaves[site] = leaf
	if DisplayServer.get_name() == "headless":
		return
	var vol := VoxelVolume.new()
	var pal := InteriorHost.aliased(&"cottage")
	var nx := maxi(1, roundi(w / S))
	var ny := maxi(1, roundi(hgt / S))
	vol.create(Vector3i(nx, ny, 1))
	pal.apply_to(vol)
	var boards := InteriorHost.new(vol, pal)
	for x in nx:
		for y in ny:
			var brace := y in [3, 4, ny - 5, ny - 4]
			boards.put(x, y, 0, &"dtimber" if brace else &"dplank", 1 if brace or x % 4 == 0 else 2)
	var me: Variant = vol.build_mesh(Vector2i.ZERO, Vector2i(nx, 1), S, Vector3(-w * 0.5, 0.0, -0.5 * S))
	if me is ArrayMesh and (me as ArrayMesh).get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = me as ArrayMesh
		var ow: Variant = (lv.get(&"world") as ValleyWorld).overworld
		if ow is Object and (ow as Object).has_method(&"material"):
			mi.material_override = (ow as Object).call(&"material") as Material
		leaf.add_child(mi)


# ------------------------------------------------------------------ who is at home

## The household in the room while he is in it: the spouse in the hours their own day has them in this house
## (ValleyWeave's lot), and the children. Their bodies are the town's; when he goes they are behind the door again.
func _family(lv: Node, slot: int, f: Dictionary, site: String) -> void:
	var ai: Variant = lv.get(&"ai_director")
	var r := (ai as Object).get(&"residents") as ValleyResidents if ai is Object and is_instance_valid(ai) else null
	var weave := ValleyWeave.find(lv)
	var vf := lv.get_node_or_null(ValleyFamily.NODE_NAME) as ValleyFamily
	var lives := not f.is_empty() and weave != null and vf != null and weave.lot_id(slot) == ValleyWeave.town_lot(site) and weave._lives_home(slot)
	var st: Dictionary = vf.state(slot) if lives else {}
	var key := String((st.get("spouse", {}) as Dictionary).get("key", ""))
	var ag: ValleyResidents.Agent = r.agent(key) if r != null and key != "" else null
	var home := ag != null and bool(ag.act.get("indoors", false)) and (within.has(key) or ag.phase == ValleyResidents.PH_INDOORS)
	for k: String in within.keys():
		if k != key or not home:
			_behind_the_door(r, k)
	if home:
		if not within.has(key):
			within[key] = _stand_by(lv, f, "bed" if ag.activity == "asleep" else "hearth", [])      # roused, by the bed
			ag.seated = false
			ag.pose_kind = &""
			ag.yaw = _yaw_to(within[key], f["door"])
		ag.phase = ValleyResidents.PH_AT
		ag.pos = within[key]
		ag.speed_now = 0.0
		if not r.external_hold.has(ag.eid):
			r.external_hold[ag.eid] = {"talk": {}}
	_children(lv, slot, f, st.get("children", []) if lives else [])


## A free spot on the floor near where one uses the `kind` of the house, and not on it: a body stands there clear of the
## walls, the furniture, him, the way to the door and the spots in `taken`.
func _stand_by(lv: Node, f: Dictionary, kind: String, taken: Array) -> Vector3:
	var pc := lv.get(&"player_actor") as RigActor
	var by := look_at_kind(f, kind)
	if not by.is_finite():
		by = to_world(f, Vector3(0.0, 0.0, 2.2))
	var away: Array = taken.duplicate()
	for lk: Dictionary in f["looks"]:
		away.append(lk["pos"])
	if pc != null:
		away.append(pc.global_position)
	var space := (lv as Node3D).get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.5
	var best := by
	var best_m := INF
	for i in range(-7, 8):
		for j in range(-7, 8):
			var p := by + Vector3(float(i) * 0.4, 0.0, float(j) * 0.4)
			var m := Vector2(float(i), float(j)).length()
			if m >= best_m or not in_house(f, p) or to_house(f, p).z < 1.0:
				continue
			if away.any(func(o: Vector3) -> bool: return absf(o.y - p.y) < 1.5 and Vector2(o.x - p.x, o.z - p.z).length() < 0.6):
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 0.9, 0.0), p - Vector3(0.0, 0.4, 0.0), 1))
			if hit.is_empty() or absf((hit["position"] as Vector3).y - by.y) > 0.2:
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = body
			q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, 0.9, 0.0))
			q.collision_mask = 1
			if space.intersect_shape(q, 1).is_empty() and space.intersect_ray(PhysicsRayQueryParameters3D.create(by + Vector3(0.0, 1.2, 0.0), p + Vector3(0.0, 1.2, 0.0), 1)).is_empty():
				best = p
				best_m = m
	return best


static func _yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


func _behind_the_door(r: ValleyResidents, key: String) -> void:
	within.erase(key)
	var ag: ValleyResidents.Agent = r.agent(key) if r != null else null
	if ag == null:
		return
	r.external_hold.erase(ag.eid)
	ag.phase = ValleyResidents.PH_INDOORS
	var lot: Dictionary = r.places.home(String(ag.person.get("home", ""))) if r.places != null else {}
	if lot.has("door"):
		ag.pos = r.places.ground(lot["door"] as Vector2)
	if not bool(ag.act.get("indoors", false)):
		ag.activity = ""                   # the day's plan sends them on their way from the door


func _children(lv: Node, slot: int, f: Dictionary, rows: Array) -> void:
	if kids.size() == mini(rows.size(), 3):
		return
	kids.clear()
	if _child_bodies != null and is_instance_valid(_child_bodies):
		_child_bodies.clear()
	var spots: Array = within.values()
	var before := spots.size()
	for _n in mini(rows.size(), 3):
		spots.append(_stand_by(lv, f, "hearth", spots))
	spots = spots.slice(before)
	for i in spots.size():
		var c: Dictionary = rows[i]
		kids.append({"key": "family_%d_%s" % [slot, String(c.get("heir_id", ""))], "name": String(c.get("given_name", "")),
			"person": int(c.get("person", 0)), "pos": spots[i]})
		if StandIns.shown():
			if _child_bodies == null or not is_instance_valid(_child_bodies):
				_child_bodies = StandIns.make(lv, "HouseChildren")
			_child_bodies.person("child_%d" % i, {"age_band": &"child", "role": &"commoner"}, spots[i], _yaw_to(spots[i], f["door"]))
