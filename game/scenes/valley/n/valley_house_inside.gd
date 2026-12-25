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
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd find:68")
	return n as ValleyHouseInside if n is ValleyHouseInside else null


static func of(p_host: Node) -> ValleyHouseInside:
	var zzt := Time.get_ticks_usec()
	var have := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd of:73")
	if have != null:
		return have
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd of:75")
	var nb := ValleyHouseInside.new()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd of:76")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd of:77")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd of:78")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd of:79")
	return nb


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyHomestead.word(key, args)


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get("session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _session:92")
	return s as ValleySession if s is ValleySession else null


func _homestead() -> ValleyHomestead:
	var zzt := Time.get_ticks_usec()
	var n := host.get_node_or_null(ValleyHomestead.NODE_NAME) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _homestead:97")
	return n as ValleyHomestead if n is ValleyHomestead else null


func _actor() -> RigActor:
	var zzt := Time.get_ticks_usec()
	var a: Variant = host.get("player_actor") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _actor:102")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


## Called after ValleyHomestead.build (boot, Continue, quick load). A man saved inside his house is not let in before
## its floor and walls are there.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var zzt := Time.get_ticks_usec()
	if p_world != world:
		_drop_all()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd build:110")
	world = p_world
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd build:111")
	visuals = p_visuals
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd build:112")
	_walk.clear()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd build:113")
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd build:114")
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd build:115")
	if hs == null or a == null or world == null or hs.phase(_slot()) != "home" or not hs.here(_slot()):
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd build:117")
	var site: Dictionary = hs.sites.get(hs.site_of(_slot()), {})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd build:118")
	if not site.is_empty() and a.global_position.distance_to(site["pos"] as Vector3) < 12.0:
		hs.finish_house(_slot())
		_sync(0.0)


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _exit_tree:126")
	_let_go()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _exit_tree:127")
	_undress()


# ------------------------------------------------------------------ the house's frame

## The finished house of the local slot: {hv, c, xf, off, home}; {} while there is none here.
func geo() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd geo:135")
	if hs == null or world == null or not hs.here(_slot()) or not hs.house_ready(_slot()) or hs.phase(_slot()) != "home":
		_geo_cache = {}
		return {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd geo:138")
	var hv: Dictionary = hs.houses[_slot()]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd geo:139")
	if not hv.has("off") or int(hv.get("stage_shown", -1)) < 4:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd geo:141")
	var pf: Dictionary = (hv["out"] as Dictionary)["pf"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd geo:142")
	if not _geo_cache.is_empty() and is_same(_geo_cache["pf"], pf):
		return _geo_cache
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd geo:144")
	var c: CottageBuilder = pf["c"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd geo:145")
	var site: Dictionary = hs.sites.get(hs.site_of(_slot()), {})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd geo:146")
	if site.is_empty() or not c.anchors.has(&"home"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd geo:148")
	_geo_cache = {"pf": pf, "c": c, "xf": site["xf"], "off": hv["off"], "home": c.anchors[&"home"], "rooms": CottageGrammar.room_rects(c.plan, c),
		"site": site}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd geo:150")
	return _geo_cache


## A place in the house's own voxels, in the world (and back).
static func to_world(g: Dictionary, v: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return (g["xf"] as Transform3D) * ((g["off"] as Vector3) + v * S)


static func to_vox(g: Dictionary, p: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return ((g["xf"] as Transform3D).affine_inverse() * p - (g["off"] as Vector3)) / S


static func _mid(v: Vector3i) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(v.x + 0.5, v.y, v.z + 0.5)


static func in_house(g: Dictionary, p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	if g.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd in_house:169")
	var v := to_vox(g, p)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd in_house:170")
	var c: CottageBuilder = g["c"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd in_house:171")
	if v.y < float(c.y0) + 2.0 or v.y > float((g["pf"] as Dictionary)["hi"].y):
		return false
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd in_house:173")
	for k: String in (g["rooms"] as Dictionary):
		if k == "up" and v.y < float(c._y_up) - 4.0:
			continue
		if ((g["rooms"] as Dictionary)[k] as Rect2i).grow(1).has_point(Vector2i(floori(v.x), floori(v.z))):
			return true
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd in_house:178")
	return false


## The doorway's middle on the wall's plane, the way out of it, and the floor: {at, out, side}.
static func doorway(g: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = (g["home"] as Dictionary).get("door", {})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd doorway:184")
	if d.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd doorway:186")
	var h: Vector3i = d["hinge"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd doorway:187")
	var b := (g["xf"] as Transform3D).basis
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd doorway:188")
	return {"at": to_world(g, Vector3(h.x + 1.0 + float(d["w"]) * 0.5, h.y, h.z + 1.5)), "out": b.z, "side": b.x}


## {along: m out from the wall, across: m from the middle} of `p` at the doorway.
static func at_doorway(dw: Dictionary, p: Vector3) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var rel := p - (dw["at"] as Vector3)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd at_doorway:194")
	return Vector2(rel.dot(dw["out"]), absf(rel.dot(dw["side"])))


func on_step(p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var g := geo()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd on_step:199")
	var dw := doorway(g) if not g.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd on_step:200")
	if dw.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd on_step:202")
	var r := at_doorway(dw, p)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd on_step:203")
	return r.x > -0.05 and r.x <= STEP_OUT_M and r.y <= STEP_SIDE_M and absf(p.y - (dw["at"] as Vector3).y) < 1.6


## True where this node has the door's key and words, not the homestead's card: on the step, and inside.
static func takes_door(p_host: Node, p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var n := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd takes_door:209")
	return n != null and (n.is_in or n.on_step(p) or not n._walk.is_empty())


## The player of this scene stands under his own roof (no rain on him).
static func sheltered(p_host: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var n := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd sheltered:215")
	return n != null and n.is_in


## ... and by his own fire.
static func by_fire(p_host: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var n := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd by_fire:221")
	return n != null and n.is_in and n.has_piece("hearth")


## The house's box in the world, for the rain to fall outside of (AABB() while there is none).
static func roof_box(p_host: Node) -> AABB:
	var zzt := Time.get_ticks_usec()
	var n := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd roof_box:227")
	var g := n.geo() if n != null else {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd roof_box:228")
	if g.is_empty():
		return AABB()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd roof_box:230")
	var c: CottageBuilder = g["c"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd roof_box:231")
	var box := AABB(Vector3(c.x0, c.y0, c.z0), Vector3(c.x1 - c.x0, c.wall_top - c.y0 + 24, c.z1 - c.z0))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd roof_box:232")
	return (g["xf"] as Transform3D) * AABB((g["off"] as Vector3) + box.position * S, box.size * S)


func furnishings() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd furnishings:237")
	return hs.home(_slot()).get("furnishings", {}) as Dictionary if hs != null else {}


func has_piece(slot_key: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(furnishings().get(slot_key, "")) != ""


# ------------------------------------------------------------------ the frame

func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if world != null and host != null:
		_sync(dt)


func _sync(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var g := geo()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:253")
	if g.is_empty():
		if _built_for != "" or is_in:
			_drop_all()
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:257")
	var sig := str((g["pf"] as Dictionary)["hash"])
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:258")
	if sig != _built_for:
		_drop_all()
		_built_for = sig
		_build_leaf(g)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:262")
	_sync_pieces(g)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:263")
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:264")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:266")
	_step_walk(a, dt)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:267")
	var now_in := in_house(g, a.global_position) and not bool(host.get("_in_dungeon"))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:268")
	if now_in != is_in:
		is_in = now_in
		_look(g)
	elif is_in:
		_dress(g)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:273")
	var r := at_doorway(doorway(g), a.global_position) if not doorway(g).is_empty() else Vector2(9, 9)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:274")
	if door_open and _walk.is_empty() and (absf(r.x) > SHUT_BEHIND_M or r.y > SHUT_BEHIND_M):
		_swing(false)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:276")
	_turn_leaf(dt)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync:277")
	_family(g)


## The leaf in its doorway: closed it is solid.
func _build_leaf(g: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = (g["home"] as Dictionary).get("door", {})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:283")
	if d.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:285")
	var h: Vector3i = d["hinge"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:286")
	_leaf = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:287")
	_leaf.name = "HomeDoor"
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:288")
	add_child(_leaf)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:289")
	_leaf.global_transform = Transform3D((g["xf"] as Transform3D).basis, to_world(g, Vector3(h.x + 1.0, h.y, h.z + 0.5)))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:290")
	var size := Vector3(float(d["w"]), float(d["h"]), 1.0) * S
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:291")
	var body := StaticBody3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:292")
	body.name = "Body"
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:293")
	body.collision_layer = 1
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:294")
	body.collision_mask = 0
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:295")
	var cs := CollisionShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:296")
	cs.name = "Shape"
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:297")
	var box := BoxShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:298")
	box.size = Vector3(size.x, size.y, 0.12)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:299")
	cs.shape = box
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:300")
	cs.position = Vector3(size.x * 0.5, size.y * 0.5, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:301")
	body.add_child(cs)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:302")
	_leaf.add_child(body)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:303")
	if visuals:
		var mi := _mesh_of(d["vol"], Vector3(0.0, 0.0, -0.5))
		if mi != null:
			_leaf.add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:307")
	_leaf.set_meta(&"yaw0", _leaf.rotation.y)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:308")
	_leaf.set_meta(&"turn", 0.0)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:309")
	_build_steps(g)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_leaf:310")
	_swing(door_open)


## The house stands level on the plot's highest ground; where that leaves the grammar's doorstep above the ground, a tread
## or two of the same stone lead down to it.
func _build_steps(g: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var c: CottageBuilder = g["c"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:317")
	var h: Vector3i = ((g["home"] as Dictionary)["door"] as Dictionary)["hinge"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:318")
	var wide := int(((g["home"] as Dictionary)["door"] as Dictionary)["w"]) + 6
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:319")
	var vol: VoxelVolume = (g["pf"] as Dictionary)["vol"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:320")
	var x := h.x + 1 + int(((g["home"] as Dictionary)["door"] as Dictionary)["w"]) / 2
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:321")
	var z := h.z                                  # the doorstep's last row, and its upper face there
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:322")
	var top := c.y0 + 7
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:323")
	for zz in range(h.z + 1, mini(h.z + 24, vol.get_size().z)):
		var y1 := c.y0 + 7
		while y1 > c.y0 and vol.get_voxel(x, y1 - 1, zz) == 0:
			y1 -= 1
		if y1 <= c.y0:
			break
		z = zz
		top = y1
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:331")
	_steps_m = float(z + 1 - h.z) * S
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:332")
	var stone := vol.get_voxel(x, top - 1, z)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:333")
	var tops: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:334")
	var y := top - RISE_VOX
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:335")
	while tops.size() < 5:
		var at := to_world(g, Vector3(x, y, z + 1 + (float(tops.size()) + 0.5) * TREAD_VOX))
		if at.y - world.terrain_y_at(at.x, at.z) < 1.5 * S:
			break
		tops.append(y)
		y -= RISE_VOX
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:341")
	if tops.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:343")
	var root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:344")
	root.name = "HomeSteps"
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:345")
	add_child(root)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:346")
	var foot: int = tops[-1] - 12                  # down into the ground
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:347")
	var lo := Vector3i(x - wide / 2, foot, z + 1)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:348")
	root.global_transform = Transform3D((g["xf"] as Transform3D).basis, to_world(g, Vector3(lo)))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:349")
	var v := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:350")
	v.create(Vector3i(wide, tops[0] - foot, tops.size() * TREAD_VOX))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:351")
	c.pal.apply_to(v)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:352")
	var body := StaticBody3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:353")
	body.name = "Body"
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:354")
	body.collision_layer = 1
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:355")
	body.collision_mask = 0
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:356")
	root.add_child(body)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:357")
	for i in tops.size():
		var high := tops[i] - foot
		v.fill_box(Vector3i(0, 0, i * TREAD_VOX), Vector3i(wide - 1, high - 1, (i + 1) * TREAD_VOX - 1), stone)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(wide, high, TREAD_VOX) * S
		cs.shape = box
		cs.position = Vector3(wide * 0.5, high * 0.5, (float(i) + 0.5) * TREAD_VOX) * S
		body.add_child(cs)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:366")
	_steps_m += float(tops.size() * TREAD_VOX) * S
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _build_steps:367")
	if visuals:
		var mi := _mesh_of(v, Vector3.ZERO)
		if mi != null:
			root.add_child(mi)


func _mesh_of(v: VoxelVolume, at: Vector3) -> MeshInstance3D:
	var zzt := Time.get_ticks_usec()
	var sz := v.get_size()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _mesh_of:375")
	var me: Variant = v.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, at)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _mesh_of:376")
	if not (me is ArrayMesh) or (me as ArrayMesh).get_surface_count() == 0:
		return null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _mesh_of:378")
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _mesh_of:379")
	mi.name = "Mesh"
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _mesh_of:380")
	mi.mesh = me as ArrayMesh
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _mesh_of:381")
	var ow: Variant = world.overworld if world != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _mesh_of:382")
	if ow != null and (ow as Object).has_method(&"material"):
		for si in (me as ArrayMesh).get_surface_count():
			var gl := (me as ArrayMesh).surface_get_name(si) == "glow" and (ow as Object).has_method(&"glow_material")
			mi.set_surface_override_material(si, (ow as Object).call(&"glow_material") if gl else (ow as Object).call(&"material"))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _mesh_of:386")
	return mi


func _swing(open: bool) -> void:
	var zzt := Time.get_ticks_usec()
	door_open = open
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _swing:391")
	var cs := _leaf.get_node_or_null("Body/Shape") as CollisionShape3D if _leaf != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _swing:392")
	if cs != null:
		cs.set_deferred(&"disabled", open)


func _turn_leaf(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _leaf == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _turn_leaf:399")
	var turn := move_toward(float(_leaf.get_meta(&"turn")), PI * 0.5 if door_open else 0.0, DOOR_TURN * dt)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _turn_leaf:400")
	if turn != float(_leaf.get_meta(&"turn")):
		_leaf.set_meta(&"turn", turn)
		_leaf.rotation.y = float(_leaf.get_meta(&"yaw0")) + turn


## The slot's place he keeps it in now ({} when the house has none), and the one left over.
func _place_rec(g: Dictionary, k: String, other := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var home: Dictionary = g["home"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _place_rec:408")
	var alt: Dictionary = (home["other"] as Dictionary).get(k, {})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _place_rec:409")
	var first: Dictionary = (home["slots"] as Dictionary).get(k, {})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _place_rec:410")
	var moved := has_piece(k) and not alt.is_empty() and _homestead().place_of(_slot(), k) == 1
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _place_rec:411")
	return (first if moved else alt) if other else (alt if moved else first)


## Every slot's place: the piece he bought, solid, or the pegs of an empty one.
func _sync_pieces(g: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var furn := furnishings()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync_pieces:417")
	var slots: Dictionary = (g["home"] as Dictionary)["slots"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _sync_pieces:418")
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
	var zzt := Time.get_ticks_usec()
	if not _pieces.has(slot_key):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd place_state:466")
	return "piece" if String((_pieces[slot_key] as Dictionary)["sig"]) != "" else "pegs"


## Where a man stands to use the slot's place, and the thing itself (world); {} when the house has none.
func place_at(slot_key: String, other := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var g := geo()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd place_at:472")
	var rec := _place_rec(g, slot_key, other) if not g.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd place_at:473")
	if rec.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd place_at:475")
	return {"use": to_world(g, _mid(rec["use"] as Vector3i)), "at": to_world(g, _mid(rec["at"] as Vector3i))}


# ------------------------------------------------------------------ in and out

## Through the door: it opens and he walks to `within the wall` or before it. False when there is no way.
func go(inward: bool) -> bool:
	var zzt := Time.get_ticks_usec()
	var g := geo()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:483")
	var a := _actor()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:484")
	var dw := doorway(g) if not g.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:485")
	if a == null or dw.is_empty() or not _walk.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:487")
	_swing(true)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:488")
	var at: Vector3 = dw["at"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:489")
	var out: Vector3 = dw["out"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:490")
	var foot := at + out * maxf(OUT_M, _steps_m + 0.35)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:491")
	foot.y = maxf(world.terrain_y_at(foot.x, foot.z), foot.y - 1.2) + 0.03
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:492")
	var inner := at - out * IN_M + Vector3(0.0, 0.03, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:493")
	var sill := at + Vector3(0.0, 0.03, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:494")
	_walk_at = a.global_position
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:495")
	_walk.assign([sill, inner if inward else foot])
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:496")
	var face := -out if inward else out
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:497")
	a.face_yaw = atan2(face.x, face.z)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:498")
	var pc: Variant = host.get("player_ctrl")
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:499")
	if pc != null and is_instance_valid(pc) and (pc as Object).get("cam_yaw") != null:
		(pc as Object).set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd go:501")
	return true


func going() -> bool:
	var zzt := Time.get_ticks_usec()
	return not _walk.is_empty()


func _step_walk(a: RigActor, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _walk.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _step_walk:511")
	if a.is_down():
		_walk.clear()
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _step_walk:514")
	var left := WALK_MPS * dt
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _step_walk:515")
	while left > 0.0 and not _walk.is_empty():
		var to := _walk[0]
		var d := _walk_at.distance_to(to)
		_walk_at = _walk_at.move_toward(to, left)
		left -= d
		if _walk_at.distance_to(to) < 0.01:
			_walk.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _step_walk:522")
	a.global_position = _walk_at
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _step_walk:523")
	a.velocity = Vector3.ZERO


## The camera and the light under his own roof: the short boom and the cut of InteriorView, as in every built interior.
func _look(g: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var pc: Variant = host.get("player_ctrl")
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _look:529")
	var ctrl: PlayerController = pc as PlayerController if pc is PlayerController and is_instance_valid(pc) else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _look:530")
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
	var zzt := Time.get_ticks_usec()
	if not visuals or _view == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _dress:553")
	var list: Array = []
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _dress:554")
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _dress:555")
	var hm: Variant = ((hs.houses.get(_slot(), {}) as Dictionary).get("nodes", {}) as Dictionary).get("mesh") if hs != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _dress:556")
	if hm is MeshInstance3D:
		list.append(hm)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _dress:558")
	if _leaf != null and _leaf.has_node("Mesh"):
		list.append(_leaf.get_node("Mesh"))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _dress:560")
	for k: String in _pieces:
		var mn := ((_pieces[k] as Dictionary)["node"] as Node).get_node_or_null("Mesh")
		if mn != null:
			list.append(mn)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _dress:564")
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
	var zzt := Time.get_ticks_usec()
	for e: Array in _dressed.values():
		var m := (e[0] as WeakRef).get_ref() as MeshInstance3D
		if m != null:
			for si in mini(m.mesh.get_surface_count(), (e[1] as Array).size()):
				m.set_surface_override_material(si, (e[1] as Array)[si] as Material)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _undress:581")
	_dressed.clear()


func _drop_all() -> void:
	var zzt := Time.get_ticks_usec()
	_let_go()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:586")
	_undress()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:587")
	var pc: Variant = host.get("player_ctrl") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:588")
	if pc is PlayerController and is_instance_valid(pc) and _view != null and (pc as PlayerController).interior == _view:
		(pc as PlayerController).enter_interior(null)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:590")
	_view = null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:591")
	is_in = false
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:592")
	door_open = false
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:593")
	_walk.clear()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:594")
	_pieces.clear()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:595")
	_leaf = null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:596")
	_kids = null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:597")
	_card = null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:598")
	_built_for = ""
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:599")
	_geo_cache = {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _drop_all:600")
	for c in get_children():
		remove_child(c)
		c.queue_free()


# ------------------------------------------------------------------ who is at home

func _residents() -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get("ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _residents:609")
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _residents:611")
	return null


func _family_node() -> ValleyFamily:
	var zzt := Time.get_ticks_usec()
	var n := host.get_node_or_null(ValleyFamily.NODE_NAME) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family_node:616")
	return n as ValleyFamily if n is ValleyFamily else null


## The spot `i` of the hall somebody stands on.
func _stand(g: Dictionary, i: int) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var st: Array = (g["home"] as Dictionary)["stand"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _stand:622")
	if st.is_empty():
		var dw := doorway(g)
		return (dw["at"] as Vector3) - (dw["out"] as Vector3) * 1.8
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _stand:625")
	return to_world(g, _mid(st[posmod(i, st.size())] as Vector3i))


## The household in the hall while he can see them: the spouse while the day's schedule has them indoors at this house,
## the children always. Nobody else's body is touched; when he goes they are behind their door again.
func _family(g: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var r := _residents()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:632")
	var vf := _family_node()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:633")
	var w := ValleyWeave.find(host)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:634")
	if vf == null or w == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:636")
	var seen := is_in or door_open
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:637")
	var st := vf.state(_slot())
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:638")
	var sp: Dictionary = st.get("spouse", {})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:639")
	var key := String(sp.get("key", ""))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:640")
	var ag: ValleyResidents.Agent = r.agent(key) if r != null and key != "" else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:641")
	var home := ag != null and bool(ag.act.get("indoors", false)) and w._lives_home(_slot())
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:642")
	if home and not within.has(key) and ag.phase != ValleyResidents.PH_INDOORS:
		home = false                       # on the way to the door still
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:644")
	for k: String in within.keys():
		if k != key or not home or not seen:
			_release(r, k)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:647")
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
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _family:662")
	_children(g, st, seen)


func _yaw_to_door(g: Dictionary, at: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var dw := doorway(g)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _yaw_to_door:667")
	var to: Vector3 = (dw["at"] as Vector3) - at if not dw.is_empty() else Vector3.BACK
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _yaw_to_door:668")
	return atan2(to.x, to.z)


## Back behind the door, the schedule theirs again; out of the house by it when the hour calls them.
func _release(r: ValleyResidents, key: String) -> void:
	var zzt := Time.get_ticks_usec()
	within.erase(key)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _release:674")
	var ag: ValleyResidents.Agent = r.agent(key) if r != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _release:675")
	if ag == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _release:677")
	r.external_hold.erase(ag.eid)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _release:678")
	ag.phase = ValleyResidents.PH_INDOORS
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _release:679")
	ag.seated = false
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _release:680")
	var home: Dictionary = r.places.home(String(ag.person.get("home", ""))) if r.places != null else {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _release:681")
	if home.has("door"):
		ag.pos = r.places.ground(home["door"] as Vector2)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _release:683")
	if not bool(ag.act.get("indoors", false)):
		ag.activity = ""                   # the next look at the day's plan sends them on their way from the door


func _let_go() -> void:
	var zzt := Time.get_ticks_usec()
	var r := _residents() if host != null and is_instance_valid(host) else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _let_go:689")
	for k: String in within.keys():
		_release(r, k)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _let_go:691")
	within.clear()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _let_go:692")
	children_within.clear()


func _children(g: Dictionary, st: Dictionary, seen: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var kids: Array = st.get("children", []) if seen and not (st.get("spouse", {}) as Dictionary).is_empty() else []
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _children:697")
	if children_within.size() == kids.size():
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _children:699")
	children_within.clear()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _children:700")
	if _kids != null:
		_kids.clear()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _children:702")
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
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd candidates:735")
	var g := geo()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd candidates:736")
	if g.is_empty() or _built_for == "" or not _walk.is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd candidates:738")
	var dw := doorway(g)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd candidates:739")
	if not is_in:
		if on_step(pos):
			out.append(_cand("go_in", dw["at"], pos, INF, STEP_BIAS_DEG))
		return out
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd candidates:743")
	if not dw.is_empty() and absf((dw["at"] as Vector3).y - pos.y) < 1.2:
		out.append(_cand("go_out", dw["at"], pos, 1.7))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd candidates:745")
	var slots: Dictionary = (g["home"] as Dictionary)["slots"]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd candidates:746")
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
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd candidates:757")
	for c: Dictionary in children_within:
		var cp: Vector3 = c["pos"]
		if int(c["person"]) != 0 and absf(cp.y - pos.y) < 1.5:
			var e := _cand("child:" + String(c["key"]), cp, pos, ResidentTalk.TALK_REACH_M)
			e["fixed"] = false
			out.append(e)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd candidates:763")
	return out


func _cand(ref: String, at: Vector3, pos: Vector3, reach: float, bias := 0.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": "homestead:" + ref, "ref": ref, "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true, "bias_deg": bias}


## What E does at `ref`, in words ("" when it does nothing there).
func words_for(ref: String) -> String:
	var zzt := Time.get_ticks_usec()
	match ref:
		"go_in":
			return word("go_in")
		"go_out":
			return word("go_out")
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd words_for:777")
	if ref.begins_with("child:"):
		return ScreenWords.w("hamlet.demo.talk_to", {"nm": String(_child(ref.substr(6)).get("name", ""))})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd words_for:779")
	if ref.begins_with("set:"):
		return word("set_here", {"item": word(ref.substr(4))})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd words_for:781")
	var have := String(furnishings().get(ref, ""))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd words_for:782")
	if have == "":
		var item := String((ValleyHomestead.cfg().get("furnish", {}) as Dictionary).get(ref, ""))
		return word("empty_place", {"item": word(item)}) if item != "" else ""
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd words_for:785")
	match ref:
		"bed":
			return word("use_bed")
		"chest":
			return word("use_chest")
		"hearth":
			return word("use_hearth")
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd words_for:792")
	return word("use_counter", {"item": word(have)}) if _keeps_counter(ref) else ""


## The bench of a tool shop, or the shelves of any other shop, is where its counter is kept.
func _keeps_counter(ref: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _keeps_counter:798")
	var biz := hs.business(_slot()) if hs != null else {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _keeps_counter:799")
	if biz.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _keeps_counter:801")
	var needs := String((HomesteadBusinessSim.BUSINESS_TYPES.get(String(biz.get("kind", "")), {}) as Dictionary).get("requires_slot", ""))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _keeps_counter:802")
	return ref == needs or (ref == "shelves" and needs != "workbench")


func _child(key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for c: Dictionary in children_within:
		if String(c["key"]) == key:
			return c
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _child:809")
	return {}


func use(ref: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd use:814")
	if hs == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd use:816")
	match ref:
		"go_in":
			return go(true)
		"go_out":
			return go(false)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd use:821")
	if ref.begins_with("child:"):
		var c := _child(ref.substr(6))
		var talk := ValleyTalk.of(host)
		if c.is_empty() or talk.is_open():
			return false
		talk.talking_key = String(c["key"])
		return not talk.talk_to(int(c["person"])).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd use:828")
	if ref.begins_with("set:"):
		var k := ref.substr(4)
		if not has_piece(k) or not hs.set_place(_slot(), k, 1 - hs.place_of(_slot(), k)):
			return false
		_sync_pieces(geo())
		_toast(word("set_done", {"item": word(k)}))
		return true
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd use:835")
	if not has_piece(ref):
		hs.open_card(_slot(), "door")
		return true
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd use:838")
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
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd use:850")
	if _keeps_counter(ref):
		hs.open_card(_slot(), "table")
		return true
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd use:853")
	return false


# ------------------------------------------------------------------ the chest: a container of the one ledger

func _ledger() -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _ledger:860")
	return s.m9_world.item_ledger if s != null and s.m9_world != null else null


func chest_id(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_id:865")
	return "chest.homestead.%s" % RealmRng.to_hex64(int((hs.state.get(slot, {}) as Dictionary).get("settlement", 0)) if hs != null else 0)


## The town houses' chest rules (PropertyDeeds' stash commands on the owner's ledger) over this house's own container.
## This book is never saved: what lies in the chest is the ledger's.
func _chest_book(slot: int) -> PropertyDeeds:
	var zzt := Time.get_ticks_usec()
	var led := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_book:872")
	if led == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_book:874")
	if _book == null:
		_book = PropertyDeeds.new()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_book:876")
	if not _book.has_slot(slot):
		_book.register_slot(slot, 0)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_book:878")
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_book:879")
	_book.properties = {BOOK_ID: {"building_id": BOOK_ID, "owner_slot": slot, "storage_chest_id": chest_id(slot), "stash": {},
		"settlement_id": int((hs.state.get(slot, {}) as Dictionary).get("settlement", 0))}}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_book:881")
	_book.item_ledger = led
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_book:882")
	return _book


## {goods id (money: PropertyDeeds.STASH_COIN_ID): count} in the chest.
func chest_goods(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := _chest_book(slot)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_goods:888")
	return b.stash_view(BOOK_ID) if b != null else {}


func chest_items(slot: int) -> Array[ItemModel]:
	var zzt := Time.get_ticks_usec()
	var b := _chest_book(slot)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_items:893")
	return b.stash_items(BOOK_ID) if b != null else ([] as Array[ItemModel])


func _reconcile() -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _reconcile:898")
	if s != null and s.purse != null:
		s.purse.reconcile(_slot())


func _chest_rows(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:904")
	var b := _chest_book(slot)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:905")
	var led := _ledger()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:906")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:907")
	if b == null or s == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:909")
	_reconcile()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:910")
	var lies := chest_goods(slot)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:911")
	var step := ValleyHomes.num("stash_step", 10)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:912")
	var purse := s.surfaces.coin_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:913")
	var coin := int(lies.get(PropertyDeeds.STASH_COIN_ID, 0))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:914")
	if purse > 0:
		out.append({"id": "put:" + PropertyDeeds.STASH_COIN_ID, "text": ValleyHomes.word("put_money", {"n": mini(step, purse)}), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:916")
	if coin > 0:
		out.append({"id": "take:" + PropertyDeeds.STASH_COIN_ID, "text": ValleyHomes.word("take_money", {"n": mini(step, coin)}), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:918")
	var carried := {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:919")
	for gd: StringName in ValleyPurse.GOODS:
		carried[String(gd)] = s.surfaces.goods_of(slot, gd)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:921")
	for r: Dictionary in led.goods_rows(slot):
		if not carried.has(String(r["id"])):
			carried[String(r["id"])] = led.goods_count(slot, String(r["id"]))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:924")
	var ids: Array = carried.keys()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:925")
	for k: Variant in lies:
		if not ids.has(String(k)) and String(k) != PropertyDeeds.STASH_COIN_ID:
			ids.append(String(k))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:928")
	for id: String in ids:
		if int(carried.get(id, 0)) > 0:
			out.append({"id": "put:" + id, "text": ValleyHomes.word("put_good", {"good": ValleyHomesLife.good_word(id)}), "enabled": true, "hint": word("chest_carry_hint", {"n": int(carried[id])})})
		if int(lies.get(id, 0)) > 0:
			out.append({"id": "take:" + id, "text": ValleyHomes.word("take_good", {"good": ValleyHomesLife.good_word(id)}), "enabled": true, "hint": word("chest_lies_hint", {"n": int(lies[id])})})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:933")
	for it: ItemModel in chest_items(slot):
		out.append({"id": "take_item:%d" % it.item_id, "text": ValleyHomes.word("take_item", {"item": it.display_name}), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:935")
	var worn: Array = (led.slot_state(slot).get("equipment", {}) as Dictionary).values()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:936")
	for it2: ItemModel in led.list_items(slot):
		if not led.is_away(slot, it2.item_id) and not it2.item_id in worn:
			out.append({"id": "put_item:%d" % it2.item_id, "text": ValleyHomes.word("put_item", {"item": it2.display_name}), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_rows:939")
	return out


## One row of the chest's card: {ok, line}.
func chest_move(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := _chest_book(slot)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:945")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:946")
	if b == null or s == null or not has_piece("chest"):
		return {"ok": false, "line": ValleyHomes.word("chest_refused")}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:948")
	_reconcile()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:949")
	var what := id.get_slice(":", 1)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:950")
	var put := id.begins_with("put")
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:951")
	var r := {}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:952")
	var named := ""
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:953")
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
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:963")
	_reconcile()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:964")
	if not bool(r.get("ok", false)):
		return {"ok": false, "line": ValleyHomes.word("chest_refused")}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd chest_move:966")
	return {"ok": true, "line": ValleyHomes.word("stored" if put else "taken", {"what": named})}


# ------------------------------------------------------------------ the hearth

func _hearth_rows(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = [{"id": "warm", "text": word("hearth_warm"), "enabled": true, "hint": word("hearth_warm_hint")}]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _hearth_rows:973")
	var needs := ValleyNeeds.of(host)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _hearth_rows:974")
	if needs.active():
		for good: String in ["meat_fish", "grain"]:
			var n := _session().surfaces.goods_of(slot, StringName(good))
			out.append({"id": "cook:" + good, "text": word("hearth_cook_" + good), "enabled": n > 0,
				"hint": word("chest_carry_hint", {"n": n}) if n > 0 else word("hearth_none")})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _hearth_rows:979")
	return out


func hearth_do(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:984")
	var hc: Dictionary = ValleyHomestead.cfg().get("hearth", {})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:985")
	if s == null or not has_piece("hearth"):
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:987")
	var needs := ValleyNeeds.of(host)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:988")
	if id == "warm":
		ValleyOrientation.pass_minutes(host, int(hc.get("warm_min", 30)))
		s.needs.warm_and_dry(slot)
		s.surfaces.needs.warm_and_dry(slot)
		return {"ok": true, "line": word("hearth_warmed")}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:993")
	var good := id.get_slice(":", 1)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:994")
	if not needs.active() or s.surfaces.goods_of(slot, StringName(good)) <= 0:
		return {"ok": false, "line": word("hearth_none")}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:996")
	s.surfaces.credit_goods(slot, StringName(good), -1)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:997")
	_reconcile()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:998")
	ValleyOrientation.pass_minutes(host, int(hc.get("cook_min", 40)))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:999")
	needs.drain_to_now(slot, false)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:1000")
	var r := s.submit_sim_command(slot, &"needs_consume", {"kind": "food", "nutrition": float((hc.get("nutrition", {}) as Dictionary).get(good, 45.0)),
		"cooked_buff": {"id": "hearty_stew", "label": word("hearth_buff"), "stamina_bonus": 0.10, "warmth_bonus": 0.15, "remaining_hours": 6.0}})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:1002")
	needs._after_drain(slot)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd hearth_do:1003")
	return {"ok": bool(r.get("ok", false)), "line": word("hearth_cooked_" + good)}


# ------------------------------------------------------------------ the cards

func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func rows() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd rows:1014")
	if _card_kind == "chest":
		var all := _chest_rows(_slot())
		var pages := maxi(1, ceili(float(all.size()) / float(CHEST_ROWS)))
		_chest_page = posmod(_chest_page, pages)
		out = all.slice(_chest_page * CHEST_ROWS, (_chest_page + 1) * CHEST_ROWS)
		if pages > 1:
			out.append({"id": "more", "text": ValleyHomes.word("chest_more", {"page": _chest_page + 1, "pages": pages}), "enabled": true, "hint": ""})
	else:
		out = _hearth_rows(_slot())
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd rows:1023")
	out.append({"id": "leave", "text": word("leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd rows:1024")
	return out


func _chest_line(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var parts: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_line:1029")
	var lies := chest_goods(slot)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_line:1030")
	var ks: Array = lies.keys()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_line:1031")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_line:1032")
	for k: Variant in ks:
		parts.append(VoiceWords.money(int(lies[k])) if String(k) == PropertyDeeds.STASH_COIN_ID else "%d %s" % [int(lies[k]), ValleyHomesLife.good_word(String(k))])
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_line:1034")
	for it: ItemModel in chest_items(slot):
		parts.append(it.display_name)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _chest_line:1036")
	return ", ".join(parts) if not parts.is_empty() else word("chest_empty")


func _open(kind: String, notice := "") -> void:
	var zzt := Time.get_ticks_usec()
	_card_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _open:1041")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HouseCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _open:1047")
	_card.bind(host.get("hud_orchestrator"), _slot())
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _open:1048")
	var spec := {"title": word(kind + "_title"), "subtitle": word("home_sub"), "body": word(kind + "_body"), "facts": [], "choices": rows(),
		"show_hints": true, "realm_material": "manuscript"}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _open:1050")
	if kind == "chest":
		spec["facts"] = [{"k": ValleyHomes.word("fact_stash"), "v": _chest_line(_slot())},
			{"k": ValleyHomes.word("fact_purse"), "v": VoiceWords.money(_session().surfaces.coin_of(_slot()))}]
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _open:1053")
	if notice != "":
		spec["notice"] = {"title": word(kind + "_title"), "text": notice}
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _open:1055")
	_card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _open:1056")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if id == "leave" or id == "":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _on_choice:1064")
	if id == "more":
		_chest_page += 1
		_open("chest")
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _on_choice:1068")
	last_result = chest_move(_slot(), id) if _card_kind == "chest" else hearth_do(_slot(), id)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _on_choice:1069")
	var line := String(last_result.get("line", ""))
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _on_choice:1070")
	_toast(line)
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _on_choice:1071")
	_open(_card_kind, line)


func _on_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _toast(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _toast:1082")
	last_toast = line
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _toast:1083")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_house_inside.gd _toast:1084")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)
