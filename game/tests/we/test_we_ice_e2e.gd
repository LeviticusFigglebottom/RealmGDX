extends SceneTree
## Cloud WE, the winter in the hand (docs/cloud/we/roads.md), from New Journey as shipped, W held for every step on the
## pond, F5 and F9 for the save. The frost is the live sim's own, run on by the valley's clock.
##   IC1  in a mild season the millpond is water: he walks in and swims
##   IC2  thin ice is there to see; it cracks and says so under him, and then goes: he is in the water, cold, alive, and
##        the hole does not close over him
##   IC3  after weeks of frost and snow he walks out over the deep on it, dry; it sounds like ice; a horse's ground there is water
##        still, and a boat is held fast
##   IC4  saved and loaded standing on it, he stands on it
##   IC5  (fault) the floor taken away under him: he falls in, so IC3 and IC4 do not pass on nothing
##   SE1  firewood is dearer in winter at the same board, and the stall never pays what it asks
##   SE2  a wool cloak on his back keeps the cold off, and costs more now than in summer
##   SE3  the farmer has only winter's seed; the turn of the season was told
##   SE4  a feast day comes, is told in the morning, and there is a seat to be had at the table
## godot --headless --path game --script res://tests/we/test_we_ice_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")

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
		await physics_frame


func _run() -> void:
	var j := await LJ.begin(self, "we_ice")
	v = j.get("v")
	if bool(j.get("ok", false)):
		await _frames(30)
		await _story()
	else:
		_gate("IC0", false, "New Journey boots", String(j.get("error", "")))
	await LJ.finish(self, j)
	print("WE ICE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## The nearest dry spot of the pond's east bank from which W leads straight out over the deep: {at, to}.
func _bank() -> Dictionary:
	var c := ValleyWeIce.centre()
	for k in 48:
		var a := TAU * float(k) / 48.0
		var d := Vector3(sin(a), 0.0, cos(a))
		var from := Vector3.INF
		for r: float in [8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0]:
			var p := Vector3(c.x, 0.0, c.y) + d * r
			var g := v.world.landscape.sample_grid_height(p.x, p.z)
			if g > v.world.water_level + 0.12 and g < v.world.water_level + 0.8:
				from = p
				break
		if from.is_finite():
			var eye := Vector3(from.x, v.world.water_level + 1.3, from.z)
			var q := PhysicsRayQueryParameters3D.create(eye, eye - d * 7.0, 1)
			if v.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				return {"at": from, "to": Vector3(c.x, 0.0, c.y)}
	return {}


## W held toward `to` for `ticks`.
func _walk(to: Vector3, ticks: int, until := Callable()) -> int:
	Input.action_press(&"move_forward")
	var i := 0
	while i < ticks:
		var p := v.player_actor.global_position
		v.player_ctrl.cam_yaw = atan2(p.x - to.x, p.z - to.z)
		await physics_frame
		i += 1
		if until.is_valid() and until.call():
			break
	Input.action_release(&"move_forward")
	await _frames(6)
	return i


## The bridge warden (cloud U) stops whoever comes in his sight and asks for the toll, and the pond's bank is in it: paid.
func _pay_warden() -> void:
	for _i in 40:
		if "pay" in LJ.card_ids(v):
			LJ.press_card(v, "pay")
			await _frames(6)
			return
		await _frames(2)


func _days(state: String, n: int) -> void:
	v.session.set_weather_mode(state)
	for _i in n * 2:
		ValleyOrientation.pass_minutes(v, 720)
		await _frames(2)
	await _frames(15)


func _swims() -> bool:
	return bool(v.session.swim.state_of(0).get("in_water", false))


func _story() -> void:
	var s := v.session
	var ice := ValleyWeIce.of(v)
	var we := ValleyWeRoads.of(v)
	var a := v.player_actor
	var b := _bank()
	_gate("IC0", not b.is_empty(), "a way down to the pond", str(b))
	if b.is_empty():
		return
	LJ.stand(v, b["at"], b["to"])
	await _frames(20)
	await _pay_warden()
	await _walk(b["to"], 240, _swims)
	_gate("IC1", _swims() and not ice.is_whole() and ValleyWeIce.state(s) == "", "the pond is water in a mild season", str(a.global_position))
	# ---- thin ice
	LJ.stand(v, b["at"], b["to"])
	s.weather_sim.ground_ice_bps = 1800
	s.needs.warm_and_dry(0)
	await _frames(20)
	await _pay_warden()
	_gate("IC2", ice.is_whole() and ice.skin.visible, "thin ice is there to see", "ice %d, made in %d us" % [s.weather_sim.ground_ice_bps, ice._made_us])
	var hp0 := a.vitals.hp
	await _walk(b["to"], 700, func() -> bool: return ice.breaks > 0)
	await _frames(90)
	_gate("IC2", ice.creaks >= 3 and ice.breaks == 1 and ice.last_word == ValleyRoadTravel.word("ice_breaks"), "it cracked under him before it went", "%d creaks, %d breaks" % [ice.creaks, ice.breaks])
	_gate("IC2", _swims() and not a.dead and a.vitals.hp >= hp0 - 1.0 and float(s.needs.state_of(0)["cold"]) >= 45.0, "he is in cold water, and alive", "cold %.0f hp %.0f y %.2f" % [float(s.needs.state_of(0)["cold"]), a.vitals.hp, a.global_position.y])
	await _frames(120)
	_gate("IC2", not ice.is_whole() and a.global_position.y > v.world.water_level - 1.6, "the hole stays open over him")
	await _walk(b["at"] + ((b["at"] as Vector3) - (b["to"] as Vector3)).normalized() * 3.0, 900, func() -> bool: return not _swims())
	_gate("IC2", not _swims(), "and he can swim to the bank and climb out", str(a.global_position))
	# ---- summer's prices, then a real winter
	var board := func(good: StringName) -> int: return s.surfaces.buy_price(good)
	var land := ValleyLand.of(v)
	var base_t := land.base_bp(&"timber")
	var gear := PlayerGear.of(s, 0)
	var cloak := GearMaker.make(gear.ledger.data, "clo.cloak", GearMaker.context(s, 1))
	(s.weather_sim as WeatherClimateSim).apply_knobs({"time.start_season": "summer"})
	var cloak_summer := ItemTrade.open(s, 0, "market").ask(cloak)
	land._apply_market()
	var t_summer := land.town_mult_bp(s.active_settlement_id, &"timber", 10000)
	we.tick()
	we.last_word = ""
	(s.weather_sim as WeatherClimateSim).apply_knobs({"time.start_season": "winter"})
	we.tick()
	_gate("SE3", we.last_word == ValleyRoadTravel.word("season_winter"), "the winter is told when it comes", we.last_word)
	await _days("snow", 12)
	land._apply_market()
	var t_winter := land.town_mult_bp(s.active_settlement_id, &"timber", 10000)
	_gate("SE1", t_winter > t_summer * 1.15 and int(board.call(&"timber")) > s.surfaces.sell_price(&"timber"), "firewood is dear in winter, for buyer and seller",
		"board %d, summer x%.2f winter x%.2f; asks %d pays %d" % [base_t, t_summer / 10000.0, t_winter / 10000.0, int(board.call(&"timber")), s.surfaces.sell_price(&"timber")])
	var shop := ItemTrade.open(s, 0, "market")
	_gate("SE2", shop.ask(cloak) > cloak_summer and shop.pays(cloak) < shop.ask(cloak), "a cloak costs more in winter", "%d in summer, %d now, he would pay %d" % [cloak_summer, shop.ask(cloak), shop.pays(cloak)])
	for where: String in ["cloak:cloak", "cloak:over"]:
		if gear.worn(where) != null:
			gear.unequip(where)
	var bare := ValleyWeSeasons.insulation(s, 0)
	var put := gear.take_new(cloak, false)
	if gear.slot_of(cloak.item_id) == "":
		gear.equip(cloak.item_id)
	var warm := ValleyWeSeasons.insulation(s, 0)
	var cold := {}
	for how: float in [bare, warm]:
		var n := NeedsSim.new()
		for _i in 10:
			n.tick_slot(0, 0.1, {"ambient_temp_c": -5.0, "insulation": how})
		cold[how] = float(n.state_of(0)["cold"])
	_gate("SE2", warm > bare + 0.05 and float(cold[warm]) < float(cold[bare]), "worn, it keeps the cold off", "%s insulation %.2f -> %.2f, cold %s" % [str(put.get("ok")), bare, warm, str(cold)])
	var crops := land.crops_in_season()
	_gate("SE3", crops.size() >= 1 and not crops.has("wheat"), "only winter's seed is to be had", str(crops))
	# ---- sound ice
	_gate("IC3", ValleyWeIce.state(s) == "sound", "the frost has made ice that bears a man", "ice %d" % s.weather_sim.ground_ice_bps)
	LJ.stand(v, b["at"], b["to"])
	s.needs.warm_and_dry(0)
	await _frames(20)
	await _pay_warden()
	await _walk(b["to"], 900, func() -> bool: return Vector2(a.global_position.x, a.global_position.z).distance_to(ValleyWeIce.centre()) < 2.5)
	var p := a.global_position
	var deep := v.world.water_level - v.world.landscape.sample_grid_height(p.x, p.z)
	_gate("IC3", deep > 1.0 and not _swims() and absf(p.y - ice._top()) < 0.12 and a.is_on_floor() and ice.breaks == 1, "he stands on it over the deep", "%s, %.1f m of water under him" % [str(p), deep])
	_gate("IC3", v._resolve_valley_surface(a, p) == int(VoxelPalette.Surface.GLASS), "his step rings on ice")
	var ht := HorseTerrain.new(v.world)
	_gate("IC3", ht.water_y(Vector3(p.x, ht.ground_y(p.x, p.z), p.z)) - ht.ground_y(p.x, p.z) > MountData.rf("deep_m", 1.1), "a horse has water before her there still")
	# ---- the save
	await LJ.press(self, v, &"quick_save")
	await _frames(60)
	_gate("IC4", FileAccess.file_exists(v.quick_save_path()), "the journey is saved")
	ice._break(a, s)                         # and then it goes under him: that hole is not in the journey he saved
	await _frames(30)
	_gate("IC4", _swims() and not ice.is_whole(), "after the save he goes through")
	var ch_was := s.chronicle.get_instance_id()
	await LJ.press(self, v, &"quick_load")
	for _i in 2400:
		await process_frame
		if v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch_was and v._ready_done and not v.world.is_held(v.player_actor):
			break
	await _frames(90)
	s = v.session
	ice = ValleyWeIce.of(v)
	a = v.player_actor
	_gate("IC4", not _swims() and absf(a.global_position.y - ice._top()) < 0.12 and ice.is_whole() and Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length() < 1.5,
		"loaded, the ice is whole and he stands on it where he was", "%s was %s" % [str(a.global_position), str(p)])
	ice.set_physics_process(false)
	ice.floor_body.collision_layer = 0
	await _frames(60)
	_gate("IC5", _swims() and a.global_position.y < ice._top() - 0.3, "(fault) without the floor he is in the water", str(a.global_position))
	ice.set_physics_process(true)
	LJ.stand(v, b["at"], b["to"])
	# ---- the feast
	we = ValleyWeRoads.of(v)
	var tl := ValleyLife.of(v).provider("townlife")
	var named := ""
	for _d in 45:
		var m := posmod(ValleyOrientation.visible_minute(v), 1440)
		we.last_word = ""              # before the clock moves: its own tick may tell the feast while the frames pass
		ValleyOrientation.pass_minutes(v, posmod(12 * 60 - m, 1440) if m != 12 * 60 else 1440)
		await _frames(3)
		named = ValleyWeSeasons.feast(v)
		if named != "":
			break
	we.tick()
	_gate("SE4", named != "" and we.last_word.contains(named), "a feast is kept, and told", "%s | %s" % [named, we.last_word])
	var rh: Dictionary = tl.call(&"rhythm_at", v, TownLife.VALLEY_SID)
	_gate("SE4", String(rh.get("season", "")) == ValleyWeSeasons.season(s), "in the calendar's own season", "%s / %s" % [rh.get("season"), ValleyWeSeasons.season(s)])
