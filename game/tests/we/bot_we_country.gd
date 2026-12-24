extends SceneTree
## Cloud WE, brief part 8 in the open country: a bot lives a stormy week out there from New Journey and tells what he
## noticed, from the screen alone. Each morning he is set down in another land of the country (that way is not walked:
## it would take the day), then goes by his own W for a while, stands and looks, at noon and at dusk again.
##   WE_BOT_SEASON=autumn (the default) | winter | spring | summer
##   WE_BOT_PLANT=mute  PLANTED: whatever is told him is swept off the screen; KB3 must fail
##   KB1  four lands or more, three kinds of weather or more, and the sky drawn is always the one that acts
##   KB2  what a land's weather is reckoned to be from afar is what he meets there when he comes
##   KB3  never a hidden penalty: whenever weather or ground takes a tenth of his pace, he has read of it within the week's walk there
##   KB4  one hard condition at a time: of all that weighs on him never two are hard
##   KB5  F5 and F9 out there: the same land, weather, ground, river and forecast
##   KB6  he can walk off wherever he is set down
##   KB7  no orphan nodes
## The diary is printed ("DIARY ...") and written to user://we_bot_country.md. Not in the CI table: it takes some minutes.
## godot --headless --path game --script res://tests/we/bot_we_country.gd

const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const SEED := 15
const DAYS := 7
const PACE_FELT := 0.9

var checks := 0
var fails := 0
var v: LivingValley = null
var launcher: RealmLauncher = null
var diary: Array[String] = []
var mute := false
var _day := 1
var _frame := 0
var _read := {}                        # every text he has had on the screen -> day
var _fresh: Array[String] = []         # new since the last line of the diary
var _lands := {}
var _kinds := {}
var _unlike: Array[String] = []
var _not_as_seen: Array[String] = []
var _hidden: Array[String] = []
var _slowed := 0
var _heaped: Array[String] = []
var _stuck: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail)])


func _tell(line: String) -> void:
	diary.append(line)
	print("DIARY ", line)


func _texts(n: Node, out: Array) -> void:
	if (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible):
		return
	var t := ""
	if n is Label:
		t = (n as Label).text
	elif n is RichTextLabel:
		t = (n as RichTextLabel).get_parsed_text()
	if t.strip_edges() != "":
		out.append(t.strip_edges())
	for c: Node in n.get_children():
		_texts(c, out)


## What stands on the screen now is read.
func _look_at_screen(day: int) -> void:
	var out: Array = []
	_texts(v.hud, out)
	_texts(v.hud_orchestrator, out)
	for t: String in out:
		for line: String in t.split("\n", false):    # lines told at once stand one under another
			var k := line.strip_edges().left(200)
			if k.length() > 14 and not k.is_valid_float() and not mute:
				if not _read.has(k):
					_fresh.append(k)
				_read[k] = day                  # read again is read anew


## `s` seconds of the game's own time, the screen read four times a second.
func _live(s: float, day: int) -> void:
	for i in int(s * 60.0):
		await physics_frame
		if i % 15 == 0:
			_look_at_screen(day)
			_weigh(day)


## Everything that weighs on him now: KB4.
func _weigh(day: int) -> void:
	var s := v.session
	var whole := 0
	var over: Array[String] = []
	var loads := WeatherActs.loads(s)
	var hard := float((WeatherActs.rules()["hard"] as Dictionary)["from"])
	for k: Variant in loads:
		if float(loads[k]) * WeatherActs.bears(s, StringName(String(k))) >= hard:
			whole += 1
			over.append(String(k))
	if whole > 1:
		_heaped.append("day %d: %s" % [day, over])


## He reads all the time, not only while he stands and looks: from the first frame of the journey on.
func _reads() -> void:
	_frame += 1
	if v == null and launcher != null and is_instance_valid(launcher):
		v = launcher.active_world as LivingValley
	if _frame % 15 == 0 and v != null and is_instance_valid(v) and v.hud != null and v.hud_orchestrator != null:
		_look_at_screen(_day)


func _calm() -> void:
	for _i in 4:
		if not v._is_any_modal_open():
			return
		for act: StringName in [&"dialogue_close", &"ui_cancel"]:
			for down: bool in [true, false]:
				root.push_input(LJ.action_event(act, down), true)
				await process_frame


func _to(minute: int) -> void:
	ValleyLawLife.pass_minutes(v, posmod(minute - ValleyOrientation.visible_minute(v) - 1, 1440) + 1)
	for _i in 20:
		await process_frame
	v.apply_live_weather_to_scene()
	await _calm()


func _set_down(p: Vector3, to: Vector3) -> void:
	LJ.stand(v, p, to)
	var until := Time.get_ticks_msec() + 90000
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() < until:
		await process_frame
	await _settle_sky()


## The valley's own look at which land he is in goes every two seconds and lets a seam settle.
func _settle_sky() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000:
		await process_frame


## One place well inside each land, dry, out of settlements and not steep; the nearest first.
func _places() -> Array[Dictionary]:
	var rg := v.world.region
	var by := {}
	for r in range(420, 1400, 40):
		for k in 40:
			var a := TAU * float(k) / 40.0
			var p := Vector3(sin(a) * r, 0.0, cos(a) * r)
			if not v.world.ground_can_be_at(p.x, p.z) or rg.water_y(p.x, p.z) > -900.0 or v.world.hamlet_containing(p) >= 0:
				continue
			var land := rg.look.biome_at(p)
			if by.has(land) or float(rg.look.weights_at(p)[land]) < 0.85 or absf(rg.design.sample_height(p.x + 6.0, p.z) - rg.design.sample_height(p.x, p.z)) > 1.5:
				continue
			by[land] = p
	var out: Array[Dictionary] = []
	for l: String in by:
		out.append({"land": l, "at": by[l]})
	return out


func _walk(day: int, seconds: float) -> float:
	var a := v.player_actor
	var from := a.global_position
	var least := 1.0
	var far := 0.0
	for leg in 4:                               # one side after another: a trunk or a bank may stand before him
		v.player_ctrl.cam_yaw = TAU * float(leg) / 4.0
		Input.action_press(&"move_forward")
		for i in int(seconds * 60.0 / 4.0):
			await physics_frame
			least = minf(least, a.ground_pace)
			if i % 15 == 0:
				_look_at_screen(day)
				_weigh(day)
		Input.action_release(&"move_forward")
		far = maxf(far, Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length())
	if far < 3.0:
		_stuck.append("day %d at %s: %.1f m" % [day, from, far])
	return least


## Words that name what slows him, as the game's own data has them.
func _told_of_slowness(day: int) -> bool:
	var words: Array[String] = [ValleyOpenSky.word("gale"), ValleyOpenSky.word("gale_ride")]
	for why: String in ["mud", "snow"]:
		words.append(ValleyRoadTravel.word("ground_%s_%s" % [why, WeatherActs.FOOT]))
	for t: String in _read:
		if int(_read[t]) < day - 3:
			continue                            # the ground is told again after three days
		for w: String in words:
			if w != "" and t.contains(w.left(40)):
				return true
	return false


func _line(day: int, when: String) -> void:
	var ws := v.session.weather_sim
	var st := WeatherActs.state(v.session)
	_kinds[ws.weather_state] = true
	_lands[ws.surface_land()] = true
	var drawn := String((v.atmosphere_rig._last_telemetry as Dictionary).get("weather_state", ""))
	if drawn != st:
		_unlike.append("day %d %s: %s drawn, %s acts" % [day, when, drawn, st])
	_tell("Day %d, %s, %s. %s, %.0f degrees. %s" % [day, when, ValleyOpenSky.land_name(ws, ws.surface_land()), st, WeatherActs.air_c(v.session),
		"On the screen: " + " | ".join(_fresh.slice(0, 6)) if not _fresh.is_empty() else "Nothing new to read."])
	_fresh.clear()
	print("TRACE tick %d mud %d snow %d river %d turn %d told %s %s" % [ws.current_tick, ws.ground_soak_bps, ws.ground_snow_bps, ws.ground_river_bps, ws.land_turn_tick, ValleyWeRoads.of(v).said_day, ws.land_grounds.keys()])


func _story() -> void:
	var places := _places()
	_tell("Lands within his reach: %s" % str(places.map(func(d: Dictionary) -> String: return String(d["land"]))))
	for d in DAYS:
		var day := d + 1
		_day = day
		var pl: Dictionary = places[d % places.size()]
		await _to(9 * 60)
		var ws := v.session.weather_sim
		var afar := ws.land_state_now(String(pl["land"]))
		var other := ws.surface_land() != String(pl["land"])
		await _set_down(pl["at"], (pl["at"] as Vector3) + Vector3(0, 0, 8))
		if other and ws.surface_land() == String(pl["land"]) and ws.weather_state != afar:
			_not_as_seen.append("day %d %s: %s from afar, %s there" % [day, pl["land"], afar, ws.weather_state])
		for when: Array in [["morning", 0], ["noon", 12 * 60 + 30], ["dusk", 19 * 60]]:
			if int(when[1]) > 0:
				await _to(int(when[1]))
				await _live(2.0, day)
			var pace := await _walk(day, 12.0)
			await _live(2.0, day)
			if pace < PACE_FELT:
				_slowed += 1
				if not _told_of_slowness(day):
					_hidden.append("day %d %s: pace x%.2f, %s, not a word" % [day, when[0], pace, WeatherActs.state(v.session)])
			_line(day, String(when[0]))
		if d == DAYS / 2:
			await _save_and_load()


func _state() -> Array:
	var ws := v.session.weather_sim
	return [ws.surface_land(), ws.weather_state, ws.ground_soak_bps, ws.ground_snow_bps, ws.ground_river_bps, ws.land_turn_tick, ws.peek_turns(3)]


func _save_and_load() -> void:
	await LJ.press(self, v, &"quick_save")
	for _i in 40:
		await process_frame
	var was := _state()
	v.session.weather_sim.ground_soak_bps = 77
	await LJ.press(self, v, &"quick_load")
	for _i in 2400:
		await process_frame
		if v.session != null and v.session.weather_sim != null and v.session.weather_sim.ground_soak_bps != 77 and v._ready_done and not v.world.is_held(v.player_actor):
			break
	var now := _state()
	await _settle_sky()
	_gate("KB5", str(was) == str(now), "saved and loaded in the open country: the same land, weather, ground, river and forecast", [was, now])
	_gate("KB5", v.session.weather_sim.surface_land() == String(was[0]), "and so it stays when the valley has looked again", v.session.weather_sim.surface_land())


func _begin(season: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("we_bot_country")
	DirAccess.make_dir_recursive_absolute(tmp)
	launcher = FD.make_launcher(self, tmp, "we_bot_country")
	for _i in 3:
		await process_frame
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(SEED)
	menu.schema_config.set_knob("time.start_season", season)
	menu.schema_config.set_knob("weather.severity", 2.0)
	if not bool(menu.start_watch_world(5).get("ok", false)):
		return {"ok": false, "error": "watch world"}
	var sid := int((menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)[0] as Dictionary)["id"])
	var bgs: Array = menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0).get("backgrounds", [])
	menu.spawn_picker.select_background(0, String((bgs[0] as Dictionary)["id"]))
	var cfg := menu.launch_new_world()
	for _i in 30:
		await process_frame
	v = launcher.active_world as LivingValley
	return {"ok": bool(cfg.get("ok", false)) and v != null and v.session != null, "error": String(cfg.get("error", ""))}


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	mute = OS.get_environment("WE_BOT_PLANT") == "mute"
	var season := OS.get_environment("WE_BOT_SEASON") if OS.get_environment("WE_BOT_SEASON") != "" else "autumn"
	process_frame.connect(_reads)
	var j := await _begin(season)
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("KB0", false, "New Journey boots with the country on", String(j.get("error", "")))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		_gate("KB0", v.session.weather_sim.season.to_lower() == season, "the journey opens in the season he chose", v.session.weather_sim.season)
		await _story()
		_gate("KB1", _lands.size() >= 4 and _kinds.size() >= 3 and _unlike.is_empty(), "lands and kinds of weather, each drawn as it acts", [_lands.keys(), _kinds.keys(), _unlike])
		_gate("KB2", _not_as_seen.is_empty(), "a land's weather is met as it was reckoned from afar", _not_as_seen)
		_gate("KB3", _slowed > 0 and _hidden.is_empty(), "slowed %d times, never without a word" % _slowed, _hidden)
		_gate("KB4", _heaped.is_empty(), "one hard condition at a time", _heaped.slice(0, 4))
		_gate("KB6", _stuck.is_empty(), "he walks off wherever he is set down", _stuck)
		var f := FileAccess.open("user://we_bot_country.md", FileAccess.WRITE)
		if f != null:
			f.store_string("\n\n".join(diary) + "\n")
			f.close()
	process_frame.disconnect(_reads)
	launcher.queue_free()
	for _i in 6:
		await process_frame
	_gate("KB7", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0, "no orphan nodes", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("bot_we_country: %d/%d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
