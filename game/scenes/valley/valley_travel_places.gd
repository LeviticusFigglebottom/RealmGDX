class_name ValleyTravelPlaces
extends ValleyGroundedProps
## W travel (docs/cloud/w/reach/travel.md): the town's counting house and the ferry landing as grounded props.
##   counting_house  a clerk's table in the market (stools, a strongbox crate, a lantern pole): the interact key opens
##                   the counting house's card (ValleyRoadTravel: deposit, withdraw, letter of credit, loan, repay).
##   ferry_landing   a lantern pole, a crate and a barrel by the fishing jetty: the ferryman's card (ValleyRoadTravel:
##                   the crossing over the water to the lakeland hamlet, its fare and its closures).
## Placed with the props lane's rules (ValleyGroundedProps: clear of roads, water, buildings, residents' places,
## patrol legs, combat grounds, trees and the other props; level ground, nothing floats), drawn as ONE merged mesh
## each (data/ai/voxel_props.json `placed`, tools/ai_props/aip_stations.py). Placed again whenever the valley is
## built anew (a hamlet's own landscape). Per player slot where it matters (ValleyRoadTravel); no singletons.

const PLACES_NODE := "ValleyTravelPlaces"
const INTERACT_RADIUS_M := 2.8
## Keep clear of the other interact anchors (the WS7 re-hosts, the waystones), so two prompts never overlap.
const REHOST_KEEP_M := 6.0
const ANCHOR_KEEP_M := 10.0

const PLACE_SPECS: Array[Dictionary] = [
	{"id": "counting_house", "kind": "travel", "mech": "counting_house", "prop": "the counting house's table",
		"want": Vector2(10.0, -31.0), "search": 16.0, "face": "point", "face_at": Vector2(-6.0, -22.0), "road_min": 1.5},
	{"id": "ferry_landing", "kind": "travel", "mech": "ferry_landing", "prop": "the ferry landing",
		"want": Vector2(-60.0, 23.0), "search": 16.0, "face": "point", "face_at": Vector2(-66.0, 29.0), "road_min": 0.5},
]


static func find(p_host: Node) -> ValleyTravelPlaces:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(PLACES_NODE) if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd find:29")
	return n as ValleyTravelPlaces


## The places under `p_host` (created on first use).
static func ensure(p_host: Node) -> ValleyTravelPlaces:
	var zzt := Time.get_ticks_usec()
	var n := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd ensure:35")
	if n == null:
		n = ValleyTravelPlaces.new()
		n.name = PLACES_NODE
		n.host = p_host
		p_host.add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd ensure:40")
	return n


## Places both props on `p_world` (idempotent per landscape: a hamlet's own landscape gets them placed anew).
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var zzt := Time.get_ticks_usec()
	if p_world == null or p_world.landscape == null or p_world.landscape.voxel_field == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd build:47")
	if p_world == world and not placed.is_empty() and p_world.landscape.get_instance_id() == _landscape_id:
		return
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd build:49")
	clear()
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd build:50")
	world = p_world
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd build:51")
	_landscape_id = p_world.landscape.get_instance_id()
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd build:52")
	visuals = p_visuals
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd build:53")
	_gather_keepouts()
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd build:54")
	_gather_place_keepouts()
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd build:55")
	for spec: Dictionary in _specs():
		var rec := _place(spec)
		if rec.is_empty():
			push_warning("ValleyTravelPlaces: no clear ground for %s near %s" % [spec["id"], spec["want"]])
			continue
		placed[String(spec["id"])] = rec
		var fp: Rect2 = rec["footprint"]
		var c := Vector3(rec["pos"]) + Basis(Vector3.UP, float(rec["yaw"])) * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
		_keep.append(Vector3(c.x, c.z, fp.size.length() * 0.5 + 0.5))
		var pxf := Transform3D(Basis(Vector3.UP, float(rec["yaw"])), rec["pos"])
		rec["body"] = _make_body("TravelBody_" + String(spec["id"]), String(spec["id"]), pxf)
		if visuals:
			rec["node"] = _make_node("TravelPlace_" + String(spec["id"]), String(spec["id"]), pxf)
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd build:68")
	_after_build()


## The props this node places (a subclass places its own).
func _specs() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	return PLACE_SPECS


## Called once the props stand (a subclass shows or hides them).
func _after_build() -> void:
	var zzt := Time.get_ticks_usec()
	pass


## True when the places stand on the landscape `p_world` has now.
func is_built_for(p_world: ValleyWorld) -> bool:
	var zzt := Time.get_ticks_usec()
	return p_world != null and p_world == world and p_world.landscape != null and p_world.landscape.get_instance_id() == _landscape_id


## Beyond the props lane's keep-outs: its placed props, the waystones, the re-hosted mechanics and the fixed spots.
func _gather_place_keepouts() -> void:
	var zzt := Time.get_ticks_usec()
	for node_name: String in [ValleyGroundedProps.NODE_NAME, ValleyWaystoneStones.STONES_NODE, PLACES_NODE, "ValleyLordPlaces"]:
		var gp := host.get_node_or_null(node_name) as ValleyGroundedProps if host != null else null
		if gp == null or gp == self:
			continue
		for k: String in gp.placed:
			var rec: Dictionary = gp.placed[k]
			var fp: Rect2 = rec["footprint"]
			var c := Vector3(rec["pos"]) + Basis(Vector3.UP, float(rec["yaw"])) * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
			_keep.append(Vector3(c.x, c.z, fp.size.length() * 0.5 + 1.0))
			var u: Vector3 = rec["use"]
			_keep.append(Vector3(u.x, u.z, REHOST_KEEP_M))
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd _gather_place_keepouts:99")
	var econ := host.get_node_or_null(ValleyEconomyBinding.NODE_NAME) as ValleyEconomyBinding if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd _gather_place_keepouts:100")
	if econ != null:
		for r: Dictionary in econ.rehost_points():
			var at: Vector3 = r["pos"]
			_keep.append(Vector3(at.x, at.z, REHOST_KEEP_M))
		for c2: Vector3 in world.campfires:
			_keep.append(Vector3(c2.x, c2.z, REHOST_KEEP_M))
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd _gather_place_keepouts:106")
	_keep.append(Vector3(ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z, ANCHOR_KEEP_M))
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd _gather_place_keepouts:107")
	_keep.append(Vector3(ValleyDeeds.GRANARY_POS.x, ValleyDeeds.GRANARY_POS.z, ANCHOR_KEEP_M + 2.0))
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd _gather_place_keepouts:108")
	var mc: Variant = world.landscape.landmarks.get("market_cross", null)
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd _gather_place_keepouts:109")
	if mc is Vector3:
		_keep.append(Vector3((mc as Vector3).x, (mc as Vector3).z, ANCHOR_KEEP_M))
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd _gather_place_keepouts:111")
	var anchors: Dictionary = world.anchors
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd _gather_place_keepouts:112")
	for ak: String in ["tavern_door", "smithy_yard", "dungeon_portal", "spawn_road"]:
		if anchors.has(ak):
			var wp := world.world_pos(Vector3(anchors[ak]))
			_keep.append(Vector3(wp.x, wp.z, ANCHOR_KEEP_M))


## The placed place nearest `pos` within `radius_m` of its use point (ground plane), with `distance_m`; {} if none.
func nearest(pos: Vector3, radius_m: float = INTERACT_RADIUS_M) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd nearest:121")
	var bd := radius_m
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd nearest:122")
	for k: String in placed:
		var rec: Dictionary = placed[k]
		var u: Vector3 = rec["use"]
		var d := Vector2(u.x - pos.x, u.z - pos.z).length()
		if d <= bd:
			bd = d
			best = {"id": k, "mech": String(rec["mech"]), "pos": rec["pos"], "use": u, "distance_m": d}
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd nearest:129")
	return best


## Where a place is used from, or null when it is not placed.
func use_point(id: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = placed.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_travel_places.gd use_point:135")
	return rec.get("use", null)


## No caravans here (the base class parks raided carts and flies the escort pennant).
func _process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func _ready() -> void:
	var zzt := Time.get_ticks_usec()
	set_process(false)
