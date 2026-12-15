class_name AiDirector
extends Node3D
## Owns the valley's living things outside combat: the schedule clock, Belorgard's residents, road traffic, wildlife
## and the one-caption bark gate. LivingValley mounts one and calls tick(dt) each frame; everything reads every player
## slot from world.players (no player singleton).
##
## Switches (session_config, all optional): ai_clock = "follow" (default: people keep the hour the sky shows) |
## "free" (the AI clock runs on its own at valley_clock.json's time scale); ai_residents / ai_traffic / ai_wildlife =
## false to leave a system out; ai_bark_labels = false to send every ambient line to the caption strip instead of
## over the speaker's head when the listener is within 6 m.

var clock: ValleyClock = null
var places: BelorgardPlaces = null
var nav: TownNav = null
var table: ResidentScheduleTable = null
var gate: AmbientBarkGate = null
var residents: ValleyResidents = null
var traffic: RoadTraffic = null
var wildlife: WildlifeHerds = null

var valley: Node = null
var world: Node3D = null
var combat: Node = null
var world_seed := 1
var visuals := true
var local_slot := 0
var script_ticks := 0
var _torn_down := false
var _in_combat_last := false


func setup(p_valley: Node, p_world: Node3D, opts: Dictionary = {}) -> void:
	valley = p_valley
	world = p_world
	world_seed = int(opts.get("world_seed", 1))
	visuals = bool(opts.get("visuals", true))
	local_slot = int(opts.get("local_slot", 0))
	combat = opts.get("combat", null) as Node
	name = "AiDirector"

	clock = ValleyClock.new()
	var clock_mode := String(opts.get("ai_clock", "follow"))
	if clock_mode == "free":
		clock.set_free_running()
	elif opts.has("fixed_minute"):
		clock.set_minute(float(opts["fixed_minute"]), int(opts.get("fixed_day", 0)))
	else:
		clock.bind_source(_read_sky_clock)

	gate = AmbientBarkGate.new(world_seed)
	gate.bind_strip(opts.get("caption_strip", null) as Object)
	gate.overhead_labels = visuals and bool(opts.get("ai_bark_labels", true))

	places = BelorgardPlaces.new()
	places.setup(world)
	nav = TownNav.new()
	var body: Variant = world.get(&"_arch_col_body") if world != null else null
	if body is Node and is_instance_valid(body):
		nav.build_from_body(body as Node)
	_add_furniture_obstacles()
	table = ResidentScheduleTable.new(world_seed, true)

	var culture := String(world.get(&"culture_id")) if world != null else "hearthfolk"
	var common := {
		"world_seed": world_seed, "visuals": visuals, "culture": culture,
		"npc_mat": world.get(&"_npc_mat") if world != null else null,
		"npc_glow": world.get(&"_npc_glow") if world != null else null,
	}
	if bool(opts.get("ai_residents", true)):
		residents = ValleyResidents.new()
		residents.name = "ValleyResidents"
		add_child(residents)
		residents.setup(world, clock, places, nav, table, gate, common)
	if bool(opts.get("ai_traffic", true)):
		traffic = RoadTraffic.new()
		traffic.name = "RoadTraffic"
		add_child(traffic)
		var t_opts := common.duplicate()
		t_opts["bandits_cleared"] = bool(opts.get("bandits_cleared", false))
		traffic.setup(world, clock, gate, t_opts)
	if bool(opts.get("ai_wildlife", true)):
		wildlife = WildlifeHerds.new()
		wildlife.name = "WildlifeHerds"
		add_child(wildlife)
		wildlife.setup(world, common)
	_sync_duelist()


func _add_furniture_obstacles() -> void:
	# People walk round the trestle tables, the well and the market cross.
	for zk: String in places.zones.keys():
		for t_v: Variant in ((places.zones[zk] as Dictionary).get("tables", []) as Array):
			var t := t_v as Dictionary
			var yaw := float(t["yaw"])
			var sz := t["size"] as Vector2
			nav.add_box(t["pos"] as Vector2, sz.x * 0.5, sz.y * 0.5, Vector2(cos(yaw), -sin(yaw)), Vector2(sin(yaw), cos(yaw)))
	if places.zones.has("well"):
		nav.add_circle(places.zone_origin("well"), 1.3)
	if places.zones.has("market"):
		nav.add_circle(places.zone_origin("market"), 1.2)


## The hour the sky shows. The valley's Chronicle clock does not advance during play at baseline (BASELINE.md), so
## the schedule follows the AtmosphereRig: its running clock (get_hour, World track) when present, otherwise the hour
## it last drew. People and sky can then never disagree.
func _read_sky_clock() -> Dictionary:
	if valley == null or not is_instance_valid(valley):
		return {}
	var hour := -1.0
	var minute := 0.0
	var day := 0
	var session: Variant = valley.get(&"session")
	var ws: Variant = (session as Object).get(&"weather_sim") if session is Object and is_instance_valid(session) else null
	if ws is Object and is_instance_valid(ws):
		hour = float((ws as Object).get(&"hour"))
		minute = float((ws as Object).get(&"minute"))
		day = int((ws as Object).get(&"day"))
	var rig: Variant = valley.get(&"atmosphere_rig")
	# The World track's running day clock (requests/world.md item 3), when the rig has it.
	if rig is Object and is_instance_valid(rig) and (rig as Object).has_method(&"get_hour"):
		var h := float((rig as Object).call(&"get_hour"))
		if (rig as Object).has_method(&"get_day"):
			day = int((rig as Object).call(&"get_day"))
		return {"minute": h * 60.0, "day": day}
	if rig is Object and is_instance_valid(rig) and (rig as Object).has_method(&"get_rig_telemetry"):
		var tel: Dictionary = (rig as Object).call(&"get_rig_telemetry") as Dictionary
		if tel.has("hour"):
			var sky := float(tel["hour"])
			if int(sky) != int(hour):
				hour = sky
				minute = 0.0
	if hour < 0.0:
		return {}
	return {"minute": hour * 60.0 + minute, "day": day}


func teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	if gate != null:
		gate.unbind()
	for n: Node in [residents, traffic, wildlife]:
		if n != null and is_instance_valid(n):
			n.call(&"teardown")
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	residents = null
	traffic = null
	wildlife = null
	places = null
	nav = null
	table = null
	gate = null
	clock = null
	valley = null
	world = null
	combat = null
	AiProps.clear_cache()


func _exit_tree() -> void:
	teardown()


func _players() -> Array:
	var out: Array = []
	if world != null and is_instance_valid(world):
		var ps: Variant = world.get(&"players")
		if ps is Array:
			for p_v: Variant in (ps as Array):
				if p_v is Node3D and is_instance_valid(p_v) and (p_v as Node3D).is_inside_tree():
					out.append(p_v)
	return out


func tick(dt: float, in_dungeon: bool = false) -> void:
	if _torn_down or clock == null:
		return
	script_ticks += 1
	clock.advance(dt)
	gate.tick(dt)
	if in_dungeon:
		return
	var actors := _players()
	var pts: Array = []
	var threats: Array = []
	var sitters: Array = []
	for a_v: Variant in actors:
		var a := a_v as Node3D
		pts.append(a.global_position)
		threats.append({"pos": a.global_position, "gait": WildlifeHerds.gait_of(a)})
		var sit_v: Variant = a.get(&"sitting")
		if sit_v is StringName and (sit_v as StringName) != &"":
			var slot_v: Variant = a.get(&"slot")
			sitters.append({"slot": int(slot_v) if (slot_v is int) else sitters.size(), "pos": a.global_position})
	# The red stags of the combat encounters read each slot's own gait from the target rows the valley hands the
	# encounter; this is the fallback for a caller that hands it none.
	if combat != null and is_instance_valid(combat) and not threats.is_empty() and &"player_gait" in combat:
		combat.set(&"player_gait", String((threats[0] as Dictionary)["gait"]))
	if residents != null:
		_sync_duelist()
		residents.set_player_sitters(sitters)
		residents.tick(dt, pts)
	if traffic != null:
		traffic.tick(dt, pts)
	if wildlife != null:
		var fighting := combat != null and is_instance_valid(combat) and combat.has_method(&"is_player_in_combat") \
			and bool(combat.call(&"is_player_in_combat"))
		if fighting and not _in_combat_last and not pts.is_empty():
			wildlife.notify_combat(pts[0] as Vector3)
		_in_combat_last = fighting
		wildlife.tick(dt, threats)
	# Ambient lines go to the caption strip of the local slot, heard from where that player stands.
	var listener := _listener()
	if not listener.is_empty():
		if residents != null:
			residents.tick_barks(dt, listener["pos"] as Vector3, listener["fwd"] as Vector3)
		if traffic != null:
			traffic.tick_barks(listener["pos"] as Vector3, listener["fwd"] as Vector3)


func _listener() -> Dictionary:
	for a_v: Variant in _players():
		var a := a_v as Node3D
		var slot: Variant = a.get(&"slot")
		if slot == null or int(slot) < 0 or int(slot) == local_slot:
			var fy: Variant = a.get(&"face_yaw")
			var yaw := float(fy) if (fy is float or fy is int) else a.rotation.y
			return {"pos": a.global_position, "fwd": Vector3(sin(yaw), 0.0, cos(yaw))}
	return {}


## Ser Aldric is one man: the combat duelist stands in the yard only while his schedule has him drilling there.
func _sync_duelist() -> void:
	if residents == null or combat == null or not is_instance_valid(combat):
		return
	if not combat.has_method(&"set_duelist_present"):
		return
	var on_post := residents.is_duelist_on_post()
	residents.duelist_proxy = bool(combat.call(&"set_duelist_present", on_post))


## Pins the AI clock (captures and tests). People are put where the schedule has them at once.
func set_hour(hour: float, day: int = -1) -> void:
	clock.set_minute(hour * 60.0, day)
	if residents != null:
		residents.tick(0.0, [])
	if traffic != null:
		traffic.tick(0.0, [])


## Shows or hides every AI-drawn character (for measuring their draw calls against the same frame without them).
func set_characters_visible(on: bool) -> void:
	for n: Node3D in [residents, traffic, wildlife]:
		if n != null and is_instance_valid(n):
			n.visible = on


func drawn_mesh_count() -> int:
	var n := 0
	if residents != null:
		n += residents.drawn_mesh_count()
	if traffic != null:
		n += traffic.drawn_mesh_count()
	if wildlife != null:
		n += wildlife.drawn_mesh_count()
	return n


func telemetry() -> Dictionary:
	return {
		"clock": clock.hhmm() if clock != null else "", "clock_mode": String(clock.mode) if clock != null else "",
		"day": clock.day() if clock != null else 0, "market_day": clock.is_market_day() if clock != null else false,
		"residents": residents.counts.duplicate() if residents != null else {},
		"traffic": traffic.counts.duplicate() if traffic != null else {},
		"wildlife": wildlife.counts.duplicate() if wildlife != null else {},
		"captions_shown": gate.shown if gate != null else 0, "captions_dropped": gate.dropped if gate != null else 0,
		"labels_shown": gate.labels_shown if gate != null else 0,
		"reseats": residents.reseats if residents != null else 0,
		"max_captions_visible": gate.max_seen_visible if gate != null else 0,
		"drawn_meshes": drawn_mesh_count(),
	}
