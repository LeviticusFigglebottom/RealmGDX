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

## {door (the sill), out, side, looks, centre, half, w, h} of the house at `site`; {} for one without an inside here.
func frame(lv: Node, site: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := lv.get(&"world") as ValleyWorld if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd frame:42")
	if w == null or w.landscape == null or w.landscape.site_plan == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd frame:44")
	if _frames_of != w.get_instance_id():
		_frames.clear()
		_frames_of = w.get_instance_id()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd frame:47")
	if _frames.has(site):
		return _frames[site]
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd frame:49")
	var h: Dictionary = w.home_inside(site)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd frame:50")
	if h.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd frame:52")
	for st: Dictionary in w.landscape.site_plan.sites:
		if String(st.get("id", "")) == site:
			HomeVisits.footprint(h, st)
			var o: Vector3 = h["out"]
			h["side"] = Vector3(-o.z, 0.0, o.x)
			_frames[site] = h
			return h
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd frame:59")
	return {}


## Along the wall, up, inward (m) from the sill, and back.
static func to_house(f: Dictionary, p: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var d := p - (f["door"] as Vector3)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd to_house:65")
	return Vector3(d.dot(f["side"] as Vector3), d.y, -d.dot(f["out"] as Vector3))


static func to_world(f: Dictionary, q: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return (f["door"] as Vector3) + (f["side"] as Vector3) * q.x + Vector3(0.0, q.y, 0.0) - (f["out"] as Vector3) * q.z


## `p` stands inside the walls (or by a piece in the wing), not merely beside the house.
static func in_house(f: Dictionary, p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	if f.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd in_house:76")
	var c: Vector2 = f["centre"]
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd in_house:77")
	var half: Vector2 = f["half"]
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd in_house:78")
	if to_house(f, p).z > 0.2 and absf(p.x - c.x) < half.x and absf(p.z - c.y) < half.y:
		return true
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd in_house:80")
	for lk: Dictionary in f["looks"]:
		var lp: Vector3 = lk["pos"]
		if Vector2(lp.x - p.x, lp.z - p.z).length() < 1.0 and absf(lp.y - p.y) < HomeVisits.FLOOR_H_M and to_house(f, p).z > 0.2:
			return true
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd in_house:84")
	return false


## The place a man stands at to use the piece that came with the house: "bed", "chest", "hearth" (INF: none).
static func look_at_kind(f: Dictionary, kind: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	for lk: Dictionary in f.get("looks", []):
		if HomeVisits.plain_kind(String(lk["kind"])) == kind:
			return lk["pos"]
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd look_at_kind:92")
	return Vector3.INF


## Through the doorway, as into any home of the town.
func step(lv: Node, site: String, inward: bool) -> bool:
	var zzt := Time.get_ticks_usec()
	var f := frame(lv, site)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd step:98")
	if f.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd step:100")
	HomeVisits.set_down(lv, f["door"], f["out"], inward)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd step:101")
	return true


# ------------------------------------------------------------------ the piece in his arms

func hold(bid: int, kind: String) -> void:
	var zzt := Time.get_ticks_usec()
	held = kind
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd hold:108")
	held_bid = bid


func has_ghost() -> bool:
	var zzt := Time.get_ticks_usec()
	return _ghost != null and is_instance_valid(_ghost)


func let_go() -> void:
	var zzt := Time.get_ticks_usec()
	held = ""
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd let_go:117")
	held_bid = 0


static func piece_size(kind: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return AiVoxelModels.size_m(String(ValleyHomes.piece_def(kind).get("model", "")))


## Where the carried piece would stand now: {at: Vector3i (cm from the sill), turn, fits, why ("" | "room" | "door")}.
func spot(lv: Node, f: Dictionary, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pc := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:127")
	if pc == null or f.is_empty() or kind == "":
		return {"fits": false, "why": "room"}
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:129")
	var p := pc.global_position
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:130")
	var fwd := Vector3(sin(pc.face_yaw), 0.0, cos(pc.face_yaw))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:131")
	var look := Vector2(fwd.dot(f["side"] as Vector3), -fwd.dot(f["out"] as Vector3))    # along the wall, inward
	# Its long side across his arms: a quarter turn when he looks along the front wall.
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:133")
	var turn := (1 if look.x > 0.0 else 3) if absf(look.x) > absf(look.y) else (0 if look.y > 0.0 else 2)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:134")
	var size := piece_size(kind)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:135")
	var half := Vector2(size.x, size.z) * 0.5 if (turn & 1) == 0 else Vector2(size.z, size.x) * 0.5
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:136")
	var here := to_house(f, p)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:137")
	var reach := HOLD_GAP_M + (half.x if (turn & 1) == 1 else half.y)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:138")
	var q := Vector2(here.x, here.z) + look.normalized() * reach
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:139")
	q = Vector2(snappedf(q.x, GRID_M), snappedf(q.y, GRID_M))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:140")
	var out := {"at": Vector3i(roundi(q.x * 100.0), roundi(here.y * 100.0), roundi(q.y * 100.0)), "turn": turn, "fits": false, "why": "room"}
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:141")
	if q.y - half.y < ValleyHomes.room_num("way_in_m", 1.5) and absf(q.x) - half.x < float(f["w"]) * 0.5 + 0.1:
		out["why"] = "door"
		return out
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:144")
	var at := to_world(f, Vector3(q.x, here.y, q.y))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:145")
	if not in_house(f, at):
		return out
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:147")
	var space := pc.get_world_3d().direct_space_state
	# The floor under its middle, level with his own.
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:149")
	var down := PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 0.9, 0.0), at - Vector3(0.0, 0.6, 0.0), 1, [pc.get_rid()])
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:150")
	var hit := space.intersect_ray(down)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:151")
	if hit.is_empty() or absf((hit["position"] as Vector3).y - p.y) > FLOOR_STEP_M:
		return out
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:153")
	at.y = (hit["position"] as Vector3).y
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:154")
	out["at"] = Vector3i(roundi(q.x * 100.0), roundi((at.y - (f["door"] as Vector3).y) * 100.0), roundi(q.y * 100.0))
	# No wall between him and it.
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:156")
	var way := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 1.2, 0.0), Vector3(at.x, p.y + 1.2, at.z), 1, [pc.get_rid()])
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:157")
	if not space.intersect_ray(way).is_empty():
		return out
	# The spots one stands at to use what is in the house stay free.
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:160")
	var clear := ValleyHomes.room_num("use_clear_m", 0.35)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:161")
	for lk: Dictionary in f["looks"]:
		var l := to_house(f, lk["pos"])
		if absf(l.y - here.y) < HomeVisits.FLOOR_H_M:
			var gap := Vector2(maxf(absf(l.x - q.x) - half.x, 0.0), maxf(absf(l.z - q.y) - half.y, 0.0)).length()
			if gap < clear:
				return out
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:167")
	var box := BoxShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:168")
	box.size = Vector3(size.x - 0.04, maxf(size.y - 0.08, 0.1), size.z - 0.04)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:169")
	var over := PhysicsShapeQueryParameters3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:170")
	over.shape = box
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:171")
	over.transform = Transform3D(_basis(f, turn), at + Vector3(0.0, size.y * 0.5 + 0.04, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:172")
	over.collision_mask = 1
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:173")
	over.exclude = [pc.get_rid()]
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:174")
	if not space.intersect_shape(over, 1).is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:176")
	out["fits"] = true
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:177")
	out["why"] = ""
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd spot:178")
	return out


## A piece's own +X along the front wall and +Z toward the door, then its quarter turns.
static func _basis(f: Dictionary, turn: int) -> Basis:
	var zzt := Time.get_ticks_usec()
	var o: Vector3 = f["out"]
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _basis:184")
	return Basis(Vector3.UP, atan2(o.x, o.z) + float(turn) * PI * 0.5)


static func _piece_xf(f: Dictionary, row: Dictionary) -> Transform3D:
	var zzt := Time.get_ticks_usec()
	return Transform3D(_basis(f, int(row["t"])), to_world(f, Vector3(float(row["x"]), float(row["y"]), float(row["z"])) * 0.01))


## The standing piece `pos` is beside, nearest first: [{i, kind, at, reach}].
func pieces_near(f: Dictionary, rows: Array, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd pieces_near:194")
	var here := to_house(f, pos)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd pieces_near:195")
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
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd pieces_near:205")
	return out


# ------------------------------------------------------------------ the frame

## Every frame: the piece in his arms follows him; he who walks out of the house with it has put it by.
func carry(lv: Node, f: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var pc := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd carry:213")
	if held != "" and (pc == null or not in_house(f, pc.global_position)):
		let_go()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd carry:215")
	if held == "" or pc == null:
		if _ghost != null and is_instance_valid(_ghost):
			_ghost.queue_free()
		_ghost = null
		_ghost_kind = ""
		return
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd carry:221")
	if _ghost == null or not is_instance_valid(_ghost) or _ghost_kind != held:
		if _ghost != null and is_instance_valid(_ghost):
			_ghost.queue_free()
		_ghost = AiVoxelModels.make(String(ValleyHomes.piece_def(held).get("model", "")), true)
		_ghost_kind = held
		if _ghost == null:
			return
		_ghost.name = "InHisArms"
		_root_of(lv).add_child(_ghost)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd carry:230")
	var s := spot(lv, f, held)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd carry:231")
	var at: Vector3i = s.get("at", Vector3i.ZERO)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd carry:232")
	_ghost.global_transform = _piece_xf(f, {"x": at.x, "y": at.y + (0 if bool(s["fits"]) else 35), "z": at.z, "t": int(s.get("turn", 0))})


func _root_of(lv: Node) -> Node3D:
	var zzt := Time.get_ticks_usec()
	if _root == null or not is_instance_valid(_root):
		_root = lv.get_node_or_null(ROOT_NODE) as Node3D
		if _root == null:
			_root = Node3D.new()
			_root.name = ROOT_NODE
			lv.add_child(_root)
		_nodes.clear()
		_leaves.clear()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _root_of:244")
	return _root


## Four times a second: the furniture of each house as it is kept, the shut doors, and who is at home.
func sync(lv: Node, h: ValleyHomes) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd sync:250")
	var pc := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd sync:251")
	var world_id := (lv.get(&"world") as Object).get_instance_id() if lv.get(&"world") != null else 0
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd sync:252")
	var home := {}
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd sync:253")
	var home_site := ""
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd sync:254")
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
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd sync:269")
	_family(lv, slot, home, home_site)


func _build(lv: Node, site: String, f: Dictionary, rows: Array, sig: String) -> void:
	var zzt := Time.get_ticks_usec()
	var root := _root_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _build:274")
	if _nodes.has(site):
		((_nodes[site] as Dictionary)["node"] as Node).free()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _build:276")
	var g := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _build:277")
	g.name = "Room_" + site
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _build:278")
	root.add_child(g)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _build:279")
	_nodes[site] = {"sig": sig, "node": g}
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _build:280")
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
	var zzt := Time.get_ticks_usec()
	var body := StaticBody3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _solid:295")
	body.name = "Body"
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _solid:296")
	body.collision_layer = 1
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _solid:297")
	body.collision_mask = 0
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _solid:298")
	var cs := CollisionShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _solid:299")
	var box := BoxShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _solid:300")
	box.size = size
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _solid:301")
	cs.shape = box
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _solid:302")
	cs.position = at
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _solid:303")
	body.add_child(cs)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _solid:304")
	return body


## The pieces standing in the room of `site` (tests and the photo list read it).
func piece_count(site: String) -> int:
	var zzt := Time.get_ticks_usec()
	return ((_nodes[site] as Dictionary)["node"] as Node).get_child_count() if _nodes.has(site) else 0


func is_shut(site: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return _leaves.has(site)


## A leaf across the doorway while it is not his to walk through.
func _shut(lv: Node, site: String, f: Dictionary, shut: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var root := _root_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:319")
	if shut == _leaves.has(site):
		return
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:321")
	if not shut:
		(_leaves[site] as Node).queue_free()
		_leaves.erase(site)
		return
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:325")
	var w := float(f["w"])
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:326")
	var hgt := float(f["h"])
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:327")
	var leaf := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:328")
	leaf.name = "Shut_" + site
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:329")
	root.add_child(leaf)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:330")
	leaf.global_transform = Transform3D(_basis(f, 0), (f["door"] as Vector3) - (f["out"] as Vector3) * 0.03)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:331")
	leaf.add_child(_solid(Vector3(w, hgt, 0.12), Vector3(0.0, hgt * 0.5, 0.0)))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:332")
	_leaves[site] = leaf
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:333")
	if DisplayServer.get_name() == "headless":
		return
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:335")
	var vol := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:336")
	var pal := InteriorHost.aliased(&"cottage")
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:337")
	var nx := maxi(1, roundi(w / S))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:338")
	var ny := maxi(1, roundi(hgt / S))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:339")
	vol.create(Vector3i(nx, ny, 1))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:340")
	pal.apply_to(vol)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:341")
	var boards := InteriorHost.new(vol, pal)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:342")
	for x in nx:
		for y in ny:
			var brace := y in [3, 4, ny - 5, ny - 4]
			boards.put(x, y, 0, &"dtimber" if brace else &"dplank", 1 if brace or x % 4 == 0 else 2)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:346")
	var me: Variant = vol.build_mesh(Vector2i.ZERO, Vector2i(nx, 1), S, Vector3(-w * 0.5, 0.0, -0.5 * S))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _shut:347")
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
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:362")
	var r := (ai as Object).get(&"residents") as ValleyResidents if ai is Object and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:363")
	var weave := ValleyWeave.find(lv)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:364")
	var vf := lv.get_node_or_null(ValleyFamily.NODE_NAME) as ValleyFamily
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:365")
	var lives := not f.is_empty() and weave != null and vf != null and weave.lot_id(slot) == ValleyWeave.town_lot(site) and weave._lives_home(slot)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:366")
	var st: Dictionary = vf.state(slot) if lives else {}
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:367")
	var key := String((st.get("spouse", {}) as Dictionary).get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:368")
	var ag: ValleyResidents.Agent = r.agent(key) if r != null and key != "" else null
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:369")
	var home := ag != null and bool(ag.act.get("indoors", false)) and (within.has(key) or ag.phase == ValleyResidents.PH_INDOORS)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:370")
	for k: String in within.keys():
		if k != key or not home:
			_behind_the_door(r, k)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:373")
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
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _family:384")
	_children(lv, slot, f, st.get("children", []) if lives else [])


## A free spot on the floor near where one uses the `kind` of the house, and not on it: a body stands there clear of the
## walls, the furniture, him, the way to the door and the spots in `taken`.
func _stand_by(lv: Node, f: Dictionary, kind: String, taken: Array) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var pc := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:391")
	var by := look_at_kind(f, kind)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:392")
	if not by.is_finite():
		by = to_world(f, Vector3(0.0, 0.0, 2.2))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:394")
	var away: Array = taken.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:395")
	for lk: Dictionary in f["looks"]:
		away.append(lk["pos"])
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:397")
	if pc != null:
		away.append(pc.global_position)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:399")
	var space := (lv as Node3D).get_world_3d().direct_space_state
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:400")
	var body := CapsuleShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:401")
	body.radius = 0.28
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:402")
	body.height = 1.5
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:403")
	var best := by
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:404")
	var best_m := INF
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:405")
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
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _stand_by:423")
	return best


static func _yaw_to(from: Vector3, to: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	return atan2(to.x - from.x, to.z - from.z)


func _behind_the_door(r: ValleyResidents, key: String) -> void:
	var zzt := Time.get_ticks_usec()
	within.erase(key)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _behind_the_door:432")
	var ag: ValleyResidents.Agent = r.agent(key) if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _behind_the_door:433")
	if ag == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _behind_the_door:435")
	r.external_hold.erase(ag.eid)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _behind_the_door:436")
	ag.phase = ValleyResidents.PH_INDOORS
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _behind_the_door:437")
	var lot: Dictionary = r.places.home(String(ag.person.get("home", ""))) if r.places != null else {}
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _behind_the_door:438")
	if lot.has("door"):
		ag.pos = r.places.ground(lot["door"] as Vector2)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _behind_the_door:440")
	if not bool(ag.act.get("indoors", false)):
		ag.activity = ""                   # the day's plan sends them on their way from the door


func _children(lv: Node, slot: int, f: Dictionary, rows: Array) -> void:
	var zzt := Time.get_ticks_usec()
	if kids.size() == mini(rows.size(), 3):
		return
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _children:447")
	kids.clear()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _children:448")
	if _child_bodies != null and is_instance_valid(_child_bodies):
		_child_bodies.clear()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _children:450")
	var spots: Array = within.values()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _children:451")
	var before := spots.size()
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _children:452")
	for _n in mini(rows.size(), 3):
		spots.append(_stand_by(lv, f, "hearth", spots))
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _children:454")
	spots = spots.slice(before)
	zzt = LoadTrace.zz(zzt, "valley_house_room.gd _children:455")
	for i in spots.size():
		var c: Dictionary = rows[i]
		kids.append({"key": "family_%d_%s" % [slot, String(c.get("heir_id", ""))], "name": String(c.get("given_name", "")),
			"person": int(c.get("person", 0)), "pos": spots[i]})
		if StandIns.shown():
			if _child_bodies == null or not is_instance_valid(_child_bodies):
				_child_bodies = StandIns.make(lv, "HouseChildren")
			_child_bodies.person("child_%d" % i, {"age_band": &"child", "role": &"commoner"}, spots[i], _yaw_to(spots[i], f["door"]))
