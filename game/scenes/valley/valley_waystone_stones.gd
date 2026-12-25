class_name ValleyWaystoneStones
extends ValleyGroundedProps
## The valley's five waystones on standing stones (docs/slice/polish-r4/README.md, Q5: no kiosk poles; the
## mechanic re-hosted on a grounded voxel prop). ValleyPillarHub keeps the waystones' mechanic (notice, codex pages,
## the interaction card); this node gives each one a body in the world: a standing stone from
## data/ai/voxel_props.json (tools/ai_props/aip_waystones.py), placed with the props lane's rules
## (ValleyGroundedProps: deterministic, clear of roads, water, buildings, residents' places, patrol legs, combat
## grounds, trees and the other props; on level ground at the lowest ground under its footprint, so nothing floats),
## drawn as ONE merged mesh each (one draw call, no shadow, as the props lane's props).
##
## Only in the default game: with `show_legacy_kiosk_props` the old kiosks stand where they did and keep their own
## interact. Here each waystone stands by a road out of the village, beside the place its lore belongs to, and the
## pillar hub's record for it is moved onto its stone (`world_pos` is the stone's ground origin), so everything
## that asks the hub where a waystone is (the grand audit, find_nearest_waystone) finds the stone. The interact key
## reaches it through ValleyEconomyBinding.REHOSTS (kind "waystone"), like the props lane's props.
## Per player slot: the interact passes the valley's local slot to the hub; no singletons.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const STONES_NODE := "ValleyWaystoneStones"
## A waystone answers the interact key within this distance of the stone (the stone is about 1 m across): the
## WS7 re-host reach, since the key goes through ValleyEconomyBinding.REHOSTS.
const INTERACT_RADIUS_M := ValleyEconomyBinding.REHOST_RADIUS_M
## Keep this far from a WS7 re-hosted mechanic's anchor, so the two interacts never overlap (2 x 2.6 m + room).
const REHOST_KEEP_M := 6.0
## Keep clear of the valley's fixed interact spots (living_valley.action_context_interact: portal 6 m, tavern and
## smithy 8 m; the deeds presenter's notice board 3 m and granary 6.5 m), so a stone never takes the key from them.
const ANCHOR_KEEP_M := 10.0

## One stone per pillar-hub waystone (mech = the hub's waystone id). want: by the road out of the village toward the
## place its lore belongs to; face "road": its cut face turns to the road; it stands on the verge (road_min..road_max
## from the road's edge at its use point).
const STONE_SPECS: Array[Dictionary] = [
	{"id": "waystone_guild", "kind": "waystone", "mech": "grand_guild_post", "prop": "valley.waystone_stones.the_guild_waystone_the_anvil",
		"want": Vector2(14.0, 6.0), "search": 16.0, "face": "road", "road_min": 0.8, "road_max": 3.5},
	{"id": "waystone_cathedral", "kind": "waystone", "mech": "civic_cathedral_board", "prop": "valley.waystone_stones.the_abbey_waystone_the_arch",
		"want": Vector2(-92.0, 18.0), "search": 32.0, "face": "road", "road_min": 0.8, "road_max": 3.5},
	{"id": "waystone_wayfarer", "kind": "waystone", "mech": "admiralty_wayfarer_post", "prop": "valley.waystone_stones.the_wayfarers_waystone_the_star",
		"want": Vector2(-56.0, 4.0), "search": 16.0, "face": "road", "road_min": 0.8, "road_max": 3.5},
	{"id": "waystone_assize", "kind": "waystone", "mech": "assize_exchequer_pillar", "prop": "valley.waystone_stones.the_assize_waystone_the_scales",
		"want": Vector2(4.0, -20.0), "search": 16.0, "face": "road", "road_min": 0.8, "road_max": 3.5},
	{"id": "waystone_physick", "kind": "waystone", "mech": "apothecary_physick_post", "prop": "valley.waystone_stones.the_physick_waystone_the_cup",
		"want": Vector2(100.0, 12.0), "search": 18.0, "face": "road", "road_min": 0.8, "road_max": 3.5},
]

var hub: ValleyPillarHub = null


## The stones under `p_host` (a LivingValley), or null when there are none (the legacy kiosk game).
static func find(p_host: Node) -> ValleyWaystoneStones:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(STONES_NODE) if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd find:51")
	return n as ValleyWaystoneStones


## Called by ValleyPillarHub.build_waystones: in the default game, raises the stones on `p_world` once the frame's
## building is done (after ValleyEconomyBinding has placed the props lane's props, which the stones keep clear of)
## and moves the hub's records onto them. In the legacy kiosk game it takes any stones down.
static func mount(p_host: Node, p_hub: ValleyPillarHub, p_world: ValleyWorld) -> void:
	var zzt := Time.get_ticks_usec()
	if p_host == null or p_hub == null or p_world == null or not p_host.has_method(&"action_interact_waystone"):
		return   # only under a LivingValley (tests that build a bare hub get no stones)
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd mount:60")
	if not ThemeTown.runs("waystones"):
		return   # B5: a theme with a town of its own has no such stones (ThemeTown)
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd mount:62")
	var legacy: Variant = p_host.get("show_legacy_kiosk_props")
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd mount:63")
	var n := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd mount:64")
	if legacy is bool and bool(legacy):
		if n != null:
			p_host.remove_child(n)
			n.free()
		return
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd mount:69")
	if n == null:
		n = ValleyWaystoneStones.new()
		n.name = STONES_NODE
		n.host = p_host
		p_host.add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd mount:74")
	n.hub = p_hub
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd mount:75")
	n._raise.call_deferred(p_world)


## Where a waystone's stone stands (its ground origin), or null when it has none: ValleyEconomyBinding.REHOSTS
## opens the waystone from there (kind "waystone", anchor "waystone:<hub id>").
static func stone_of(p_host: Node, ws_id: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	var n := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd stone_of:82")
	if n == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd stone_of:84")
	for k: String in n.placed:
		var rec: Dictionary = n.placed[k]
		if String(rec["mech"]) == ws_id:
			return rec["pos"]
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd stone_of:88")
	return null


## The placed stone nearest `pos` within `radius_m` (on the ground plane), with `distance_m`; {} when none.
func nearest(pos: Vector3, radius_m: float = INTERACT_RADIUS_M) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd nearest:94")
	var bd := radius_m
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd nearest:95")
	for k: String in placed:
		var rec: Dictionary = placed[k]
		var at: Vector3 = rec["pos"]
		var d := Vector2(at.x - pos.x, at.z - pos.z).length()
		if d <= bd:
			bd = d
			best = rec.duplicate()
			best["distance_m"] = d
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd nearest:103")
	return best


func _raise(p_world: ValleyWorld) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_inside_tree() or p_world == null or not is_instance_valid(p_world):
		return
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _raise:109")
	build(p_world, DisplayServer.get_name() != "headless")


## Places every stone on `p_world` (always afresh: a hamlet change rebuilds the hub's records too) and moves the
## hub's records onto them.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var zzt := Time.get_ticks_usec()
	if p_world == null or p_world.landscape == null or p_world.landscape.voxel_field == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd build:117")
	clear()
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd build:118")
	world = p_world
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd build:119")
	visuals = p_visuals
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd build:120")
	_gather_keepouts()
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd build:121")
	_gather_stone_keepouts()
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd build:122")
	for spec: Dictionary in ScreenWords.said(STONE_SPECS):
		var rec := _place(spec)
		if rec.is_empty():
			push_warning("ValleyWaystoneStones: no clear ground for %s near %s" % [spec["id"], spec["want"]])
			continue
		placed[String(spec["id"])] = rec
		var fp: Rect2 = rec["footprint"]
		var c := Vector3(rec["pos"]) + Basis(Vector3.UP, float(rec["yaw"])) * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
		_keep.append(Vector3(c.x, c.z, fp.size.length() * 0.5 + 0.5))
		var sxf := Transform3D(Basis(Vector3.UP, float(rec["yaw"])), rec["pos"])
		rec["body"] = _make_body("WaystoneBody_" + String(spec["mech"]), String(spec["id"]), sxf)
		if visuals:
			rec["node"] = _make_node("Waystone_" + String(spec["mech"]), String(spec["id"]), sxf)
		if hub != null and is_instance_valid(hub):
			hub.set_waystone_ground(String(spec["mech"]), rec["pos"], rec["use"])


## Beyond the props lane's keep-outs: its placed props, the WS7 re-hosted mechanics' anchors and the valley's fixed
## interact spots.
func _gather_stone_keepouts() -> void:
	var zzt := Time.get_ticks_usec()
	var gp := host.get_node_or_null(ValleyGroundedProps.NODE_NAME) as ValleyGroundedProps if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _gather_stone_keepouts:143")
	if gp != null:
		for k: String in gp.placed:
			var rec: Dictionary = gp.placed[k]
			var fp: Rect2 = rec["footprint"]
			var c := Vector3(rec["pos"]) + Basis(Vector3.UP, float(rec["yaw"])) * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
			_keep.append(Vector3(c.x, c.z, fp.size.length() * 0.5 + 1.0))
			var u: Vector3 = rec["use"]
			_keep.append(Vector3(u.x, u.z, REHOST_KEEP_M))
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _gather_stone_keepouts:151")
	var econ := host.get_node_or_null(ValleyEconomyBinding.NODE_NAME) as ValleyEconomyBinding if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _gather_stone_keepouts:152")
	if econ != null:
		for r: Dictionary in econ.rehost_points():
			if String(r["kind"]) == "waystone":
				continue
			var at: Vector3 = r["pos"]
			_keep.append(Vector3(at.x, at.z, REHOST_KEEP_M))
		for c2: Vector3 in world.campfires:
			_keep.append(Vector3(c2.x, c2.z, REHOST_KEEP_M))
	# WS5 deeds: the notice board and the granary answer the key after the re-hosts; keep clear of their reach.
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _gather_stone_keepouts:161")
	_keep.append(Vector3(ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z, ANCHOR_KEEP_M))
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _gather_stone_keepouts:162")
	_keep.append(Vector3(ValleyDeeds.GRANARY_POS.x, ValleyDeeds.GRANARY_POS.z, ANCHOR_KEEP_M + 2.0))
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _gather_stone_keepouts:163")
	var mc: Variant = world.landscape.landmarks.get("market_cross", null)   # the market's stalls answer the key too
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _gather_stone_keepouts:164")
	if mc is Vector3:
		_keep.append(Vector3((mc as Vector3).x, (mc as Vector3).z, ANCHOR_KEEP_M))
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _gather_stone_keepouts:166")
	if world.landscape.site_plan != null:      # and each stall itself: a reader needs the room before the stone's face
		for site: Dictionary in world.landscape.site_plan.sites:
			if String(site.get("type", "")) == "market_stall":
				var sp: Vector2 = site["pos"]
				_keep.append(Vector3(sp.x, sp.y, REHOST_KEEP_M))
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _gather_stone_keepouts:171")
	var anchors: Dictionary = world.anchors
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _gather_stone_keepouts:172")
	for ak: String in ["tavern_door", "smithy_yard", "dungeon_portal"]:
		if anchors.has(ak):
			var wp := world.world_pos(Vector3(anchors[ak]))
			_keep.append(Vector3(wp.x, wp.z, ANCHOR_KEEP_M))


## The props lane's fit, and also: the walkable ground (ValleyWorld.ground_y_at, the smooth grid the player stands
## on) agrees with the voxel ground within 0.1 m at the stone and before its face, so neither stone nor reader floats.
func _fit(spec: Dictionary, fp: Rect2, at: Vector2, yaw: float, use_l: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := super(spec, fp, at, yaw, use_l)
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _fit:182")
	if r.is_empty():
		return r
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _fit:184")
	var u := Basis(Vector3.UP, yaw) * use_l
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _fit:185")
	var y := float(r["y"])
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _fit:186")
	if absf(world.ground_y_at(at.x, at.y) - y) > LEVEL_M or absf(world.ground_y_at(at.x + u.x, at.y + u.z) - y) > LEVEL_M:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_waystone_stones.gd _fit:188")
	return r


## No caravans here (the base class parks raided carts and flies the escort pennant; the props lane's node does that).
func _process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	pass


## P1 perf (round six): and no per-frame call for the empty _process above.
func _ready() -> void:
	var zzt := Time.get_ticks_usec()
	set_process(false)
