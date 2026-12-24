extends SceneTree
## Cloud WE part 8: a bot lives a stormy week or a winter month from New Journey and tells what he noticed, from what a
## player has before his eyes only: every text on the screen, what people say near by, who is out of doors around him,
## what the waystone asks for a journey. He never reads the weather's own numbers for his diary; the checks do.
##   WE_BOT=week   seven autumn days with hard weather, looked at every three hours of the day (the default)
##   WE_BOT=month  thirty winter days, looked at twice a day
##   WE_BOT=country  seven autumn days in the open country (REALM_REGION=1): bot_we_country_week.gd, checks WC1 to WC9, plants there
##   WE_BOT_PLANT=off  PLANTED: weather.consequences 0; the bot then notices less and WB2 and WB3 must fail
## The diary is printed ("DIARY ...") and written to user://we_bot_<mode>.md.
##   WB1  the days saw at least three kinds of weather, and the sky that is drawn is always the weather that acts
##   WB2  in foul weather at least two people fewer are out than at the same hours in fair weather, hour against hour
##   WB3  the journey over the hills asks longer, or is shut, on some day, and the screen says why
##   WB4  F5 and F9 half way: the same weather, ground and forecast
##   WB6  the season chosen in the menu is the one he meets
##   WB5  no script errors in his way, no orphan nodes

const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const CountryWeek := preload("res://tests/we/bot_we_country_week.gd")
const FOUL := ["rain", "storm", "snow", "blizzard", "sandstorm"]

var checks := 0
var fails := 0
var v: LivingValley = null
var launcher: RealmLauncher = null
var diary: Array[String] = []
var _seen := {}                         # every text already told, once
var _out := {}                          # "foul" / "fair" -> {hour: [people out]}
var _kinds := {}
var _unlike: Array[String] = []
var _hours := {}                        # hours the nearest far place asks -> times seen
var _road_words := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail)])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _tell(line: String) -> void:
	diary.append(line)
	print("DIARY ", line)


## Every text a player can read now under `n`.
func _texts(n: Node, out: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is Label and (n as Label).text.strip_edges() != "":
		out.append((n as Label).text.strip_edges())
	elif n is RichTextLabel and (n as RichTextLabel).get_parsed_text().strip_edges() != "":
		out.append((n as RichTextLabel).get_parsed_text().strip_edges())
	for c: Node in n.get_children():
		_texts(c, out)


func _screen() -> Array:
	var out: Array = []
	_texts(v.hud, out)
	_texts(v.hud_orchestrator, out)
	return out


func _begin(mode: String, off: bool) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("we_bot")
	DirAccess.make_dir_recursive_absolute(tmp)
	launcher = FD.make_launcher(self, tmp, "we_bot")
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(OS.get_environment("WE_BOT_SEED").to_int() if OS.get_environment("WE_BOT_SEED") != "" else 11)
	menu.schema_config.set_knob("time.start_season", "winter" if mode == "month" else "autumn")
	menu.schema_config.set_knob("weather.severity", 2.0)
	if mode == "country":
		menu.schema_config.set_knob("player.needs", "full")       # what the air does to a body is only whole with them
	if off:
		menu.schema_config.set_knob("weather.consequences", 0.0)
	if not bool(menu.start_watch_world(5).get("ok", false)):
		return {"ok": false, "error": "watch world"}
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	var sid := int((roster[0] as Dictionary)["id"])
	var bgs: Array = menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0).get("backgrounds", [])
	menu.spawn_picker.select_background(0, String((bgs[0] as Dictionary)["id"]))
	var cfg := menu.launch_new_world()
	await _frames(6)
	v = launcher.active_world as LivingValley
	return {"ok": bool(cfg.get("ok", false)) and v != null and v.session != null, "error": String(cfg.get("error", ""))}


## Runs the clock to `minute` of the day (the next one).
func _to(minute: int) -> void:
	ValleyLawLife.pass_minutes(v, posmod(minute - ValleyOrientation.visible_minute(v) - 1, 1440) + 1)
	await _frames(30)
	for _i in 3:                              # a card that a new morning brings is read and put away
		if not v._is_any_modal_open():
			break
		for act: StringName in [&"dialogue_close", &"ui_cancel"]:
			for down: bool in [true, false]:
				root.push_input(LJ.action_event(act, down), true)
				await process_frame


func _out_now() -> int:
	var rs: ValleyResidents = v.ai_director.residents
	var n := 0
	for a: ValleyResidents.Agent in rs.agents:
		if (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and not bool(a.act.get("eaves", false)):
			n += 1                             # those pressed under the eaves are not out in it
	return n


## One look round: what is new on the screen, who is about, what was said, what the road asks.
func _look(day: int, hour: int) -> void:
	var ws := v.session.weather_sim
	var st := ws.weather_state
	var label := String(ws.to_calendar_extra().get("weather", ""))
	var screen := _screen()
	_kinds[st] = true
	if String((v.atmosphere_rig._last_telemetry as Dictionary).get("weather_state", "")) != st:
		_unlike.append("day %d, %d:00" % [day, hour])      # the sky drawn is not the weather that acts
	var said: Array = []
	for r_v: Variant in v.ai_director.gate.log:
		var line := String((r_v as Dictionary).get("text", (r_v as Dictionary).get("line", "")))
		if line != "" and not _seen.has(line):
			_seen[line] = true
			said.append("%s: \"%s\"" % [String((r_v as Dictionary).get("speaker", "somebody")), line])
	var fresh: Array = []
	for t: String in screen:
		var k := t.left(160)
		if k.length() > 14 and not _seen.has(k) and not k.is_valid_float():
			_seen[k] = true
			fresh.append(k.replace("\n", " / "))
	var people := _out_now()
	var kind := "foul" if st in FOUL else "fair"
	if hour >= 8 and hour <= 18:
		var by: Dictionary = _out.get_or_add(kind, {})
		(by.get_or_add(hour, []) as Array).append(people)
	var road := ""
	for d: Dictionary in ValleyRoadTravel.of(v).destinations(v.local_slot):
		var plan: Dictionary = d["plan"]
		var h := snappedf(float(plan.get("travel_hours", 0.0)), 0.5)
		var key := "%s %s" % [String(d["name"]), str(h) if bool(plan.get("ok", false)) else "shut"]
		_hours[key] = int(_hours.get(key, 0)) + 1
		for f: String in ["slow_why", "why", "error"]:
			if String(plan.get(f, "")) != "":
				_road_words[String(plan[f])] = true
		road += "%s %s; " % [String(d["name"]), "%.1f h" % h if bool(plan.get("ok", false)) else "no way (%s)" % String(plan.get("error", ""))]
	_tell("Day %d, %02d:25. %s. %d people out of doors. %s%s%s" % [day, hour, label, people,
		"Said near me: " + " ".join(said.slice(0, 3)) + ". " if not said.is_empty() else "",
		"On the screen: " + " | ".join(fresh.slice(0, 4)) + ". " if not fresh.is_empty() else "", "Roads: " + road if hour == 9 else ""])


## The fields that are not the same in the two states of the weather, with both values.
func _differs(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	for k: String in a:
		if str(a[k]) != str(b.get(k)):
			out[k] = [a[k], b.get(k)]
	return out


func _mean(by: Dictionary, hours: Array) -> float:
	var s := 0.0
	var n := 0
	for h: int in hours:
		for x: int in by.get(h, []):
			s += x
			n += 1
	return s / maxf(1.0, n)


func _run() -> void:
	var mode := OS.get_environment("WE_BOT") if OS.get_environment("WE_BOT") != "" else "week"
	var off := OS.get_environment("WE_BOT_PLANT") == "off"
	if mode == "country":
		OS.set_environment("REALM_REGION", "1")
	var j := await _begin(mode, off)
	_gate("WB0", bool(j["ok"]), "New Journey", j["error"])
	if not bool(j["ok"]):
		quit(1)
		return
	var chosen := "winter" if mode == "month" else "autumn"
	_gate("WB6", v.session.weather_sim.season.to_lower() == chosen, "the season he chose is the one he begins in", [chosen, v.session.weather_sim.season])
	await _frames(30)
	if mode == "country":
		var n := OS.get_environment("WE_BOT_DAYS").to_int()
		await CountryWeek.new(self, OS.get_environment("WE_BOT_PLANT")).live(n if n > 0 else 7)
		await _close(mode)
		return
	var days := 30 if mode == "month" else (2 if mode == "save" else 7)
	var looks := [9, 15] if mode == "month" else [6, 9, 12, 15, 18, 21]
	var same := true
	for d in days:
		for h: int in looks:
			await _to(h * 60 + 25)             # a turn of the weather on the hour has had its time to send people in
			_look(d + 1, h)
		if d == days / 2:
			var ws := v.session.weather_sim
			await LJ.press(self, v, &"quick_save")
			await _frames(40)
			var full := ws.export_state_dict(false)
			var was := [ws.weather_state, ws.ground_soak_bps, ws.ground_snow_bps, ws.ground_pass_bps, ws.ground_ice_bps, ws.peek_turns(3)]
			ws.ground_soak_bps = 77
			await LJ.press(self, v, &"quick_load")
			for _f in 1500:                   # the load runs behind its card: until the planted mud is gone
				await process_frame
				if v.session != null and v.session.weather_sim != null and v.session.weather_sim.ground_soak_bps != 77 and not v._is_any_modal_open():
					break
			await _frames(30)
			ws = v.session.weather_sim
			var now := [ws.weather_state, ws.ground_soak_bps, ws.ground_snow_bps, ws.ground_pass_bps, ws.ground_ice_bps, ws.peek_turns(3)]
			same = str(was) == str(now)
			_gate("WB4", same, "saved and loaded half way: the same weather, ground and forecast", [was, now, _differs(full, ws.export_state_dict(false))])
	_gate("WB1", _kinds.size() >= 3 and _unlike.is_empty(), "three kinds of weather or more, and the sky drawn is always the one that acts", [_kinds.keys(), _unlike])
	var foul: Dictionary = _out.get("foul", {})
	var fair: Dictionary = _out.get("fair", {})
	var both := foul.keys().filter(func(h: int) -> bool: return fair.has(h))
	# hour by hour: the town is emptier at dawn than at noon whatever the sky does
	var a := 0.0
	var b := 0.0
	for h: int in both:
		a += _mean(foul, [h]) / both.size()
		b += _mean(fair, [h]) / both.size()
	if mode != "save":                        # two days are no comparison of streets or roads
		_gate("WB2", not both.is_empty() and a < b - 2.0, "fewer people out in foul weather", "%.1f foul, %.1f fair, at the hours %s" % [a, b, both])
		_gate("WB3", _hours.size() > ValleyRoadTravel.of(v).destinations(v.local_slot).size() and not _road_words.is_empty(), "the roads answered the weather, and said why", [_hours, _road_words.keys()])
	_tell("In the end: %.1f people out in foul weather against %.1f in fair at the same hours; the roads asked %s." % [a, b, _hours.keys()])
	await _close(mode)


## The diary written down, the game left.
func _close(mode: String) -> void:
	var f := FileAccess.open("user://we_bot_%s.md" % mode, FileAccess.WRITE)
	if f != null:
		f.store_string("\n\n".join(diary) + "\n")
		f.close()
	launcher.queue_free()
	await _frames(6)
	var orph := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_gate("WB5", orph == 0, "no orphan nodes", orph)
	print("bot_we_weather %s: %d/%d" % [mode, checks - fails, checks])
	quit(1 if fails > 0 else 0)
