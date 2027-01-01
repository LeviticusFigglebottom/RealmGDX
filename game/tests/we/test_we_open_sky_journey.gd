extends SceneTree
## Cloud WE, the open country's sky (docs/cloud/we/sky.md), from New Journey with the country on, by the player's keys:
## W and crouch, F5 and F9, E's card. The weather is set as the pause menu's row sets it; the clock is run on as a wait does.
##   OJ1  a height in a storm: the air hums and he is told seconds before; he stays and it strikes him: hurt, staggered, alive
##   OJ2  F9 to before it: the same bolt at the same minute; this time he crouches and it goes into the ground beside him
##   OJ3  (fault) with the weather's consequences at 0 nothing hums
##   OJ4  the horse under him shies at the hum, and does not throw him
##   OJ5  a hot noon: running, the heat gathers, he is told, it costs him wind; F5 and F9 keep it
##   OJ6  shade takes it off him; (fault) in the open sun it does not go
##   OJ7  coming into a land its name and sky are said once; what stands over the land ahead is told, and is true
##   OJ8  a traveller asked on the road says what truly comes; in a storm the road stands still but for couriers and the watch
##   OJ12 a place's word and the land's at the same moment: the place first, the land when that one is gone
##   OJ10 walking into a gale he is told that it holds him back, though his horse stands in the stable's lee
##   OJ9  in a settlement under the same storm nothing hums
## REALM_REGION is set here. Run: godot --headless --path game --script res://tests/we/test_we_open_sky_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")
const SEED := 15

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog: past 900 s")
		quit(2))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _until(cond: Callable, limit_s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) < limit_s * 1000.0:
		if bool(cond.call()):
			return true
		await _frames(4)
	return bool(cond.call())


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "we_open_sky", "old_empire", SEED)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("OJ0", false, "New Journey boots with the country on", String(j.get("error", "")))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		await _frames(20)
		await _story()
	await LJ.finish(self, j)
	print("WE OPEN SKY JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _sky() -> ValleyOpenSky:
	return ValleyOpenSky.of(v)


func _now() -> int:
	return ValleyOrientation.visible_minute(v)


## Open heights of the country near the town, the nearest first (the design's ground: known before it is walked).
func _heights() -> Array[Vector3]:
	var d := v.world.region.design
	var r := d.playable().grow(-60.0)
	var got: Array = []
	var g := Callable(d, &"sample_height")
	for x in range(int(r.position.x), int(r.end.x), 24):
		for z in range(int(r.position.y), int(r.end.y), 24):
			var p := Vector3(x, 0.0, z)
			if absf(p.x) < 290.0 and absf(p.z) < 290.0 or v.world.hamlet_containing(p) >= 0:
				continue
			var st := WeOpenSky.standing(g, p)
			if float(st["rise"]) >= 4.0 and float(st["over"]) <= 0.5 and d.woods(p.x, p.z) < 0.35:
				got.append([p.length(), p])
	got.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var out: Array[Vector3] = []
	for e: Array in got:
		out.append(e[1])
	return out


func _put(p: Vector3) -> bool:
	LJ.stand(v, p, p + Vector3(0.0, 0.0, 5.0))
	var ok := await _until(func() -> bool: return not v.world.is_held(v.player_actor) and v.world.region.collision_live(p.x, p.z), 60.0)
	await _frames(20)
	return ok


## The clock to `before` minutes ahead of the next bolt of this storm: its minute.
func _to_bolt(before: int) -> int:
	var span := int(WeOpenSky.rules("storm")["slot_min"])
	var chance := WeOpenSky.strike_chance(v.session)
	var at := -1
	for i in range(2, 60):
		at = WeOpenSky.strike_at(v.session.world_seed, _now() + i * span, chance)
		if at >= 0:
			break
	ValleyOrientation.pass_minutes(v, at - before - _now())
	await _frames(12)
	return at


func _loaded(ch_was: int) -> void:
	for _i in 2400:
		await process_frame
		if v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch_was and v._ready_done and not v.world.is_held(v.player_actor):
			break
	await _frames(40)


func _story() -> void:
	var a := v.player_actor
	# ---- the height
	var top := Vector3.INF
	var hs := _heights()
	v.set_live_weather("storm")
	for p in hs.slice(0, 6):
		if not await _put(p):
			continue
		_sky()._slow = 1.0
		await _frames(30)
		if _sky().danger == &"height":
			top = p
			break
		print("     height %s: %s, trees %s" % [str(p), str(_sky().stand), str(_sky().trees.slice(0, 3))])
	_gate("OJ0", top != Vector3.INF, "an open height in the country, and he stands highest on it", "%s of %d: %s" % [str(top), hs.size(), str(_sky().stand)])
	if top == Vector3.INF:
		return
	var o := _sky()
	await _run_hot(a, o)
	v.set_live_weather("storm")
	await _put(top)
	var at := await _to_bolt(14)
	var had := float(v.session.needs.state_of(0)["heat"])
	await LJ.press(self, v, &"quick_save")
	await _frames(40)
	o.said.clear()
	var hp := a.vitals.hp
	var hummed := await _until(func() -> bool: return o.said.any(func(t: String) -> bool: return t == ValleyOpenSky.word("hum")), 40.0)
	var t0 := Time.get_ticks_msec()
	var hit := await _until(func() -> bool: return not o.strikes.is_empty(), 60.0)
	var warned_s := float(Time.get_ticks_msec() - t0) / 1000.0
	var row: Dictionary = o.strikes[-1] if hit else {}
	_gate("OJ1", hummed and hit and warned_s >= 5.0, "the air hums seconds before the bolt", "%.1f s, at %d (told %d)" % [warned_s, int(row.get("at", -1)), at])
	_gate("OJ1", bool(row.get("hit", false)) and a.vitals.hp < hp - 15.0 and a.vitals.hp > 10.0 and not a.is_down() and o.said.has(ValleyOpenSky.word("struck")),
		"he stayed: hurt, staggered, on his feet", "%.0f -> %.0f, %s" % [hp, a.vitals.hp, ActionFSM.State.keys()[a.fsm.state]])
	# ---- the same bolt again
	var ch := v.session.chronicle.get_instance_id()
	v.session.needs.ensure_slot(0)["heat"] = 0.0
	await LJ.press(self, v, &"quick_load")
	for _i in 2400:                          # as the journey opens, before the storm's cool air has it off him
		if v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch:
			break
		await process_frame
	var back := float(v.session.needs.state_of(0)["heat"])
	await _loaded(ch)
	_gate("OJ5", had > 15.0 and back > had - 12.0 and back <= had, "a save and a load keep the heat in him", "%.0f, %.0f" % [had, back])
	a = v.player_actor
	o = _sky()
	o.said.clear()
	o.strikes.clear()
	var hp2 := a.vitals.hp
	var again := await _until(func() -> bool: return o.said.has(ValleyOpenSky.word("hum")), 40.0)
	Input.action_press(&"crouch")
	await _frames(10)
	var low := a.crouched
	await _until(func() -> bool: return not o.strikes.is_empty(), 60.0)
	var row2: Dictionary = o.strikes[-1] if not o.strikes.is_empty() else {}
	_gate("OJ2", again and int(row2.get("at", -2)) == int(row.get("at", -1)), "after F9 the same bolt comes at the same minute", "%s, %s" % [str(row.get("at")), str(row2.get("at"))])
	_gate("OJ2", low and not bool(row2.get("hit", true)) and a.vitals.hp >= hp2 and o.said.has(ValleyOpenSky.word("missed"))
		and Vector2((row2["where"] as Vector3).x - a.global_position.x, (row2["where"] as Vector3).z - a.global_position.z).length() > 8.0, "crouched low, it goes into the ground beside him", str(o.said))
	Input.action_release(&"crouch")
	await _frames(10)
	# ---- (fault) no consequences
	v.session.weather_sim.knob_consequences = 0.0
	o.said.clear()
	await _frames(60)
	_gate("OJ3", o.pending.is_empty() and o.danger == &"" and o.said.is_empty(), "(fault) with the weather harmless nothing hums: OJ1 would fail")
	v.session.weather_sim.knob_consequences = 1.0
	# ---- on the horse
	var vm := ValleyMounts.of(v)
	vm.grant_horse(0)
	var hb := vm.body(0)
	var up := {}
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		hb.mode = &"idle"                    # led out of the stable
		hb.place(LJ.ground(v, a.global_position + side), 0.0)
		await _frames(90)                    # on his feet again after the bolt
		up = vm.mount(0)
		if bool(up["ok"]):
			break
	await _frames(10)
	await _to_bolt(9)
	o.said.clear()
	var shied := await _until(func() -> bool: return hb._shy_t > 0.0, 40.0)
	_gate("OJ4", bool(up.get("ok", false)) and shied and vm.is_mounted(0) and o.said.has(ValleyOpenSky.word("hum_ride")), "the horse shies at the hum and he keeps his seat", "%s %s" % [str(up), str(o.said)])
	vm.dismount(0, true)
	await _gale(a, o)
	v.set_live_weather("clear")
	await _frames(20)
	# ---- the town under the same storm
	v.set_live_weather("storm")
	LJ.stand(v, v.world.player_spawn)
	await _until(func() -> bool: return not v.world.is_held(a), 30.0)
	await _to_bolt(6)
	o.said.clear()
	await _frames(90)
	_gate("OJ9", o.danger == &"" and not o.said.any(func(t: String) -> bool: return t.contains("hums")), "in a settlement nothing hums", str(o.said))
	# ---- the road in the storm
	await _road()
	await _put(top)
	v.set_live_weather("heatwave")
	ValleyOrientation.pass_minutes(v, posmod(13 * 60 - posmod(_now(), 1440), 1440))
	await _frames(20)
	await _until(func() -> bool: return not v.world.is_held(v.player_actor), 30.0)
	a = v.player_actor
	o = _sky()
	await _shade(a, o)
	await _lands(a, o)


## Running to and fro on the height at one o'clock of a day of great heat.
func _run_hot(a: RigActor, o: ValleyOpenSky) -> void:
	v.set_live_weather("heatwave")
	ValleyOrientation.pass_minutes(v, posmod(13 * 60 - posmod(_now(), 1440), 1440))
	await _frames(20)
	o.said.clear()
	v.session.needs.ensure_slot(0)["heat"] = 0.0
	Engine.time_scale = 3.0
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var hot := false
	for leg in 40:
		v.player_ctrl.cam_yaw = PI * float(leg % 2)
		for _i in Engine.physics_ticks_per_second * 3:          # three seconds of the game's time, however slow the box
			await physics_frame
		hot = float(v.session.needs.state_of(0)["heat"]) >= 60.0
		if hot:
			break
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	Engine.time_scale = 1.0
	await _frames(70)
	_gate("OJ5", hot and a.heat_wind < 0.97 and o.said.has(ValleyOpenSky.word("heat_felt")), "running at a hot noon the heat gathers, he is told, it costs him wind",
		"heat %.0f, load %.2f, wind x%.2f at %.0f C, %s" % [float(v.session.needs.state_of(0)["heat"]), o.heat_load, a.heat_wind, float(v.session.weather_sim.ambient_temp_dc) / 10.0, str(o.said)])
	_gate("OJ5", ValleyOpenSky.hud_word(v.session.needs.state_of(0)) != "" and ValleyOpenSky.hud_word({"heat": 0.0}) == "", "and his condition says so")


## On foot into the storm's wind, his horse standing by.
func _gale(a: RigActor, o: ValleyOpenSky) -> void:
	# HARNESS: a storm's own wind is the seed's and the hour's, and may be no gale (8.6 m/s on this tree: nothing holds him back in that).
	var ws: WeatherClimateSim = v.session.weather_sim
	ws.set_weather_override("storm", null, -1, 380, 200)
	var w := WeatherActs.wind_ms(v.session)
	o.said.clear()
	o._told.clear()
	o._picture_at = -INF                 # and that he was shown a sky a moment ago (they stand four minutes apart)
	var into := -w.normalized()
	v.player_ctrl.cam_yaw = atan2(-into.x, -into.z)
	Input.action_press(&"move_forward")
	var told := await _until(func() -> bool:
		o._quiet = 0.0
		if ws.wind_speed_dkts < 380:
			ws.set_weather_override("storm", null, -1, 380, 200)
		return o.said.has(ValleyOpenSky.word("gale")), 20.0)
	var pace := WeOpenSky.gale_pace(v, a.velocity)
	Input.action_release(&"move_forward")
	_gate("OJ10", told and pace < 0.88, "into the gale he is slower, and told so, with his horse standing by", "pace x%.2f in %.0f m/s, %s" % [pace, w.length(), str(o.said)])


func _shade(a: RigActor, o: ValleyOpenSky) -> void:
	var st := v.session.needs.ensure_slot(0)
	st["heat"] = 60.0
	await _frames(70)
	var sun := float(v.session.needs.state_of(0)["heat"])
	var load_sun := o.heat_load
	# a roof over his head, as an eave or a cave's mouth is
	var roof := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(6.0, 0.4, 6.0)
	cs.shape = bx
	roof.add_child(cs)
	v.add_child(roof)
	roof.global_position = a.global_position + Vector3(0.0, 4.0, 0.0)
	st["heat"] = 60.0
	await _frames(130)
	var cool := float(v.session.needs.state_of(0)["heat"])
	_gate("OJ6", o.shade and o.heat_load < load_sun * 0.6 and cool < sun - 0.5, "shade takes the heat off him", "sun %.1f (load %.2f), shade %.1f (load %.2f)" % [sun, load_sun, cool, o.heat_load])
	roof.queue_free()


func _road() -> void:
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	rl._facts_t = -INF
	v.world.teleport_player(v.player_actor, LJ.ground(v, Vector3(0.0, 0.0, 60.0)))
	await _frames(60)
	var ps := rl.parties_near(v, Vector3.ZERO, 2500.0).filter(func(p: Dictionary) -> bool: return not bool(p["chronicle"]))
	var out := 0
	var still := 0
	for p: Dictionary in ps:
		if String(p["state"]) == "moving":
			out += 1 if not (String(p["kind"]) in ["courier", "patrol"]) else 0
		elif String(p["state"]) == "shelter":
			still += 1
	_gate("OJ8", still > 0 and out == 0, "in a storm the road stands still but for couriers and the watch", "%d shelter, %d others still on it, of %d" % [still, out, ps.size()])
	if ps.is_empty():
		return
	rl.open_card(v, ps[0])
	await _frames(4)
	var c := WeWeatherLife.coming_said(v, 12)      # (sleet is said by its name, and before the state turns)
	var ids := LJ.card_ids(v)
	var pressed := LJ.press_card(v, "sky")
	await _frames(4)
	var text := String(rl.last_outcome.get("text", ""))
	var pool: Array = ((WeWeatherLife.doc()["holds" if c.is_empty() else "answers"] as Dictionary).get(WeatherActs.state(v) if c.is_empty() else String(c["state"]), []) as Array)
	var fits := pool.any(func(l: Variant) -> bool: return text.contains(String(l).get_slice("{", 0).strip_edges()) and String(l).get_slice("{", 0).length() > 3)
	_gate("OJ8", pressed and fits, "a traveller asked says what truly comes", "%s -> %s | %s" % [str(c), text, str(ids)])
	LJ.press_card(v, "leave")
	await _frames(4)


func _lands(a: RigActor, o: ValleyOpenSky) -> void:
	v.set_live_weather("auto")
	var d := v.world.region.design
	var ws := v.session.weather_sim
	var r := d.playable().grow(-80.0)
	var spot := {}
	for x in range(int(r.position.x), int(r.end.x), 60):
		for z in range(int(r.position.y), int(r.end.y), 60):
			var p := Vector3(x, 0.0, z)
			if absf(p.x) < 300.0 and absf(p.z) < 300.0 or v.world.hamlet_containing(p) >= 0 or not spot.is_empty():
				continue
			for w: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
				var here := d.biome_at(p.x, p.z)
				var n := WeOpenSky.land_ahead(Callable(d, &"biome_at"), p, w, here)
				if n.is_empty() or here == String(v.world.biome_id) or float(d.biome_weights(p.x, p.z)[d.biome_ids.find(here)]) < 0.7:
					continue
				var over := ws.land_state_now(String(n["land"]))
				if over in WeOpenSky.rules("signs")["seen"] and over != ws.land_state_now(here):
					spot = {"p": p, "w": w, "land": n["land"], "over": over, "here": here}
	if spot.is_empty():
		_gate("OJ7", false, "a border with other weather over it", "none in this hour")
		return
	o.said.clear()
	o._told.clear()
	o._picture_at = -INF                 # and that he was shown a sky a moment ago (they stand four minutes apart)
	o._quiet = 0.0
	LJ.stand(v, spot["p"], (spot["p"] as Vector3) + (spot["w"] as Vector3) * 5.0)
	await _until(func() -> bool: return ws.surface_land() == String(spot["here"]) and not v.world.is_held(a), 60.0)
	LJ.face(v, a.global_position + (spot["w"] as Vector3) * 5.0)
	v.player_ctrl.cam_yaw = atan2(-(spot["w"] as Vector3).x, -(spot["w"] as Vector3).z)
	var nm := String(ws.get_biome_meta(String(spot["here"]))["name"])
	var entered := await _until(func() -> bool: return o.said.any(func(t: String) -> bool: return t.begins_with(nm + ". ")), 30.0)
	var want := String((ValleyOpenSky._row("ahead") as Dictionary).get(spot["over"], "")).format([ValleyOpenSky.land_name(ws, String(spot["land"]))])
	var told := await _until(func() -> bool: return o.said.has(want), 30.0)
	_gate("OJ7", entered and o.said.filter(func(t: String) -> bool: return t.begins_with(nm + ". ")).size() == 1, "the land he comes into is named with its sky, once", str(o.said))
	_gate("OJ7", (told or WeatherActs.state(ws) == String(spot["over"])) and String(o.ahead.get("state", spot["over"])) == ws.land_state_now(String(spot["land"])),
		"what stands over the land ahead is told, and it is what blows there", "%s -> %s" % [str(spot), want])
	var fr := ValleyFront.of(v)                # (the ring of the lands about is looked round in some three seconds)
	var seen := await _until(func() -> bool: return fr.lands.any(func(l: Dictionary) -> bool: return String(l["state"]) == String(spot["over"])) and not fr.drawn().is_empty(), 12.0)
	_gate("OJ7", seen, "and is there to be seen", str([fr.lands, fr.drawn()]))
	# the same moment, two greetings: the place he has just left speaks first, the land's word when that one is gone; neither is lost
	for fault: bool in [false, true]:
		o.planted_over = fault
		await _until(func() -> bool: return v.hud._status_toast_timer <= 0.0 and v.hud._location_timer <= 0.0, 20.0)
		o.said.clear()
		o._told.clear()
		o._picture_at = -INF                 # and that he was shown a sky a moment ago (they stand four minutes apart)
		o._land = ""
		o._quiet = 0.0
		v.hud.show_toast("You come out of the House That Counts Its Dead.")
		var over_it := false
		var up := 0
		while v.hud._status_toast_timer > 0.0 and up < 1200 and not over_it:
			up += 1
			await physics_frame
			over_it = not o.said.is_empty()
		var then := await _until(func() -> bool: return o.said.any(func(t: String) -> bool: return t.begins_with(nm + ". ")), 30.0)
		_gate("OJ12", (not over_it and then) if not fault else over_it, "(fault) the land's word over the place's" if fault else "the place's word is read out, then the land's comes", "%d frames, %s" % [up, str(o.said)])
	o.planted_over = false
