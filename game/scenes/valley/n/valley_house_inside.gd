class_name ValleyHouseInside
extends Node3D
## Lane N, V118 (docs/cloud/n/reach/home_inside.md): the finished homestead is a house one walks into. Its voxels
## always had a floor, rooms, stairs and an open doorway (the town grammar's v2 cottage); this node makes them a home:
##   DOOR     a leaf in the front doorway, shut. On the step E is "Go in": it opens and he walks through. From within E
##            is "Go out", and he stands before his door. An open door may simply be walked through; it falls shut
##            behind him. Two strides off the step the door's old card (furnish, open a shop, sleep) answers as before.
##   ROOMS    what he bought stands where the house has a place for it (HomesteadRooms), or in
##            the second place he set it in (E there: "Set your chest here"; saved with the homestead); a place
##            still empty is pegged out on the boards, and E there says what could stand in it and opens the card.
##   USE      bed: a night in it (ValleyHomestead.sleep_at_home). Chest: goods, things and money put away in the one
##            ItemLedger (a container of its own, saved with it). Hearth: warm and dry, or a hot meal of his own goods.
##            Bench or shelves: the counter of the shop that needs them, when he has opened it; else they say nothing.
##   FAMILY   the spouse at the hours the schedule has them indoors, and the children, stand in the hall while he is
##            in (or the door is open) and are spoken to as anybody is (ValleyTalk).
## Nothing is saved here: the furniture and its places are the homestead's, the chest the ledger's, and whether he is inside is where he
## stands (the journey saves that to the millimetre), so F9 finds him in his hall.
## Keys come through ValleyLife (provider "homestead"), the valley's one interact pick. Per player slot: the local
## slot's house; no singletons; no RNG.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "ValleyHouseInside"
const S := 1.0 / 16.0
const STEP_OUT_M := 1.2               # "Go in" is offered this far out from the wall ...
const STEP_SIDE_M := 1.0              # ... and this far to either side of the doorway's middle
const STEP_BIAS_DEG := 200.0
const IN_M := 1.15                    # going in, he stops this far inside the wall
const OUT_M := 1.05                   # going out, this far before it at least, and clear of the steps
const TREAD_VOX := 4                    # where the ground lies lower than the doorstep, treads this deep go on down
const RISE_VOX := 3
const WALK_MPS := 2.6
const SHUT_BEHIND_M := 1.9
const DOOR_TURN := 5.0                # rad/s
const USE_REACH_M := 1.1
const SET_REACH_M := 0.8              # an empty second place says less loudly that it is there
const CHEST_ROWS := 6
const BOOK_ID := 1

var host: Node = null
var world: ValleyWorld = null
var visuals := true
var door_open := false
var is_in := false                    # the local slot's player is inside his house
var last_toast := ""
var last_result: Dictionary = {}
var within: Dictionary = {}           # resident key -> the spot they stand on (world), while they are shown inside
var children_within: Array = []       # [{key, name, person, pos}]

var _built_for := ""                  # signature of the house whose leaf and pieces stand
var _leaf: Node3D = null
var _pieces: Dictionary = {}          # slot -> {sig, node}
var _walk: Array[Vector3] = []
var _walk_at := Vector3.ZERO          # where the walk has brought him (the body would be put back at a step's edge)
var _steps_m := 0.0                   # how far out the steps reach
var _view: InteriorView = null
var _dressed: Dictionary = {}         # MeshInstance3D id -> [node, the materials it had]
var _fire_light: OmniLight3D = null
var _kids: StandIns = null
var _card: InteractionCardPresenter = null
var _card_kind := ""
var _chest_page := 0
var _book: PropertyDeeds = null
var _geo_cache: Dictionary = {}


static func find(p_host: Node) -> ValleyHouseInside:
	var _qt := ValleyLife.QB()
	var _qr: ValleyHouseInside = find_q59(p_host)
	ValleyLife.QE("valley_house_inside.find", _qt)
	return _qr


static func find_q59(p_host: Node) -> ValleyHouseInside:
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	return n as ValleyHouseInside if n is ValleyHouseInside else null


static func of(p_host: Node) -> ValleyHouseInside:
	var _qt := ValleyLife.QB()
	var _qr: ValleyHouseInside = of_q59(p_host)
	ValleyLife.QE("valley_house_inside.of", _qt)
	return _qr


static func of_q59(p_host: Node) -> ValleyHouseInside:
	var have := find(p_host)
	if have != null:
		return have
	var nb := ValleyHouseInside.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


static func word(key: String, args: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q59(key, args)
	ValleyLife.QE("valley_house_inside.word", _qt)
	return _qr


static func word_q59(key: String, args: Dictionary = {}) -> String:
	return ValleyHomestead.word(key, args)


func _slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q59()
	ValleyLife.QE("valley_house_inside._slot", _qt)
	return _qr


func _slot_q59() -> int:
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q59()
	ValleyLife.QE("valley_house_inside._session", _qt)
	return _qr


func _session_q59() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _homestead() -> ValleyHomestead:
	var _qt := ValleyLife.QB()
	var _qr: ValleyHomestead = _homestead_q59()
	ValleyLife.QE("valley_house_inside._homestead", _qt)
	return _qr


func _homestead_q59() -> ValleyHomestead:
	var n := host.get_node_or_null(ValleyHomestead.NODE_NAME) if host != null else null
	return n as ValleyHomestead if n is ValleyHomestead else null


func _actor() -> RigActor:
	var _qt := ValleyLife.QB()
	var _qr: RigActor = _actor_q59()
	ValleyLife.QE("valley_house_inside._actor", _qt)
	return _qr


func _actor_q59() -> RigActor:
	var a: Variant = host.get("player_actor") if host != null else null
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


## Called after ValleyHomestead.build (boot, Continue, quick load). A man saved inside his house is not let in before
## its floor and walls are there.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var _qt := ValleyLife.QB()
	build_q59(p_world, p_visuals)
	ValleyLife.QE("valley_house_inside.build", _qt)


func build_q59(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	if p_world != world:
		_drop_all()
	world = p_world
	visuals = p_visuals
	_walk.clear()
	var hs := _homestead()
	var a := _actor()
	if hs == null or a == null or world == null or hs.phase(_slot()) != "home" or not hs.here(_slot()):
		return
	var site: Dictionary = hs.sites.get(hs.site_of(_slot()), {})
	if not site.is_empty() and a.global_position.distance_to(site["pos"] as Vector3) < 12.0:
		hs.finish_house(_slot())
		_sync(0.0)


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q59()
	ValleyLife.QE("valley_house_inside._exit_tree", _qt)


func _exit_tree_q59() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_let_go()
	_undress()


# ------------------------------------------------------------------ the house's frame

## The finished house of the local slot: {hv, c, xf, off, home}; {} while there is none here.
func geo() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = geo_q59()
	ValleyLife.QE("valley_house_inside.geo", _qt)
	return _qr


func geo_q59() -> Dictionary:
	var hs := _homestead()
	if hs == null or world == null or not hs.here(_slot()) or not hs.house_ready(_slot()) or hs.phase(_slot()) != "home":
		_geo_cache = {}
		return {}
	var hv: Dictionary = hs.houses[_slot()]
	if not hv.has("off") or int(hv.get("stage_shown", -1)) < 4:
		return {}
	var pf: Dictionary = (hv["out"] as Dictionary)["pf"]
	if not _geo_cache.is_empty() and is_same(_geo_cache["pf"], pf):
		return _geo_cache
	var c: CottageBuilder = pf["c"]
	var site: Dictionary = hs.sites.get(hs.site_of(_slot()), {})
	if site.is_empty() or not c.anchors.has(&"home"):
		return {}
	_geo_cache = {"pf": pf, "c": c, "xf": site["xf"], "off": hv["off"], "home": c.anchors[&"home"], "rooms": CottageGrammar.room_rects(c.plan, c),
		"site": site}
	return _geo_cache


## A place in the house's own voxels, in the world (and back).
static func to_world(g: Dictionary, v: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = to_world_q59(g, v)
	ValleyLife.QE("valley_house_inside.to_world", _qt)
	return _qr


static func to_world_q59(g: Dictionary, v: Vector3) -> Vector3:
	return (g["xf"] as Transform3D) * ((g["off"] as Vector3) + v * S)


static func to_vox(g: Dictionary, p: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = to_vox_q59(g, p)
	ValleyLife.QE("valley_house_inside.to_vox", _qt)
	return _qr


static func to_vox_q59(g: Dictionary, p: Vector3) -> Vector3:
	return ((g["xf"] as Transform3D).affine_inverse() * p - (g["off"] as Vector3)) / S


static func _mid(v: Vector3i) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _mid_q59(v)
	ValleyLife.QE("valley_house_inside._mid", _qt)
	return _qr


static func _mid_q59(v: Vector3i) -> Vector3:
	return Vector3(v.x + 0.5, v.y, v.z + 0.5)


static func in_house(g: Dictionary, p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = in_house_q59(g, p)
	ValleyLife.QE("valley_house_inside.in_house", _qt)
	return _qr


static func in_house_q59(g: Dictionary, p: Vector3) -> bool:
	if g.is_empty():
		return false
	var v := to_vox(g, p)
	var c: CottageBuilder = g["c"]
	if v.y < float(c.y0) + 2.0 or v.y > float((g["pf"] as Dictionary)["hi"].y):
		return false
	for k: String in (g["rooms"] as Dictionary):
		if k == "up" and v.y < float(c._y_up) - 4.0:
			continue
		if ((g["rooms"] as Dictionary)[k] as Rect2i).grow(1).has_point(Vector2i(floori(v.x), floori(v.z))):
			return true
	return false


## The doorway's middle on the wall's plane, the way out of it, and the floor: {at, out, side}.
static func doorway(g: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = doorway_q59(g)
	ValleyLife.QE("valley_house_inside.doorway", _qt)
	return _qr


static func doorway_q59(g: Dictionary) -> Dictionary:
	var d: Dictionary = (g["home"] as Dictionary).get("door", {})
	if d.is_empty():
		return {}
	var h: Vector3i = d["hinge"]
	var b := (g["xf"] as Transform3D).basis
	return {"at": to_world(g, Vector3(h.x + 1.0 + float(d["w"]) * 0.5, h.y, h.z + 1.5)), "out": b.z, "side": b.x}


## {along: m out from the wall, across: m from the middle} of `p` at the doorway.
static func at_doorway(dw: Dictionary, p: Vector3) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = at_doorway_q59(dw, p)
	ValleyLife.QE("valley_house_inside.at_doorway", _qt)
	return _qr


static func at_doorway_q59(dw: Dictionary, p: Vector3) -> Vector2:
	var rel := p - (dw["at"] as Vector3)
	return Vector2(rel.dot(dw["out"]), absf(rel.dot(dw["side"])))


func on_step(p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = on_step_q59(p)
	ValleyLife.QE("valley_house_inside.on_step", _qt)
	return _qr


func on_step_q59(p: Vector3) -> bool:
	var g := geo()
	var dw := doorway(g) if not g.is_empty() else {}
	if dw.is_empty():
		return false
	var r := at_doorway(dw, p)
	return r.x > -0.05 and r.x <= STEP_OUT_M and r.y <= STEP_SIDE_M and absf(p.y - (dw["at"] as Vector3).y) < 1.6


## True where this node has the door's key and words, not the homestead's card: on the step, and inside.
static func takes_door(p_host: Node, p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = takes_door_q59(p_host, p)
	ValleyLife.QE("valley_house_inside.takes_door", _qt)
	return _qr


static func takes_door_q59(p_host: Node, p: Vector3) -> bool:
	var n := find(p_host)
	return n != null and (n.is_in or n.on_step(p) or not n._walk.is_empty())


## The player of this scene stands under his own roof (no rain on him).
static func sheltered(p_host: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = sheltered_q59(p_host)
	ValleyLife.QE("valley_house_inside.sheltered", _qt)
	return _qr


static func sheltered_q59(p_host: Node) -> bool:
	var n := find(p_host)
	return n != null and n.is_in


## ... and by his own fire.
static func by_fire(p_host: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = by_fire_q59(p_host)
	ValleyLife.QE("valley_house_inside.by_fire", _qt)
	return _qr


static func by_fire_q59(p_host: Node) -> bool:
	var n := find(p_host)
	return n != null and n.is_in and n.has_piece("hearth")


## The house's box in the world, for the rain to fall outside of (AABB() while there is none).
static func roof_box(p_host: Node) -> AABB:
	var _qt := ValleyLife.QB()
	var _qr: AABB = roof_box_q59(p_host)
	ValleyLife.QE("valley_house_inside.roof_box", _qt)
	return _qr


static func roof_box_q59(p_host: Node) -> AABB:
	var n := find(p_host)
	var g := n.geo() if n != null else {}
	if g.is_empty():
		return AABB()
	var c: CottageBuilder = g["c"]
	var box := AABB(Vector3(c.x0, c.y0, c.z0), Vector3(c.x1 - c.x0, c.wall_top - c.y0 + 24, c.z1 - c.z0))
	return (g["xf"] as Transform3D) * AABB((g["off"] as Vector3) + box.position * S, box.size * S)


func furnishings() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = furnishings_q59()
	ValleyLife.QE("valley_house_inside.furnishings", _qt)
	return _qr


func furnishings_q59() -> Dictionary:
	var hs := _homestead()
	return hs.home(_slot()).get("furnishings", {}) as Dictionary if hs != null else {}


func has_piece(slot_key: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_piece_q59(slot_key)
	ValleyLife.QE("valley_house_inside.has_piece", _qt)
	return _qr


func has_piece_q59(slot_key: String) -> bool:
	return String(furnishings().get(slot_key, "")) != ""


# ------------------------------------------------------------------ the frame

func _physics_process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_physics_process_q59(dt)
	ValleyLife.QE("valley_house_inside._physics_process", _qt)


func _physics_process_q59(dt: float) -> void:
	if world != null and host != null:
		_sync(dt)


func _sync(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_sync_q59(dt)
	ValleyLife.QE("valley_house_inside._sync", _qt)


func _sync_q59(dt: float) -> void:
	var g := geo()
	if g.is_empty():
		if _built_for != "" or is_in:
			_drop_all()
		return
	var sig := str((g["pf"] as Dictionary)["hash"])
	if sig != _built_for:
		_drop_all()
		_built_for = sig
		_build_leaf(g)
	_sync_pieces(g)
	var a := _actor()
	if a == null:
		return
	_step_walk(a, dt)
	var now_in := in_house(g, a.global_position) and not bool(host.get("_in_dungeon"))
	if now_in != is_in:
		is_in = now_in
		_look(g)
	elif is_in:
		_dress(g)
	var r := at_doorway(doorway(g), a.global_position) if not doorway(g).is_empty() else Vector2(9, 9)
	if door_open and _walk.is_empty() and (absf(r.x) > SHUT_BEHIND_M or r.y > SHUT_BEHIND_M):
		_swing(false)
	_turn_leaf(dt)
	_family(g)


## The leaf in its doorway: closed it is solid.
func _build_leaf(g: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_build_leaf_q59(g)
	ValleyLife.QE("valley_house_inside._build_leaf", _qt)


func _build_leaf_q59(g: Dictionary) -> void:
	var d: Dictionary = (g["home"] as Dictionary).get("door", {})
	if d.is_empty():
		return
	var h: Vector3i = d["hinge"]
	_leaf = Node3D.new()
	_leaf.name = "HomeDoor"
	add_child(_leaf)
	_leaf.global_transform = Transform3D((g["xf"] as Transform3D).basis, to_world(g, Vector3(h.x + 1.0, h.y, h.z + 0.5)))
	var size := Vector3(float(d["w"]), float(d["h"]), 1.0) * S
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y, 0.12)
	cs.shape = box
	cs.position = Vector3(size.x * 0.5, size.y * 0.5, 0.0)
	body.add_child(cs)
	_leaf.add_child(body)
	if visuals:
		var mi := _mesh_of(d["vol"], Vector3(0.0, 0.0, -0.5))
		if mi != null:
			_leaf.add_child(mi)
	_leaf.set_meta(&"yaw0", _leaf.rotation.y)
	_leaf.set_meta(&"turn", 0.0)
	_build_steps(g)
	_swing(door_open)


## The house stands level on the plot's highest ground; where that leaves the grammar's doorstep above the ground, a tread
## or two of the same stone lead down to it.
func _build_steps(g: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_build_steps_q59(g)
	ValleyLife.QE("valley_house_inside._build_steps", _qt)


func _build_steps_q59(g: Dictionary) -> void:
	var c: CottageBuilder = g["c"]
	var h: Vector3i = ((g["home"] as Dictionary)["door"] as Dictionary)["hinge"]
	var wide := int(((g["home"] as Dictionary)["door"] as Dictionary)["w"]) + 6
	var vol: VoxelVolume = (g["pf"] as Dictionary)["vol"]
	var x := h.x + 1 + int(((g["home"] as Dictionary)["door"] as Dictionary)["w"]) / 2
	var z := h.z                                  # the doorstep's last row, and its upper face there
	var top := c.y0 + 7
	for zz in range(h.z + 1, mini(h.z + 24, vol.get_size().z)):
		var y1 := c.y0 + 7
		while y1 > c.y0 and vol.get_voxel(x, y1 - 1, zz) == 0:
			y1 -= 1
		if y1 <= c.y0:
			break
		z = zz
		top = y1
	_steps_m = float(z + 1 - h.z) * S
	var stone := vol.get_voxel(x, top - 1, z)
	var tops: Array[int] = []
	var y := top - RISE_VOX
	while tops.size() < 5:
		var at := to_world(g, Vector3(x, y, z + 1 + (float(tops.size()) + 0.5) * TREAD_VOX))
		if at.y - world.terrain_y_at(at.x, at.z) < 1.5 * S:
			break
		tops.append(y)
		y -= RISE_VOX
	if tops.is_empty():
		return
	var root := Node3D.new()
	root.name = "HomeSteps"
	add_child(root)
	var foot: int = tops[-1] - 12                  # down into the ground
	var lo := Vector3i(x - wide / 2, foot, z + 1)
	root.global_transform = Transform3D((g["xf"] as Transform3D).basis, to_world(g, Vector3(lo)))
	var v := VoxelVolume.new()
	v.create(Vector3i(wide, tops[0] - foot, tops.size() * TREAD_VOX))
	c.pal.apply_to(v)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	for i in tops.size():
		var high := tops[i] - foot
		v.fill_box(Vector3i(0, 0, i * TREAD_VOX), Vector3i(wide - 1, high - 1, (i + 1) * TREAD_VOX - 1), stone)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(wide, high, TREAD_VOX) * S
		cs.shape = box
		cs.position = Vector3(wide * 0.5, high * 0.5, (float(i) + 0.5) * TREAD_VOX) * S
		body.add_child(cs)
	_steps_m += float(tops.size() * TREAD_VOX) * S
	if visuals:
		var mi := _mesh_of(v, Vector3.ZERO)
		if mi != null:
			root.add_child(mi)


func _mesh_of(v: VoxelVolume, at: Vector3) -> MeshInstance3D:
	var _qt := ValleyLife.QB()
	var _qr: MeshInstance3D = _mesh_of_q59(v, at)
	ValleyLife.QE("valley_house_inside._mesh_of", _qt)
	return _qr


func _mesh_of_q59(v: VoxelVolume, at: Vector3) -> MeshInstance3D:
	var sz := v.get_size()
	var me: Variant = v.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, at)
	if not (me is ArrayMesh) or (me as ArrayMesh).get_surface_count() == 0:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = me as ArrayMesh
	var ow: Variant = world.overworld if world != null else null
	if ow != null and (ow as Object).has_method(&"material"):
		for si in (me as ArrayMesh).get_surface_count():
			var gl := (me as ArrayMesh).surface_get_name(si) == "glow" and (ow as Object).has_method(&"glow_material")
			mi.set_surface_override_material(si, (ow as Object).call(&"glow_material") if gl else (ow as Object).call(&"material"))
	return mi


func _swing(open: bool) -> void:
	var _qt := ValleyLife.QB()
	_swing_q59(open)
	ValleyLife.QE("valley_house_inside._swing", _qt)


func _swing_q59(open: bool) -> void:
	door_open = open
	var cs := _leaf.get_node_or_null("Body/Shape") as CollisionShape3D if _leaf != null else null
	if cs != null:
		cs.set_deferred(&"disabled", open)


func _turn_leaf(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_turn_leaf_q59(dt)
	ValleyLife.QE("valley_house_inside._turn_leaf", _qt)


func _turn_leaf_q59(dt: float) -> void:
	if _leaf == null:
		return
	var turn := move_toward(float(_leaf.get_meta(&"turn")), PI * 0.5 if door_open else 0.0, DOOR_TURN * dt)
	if turn != float(_leaf.get_meta(&"turn")):
		_leaf.set_meta(&"turn", turn)
		_leaf.rotation.y = float(_leaf.get_meta(&"yaw0")) + turn


## The slot's place he keeps it in now ({} when the house has none), and the one left over.
func _place_rec(g: Dictionary, k: String, other := false) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _place_rec_q59(g, k, other)
	ValleyLife.QE("valley_house_inside._place_rec", _qt)
	return _qr


func _place_rec_q59(g: Dictionary, k: String, other := false) -> Dictionary:
	var home: Dictionary = g["home"]
	var alt: Dictionary = (home["other"] as Dictionary).get(k, {})
	var first: Dictionary = (home["slots"] as Dictionary).get(k, {})
	var moved := has_piece(k) and not alt.is_empty() and _homestead().place_of(_slot(), k) == 1
	return (first if moved else alt) if other else (alt if moved else first)


## Every slot's place: the piece he bought, solid, or the pegs of an empty one.
func _sync_pieces(g: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_sync_pieces_q59(g)
	ValleyLife.QE("valley_house_inside._sync_pieces", _qt)


func _sync_pieces_q59(g: Dictionary) -> void:
	var furn := furnishings()
	var slots: Dictionary = (g["home"] as Dictionary)["slots"]
	for k: String in slots:
		var have := String(furn.get(k, ""))
		var rec := _place_rec(g, k)
		if _pieces.has(k) and String((_pieces[k] as Dictionary)["sig"]) == have and (_pieces[k] as Dictionary)["lo"] == rec["lo"]:
			continue
		if _pieces.has(k):
			((_pieces[k] as Dictionary)["node"] as Node).queue_free()
		var n := Node3D.new()
		n.name = "Place_" + k
		add_child(n)
		n.global_transform = Transform3D((g["xf"] as Transform3D).basis, to_world(g, Vector3(rec["lo"] as Vector3i)))
		_pieces[k] = {"sig": have, "node": n, "lo": rec["lo"]}
		var v: VoxelVolume = rec["vol"] if have != "" else rec["pegs"]
		if have != "" and k != "hearth":
			var sz := v.get_size()
			var faces: PackedVector3Array = v.build_collision(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO)
			var body := StaticBody3D.new()
			body.name = "Body"
			body.collision_layer = 1
			body.collision_mask = 0
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces(faces)
			sh.backface_collision = true
			var cs := CollisionShape3D.new()
			cs.shape = sh
			body.add_child(cs)
			n.add_child(body)
		if visuals:
			var mi := _mesh_of(v, Vector3.ZERO)
			if mi != null:
				n.add_child(mi)
			if k == "hearth" and have != "":
				var l := OmniLight3D.new()
				l.name = "Fire"
				l.light_color = Color(1.0, 0.62, 0.30)
				l.light_energy = 1.6
				l.omni_range = 6.5
				l.shadow_enabled = false
				n.add_child(l)
				l.global_position = to_world(g, _mid(rec["at"] as Vector3i) + Vector3(0.0, 8.0, 0.0))
		if is_in:
			_dress(g)


## What stands in the house for `slot_key` now: "piece", "pegs" or "" (no such place in this house).
func place_state(slot_key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = place_state_q59(slot_key)
	ValleyLife.QE("valley_house_inside.place_state", _qt)
	return _qr


func place_state_q59(slot_key: String) -> String:
	if not _pieces.has(slot_key):
		return ""
	return "piece" if String((_pieces[slot_key] as Dictionary)["sig"]) != "" else "pegs"


## Where a man stands to use the slot's place, and the thing itself (world); {} when the house has none.
func place_at(slot_key: String, other := false) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = place_at_q59(slot_key, other)
	ValleyLife.QE("valley_house_inside.place_at", _qt)
	return _qr


func place_at_q59(slot_key: String, other := false) -> Dictionary:
	var g := geo()
	var rec := _place_rec(g, slot_key, other) if not g.is_empty() else {}
	if rec.is_empty():
		return {}
	return {"use": to_world(g, _mid(rec["use"] as Vector3i)), "at": to_world(g, _mid(rec["at"] as Vector3i))}


# ------------------------------------------------------------------ in and out

## Through the door: it opens and he walks to `within the wall` or before it. False when there is no way.
func go(inward: bool) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = go_q59(inward)
	ValleyLife.QE("valley_house_inside.go", _qt)
	return _qr


func go_q59(inward: bool) -> bool:
	var g := geo()
	var a := _actor()
	var dw := doorway(g) if not g.is_empty() else {}
	if a == null or dw.is_empty() or not _walk.is_empty():
		return false
	_swing(true)
	var at: Vector3 = dw["at"]
	var out: Vector3 = dw["out"]
	var foot := at + out * maxf(OUT_M, _steps_m + 0.35)
	foot.y = maxf(world.terrain_y_at(foot.x, foot.z), foot.y - 1.2) + 0.03
	var inner := at - out * IN_M + Vector3(0.0, 0.03, 0.0)
	var sill := at + Vector3(0.0, 0.03, 0.0)
	_walk_at = a.global_position
	_walk.assign([sill, inner if inward else foot])
	var face := -out if inward else out
	a.face_yaw = atan2(face.x, face.z)
	var pc: Variant = host.get("player_ctrl")
	if pc != null and is_instance_valid(pc) and (pc as Object).get("cam_yaw") != null:
		(pc as Object).set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))
	return true


func going() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = going_q59()
	ValleyLife.QE("valley_house_inside.going", _qt)
	return _qr


func going_q59() -> bool:
	return not _walk.is_empty()


func _step_walk(a: RigActor, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_step_walk_q59(a, dt)
	ValleyLife.QE("valley_house_inside._step_walk", _qt)


func _step_walk_q59(a: RigActor, dt: float) -> void:
	if _walk.is_empty():
		return
	if a.is_down():
		_walk.clear()
		return
	var left := WALK_MPS * dt
	while left > 0.0 and not _walk.is_empty():
		var to := _walk[0]
		var d := _walk_at.distance_to(to)
		_walk_at = _walk_at.move_toward(to, left)
		left -= d
		if _walk_at.distance_to(to) < 0.01:
			_walk.pop_front()
	a.global_position = _walk_at
	a.velocity = Vector3.ZERO


## The camera and the light under his own roof: the short boom and the cut of InteriorView, as in every built interior.
func _look(g: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_look_q59(g)
	ValleyLife.QE("valley_house_inside._look", _qt)


func _look_q59(g: Dictionary) -> void:
	var pc: Variant = host.get("player_ctrl")
	var ctrl: PlayerController = pc as PlayerController if pc is PlayerController and is_instance_valid(pc) else null
	if is_in:
		if _view == null:
			_view = InteriorView.new()
			if visuals:
				_view.furnish(self, -400.0, Vector3.ZERO, 0.01)
			var c: CottageBuilder = g["c"]
			for k: String in (g["rooms"] as Dictionary):
				var r: Rect2i = (g["rooms"] as Dictionary)[k]
				var y := float(c._y_up) if k == "up" else float(c.y0 + 7)
				_view.rooms.append((g["xf"] as Transform3D) * AABB((g["off"] as Vector3) + Vector3(r.position.x, y, r.position.y) * S, Vector3(r.size.x, 40.0, r.size.y) * S))
		_dress(g)
		if ctrl != null:
			ctrl.enter_interior(_view)
	else:
		if ctrl != null and ctrl.interior == _view:
			ctrl.enter_interior(null)
		_undress()


## The house's and the pieces' meshes in the view's material while he is inside (a mesh built meanwhile too).
func _dress(_g: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_dress_q59(_g)
	ValleyLife.QE("valley_house_inside._dress", _qt)


func _dress_q59(_g: Dictionary) -> void:
	if not visuals or _view == null:
		return
	var list: Array = []
	var hs := _homestead()
	var hm: Variant = ((hs.houses.get(_slot(), {}) as Dictionary).get("nodes", {}) as Dictionary).get("mesh") if hs != null else null
	if hm is MeshInstance3D:
		list.append(hm)
	if _leaf != null and _leaf.has_node("Mesh"):
		list.append(_leaf.get_node("Mesh"))
	for k: String in _pieces:
		var mn := ((_pieces[k] as Dictionary)["node"] as Node).get_node_or_null("Mesh")
		if mn != null:
			list.append(mn)
	for m_v: Variant in list:
		var m := m_v as MeshInstance3D
		if _dressed.has(m.get_instance_id()):
			continue
		var was: Array = []
		for si in m.mesh.get_surface_count():
			was.append(m.get_surface_override_material(si))
			m.set_surface_override_material(si, _view.glow_material() if (m.mesh as ArrayMesh).surface_get_name(si) == "glow" else _view.material())
		_dressed[m.get_instance_id()] = [weakref(m), was]


func _undress() -> void:
	var _qt := ValleyLife.QB()
	_undress_q59()
	ValleyLife.QE("valley_house_inside._undress", _qt)


func _undress_q59() -> void:
	for e: Array in _dressed.values():
		var m := (e[0] as WeakRef).get_ref() as MeshInstance3D
		if m != null:
			for si in mini(m.mesh.get_surface_count(), (e[1] as Array).size()):
				m.set_surface_override_material(si, (e[1] as Array)[si] as Material)
	_dressed.clear()


func _drop_all() -> void:
	var _qt := ValleyLife.QB()
	_drop_all_q59()
	ValleyLife.QE("valley_house_inside._drop_all", _qt)


func _drop_all_q59() -> void:
	_let_go()
	_undress()
	var pc: Variant = host.get("player_ctrl") if host != null else null
	if pc is PlayerController and is_instance_valid(pc) and _view != null and (pc as PlayerController).interior == _view:
		(pc as PlayerController).enter_interior(null)
	_view = null
	is_in = false
	door_open = false
	_walk.clear()
	_pieces.clear()
	_leaf = null
	_kids = null
	_card = null
	_built_for = ""
	_geo_cache = {}
	for c in get_children():
		remove_child(c)
		c.queue_free()


# ------------------------------------------------------------------ who is at home

func _residents() -> ValleyResidents:
	var _qt := ValleyLife.QB()
	var _qr: ValleyResidents = _residents_q59()
	ValleyLife.QE("valley_house_inside._residents", _qt)
	return _qr


func _residents_q59() -> ValleyResidents:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	return null


func _family_node() -> ValleyFamily:
	var _qt := ValleyLife.QB()
	var _qr: ValleyFamily = _family_node_q59()
	ValleyLife.QE("valley_house_inside._family_node", _qt)
	return _qr


func _family_node_q59() -> ValleyFamily:
	var n := host.get_node_or_null(ValleyFamily.NODE_NAME) if host != null else null
	return n as ValleyFamily if n is ValleyFamily else null


## The spot `i` of the hall somebody stands on.
func _stand(g: Dictionary, i: int) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _stand_q59(g, i)
	ValleyLife.QE("valley_house_inside._stand", _qt)
	return _qr


func _stand_q59(g: Dictionary, i: int) -> Vector3:
	var st: Array = (g["home"] as Dictionary)["stand"]
	if st.is_empty():
		var dw := doorway(g)
		return (dw["at"] as Vector3) - (dw["out"] as Vector3) * 1.8
	return to_world(g, _mid(st[posmod(i, st.size())] as Vector3i))


## The household in the hall while he can see them: the spouse while the day's schedule has them indoors at this house,
## the children always. Nobody else's body is touched; when he goes they are behind their door again.
func _family(g: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_family_q59(g)
	ValleyLife.QE("valley_house_inside._family", _qt)


func _family_q59(g: Dictionary) -> void:
	var r := _residents()
	var vf := _family_node()
	var w := ValleyWeave.find(host)
	if vf == null or w == null:
		return
	var seen := is_in or door_open
	var st := vf.state(_slot())
	var sp: Dictionary = st.get("spouse", {})
	var key := String(sp.get("key", ""))
	var ag: ValleyResidents.Agent = r.agent(key) if r != null and key != "" else null
	var home := ag != null and bool(ag.act.get("indoors", false)) and w._lives_home(_slot())
	if home and not within.has(key) and ag.phase != ValleyResidents.PH_INDOORS:
		home = false                       # on the way to the door still
	for k: String in within.keys():
		if k != key or not home or not seen:
			_release(r, k)
	if home and seen:
		if not within.has(key):
			var at := _stand(g, 0)
			if ag.activity == "asleep" and has_piece("bed"):
				var bed := place_at("bed")
				at = bed.get("use", at)      # roused, by the bed
			within[key] = at
			ag.seated = false
			ag.pose_kind = &""
			ag.yaw = _yaw_to_door(g, at)
		ag.phase = ValleyResidents.PH_AT
		ag.pos = within[key]
		ag.speed_now = 0.0
		if not r.external_hold.has(ag.eid):
			r.external_hold[ag.eid] = {"talk": {}}
	_children(g, st, seen)


func _yaw_to_door(g: Dictionary, at: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _yaw_to_door_q59(g, at)
	ValleyLife.QE("valley_house_inside._yaw_to_door", _qt)
	return _qr


func _yaw_to_door_q59(g: Dictionary, at: Vector3) -> float:
	var dw := doorway(g)
	var to: Vector3 = (dw["at"] as Vector3) - at if not dw.is_empty() else Vector3.BACK
	return atan2(to.x, to.z)


## Back behind the door, the schedule theirs again; out of the house by it when the hour calls them.
func _release(r: ValleyResidents, key: String) -> void:
	var _qt := ValleyLife.QB()
	_release_q59(r, key)
	ValleyLife.QE("valley_house_inside._release", _qt)


func _release_q59(r: ValleyResidents, key: String) -> void:
	within.erase(key)
	var ag: ValleyResidents.Agent = r.agent(key) if r != null else null
	if ag == null:
		return
	r.external_hold.erase(ag.eid)
	ag.phase = ValleyResidents.PH_INDOORS
	ag.seated = false
	var home: Dictionary = r.places.home(String(ag.person.get("home", ""))) if r.places != null else {}
	if home.has("door"):
		ag.pos = r.places.ground(home["door"] as Vector2)
	if not bool(ag.act.get("indoors", false)):
		ag.activity = ""                   # the next look at the day's plan sends them on their way from the door


func _let_go() -> void:
	var _qt := ValleyLife.QB()
	_let_go_q59()
	ValleyLife.QE("valley_house_inside._let_go", _qt)


func _let_go_q59() -> void:
	var r := _residents() if host != null and is_instance_valid(host) else null
	for k: String in within.keys():
		_release(r, k)
	within.clear()
	children_within.clear()


func _children(g: Dictionary, st: Dictionary, seen: bool) -> void:
	var _qt := ValleyLife.QB()
	_children_q59(g, st, seen)
	ValleyLife.QE("valley_house_inside._children", _qt)


func _children_q59(g: Dictionary, st: Dictionary, seen: bool) -> void:
	var kids: Array = st.get("children", []) if seen and not (st.get("spouse", {}) as Dictionary).is_empty() else []
	if children_within.size() == kids.size():
		return
	children_within.clear()
	if _kids != null:
		_kids.clear()
	for i in kids.size():
		var c: Dictionary = kids[i]
		var at := _stand(g, i + 1)
		children_within.append({"key": "family_%d_%s" % [_slot(), String(c.get("heir_id", ""))], "name": String(c.get("given_name", "")),
			"person": int(c.get("person", 0)), "pos": at})
		if visuals and StandIns.shown():
			if _kids == null:
				_kids = StandIns.new()
				_kids.name = "HomeChildren"
				_kids.host = host
				add_child(_kids)
			_kids.person("child_%s" % String(c.get("heir_id", "")), {"age_band": &"child", "role": &"commoner"}, at, _yaw_to_door(g, at), &"idle_look")


# ------------------------------------------------------------------ the key (ValleyLife's provider "homestead")

class Keys extends RefCounted:
	func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
		var n := ValleyHouseInside.find(lv)
		return n.candidates(pos) if n != null else []

	func interact_prompt(lv: Node, t: Dictionary) -> String:
		var n := ValleyHouseInside.find(lv)
		var w := n.words_for(String(t.get("ref", ""))) if n != null else ""
		return "[@interact] " + w if w != "" else ""

	func use_interact_target(lv: Node, t: Dictionary) -> bool:
		var n := ValleyHouseInside.find(lv)
		return n != null and n.use(String(t.get("ref", "")))


func candidates(pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = candidates_q59(pos)
	ValleyLife.QE("valley_house_inside.candidates", _qt)
	return _qr


func candidates_q59(pos: Vector3) -> Array:
	var out: Array = []
	var g := geo()
	if g.is_empty() or _built_for == "" or not _walk.is_empty():
		return out
	var dw := doorway(g)
	if not is_in:
		if on_step(pos):
			out.append(_cand("go_in", dw["at"], pos, INF, STEP_BIAS_DEG))
		return out
	if not dw.is_empty() and absf((dw["at"] as Vector3).y - pos.y) < 1.2:
		out.append(_cand("go_out", dw["at"], pos, 1.7))
	var slots: Dictionary = (g["home"] as Dictionary)["slots"]
	for k: String in slots:
		var p := place_at(k)
		var use: Vector3 = p["use"]
		if words_for(k) != "" and absf(use.y - pos.y) <= 1.2 and Vector2(use.x - pos.x, use.z - pos.z).length() <= USE_REACH_M:
			out.append(_cand(k, p["at"], pos, INF))
		var o := place_at(k, true)
		if o.is_empty() or not has_piece(k):
			continue
		var ou: Vector3 = o["use"]
		if absf(ou.y - pos.y) <= 1.2 and Vector2(ou.x - pos.x, ou.z - pos.z).length() <= SET_REACH_M:
			out.append(_cand("set:" + k, o["at"], pos, INF))
	for c: Dictionary in children_within:
		var cp: Vector3 = c["pos"]
		if int(c["person"]) != 0 and absf(cp.y - pos.y) < 1.5:
			var e := _cand("child:" + String(c["key"]), cp, pos, ResidentTalk.TALK_REACH_M)
			e["fixed"] = false
			out.append(e)
	return out


func _cand(ref: String, at: Vector3, pos: Vector3, reach: float, bias := 0.0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _cand_q59(ref, at, pos, reach, bias)
	ValleyLife.QE("valley_house_inside._cand", _qt)
	return _qr


func _cand_q59(ref: String, at: Vector3, pos: Vector3, reach: float, bias := 0.0) -> Dictionary:
	return {"id": "homestead:" + ref, "ref": ref, "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true, "bias_deg": bias}


## What E does at `ref`, in words ("" when it does nothing there).
func words_for(ref: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = words_for_q59(ref)
	ValleyLife.QE("valley_house_inside.words_for", _qt)
	return _qr


func words_for_q59(ref: String) -> String:
	match ref:
		"go_in":
			return word("go_in")
		"go_out":
			return word("go_out")
	if ref.begins_with("child:"):
		return ScreenWords.w("hamlet.demo.talk_to", {"nm": String(_child(ref.substr(6)).get("name", ""))})
	if ref.begins_with("set:"):
		return word("set_here", {"item": word(ref.substr(4))})
	var have := String(furnishings().get(ref, ""))
	if have == "":
		var item := String((ValleyHomestead.cfg().get("furnish", {}) as Dictionary).get(ref, ""))
		return word("empty_place", {"item": word(item)}) if item != "" else ""
	match ref:
		"bed":
			return word("use_bed")
		"chest":
			return word("use_chest")
		"hearth":
			return word("use_hearth")
	return word("use_counter", {"item": word(have)}) if _keeps_counter(ref) else ""


## The bench of a tool shop, or the shelves of any other shop, is where its counter is kept.
func _keeps_counter(ref: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _keeps_counter_q59(ref)
	ValleyLife.QE("valley_house_inside._keeps_counter", _qt)
	return _qr


func _keeps_counter_q59(ref: String) -> bool:
	var hs := _homestead()
	var biz := hs.business(_slot()) if hs != null else {}
	if biz.is_empty():
		return false
	var needs := String((HomesteadBusinessSim.BUSINESS_TYPES.get(String(biz.get("kind", "")), {}) as Dictionary).get("requires_slot", ""))
	return ref == needs or (ref == "shelves" and needs != "workbench")


func _child(key: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _child_q59(key)
	ValleyLife.QE("valley_house_inside._child", _qt)
	return _qr


func _child_q59(key: String) -> Dictionary:
	for c: Dictionary in children_within:
		if String(c["key"]) == key:
			return c
	return {}


func use(ref: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_q59(ref)
	ValleyLife.QE("valley_house_inside.use", _qt)
	return _qr


func use_q59(ref: String) -> bool:
	var hs := _homestead()
	if hs == null:
		return false
	match ref:
		"go_in":
			return go(true)
		"go_out":
			return go(false)
	if ref.begins_with("child:"):
		var c := _child(ref.substr(6))
		var talk := ValleyTalk.of(host)
		if c.is_empty() or talk.is_open():
			return false
		talk.talking_key = String(c["key"])
		return not talk.talk_to(int(c["person"])).is_empty()
	if ref.begins_with("set:"):
		var k := ref.substr(4)
		if not has_piece(k) or not hs.set_place(_slot(), k, 1 - hs.place_of(_slot(), k)):
			return false
		_sync_pieces(geo())
		_toast(word("set_done", {"item": word(k)}))
		return true
	if not has_piece(ref):
		hs.open_card(_slot(), "door")
		return true
	match ref:
		"bed":
			last_result = hs.sleep_at_home(_slot())
			_toast(String(last_result.get("line", "")))
			return true
		"chest":
			_chest_page = 0
			_open("chest")
			return true
		"hearth":
			_open("hearth")
			return true
	if _keeps_counter(ref):
		hs.open_card(_slot(), "table")
		return true
	return false


# ------------------------------------------------------------------ the chest: a container of the one ledger

func _ledger() -> ItemLedger:
	var _qt := ValleyLife.QB()
	var _qr: ItemLedger = _ledger_q59()
	ValleyLife.QE("valley_house_inside._ledger", _qt)
	return _qr


func _ledger_q59() -> ItemLedger:
	var s := _session()
	return s.m9_world.item_ledger if s != null and s.m9_world != null else null


func chest_id(slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = chest_id_q59(slot)
	ValleyLife.QE("valley_house_inside.chest_id", _qt)
	return _qr


func chest_id_q59(slot: int) -> String:
	var hs := _homestead()
	return "chest.homestead.%s" % RealmRng.to_hex64(int((hs.state.get(slot, {}) as Dictionary).get("settlement", 0)) if hs != null else 0)


## The town houses' chest rules (PropertyDeeds' stash commands on the owner's ledger) over this house's own container.
## This book is never saved: what lies in the chest is the ledger's.
func _chest_book(slot: int) -> PropertyDeeds:
	var _qt := ValleyLife.QB()
	var _qr: PropertyDeeds = _chest_book_q59(slot)
	ValleyLife.QE("valley_house_inside._chest_book", _qt)
	return _qr


func _chest_book_q59(slot: int) -> PropertyDeeds:
	var led := _ledger()
	if led == null:
		return null
	if _book == null:
		_book = PropertyDeeds.new()
	if not _book.has_slot(slot):
		_book.register_slot(slot, 0)
	var hs := _homestead()
	_book.properties = {BOOK_ID: {"building_id": BOOK_ID, "owner_slot": slot, "storage_chest_id": chest_id(slot), "stash": {},
		"settlement_id": int((hs.state.get(slot, {}) as Dictionary).get("settlement", 0))}}
	_book.item_ledger = led
	return _book


## {goods id (money: PropertyDeeds.STASH_COIN_ID): count} in the chest.
func chest_goods(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = chest_goods_q59(slot)
	ValleyLife.QE("valley_house_inside.chest_goods", _qt)
	return _qr


func chest_goods_q59(slot: int) -> Dictionary:
	var b := _chest_book(slot)
	return b.stash_view(BOOK_ID) if b != null else {}


func chest_items(slot: int) -> Array[ItemModel]:
	var _qt := ValleyLife.QB()
	var _qr: Array[ItemModel] = chest_items_q59(slot)
	ValleyLife.QE("valley_house_inside.chest_items", _qt)
	return _qr


func chest_items_q59(slot: int) -> Array[ItemModel]:
	var b := _chest_book(slot)
	return b.stash_items(BOOK_ID) if b != null else ([] as Array[ItemModel])


func _reconcile() -> void:
	var _qt := ValleyLife.QB()
	_reconcile_q59()
	ValleyLife.QE("valley_house_inside._reconcile", _qt)


func _reconcile_q59() -> void:
	var s := _session()
	if s != null and s.purse != null:
		s.purse.reconcile(_slot())


func _chest_rows(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _chest_rows_q59(slot)
	ValleyLife.QE("valley_house_inside._chest_rows", _qt)
	return _qr


func _chest_rows_q59(slot: int) -> Array:
	var out: Array = []
	var b := _chest_book(slot)
	var led := _ledger()
	var s := _session()
	if b == null or s == null:
		return out
	_reconcile()
	var lies := chest_goods(slot)
	var step := ValleyHomes.num("stash_step", 10)
	var purse := s.surfaces.coin_of(slot)
	var coin := int(lies.get(PropertyDeeds.STASH_COIN_ID, 0))
	if purse > 0:
		out.append({"id": "put:" + PropertyDeeds.STASH_COIN_ID, "text": ValleyHomes.word("put_money", {"n": mini(step, purse)}), "enabled": true, "hint": ""})
	if coin > 0:
		out.append({"id": "take:" + PropertyDeeds.STASH_COIN_ID, "text": ValleyHomes.word("take_money", {"n": mini(step, coin)}), "enabled": true, "hint": ""})
	var carried := {}
	for gd: StringName in ValleyPurse.GOODS:
		carried[String(gd)] = s.surfaces.goods_of(slot, gd)
	for r: Dictionary in led.goods_rows(slot):
		if not carried.has(String(r["id"])):
			carried[String(r["id"])] = led.goods_count(slot, String(r["id"]))
	var ids: Array = carried.keys()
	for k: Variant in lies:
		if not ids.has(String(k)) and String(k) != PropertyDeeds.STASH_COIN_ID:
			ids.append(String(k))
	for id: String in ids:
		if int(carried.get(id, 0)) > 0:
			out.append({"id": "put:" + id, "text": ValleyHomes.word("put_good", {"good": ValleyHomesLife.good_word(id)}), "enabled": true, "hint": word("chest_carry_hint", {"n": int(carried[id])})})
		if int(lies.get(id, 0)) > 0:
			out.append({"id": "take:" + id, "text": ValleyHomes.word("take_good", {"good": ValleyHomesLife.good_word(id)}), "enabled": true, "hint": word("chest_lies_hint", {"n": int(lies[id])})})
	for it: ItemModel in chest_items(slot):
		out.append({"id": "take_item:%d" % it.item_id, "text": ValleyHomes.word("take_item", {"item": it.display_name}), "enabled": true, "hint": ""})
	var worn: Array = (led.slot_state(slot).get("equipment", {}) as Dictionary).values()
	for it2: ItemModel in led.list_items(slot):
		if not led.is_away(slot, it2.item_id) and not it2.item_id in worn:
			out.append({"id": "put_item:%d" % it2.item_id, "text": ValleyHomes.word("put_item", {"item": it2.display_name}), "enabled": true, "hint": ""})
	return out


## One row of the chest's card: {ok, line}.
func chest_move(slot: int, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = chest_move_q59(slot, id)
	ValleyLife.QE("valley_house_inside.chest_move", _qt)
	return _qr


func chest_move_q59(slot: int, id: String) -> Dictionary:
	var b := _chest_book(slot)
	var s := _session()
	if b == null or s == null or not has_piece("chest"):
		return {"ok": false, "line": ValleyHomes.word("chest_refused")}
	_reconcile()
	var what := id.get_slice(":", 1)
	var put := id.begins_with("put")
	var r := {}
	var named := ""
	if id.begins_with("put_item:") or id.begins_with("take_item:"):
		var it := b.item_ledger.get_item(slot, int(what))
		named = it.display_name if it != null else ""
		r = b.stash_put_item(slot, BOOK_ID, int(what)) if put else b.stash_take_item(slot, BOOK_ID, int(what))
	else:
		var n := 1
		if what == PropertyDeeds.STASH_COIN_ID:
			n = mini(ValleyHomes.num("stash_step", 10), s.surfaces.coin_of(slot) if put else int(chest_goods(slot).get(what, 0)))
		named = VoiceWords.money(n) if what == PropertyDeeds.STASH_COIN_ID else ValleyHomesLife.good_word(what)
		r = b.stash_deposit(slot, BOOK_ID, what, n) if put else b.stash_withdraw(slot, BOOK_ID, what, n)
	_reconcile()
	if not bool(r.get("ok", false)):
		return {"ok": false, "line": ValleyHomes.word("chest_refused")}
	return {"ok": true, "line": ValleyHomes.word("stored" if put else "taken", {"what": named})}


# ------------------------------------------------------------------ the hearth

func _hearth_rows(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _hearth_rows_q59(slot)
	ValleyLife.QE("valley_house_inside._hearth_rows", _qt)
	return _qr


func _hearth_rows_q59(slot: int) -> Array:
	var out: Array = [{"id": "warm", "text": word("hearth_warm"), "enabled": true, "hint": word("hearth_warm_hint")}]
	var needs := ValleyNeeds.of(host)
	if needs.active():
		for good: String in ["meat_fish", "grain"]:
			var n := _session().surfaces.goods_of(slot, StringName(good))
			out.append({"id": "cook:" + good, "text": word("hearth_cook_" + good), "enabled": n > 0,
				"hint": word("chest_carry_hint", {"n": n}) if n > 0 else word("hearth_none")})
	return out


func hearth_do(slot: int, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = hearth_do_q59(slot, id)
	ValleyLife.QE("valley_house_inside.hearth_do", _qt)
	return _qr


func hearth_do_q59(slot: int, id: String) -> Dictionary:
	var s := _session()
	var hc: Dictionary = ValleyHomestead.cfg().get("hearth", {})
	if s == null or not has_piece("hearth"):
		return {"ok": false, "line": ""}
	var needs := ValleyNeeds.of(host)
	if id == "warm":
		ValleyOrientation.pass_minutes(host, int(hc.get("warm_min", 30)))
		s.needs.warm_and_dry(slot)
		s.surfaces.needs.warm_and_dry(slot)
		return {"ok": true, "line": word("hearth_warmed")}
	var good := id.get_slice(":", 1)
	if not needs.active() or s.surfaces.goods_of(slot, StringName(good)) <= 0:
		return {"ok": false, "line": word("hearth_none")}
	s.surfaces.credit_goods(slot, StringName(good), -1)
	_reconcile()
	ValleyOrientation.pass_minutes(host, int(hc.get("cook_min", 40)))
	needs.drain_to_now(slot, false)
	var r := s.submit_sim_command(slot, &"needs_consume", {"kind": "food", "nutrition": float((hc.get("nutrition", {}) as Dictionary).get(good, 45.0)),
		"cooked_buff": {"id": "hearty_stew", "label": word("hearth_buff"), "stamina_bonus": 0.10, "warmth_bonus": 0.15, "remaining_hours": 6.0}})
	needs._after_drain(slot)
	return {"ok": bool(r.get("ok", false)), "line": word("hearth_cooked_" + good)}


# ------------------------------------------------------------------ the cards

func card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = card_open_q59()
	ValleyLife.QE("valley_house_inside.card_open", _qt)
	return _qr


func card_open_q59() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func rows() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = rows_q59()
	ValleyLife.QE("valley_house_inside.rows", _qt)
	return _qr


func rows_q59() -> Array:
	var out: Array = []
	if _card_kind == "chest":
		var all := _chest_rows(_slot())
		var pages := maxi(1, ceili(float(all.size()) / float(CHEST_ROWS)))
		_chest_page = posmod(_chest_page, pages)
		out = all.slice(_chest_page * CHEST_ROWS, (_chest_page + 1) * CHEST_ROWS)
		if pages > 1:
			out.append({"id": "more", "text": ValleyHomes.word("chest_more", {"page": _chest_page + 1, "pages": pages}), "enabled": true, "hint": ""})
	else:
		out = _hearth_rows(_slot())
	out.append({"id": "leave", "text": word("leave"), "enabled": true, "hint": ""})
	return out


func _chest_line(slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _chest_line_q59(slot)
	ValleyLife.QE("valley_house_inside._chest_line", _qt)
	return _qr


func _chest_line_q59(slot: int) -> String:
	var parts: Array[String] = []
	var lies := chest_goods(slot)
	var ks: Array = lies.keys()
	ks.sort()
	for k: Variant in ks:
		parts.append(VoiceWords.money(int(lies[k])) if String(k) == PropertyDeeds.STASH_COIN_ID else "%d %s" % [int(lies[k]), ValleyHomesLife.good_word(String(k))])
	for it: ItemModel in chest_items(slot):
		parts.append(it.display_name)
	return ", ".join(parts) if not parts.is_empty() else word("chest_empty")


func _open(kind: String, notice := "") -> void:
	var _qt := ValleyLife.QB()
	_open_q59(kind, notice)
	ValleyLife.QE("valley_house_inside._open", _qt)


func _open_q59(kind: String, notice := "") -> void:
	_card_kind = kind
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HouseCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(host.get("hud_orchestrator"), _slot())
	var spec := {"title": word(kind + "_title"), "subtitle": word("home_sub"), "body": word(kind + "_body"), "facts": [], "choices": rows(),
		"show_hints": true, "realm_material": "manuscript"}
	if kind == "chest":
		spec["facts"] = [{"k": ValleyHomes.word("fact_stash"), "v": _chest_line(_slot())},
			{"k": ValleyHomes.word("fact_purse"), "v": VoiceWords.money(_session().surfaces.coin_of(_slot()))}]
	if notice != "":
		spec["notice"] = {"title": word(kind + "_title"), "text": notice}
	_card.present(spec)
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q59(id)
	ValleyLife.QE("valley_house_inside._on_choice", _qt)


func _on_choice_q59(id: String) -> void:
	if id == "leave" or id == "":
		_card.dismiss()
		return
	if id == "more":
		_chest_page += 1
		_open("chest")
		return
	last_result = chest_move(_slot(), id) if _card_kind == "chest" else hearth_do(_slot(), id)
	var line := String(last_result.get("line", ""))
	_toast(line)
	_open(_card_kind, line)


func _on_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_dismissed_q59()
	ValleyLife.QE("valley_house_inside._on_dismissed", _qt)


func _on_dismissed_q59() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _toast(line: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q59(line)
	ValleyLife.QE("valley_house_inside._toast", _qt)


func _toast_q59(line: String) -> void:
	if line == "":
		return
	last_toast = line
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)
