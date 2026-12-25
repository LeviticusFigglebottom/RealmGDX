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
var wild: WildMonsters = null          # the monsters' lairs of the open country (region on)
var yard: YardAnimals = null
var voices: CreatureVoices = null      # what the animals say
## The outlying settlements' people (region on only; null in Belorgard alone): world/settlement/settlement_crowd.gd.
var settlements: SettlementCrowd = null
## Their tame animals (region on only): world/settlement/settlement_animals.gd, through YardAnimals.
var settlement_animals: SettlementAnimals = null
## Travellers on the region's roads (region on only): world/roadside/roadside_traveller_view.gd (cloud L roadside).
var roadside_travellers: RoadsideTravellerView = null
## The people standing at the region's places of interest (region on only): world/pois/setpieces/poi_people_view.gd.
var poi_people: PoiPeopleView = null
## The region's visible fauna by biome near every viewer (region on only): world/fauna/region_fauna_view.gd (cloud L fauna).
var region_fauna: RegionFaunaView = null
## What the weather does to eyes, people and beasts here (cloud WE: scenes/valley/we/we_weather_life.gd).
var weather_life: WeWeatherLife = null
## Crowd rigs for residents and road people, described on a worker thread and built at most one a frame.
var rigs: CrowdRigFactory = null

var valley: Node = null
var world: Node3D = null
var combat: Node = null
var world_seed := 1
var visuals := true
var local_slot := 0
var script_ticks := 0
var _torn_down := false
var _nav_warm := false              # every pair of route corners has been asked (TownNav.warm)
const NAV_WARM_US := 400
var _in_combat_last := false
var _sound_bound := false
## Frame cost of tick() by part (route_perf.gd and the AI tests read it): per-part usec of the last tick, the worst
## tick seen since perf_reset(), and the slowest ticks with what each part did.
const PERF_NOTE_MS := 6.0
var last_parts := {}
var _perf := {}
## Bench mode (headless tests): time the parts on a clock that stops while this thread waits for a core (see
## thread_busy_usec), so a busy machine's preemption is not booked as AI cost. Off in play.
var perf_cpu_clock := false


func setup(p_valley: Node, p_world: Node3D, opts: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	setup_q4(p_valley, p_world, opts)
	ValleyLife.QE("ai_director.setup", _qt)


func setup_q4(p_valley: Node, p_world: Node3D, opts: Dictionary = {}) -> void:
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
	gate.clock = clock
	gate.bind_strip(opts.get("caption_strip", null) as Object)
	gate.overhead_labels = visuals and bool(opts.get("ai_bark_labels", true))

	places = BelorgardPlaces.new()
	places.setup(world)
	nav = TownNav.new()
	var body: Variant = world.get(&"_arch_col_body") if world != null else null
	if body is Node and is_instance_valid(body):
		nav.build_from_body(body as Node)
	_add_furniture_obstacles()
	WalkRound.town(nav)
	table = ResidentScheduleTable.new(world_seed, true)
	AwayTown.recast(table, valley)   # cloud Y: another town's posts are kept by its own people
	ValleyLivesLife.open_town(valley, table)      # cloud X lives: whoever has a post now, with their name and look
	var gen_names: Array = []
	for tp: Dictionary in table.people:
		gen_names.append(String(tp["name"]))
	gate.reserve_names(gen_names)
	# Lane M: residents away with the levy (RealmWatch.absent_keys, the same Dictionary) take the road out.
	var ses_rw: Variant = valley.get(&"session") if valley != null else null
	var rw: Variant = (ses_rw as Object).get(&"realm_watch") if ses_rw is Object and is_instance_valid(ses_rw) else null
	if rw is Object and rw != null:
		table.absent = (rw as Object).get(&"absent_keys")
	# The crisis the town feels (TownPressure reasons on Belorgard's PersonStore) moves people: town_acts.
	if ses_rw is Object and is_instance_valid(ses_rw):
		table.town_source = weakref(ses_rw)

	weather_life = WeWeatherLife.new()
	weather_life.bind(self)                  # before the people are placed: they stand as this weather has them

	var culture := String(world.get(&"culture_id")) if world != null else "hearthfolk"
	if visuals:
		rigs = CrowdRigFactory.new(bool(opts.get("threaded_rigs", true)), StringName(culture))
	var common := {
		"rigs": rigs,
		"world_seed": world_seed, "visuals": visuals, "culture": culture,
		"npc_mat": world.get(&"_npc_mat") if world != null else null,
		"npc_glow": world.get(&"_npc_glow") if world != null else null,
	}
	var reg: Variant = world.get(&"region") if world != null else null
	var des: Variant = (reg as Object).get(&"design") if reg is Object and is_instance_valid(reg) else null
	if des is RegionDesign and not (des as RegionDesign).settlement_recs.is_empty() and bool(opts.get("ai_settlements", true)):
		var s_opts := common.duplicate()
		var ses: Variant = valley.get(&"session") if valley != null else null
		var chron: Variant = (ses as Object).get(&"chronicle") if ses is Object and is_instance_valid(ses) else null
		s_opts["notables"] = (chron as Object).call(&"get_notables", 0) if chron is Object and (chron as Object).has_method(&"get_notables") else []
		settlements = SettlementCrowd.new()
		settlements.sky(weather_life.shelter, clock.minute_f() if clock != null else 720.0, true)   # cloud WE
		add_child(settlements)
		settlements.setup(world, clock, des as RegionDesign, s_opts)
	if des is RegionDesign and not (des as RegionDesign).settlement_recs.is_empty() \
			and bool(opts.get("ai_settlement_animals", opts.get("ai_yard", opts.get("ai_wildlife", true)))):
		var a_opts := common.duplicate()
		a_opts["crowd"] = settlements
		settlement_animals = SettlementAnimals.new()
		add_child(settlement_animals)
		settlement_animals.setup(world, clock, des as RegionDesign, a_opts)
	var rs_v: Variant = (reg as Object).get(&"roadside") if reg is Object and is_instance_valid(reg) else null
	if rs_v is RegionRoadside and bool(opts.get("ai_roadside", true)):
		roadside_travellers = RoadsideTravellerView.new()
		add_child(roadside_travellers)
		roadside_travellers.setup(world, clock, rs_v as RegionRoadside, common)
	if des is RegionDesign and bool(opts.get("ai_poi_people", true)):
		poi_people = PoiPeopleView.new()
		add_child(poi_people)
		poi_people.setup(world, des, common)
	var carpet: Variant = world.get(&"ground_carpet") if world != null else null
	if carpet is GroundCarpet:
		(carpet as GroundCarpet).weather_fn = _fauna_weather
	var nv: Variant = world.get(&"nature_voice") if world != null else null
	if nv is NatureVoice:
		(nv as NatureVoice).bank_fn = _sound_bank      # (the voice is the world's and may outlive the director: a named method)
		(nv as NatureVoice).carpet = carpet as GroundCarpet
	var rlook: Variant = (reg as Object).get(&"look") if reg is Object and is_instance_valid(reg) else null
	if des is RegionDesign and rlook is RegionBiomeLook and bool(opts.get("ai_region_fauna", true)):
		var rf := RegionFauna.new()
		rf.setup(des as RegionDesign, rlook as RegionBiomeLook, world_seed)
		region_fauna = RegionFaunaView.new()
		add_child(region_fauna)
		region_fauna.setup(rf, {"visuals": visuals, "ground_fn": Callable(world, &"ground_y_at"),
			"hour_fn": func() -> float: return clock.hour_f() if clock != null else 12.0, "weather_fn": _fauna_weather})
	if bool(opts.get("ai_residents", true)):
		residents = ValleyResidents.new()
		residents.name = "ValleyResidents"
		add_child(residents)
		residents.mood_of = _mood_of
		residents.setup(world, clock, places, nav, table, gate, common)
		residents.sky_line_fn = weather_life.sign_line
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
		if combat != null and combat.has_signal(&"projectile_landed"):
			combat.connect(&"projectile_landed", wildlife.notify_arrow_impact)
		if region_fauna != null:           # region on: the country's herds only where their biome has them
			wildlife.allow_fn = region_fauna.fauna.wildlife_allows
	if des is RegionDesign and wildlife != null and bool(opts.get("ai_monsters", true)):
		var m_opts := common.duplicate()
		var m_ses: Variant = valley.get(&"session") if valley != null else null
		var gs: Variant = (m_ses as Object).get(&"game_session") if m_ses is Object and is_instance_valid(m_ses) else null
		var ov: Variant = (gs as Object).get(&"config_overrides") if gs is Object and is_instance_valid(gs) else null
		m_opts["knobs"] = ov if ov is Dictionary else {}
		m_opts["towns"] = wildlife.towns
		wild = WildMonsters.new()
		wild.name = "WildMonsters"
		add_child(wild)
		wild.setup(world, m_opts)
		world.set(&"wild_monsters", wild)
	if bool(opts.get("ai_yard", opts.get("ai_wildlife", true))):
		yard = YardAnimals.new()
		yard.name = "YardAnimals"
		add_child(yard)
		yard.setup(world, clock, nav, common)
	voices = CreatureVoices.new(world_seed)
	voices.play = _animal_sound
	voices.caption_free = func() -> bool: return gate != null and gate.visible_count() == 0
	voices.fighters = _barrow_fighters
	_sync_duelist()
	_bind_sound_clock(true)


## The weather the region fauna shows in: the live sim's state and wind (one sim per world today).
func _fauna_weather() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _fauna_weather_q4()
	ValleyLife.QE("ai_director._fauna_weather", _qt)
	return _qr


func _fauna_weather_q4() -> Dictionary:
	var ses: Variant = valley.get(&"session") if valley != null and is_instance_valid(valley) else null
	var ws: Variant = (ses as Object).get(&"weather_sim") if ses is Object and is_instance_valid(ses) else null
	if not (ws is Object and is_instance_valid(ws)):
		return {}
	var az := deg_to_rad(float((ws as Object).get(&"wind_azimuth_deg")))
	return {"foul_ahead": weather_life != null and weather_life.foul_ahead, "state": WeatherActs.state(ws), "wind": Vector2(-sin(az), cos(az)), "season": int((ws as Object).get(&"season_index")),
		"season_t": float(posmod(int((ws as Object).get(&"day")), maxi(1, int((ws as Object).get(&"season_days"))))) / float(maxi(1, int((ws as Object).get(&"season_days")))) if bool((ws as Object).get(&"knob_seasons")) else 0.5}


## The barrow's beasts (the valley world's DungeonBestiary, when it has one), for their fight calls.
func _barrow_fighters() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _barrow_fighters_q4()
	ValleyLife.QE("ai_director._barrow_fighters", _qt)
	return _qr


func _barrow_fighters_q4() -> Array:
	var wm: Variant = wild if wild != null else world.get(&"wild_monsters") if world != null and is_instance_valid(world) else null
	if wm != null and is_instance_valid(wm) and not (wm as WildMonsters).all().is_empty():
		var rows: Array = []
		for w: Variant in (wm as WildMonsters).all():
			rows.append_array((w as WildBestiary).get_lock_on_candidates())
		return rows
	var b: Variant = world.get(&"dungeon_bestiary") if world != null and is_instance_valid(world) else null
	if b != null and is_instance_valid(b) and b is DungeonBestiary:
		return (b as DungeonBestiary).get_lock_on_candidates()
	return []


## The soundscape's diurnal layers and their captions ("[Crickets chirp...]") follow this clock, which follows the
## sky, instead of the weather sim's snapshot hour (round three, item 5).
func _bind_sound_clock(on: bool) -> void:
	var _qt := ValleyLife.QB()
	_bind_sound_clock_q4(on)
	ValleyLife.QE("ai_director._bind_sound_clock", _qt)


func _bind_sound_clock_q4(on: bool) -> void:
	var ac := _acoustics()
	if ac == null:
		return
	if on:
		ac.set(&"hour_source", _sound_hour)
		_sound_bound = true
	elif (ac.get(&"hour_source") as Callable) == Callable(_sound_hour):
		ac.set(&"hour_source", Callable())


func _acoustics() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _acoustics_q4()
	ValleyLife.QE("ai_director._acoustics", _qt)
	return _qr


func _acoustics_q4() -> Object:
	if valley == null or not is_instance_valid(valley):
		return null
	var hud: Variant = valley.get(&"hud_orchestrator")
	if not (hud is Object and is_instance_valid(hud)):
		return null
	var ac: Variant = (hud as Object).get(&"acoustics_director")
	return ac as Object if ac is Object and is_instance_valid(ac) and &"hour_source" in (ac as Object) else null


func _sound_hour() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _sound_hour_q4()
	ValleyLife.QE("ai_director._sound_hour", _qt)
	return _qr


func _sound_hour_q4() -> float:
	return clock.hour_f() if clock != null else -1.0


func _add_furniture_obstacles() -> void:
	var _qt := ValleyLife.QB()
	_add_furniture_obstacles_q4()
	ValleyLife.QE("ai_director._add_furniture_obstacles", _qt)


func _add_furniture_obstacles_q4() -> void:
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _read_sky_clock_q4()
	ValleyLife.QE("ai_director._read_sky_clock", _qt)
	return _qr


func _read_sky_clock_q4() -> Dictionary:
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
		# The day is the Chronicle's, as the town's shops keep it (TownLife.today). The rig counts only midnights that pass
		# while its clock runs, so whoever slept the nights through never saw a market day.
		var ch: Variant = (session as Object).get(&"chronicle") if session is Object and is_instance_valid(session) else null
		if ch is Object and is_instance_valid(ch):
			day = ValleyOrientation.visible_minute(valley) / 1440
		var len_v: Variant = (rig as Object).get(&"day_length_min")      # real minutes a day: the pace walks are timed at
		return {"minute": h * 60.0, "day": day, "rate": 1440.0 / maxf(float(len_v), 0.01) if len_v != null else 0.0}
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


func _mood_of(key: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _mood_of_q4(key)
	ValleyLife.QE("ai_director._mood_of", _qt)
	return _qr


func _mood_of_q4(key: String) -> int:
	var ses: Variant = valley.get(&"session") if valley != null and is_instance_valid(valley) else null
	var deeds: Variant = (ses as Object).get(&"deeds") if ses is Object and is_instance_valid(ses) else null
	var store: Variant = (deeds as Object).get(&"store") if deeds is Object and is_instance_valid(deeds) else null
	if not (store is PersonStore):
		return 0
	var id := (store as PersonStore).person_by_key(StringName(key))
	return int(((store as PersonStore).persons.get(id, {}) as Dictionary).get("mood", 0)) if id != 0 else 0


func teardown() -> void:
	var _qt := ValleyLife.QB()
	teardown_q4()
	ValleyLife.QE("ai_director.teardown", _qt)


func teardown_q4() -> void:
	if _torn_down:
		return
	_torn_down = true
	_bind_sound_clock(false)
	if gate != null:
		gate.unbind()
	if wildlife != null and combat != null and is_instance_valid(combat) and combat.is_connected(&"projectile_landed", wildlife.notify_arrow_impact):
		combat.disconnect(&"projectile_landed", wildlife.notify_arrow_impact)
	if rigs != null:
		rigs.close()
	if world != null and is_instance_valid(world) and wild != null:
		world.set(&"wild_monsters", null)
	for n: Node in [wild, residents, traffic, wildlife, yard, settlement_animals, settlements, roadside_travellers, poi_people, region_fauna]:
		if n != null and is_instance_valid(n):
			n.call(&"teardown")
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	weather_life = null
	residents = null
	roadside_travellers = null
	poi_people = null
	region_fauna = null
	traffic = null
	wild = null
	wildlife = null
	yard = null
	voices = null
	settlement_animals = null
	settlements = null
	places = null
	nav = null
	table = null
	gate = null
	rigs = null
	clock = null
	valley = null
	world = null
	combat = null
	AiProps.clear_cache()


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q4()
	ValleyLife.QE("ai_director._exit_tree", _qt)


func _exit_tree_q4() -> void:
	teardown()


func _players() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _players_q4()
	ValleyLife.QE("ai_director._players", _qt)
	return _qr


func _players_q4() -> Array:
	var out: Array = []
	if world != null and is_instance_valid(world):
		var ps: Variant = world.get(&"players")
		if ps is Array:
			for p_v: Variant in (ps as Array):
				if p_v is Node3D and is_instance_valid(p_v) and (p_v as Node3D).is_inside_tree():
					out.append(p_v)
	return out


func _sound_bank() -> SoundBank:
	var _qt := ValleyLife.QB()
	var _qr: SoundBank = _sound_bank_q4()
	ValleyLife.QE("ai_director._sound_bank", _qt)
	return _qr


func _sound_bank_q4() -> SoundBank:
	return valley.get(&"sound_bank") as SoundBank if is_instance_valid(valley) else null


func tick(dt: float, in_dungeon: bool = false) -> void:
	var _qt := ValleyLife.QB()
	tick_q4(dt, in_dungeon)
	ValleyLife.QE("ai_director.tick", _qt)


func tick_q4(dt: float, in_dungeon: bool = false) -> void:
	if _torn_down or clock == null:
		return
	if _perf.is_empty():
		perf_reset()
	var t0 := _now_us()
	var tp := t0
	var parts := {}
	script_ticks += 1
	if not _sound_bound and script_ticks % 30 == 1:
		_bind_sound_clock(true)        # the HUD builds its soundscape lazily
	if rigs != null:
		rigs.begin_frame()
	clock.advance(dt)
	gate.tick(dt)
	if nav != null and WalkRound.sync(nav):
		_nav_warm = false
	if nav != null and not _nav_warm:
		_nav_warm = not nav.warm(NAV_WARM_US)
	if in_dungeon:
		return
	if weather_life != null:
		weather_life.tick(dt)
	var actors := _players()
	var pts: Array = []
	var threats: Array = []
	var sitters: Array = []
	for a_v: Variant in actors:
		var a := a_v as Node3D
		pts.append(a.global_position)
		threats.append({"pos": a.global_position, "gait": WildlifeHerds.gait_of(a), "scent": weather_life.scent() if weather_life != null else 1.0})
		var sit_v: Variant = a.get(&"sitting")
		if sit_v is StringName and (sit_v as StringName) != &"":
			var slot_v: Variant = a.get(&"slot")
			sitters.append({"slot": int(slot_v) if (slot_v is int) else sitters.size(), "pos": a.global_position})
	# The red stags of the combat encounters read each slot's own gait from the target rows the valley hands the
	# encounter; this is the fallback for a caller that hands it none.
	if combat != null and is_instance_valid(combat) and not threats.is_empty() and &"player_gait" in combat:
		combat.set(&"player_gait", String((threats[0] as Dictionary)["gait"]))
	var tr := tp                       # "residents" is the sum of the four below it
	if residents != null:
		_sync_duelist()
		residents.set_player_sitters(sitters)
		residents.tick(dt, pts)
	tr = _part(parts, "residents.valley", tr)
	if settlements != null:
		settlements.tick(dt, pts)
	tr = _part(parts, "residents.settlements", tr)
	if roadside_travellers != null:
		roadside_travellers.tick(dt, pts)
	tr = _part(parts, "residents.roadside", tr)
	if poi_people != null:
		poi_people.tick(dt, pts)
	_part(parts, "residents.places", tr)
	tp = _part(parts, "residents", tp)
	if traffic != null:
		traffic.tick(dt, pts)
	tp = _part(parts, "traffic", tp)
	if wildlife != null:
		var fighting := combat != null and is_instance_valid(combat) and combat.has_method(&"is_player_in_combat") \
			and bool(combat.call(&"is_player_in_combat"))
		if fighting and not _in_combat_last and not pts.is_empty():
			wildlife.notify_combat(pts[0] as Vector3)
			for h: Node in get_tree().get_nodes_in_group(&"horses"):
				var hv := h.get_node_or_null(^"Voice") as HorseVoice
				if hv != null and (h as Node3D).global_position.distance_to(pts[0] as Vector3) < 25.0:
					hv.alarm()
		_in_combat_last = fighting
		wildlife.set_carts(traffic.vehicle_points() if traffic != null else [])
		wildlife.hour = clock.hour_f() if clock != null else 12.0     # shy animals keep to a settlement's edge only at dawn and dusk
		wildlife.tick(dt, threats)
	if wild != null:
		wild.hour = clock.hour_f() if clock != null else 12.0
		wild.tick(dt, pts)
	if yard != null:
		yard.tick(dt, threats)
	if settlement_animals != null:
		settlement_animals.tick(dt, threats)
	if region_fauna != null:
		region_fauna.tick(dt, threats)
	tp = _part(parts, "wildlife", tp)
	if voices != null:
		for i in actors.size():
			var sl: Variant = (actors[i] as Node3D).get(&"slot")
			if sl == null or int(sl) < 0 or int(sl) == local_slot:      # heard from where this screen's player stands
				voices.tick(dt, pts[i] as Vector3, String((threats[i] as Dictionary)["gait"]), yard != null and yard._is_night(), _yards(), wildlife, traffic, combat)
				break
	tp = _part(parts, "voices", tp)
	# Ambient lines go to the caption strip of the local slot, heard from where that player stands.
	var listener := _listener()
	if not listener.is_empty():
		if residents != null:
			residents.tick_barks(dt, listener["pos"] as Vector3, listener["fwd"] as Vector3)
		if traffic != null:
			traffic.tick_barks(listener["pos"] as Vector3, listener["fwd"] as Vector3)
	tp = _part(parts, "barks", tp)
	_perf_record(parts, tp - t0)


## Every yard of tame animals that is awake: Belorgard's, and those of the settlements near enough to have theirs.
func _yards() -> Array[YardAnimals]:
	var _qt := ValleyLife.QB()
	var _qr: Array[YardAnimals] = _yards_q4()
	ValleyLife.QE("ai_director._yards", _qt)
	return _qr


func _yards_q4() -> Array[YardAnimals]:
	var out: Array[YardAnimals] = []
	if yard != null:
		out.append(yard)
	if settlement_animals != null:
		out.append_array(settlement_animals.yards())
	return out


func _animal_sound(cue: StringName, p: Vector3, db: float, reach: float, pitch: float, caption: String) -> void:
	var _qt := ValleyLife.QB()
	_animal_sound_q4(cue, p, db, reach, pitch, caption)
	ValleyLife.QE("ai_director._animal_sound", _qt)


func _animal_sound_q4(cue: StringName, p: Vector3, db: float, reach: float, pitch: float, caption: String) -> void:
	var br: Variant = valley.get(&"audio_bridge") if valley != null and is_instance_valid(valley) else null
	if br is WorldAudioBridge and is_instance_valid(br):
		(br as WorldAudioBridge).on_animal_sound(cue, p, local_slot, db, reach, pitch, caption)


func _part(parts: Dictionary, k: String, since: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _part_q4(parts, k, since)
	ValleyLife.QE("ai_director._part", _qt)
	return _qr


func _part_q4(parts: Dictionary, k: String, since: int) -> int:
	var now := _now_us()
	parts[k] = now - since
	return now


func _now_us() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _now_us_q4()
	ValleyLife.QE("ai_director._now_us", _qt)
	return _qr


func _now_us_q4() -> int:
	if perf_cpu_clock:
		var c := thread_busy_usec()
		if c >= 0:
			return c
	return Time.get_ticks_usec()


## A usec clock for this thread that does not run while the thread is runnable but off its core: wall time minus
## the run-queue wait the kernel has booked for it (Linux /proc/thread-self/schedstat, field 2, which is brought up
## to date each time the thread gets a core back). -1 where the system does not give it. The on-CPU field 1 is not
## used: for a running thread it only moves on the scheduler tick (4 ms steps).
static func thread_busy_usec() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = thread_busy_usec_q4()
	ValleyLife.QE("ai_director.thread_busy_usec", _qt)
	return _qr


static func thread_busy_usec_q4() -> int:
	var f := FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if f == null:
		return -1
	var line := f.get_line()
	if line.get_slice_count(" ") < 2:
		return -1
	return Time.get_ticks_usec() - int(line.get_slice(" ", 1)) / 1000


## Forget the worst frames so far (route_perf.gd calls it at the start of each path).
func perf_reset() -> void:
	var _qt := ValleyLife.QB()
	perf_reset_q4()
	ValleyLife.QE("ai_director.perf_reset", _qt)


func perf_reset_q4() -> void:
	_perf = {"ticks": 0, "max_ms": 0.0, "max_at": 0, "max_parts": {}, "max_note": "", "over_8ms": 0, "over_16ms": 0, "over_33ms": 0, "slow": []}


## {ticks, max_ms, max_parts {part: ms}, over_8ms, over_16ms, over_33ms, slow: ["<ms> at tick <n>: part ms ..."]}.
func perf_summary() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = perf_summary_q4()
	ValleyLife.QE("ai_director.perf_summary", _qt)
	return _qr


func perf_summary_q4() -> Dictionary:
	return _perf.duplicate(true)


func _perf_record(parts: Dictionary, total_us: int) -> void:
	var _qt := ValleyLife.QB()
	_perf_record_q4(parts, total_us)
	ValleyLife.QE("ai_director._perf_record", _qt)


func _perf_record_q4(parts: Dictionary, total_us: int) -> void:
	last_parts = parts
	var ms := float(total_us) / 1000.0
	_perf["ticks"] = int(_perf["ticks"]) + 1
	if ms > 8.0:
		_perf["over_8ms"] = int(_perf["over_8ms"]) + 1
	if ms > 16.0:
		_perf["over_16ms"] = int(_perf["over_16ms"]) + 1
	if ms > 33.0:
		_perf["over_33ms"] = int(_perf["over_33ms"]) + 1
	if ms > float(_perf["max_ms"]):
		_perf["max_ms"] = snappedf(ms, 0.01)
		_perf["max_at"] = int(_perf["ticks"])
		var mp := {}
		for k: String in parts.keys():
			mp[k] = snappedf(float(parts[k]) / 1000.0, 0.01)
		_perf["max_parts"] = mp
		_perf["max_note"] = "residents{%s} traffic{%s}" % [residents.frame_note() if residents != null else "",
			traffic.frame_note() if traffic != null else ""]
	if ms >= PERF_NOTE_MS and (_perf["slow"] as Array).size() < 24:
		var bits: Array[String] = []
		for k: String in parts.keys():
			bits.append("%s %.1f" % [k, float(parts[k]) / 1000.0])
		var what := ""
		if residents != null:
			what += " residents{%s}" % residents.frame_note()
		if traffic != null:
			what += " traffic{%s}" % traffic.frame_note()
		(_perf["slow"] as Array).append("%.1f ms at tick %d: %s;%s" % [ms, int(_perf["ticks"]), ", ".join(bits), what])


func _listener() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _listener_q4()
	ValleyLife.QE("ai_director._listener", _qt)
	return _qr


func _listener_q4() -> Dictionary:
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
	var _qt := ValleyLife.QB()
	_sync_duelist_q4()
	ValleyLife.QE("ai_director._sync_duelist", _qt)


func _sync_duelist_q4() -> void:
	if residents == null or combat == null or not is_instance_valid(combat):
		return
	if not combat.has_method(&"set_duelist_present"):
		return
	var on_post := residents.is_duelist_on_post() and not AwayTown.is_away(valley)   # cloud Y: he drills the home town's yard only
	residents.duelist_proxy = bool(combat.call(&"set_duelist_present", on_post))


## Pins the AI clock (captures and tests). People are put where the schedule has them at once.
func set_hour(hour: float, day: int = -1) -> void:
	var _qt := ValleyLife.QB()
	set_hour_q4(hour, day)
	ValleyLife.QE("ai_director.set_hour", _qt)


func set_hour_q4(hour: float, day: int = -1) -> void:
	clock.set_minute(hour * 60.0, day)
	if residents != null:
		residents.tick(0.0, [])
	if traffic != null:
		traffic.tick(0.0, [])


## Shows or hides every AI-drawn character (for measuring their draw calls against the same frame without them).
func set_characters_visible(on: bool) -> void:
	var _qt := ValleyLife.QB()
	set_characters_visible_q4(on)
	ValleyLife.QE("ai_director.set_characters_visible", _qt)


func set_characters_visible_q4(on: bool) -> void:
	for n: Node3D in [wild, residents, traffic, wildlife, yard, settlements, settlement_animals, region_fauna]:
		if n != null and is_instance_valid(n):
			n.visible = on


func drawn_mesh_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = drawn_mesh_count_q4()
	ValleyLife.QE("ai_director.drawn_mesh_count", _qt)
	return _qr


func drawn_mesh_count_q4() -> int:
	var n := 0
	if residents != null:
		n += residents.drawn_mesh_count()
	if traffic != null:
		n += traffic.drawn_mesh_count()
	if wildlife != null:
		n += wildlife.drawn_mesh_count()
	if yard != null:
		n += yard.drawn_mesh_count()
	if settlements != null:
		n += settlements.drawn_mesh_count()
	if settlement_animals != null:
		n += settlement_animals.drawn_mesh_count()
	if roadside_travellers != null:
		n += roadside_travellers.drawn_mesh_count()
	if region_fauna != null:
		n += region_fauna.drawn_mesh_count()
	return n


func telemetry() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = telemetry_q4()
	ValleyLife.QE("ai_director.telemetry", _qt)
	return _qr


func telemetry_q4() -> Dictionary:
	return {
		"clock": clock.hhmm() if clock != null else "", "clock_mode": String(clock.mode) if clock != null else "",
		"day": clock.day() if clock != null else 0, "market_day": clock.is_market_day() if clock != null else false,
		"residents": residents.counts.duplicate() if residents != null else {},
		"traffic": traffic.counts.duplicate() if traffic != null else {},
		"wildlife": wildlife.counts.duplicate() if wildlife != null else {},
		"yard": yard.counts.duplicate() if yard != null else {},
		"captions_shown": gate.shown if gate != null else 0, "captions_dropped": gate.dropped if gate != null else 0,
		"labels_shown": gate.labels_shown if gate != null else 0,
		"reseats": residents.reseats if residents != null else 0,
		"max_captions_visible": gate.max_seen_visible if gate != null else 0,
		"drawn_meshes": drawn_mesh_count(),
	}
