extends SceneTree
## Cloud WE, roads (docs/cloud/we/roads.md), from New Journey with the country on, by the player's keys: W held, E at the
## wayfarers' waystone, the card's buttons, F5 and F9. The weather is the live sim's, run on by the valley's own clock.
##   WR1  after two days of rain the same stretch of open ground takes W longer than it did dry, by the ground's own share
##   WR2  one word says why the first time, and it is not said again on the next step
##   WR3  the step sounds in the mud, and on laid stone it does not
##   WR4  a horse under him goes slower too, and the carts of the road slower than those who walk
##   WR5  the Chronicle was told: mud, and what it costs a loaded cart
##   WR6  the waystone's card says the longer hours and the reason before he sets out
##   WR7  after weeks of snow the pass is shut: the card says so and what he can do; the map says the same; nobody gets
##        there by the shut road
##   WR8  the guide takes him over: paid once, the hours the card named (more only when the way was lost, and then he is
##        cold and is told so)
##   WR9  a save and a load keep the ground, the shut pass, and what the Chronicle knows
##   WR10 what the caravans' news calls the weather is what lay there
## Planted faults are marked (fault) beside the check that has to catch them.
##   REALM_REGION is set here. godot --headless --path game --script res://tests/we/test_we_roads_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")
const WALK_TICKS := 150
const SEED := 15                 # Belorgard lies among high ground here: its passes can shut

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "we_roads", "old_empire", SEED)
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("WR0", false, "New Journey boots", String(j.get("error", "")))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		await _frames(20)
		await _story()
	await LJ.finish(self, j)
	print("WE ROADS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## An open flat stretch of `surface` near the town: {at, to}, or {}.
func _stretch(surfaces: Array, long := 9.0) -> Dictionary:
	var c := v.player_actor.global_position
	for r in range(6, 90, 3):
		for k in 24:
			var a := TAU * float(k) / 24.0
			var p := Vector3(c.x + sin(a) * r, 0.0, c.z + cos(a) * r)
			for d: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
				if _open(p, d, long, surfaces):
					return {"at": p, "to": p + d * long}
	return {}


func _open(p: Vector3, d: Vector3, long: float, surfaces: Array) -> bool:
	var y0 := v.world.ground_y_at(p.x, p.z)
	var space := v.get_world_3d().direct_space_state
	for i in range(0, int(long * 2.0) + 1):
		var q := p + d * (float(i) * 0.5)
		q.y = v.world.ground_y_at(q.x, q.z)
		if absf(q.y - y0) > 0.35 or not (ValleyGround.surface_at(v.world, q + Vector3(0.0, 0.05, 0.0)) in surfaces) or is_finite(v.world.query_water_y(q)):
			return false
		var ray := PhysicsRayQueryParameters3D.create(q + Vector3(0.0, 12.0, 0.0), q + Vector3(0.0, 0.3, 0.0), 1)
		if not space.intersect_ray(ray).is_empty():
			return false
	var from := p + Vector3(0.0, y0 + 0.8, 0.0)
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * long, 1)).is_empty()


## W held on the stretch for WALK_TICKS: the metres he made in the last two thirds of it.
func _walk(s: Dictionary) -> float:
	LJ.stand(v, s["at"], s["to"])
	var d := (s["to"] as Vector3) - (s["at"] as Vector3)
	v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
	for _i in 20:
		await physics_frame
	ValleyWeRoads.of(v).tick()
	Input.action_press(&"move_forward")
	var from := Vector3.ZERO
	for i in WALK_TICKS:
		if i == WALK_TICKS / 3:
			from = v.player_actor.global_position
		await physics_frame
	var to := v.player_actor.global_position
	Input.action_release(&"move_forward")
	for _i in 10:
		await physics_frame
	return Vector2(to.x - from.x, to.z - from.z).length()


## The clock runs on by `hours` under a sky held at `state`.
func _weather_for(state: String, hours: int) -> void:
	v.session.set_weather_mode(state)
	for _i in ceili(float(hours) / 12.0):
		ValleyOrientation.pass_minutes(v, 720)
		await _frames(2)
	v.session.sync_weather_to_world("", -1, true)
	await _frames(20)


func _open_waystone() -> void:
	var rt := ValleyRoadTravel.find(v)
	rt.close_card()
	_shut_card()
	await _frames(4)
	var rec: Dictionary = ValleyWaystoneStones.find(v).placed["waystone_wayfarer"]
	await LJ.walk_to(self, v, rec["use"], 0.0)
	LJ.face(v, rec["pos"])
	await _frames(3)
	await LJ.press(self, v, &"interact")
	await _frames(3)


func _story() -> void:
	var s := v.session
	var we := ValleyWeRoads.of(v)
	var rt := ValleyRoadTravel.of(v)
	await _weather_for("clear", 72)
	s.weather_sim.ground_soak_bps = 0
	var soil := _stretch([int(VoxelPalette.Surface.SOIL), int(VoxelPalette.Surface.GRASS)])
	_gate("WR0", not soil.is_empty() and WeatherActs.pace(s) == 1.0, "a stretch of open ground, dry", str(soil))
	if soil.is_empty():
		return
	var dry := await _walk(soil)
	we.last_word = ""
	var mounts := ValleyMounts.of(v)
	mounts.grant_horse(0)
	var horse := mounts.body(0)
	var dry_plan := s.plan_settlement_travel(0, int(rt.destinations(0)[0]["settlement_id"]))
	await _weather_for("rain", 48)
	var share := WeatherActs.pace(s, WeatherActs.FOOT)
	var wet := await _walk(soil)
	_gate("WR1", share < 0.96 and dry > 3.0 and absf(wet / dry - share) < 0.04, "the mud slows him by the ground's share", "dry %.2f m, wet %.2f m, share %.3f" % [dry, wet, share])
	we.set_process(false)
	v.player_actor.ground_pace = 1.0
	var saved := we._accum
	we.host = null
	var unfelt := await _walk_plain(soil)
	we.host = v
	we._accum = saved
	we.set_process(true)
	_gate("WR1", not absf(unfelt / dry - share) < 0.04, "(fault) feet the mud does not hold are caught", "%.2f m" % unfelt)
	var word := we.last_word
	_gate("WR2", word == ValleyRoadTravel.word("ground_mud_foot") and word.contains("mud") and not word.begins_with("ground_"), "he is told why", word)
	we.last_word = ""
	await _walk(soil)
	_gate("WR2", we.last_word == "", "and not at every step")
	var stone := _stretch([int(VoxelPalette.Surface.STONE)], 1.0)
	var here := v._resolve_valley_surface(v.player_actor, LJ.ground(v, soil["at"]))
	var is_soil := ValleyGround.surface_at(v.world, LJ.ground(v, soil["at"])) == int(VoxelPalette.Surface.SOIL)
	_gate("WR3", (not is_soil or here == int(VoxelPalette.Surface.MUD)) and not stone.is_empty()
		and v._resolve_valley_surface(v.player_actor, LJ.ground(v, stone["at"])) == int(VoxelPalette.Surface.STONE),
		"the step is heard in the mud, and rings on stone", "soil %s -> %d" % [str(is_soil), here])
	horse.place(LJ.ground(v, soil["at"]), 0.0)
	we.tick()
	var tr: RoadTraffic = v.ai_director.traffic if v.ai_director != null else null
	_gate("WR4", horse.ground_pace < share and tr != null and tr.pace_cart < tr.pace_foot and tr.pace_foot < 1.0, "a horse labours more than a man, a cart most of all",
		"horse %.2f, foot %.2f, cart %.2f" % [horse.ground_pace, share, tr.pace_cart if tr != null else -1.0])
	var rw: Dictionary = s.chronicle.call(&"get_road_weather")      # signal_fit: ok the native Chronicle
	_gate("WR5", bool(rw["known"]) and String(rw["why"]) == "mud" and float(rw["haul_loss"]) > 0.05, "the Chronicle knows the mud", str(rw))
	await _open_waystone()
	var ds := rt.destinations(0)
	var plan: Dictionary = ds[0]["plan"]
	var hint := _hint(rt, "trip_%d" % int(ds[0]["idx"]))
	_gate("WR6", float(plan["travel_hours"]) > float(dry_plan["travel_hours"]) and hint.contains("deep in mud") and hint.contains(str(snappedf(float(plan["dry_hours"]), 0.5))),
		"the card says the longer hours and why", "%s h dry, %s h now: %s" % [dry_plan["travel_hours"], plan["travel_hours"], hint])
	rt.close_card()
	# ---- the winter
	(s.weather_sim as WeatherClimateSim).apply_knobs({"time.start_season": "winter"})
	var heard: Array = []
	ValleyEconomyBinding.of(v).news.day_news.connect(func(sum: Dictionary) -> void: heard.append_array(sum["road"] as Array))
	await _weather_for("snow", 24 * 16)
	var named: Array[String] = []
	var dice := 0
	for e: Dictionary in heard:
		if int(e["hazard"]) >= ValleyEconomyNews.HAZARD_MUD:
			named.append(String(e["text"]))
		elif int(e["hazard"]) == ValleyEconomyNews.HAZARD_WEATHER:
			dice += 1
	_gate("WR10", not named.is_empty() and dice <= named.size() / 4 and named[-1].contains("snow"), "the carters' news is of the mud and then the snow that lay there",
		"%d told, %d far off by the season: %s" % [named.size(), dice, named[-1] if not named.is_empty() else str(heard.size())])
	_gate("WR7", WeatherActs.pass_state(s) == &"shut", "two weeks of snow shut the pass", "pass %d snow %d" % [s.weather_sim.ground_pass_bps, s.weather_sim.ground_snow_bps])
	var behind := {}
	for d: Dictionary in rt.destinations(0):
		if String((d["plan"] as Dictionary).get("pass", "")) == "shut":
			behind = d
	if behind.is_empty():
		_gate("WR7", false, "a town behind the pass", str(rt.destinations(0).map(func(d: Dictionary) -> String: return "%s %s" % [d["name"], (d["plan"] as Dictionary).get("pass")])))
		return
	var idx := int(behind["idx"])
	var sid := int(behind["settlement_id"])
	await _open_waystone()
	var card := rt.waystone_card(0)
	var shut_row := {}
	var guide_row := {}
	for c: Dictionary in card["choices"]:
		if String(c["id"]) == "trip_%d" % idx:
			shut_row = c
		elif String(c["id"]) == "trip_%d_guide" % idx:
			guide_row = c
	_gate("WR7", not shut_row.is_empty() and not bool(shut_row["enabled"]) and String(shut_row["hint"]).contains("Wait for the thaw") and not guide_row.is_empty()
		and LJ.card_ids(v).has("trip_%d" % idx), "the card: shut, why, and what to do", "%s | %s" % [str(shut_row.get("hint")), str(guide_row.get("text"))])
	_gate("WR7", rt.way_said(0, sid)["shut"] == shut_row.get("hint"), "the map says the same")
	var stood := v._hamlet_idx
	var r := rt.travel(0, idx, "road")
	_gate("WR7", not bool(r["ok"]) and v._hamlet_idx == stood and String(r["error"]).contains("pass"), "the shut road takes nobody there", str(r.get("error")))
	s.weather_sim.knob_consequences = 0.0
	_gate("WR7", bool(s.plan_settlement_travel(0, sid).get("ok", false)), "(fault) with the weather made harmless the way is open: the check above would fail")
	s.weather_sim.knob_consequences = 1.0
	# ---- the save, on the shut side
	we.tick()
	var told: Dictionary = s.chronicle.call(&"get_road_weather")      # signal_fit: ok the native Chronicle
	var g0 := [s.weather_sim.ground_pass_bps, s.weather_sim.ground_snow_bps]
	rt.close_card()
	_shut_card()
	await _frames(4)
	await LJ.press(self, v, &"quick_save")
	await _frames(60)
	var kept := FileAccess.get_file_as_bytes(v.quick_save_path())
	_gate("WR9", _holds(kept, "RWTH") and _holds(kept, "PRTY"), "the journey is saved, the weather on the roads in it", "%d bytes" % kept.size())
	_gate("WR9", not _holds(kept.slice(0, 64), "RWTH"), "(fault) a save without the record is caught")
	s.weather_sim.ground_pass_bps = 0
	var ch_was := s.chronicle.get_instance_id()
	await LJ.press(self, v, &"quick_load")
	await _loaded(ch_was)
	s = v.session
	we = ValleyWeRoads.of(v)
	rt = ValleyRoadTravel.of(v)
	we.tick()
	var told2: Dictionary = s.chronicle.call(&"get_road_weather")      # signal_fit: ok the native Chronicle
	_gate("WR9", absi(s.weather_sim.ground_pass_bps - int(g0[0])) < 200 and WeatherActs.pass_state(s) == &"shut" and int(told2["pass"]) == 2 and told2["since"] == told["since"],
		"a save keeps the shut pass and what the Chronicle knows", "%s -> %s, pass %d was %d" % [str(told), str(told2), s.weather_sim.ground_pass_bps, g0[0]])
	(s.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
	# ---- over the pass with the guide
	var plan_g := s.plan_settlement_travel(0, sid, "trot", "guide")
	var price := rt.guide_price(plan_g)
	if rt.purse_of(0) < price:
		rt._purse_move(0, price + 50)
		s.purse.reconcile(0)
	var had := rt.purse_of(0)
	rt.last_trip = {}
	await _open_waystone()
	var pressed := LJ.press_card(v, "trip_%d_guide" % idx)
	for _i in 900:
		await process_frame
		rt = ValleyRoadTravel.of(v)
		if not rt.last_trip.is_empty():
			break
	var trip := rt.last_trip
	var lost := bool(trip.get("lost", false))
	var want_h := float(plan_g["travel_hours"]) + (6.0 if lost else 0.0)
	_gate("WR8", pressed and int(trip.get("to_idx", -1)) == idx and had - rt.purse_of(0) == price and absf(float(trip.get("hours", 0.0)) - want_h) < 0.6,
		"the guide brings him over for his price", "paid %d of %d, %s h (card %s), lost %s" % [had - rt.purse_of(0), price, str(trip.get("hours")), str(plan_g["travel_hours"]), str(lost)])
	_gate("WR8", String((trip.get("news", {}) as Dictionary).get("lead", "")).contains("drifts") == lost, "and what befell him is told", str((trip.get("news", {}) as Dictionary).get("lead", "")))
	# ---- the news of the caravans
	var eco := ValleyEconomyBinding.of(v)
	var news: ValleyEconomyNews = eco.news
	_gate("WR10", news.hazard_words(ValleyEconomyNews.HAZARD_PASS_SHUT, 0) == "snow on the pass" and news.hazard_words(ValleyEconomyNews.HAZARD_MUD, 0).contains("mud"), "the news has the words")


static func _holds(b: PackedByteArray, tag: String) -> bool:
	return b.hex_encode().contains(tag.to_ascii_buffer().hex_encode())


## Until the journey behind the card is the loaded one and he stands in it.
func _loaded(ch_was: int) -> void:
	for _i in 2400:
		await process_frame
		if v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch_was and v._ready_done and not v.world.is_held(v.player_actor):
			break
	await _frames(60)


## The waystone's own card, put away as its Leave does.
func _shut_card() -> void:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card != null and bool(card.call(&"is_open")):
		card.call(&"_on_close_requested")


func _hint(rt: ValleyRoadTravel, id: String) -> String:
	for c: Dictionary in rt.waystone_card(0)["choices"]:
		if String(c["id"]) == id:
			return String(c["hint"])
	return ""


func _walk_plain(s: Dictionary) -> float:
	LJ.stand(v, s["at"], s["to"])
	v.player_actor.ground_pace = 1.0
	for _i in 20:
		await physics_frame
	Input.action_press(&"move_forward")
	var from := Vector3.ZERO
	for i in WALK_TICKS:
		if i == WALK_TICKS / 3:
			from = v.player_actor.global_position
		await physics_frame
	var to := v.player_actor.global_position
	Input.action_release(&"move_forward")
	return Vector2(to.x - from.x, to.z - from.z).length()
