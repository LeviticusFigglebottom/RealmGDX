extends SceneTree
## Cloud WE, a driver and no gate: the road between two places, by the keys, in one weather at one hour (docs/cloud/we/between.md). For each
## minute of play it prints what is NEW on the way: who is met, what is seen, heard, told and asked of him, and it marks every stretch of more
## than two minutes with nothing.
##   seed=5  from=0 (which way of the net, nearest first)  how=foot|horse  sky=clear|rain|fog|frost|storm|night  play=12 (minutes at most)
##   played=600 (HARNESS: he has played so many seconds before; a fresh journey's road is quiet for its first minutes)
##   preset=old_empire  season= (the sky's own: frost is winter)
## The weather is set by hand and held, so that twelve journeys can be told apart by it (said so in the page). He answers whoever stops him with the
## card's last choice, which is to go on.
## godot --headless --fixed-fps 60 --path game --script res://tests/we/we_between.gd -- seed=5 how=foot sky=rain

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const SKY := {"clear": ["clear", "summer", 10.0], "rain": ["rain", "spring", 10.0], "fog": ["fog", "autumn", 7.0],
	"frost": ["clear", "winter", 10.0], "storm": ["storm", "summer", 13.0], "night": ["clear", "autumn", 21.5]}
const PEOPLE_M := 30.0
const BEAST_M := 60.0
const PLACE_M := 140.0
const HEAR_M := 60.0
const SMALL := ["birds", "crow", "rabbit", "hare", "squirrel"]      # seen and written down, but no news

var v: LivingValley = null
var opt := {"preset": "old_empire", "seed": "5", "from": "0", "how": "foot", "sky": "clear", "play": "12", "played": "0"}
var known := {}                        # what has been counted already
var minute := {}                       # this minute's new things: class -> [names]
var rows: Array = []                   # one a minute
var t := 0.0
var last_new := 0.0                    # when something new was last met, seen, told or asked
var last_deed := 0.0                   # when something could last be answered
var gaps: Array = []
var deed_gaps: Array = []
var sounds := {}
var walked := 0.0
var why := {}                          # what the road's own director said at each check: reason -> times
var stood: Array = []                  # [second, kind]: whom the road set down
var why_we := {}                       # and what held the weather's own meetings back then: reason -> times
var _draw_from: Variant = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _new(cls: String, id: String, words: String) -> void:
	if known.has(cls + id):
		return
	known[cls + id] = true
	if not minute.has(cls):
		minute[cls] = []
	minute[cls].append(words)
	if cls == "small" or words.ends_with(" 0 there"):
		return
	_gap(gaps, last_new)
	last_new = t
	if cls == "asked":
		_gap(deed_gaps, last_deed)
		last_deed = t


func _gap(into: Array, since: float) -> void:
	if t - since > 120.0:
		into.append({"from_s": roundi(since), "to_s": roundi(t), "at": _xz(v.player_actor.global_position).round(), "land": v.session.weather_sim.surface_land()})


func _look() -> void:
	var me := _xz(v.player_actor.global_position)
	var life := ValleyLife.of(v)
	for p: Dictionary in (life.provider("roadlife") as RoadLife).near():
		if _xz(p["pos"]).distance_to(me) < PEOPLE_M:
			_new("met", "p" + String(p["sid"]), "%s (%s)" % [p["kind"], p["state"]])
	var tv := v.ai_director.roadside_travellers
	if tv != null and tv.tv != null:
		for d: Array in tv.drawn:
			if float(d[1]) < PEOPLE_M:
				_new("met", "r" + str(d[0]), String(tv.tv.roster[int(d[0])]["kind"]))
	for b: Dictionary in v.ai_director.traffic.roster() if v.ai_director.traffic != null else []:
		if b.has("pos") and _xz(b["pos"]).distance_to(me) < PEOPLE_M:
			_new("met", "t" + str(b.get("id", "")), String(b.get("type", "")))
	var wl := life.provider("wayside") as WaysideLife
	for sc: Dictionary in wl.scenes_now(v):
		if (sc["pos"] as Vector2).distance_to(me) < PEOPLE_M:
			_new("met" if int(sc["people"]) > 0 else "seen", "w" + String(sc["id"]), "%s, %d there%s" % [sc["kind"], sc["people"], ", a fire" if bool(sc["fire"]) else ""])
	for a: WildlifeHerds.Animal in v.ai_director.wildlife.animals:
		if a.pos.distance_to(me) < BEAST_M:
			_new("small" if String(a.species) in SMALL else "seen", "h" + str(a.herd), "%s" % a.species)
	if v.ai_director.region_fauna != null:
		for f: Dictionary in v.ai_director.region_fauna.drawn:
			if String(f["cls"]) == "ground" and float(f["d"]) < BEAST_M:
				_new("small" if String(f["kind"]) in SMALL else "seen", "f%s%d" % [f["kind"], int(t / 180.0)], String(f["kind"]))          # one of a kind in three minutes is news
	for r: Dictionary in (life.provider("places") as ValleyPlaces).plan_list:
		if _xz(r["pos"]).distance_to(me) < PLACE_M:
			_new("seen", "l" + String(r["id"]), "place: " + String(r["poi"]))
	var wild := life.provider("wild") as WildEncounters
	var e := wild.live_of(v.local_slot)
	if not e.is_empty() and _xz(e["pos"]).distance_to(me) < 60.0:
		_new("met", "e" + str(e["id"]), "ENCOUNTER " + String(e["kind"]))
	var pr := v.interact_prompt()
	if pr != "":
		_new("asked", pr, pr.replace("[@interact] ", "").replace("\n", " / "))


## What holds a meeting the weather makes back, just after a check that set nobody down (ValleyWayMeets.may_break_in, a word a reason).
func _weather_says(road: String) -> String:
	if road == "drawn":
		return "drawn"
	var q := ValleyLife.of(v).quiet
	if q.since_words() < RoadWeather.num("words_s"):
		return "words"
	if q.near_ahead(RoadWeather.num("town_ahead_m")):
		return "ahead"
	var sky := ValleyWayMeets.sky_of(v)
	var st := WildEncounterLog.of(v.session).slot(v.local_slot)
	if not RoadWeather.fitting(sky).any(func(k: String) -> bool: return RoadWeather.may_come(st, k, ValleyWayMeets._day(v))):
		return "none_fits"
	return "asked, " + road


func _heard(r: Dictionary) -> void:
	if not r.has("pos") or v == null or not is_instance_valid(v.player_actor):
		return
	var me := v.player_actor.global_position
	var d := (r["pos"] as Vector3).distance_to(me)
	if d > 2.5 and d < HEAR_M:                     # not his own step
		var c := String(r["resolved_name"])
		sounds[c] = int(sounds.get(c, 0)) + 1


func _close_minute() -> void:
	var heard: Array = sounds.keys()
	heard.sort()
	rows.append(minute)
	var s := ""
	for c: String in ["met", "seen", "small", "told", "said", "asked"]:
		if minute.has(c):
			s += "  %s: %s." % [c.to_upper(), "; ".join(PackedStringArray((minute[c] as Array).slice(0, 7)))]
	print("MIN %2d | %02d:%02d | %.0f m | %s %s |%s  HEARD: %s" % [rows.size(), int(WildEncounters.hour_of(v)), int(fmod(WildEncounters.hour_of(v), 1.0) * 60.0), walked, v.session.weather_sim.surface_land(), WeatherActs.state(v),
		s if s != "" else "  NOTHING.", ", ".join(PackedStringArray(heard.slice(0, 8))) if not heard.is_empty() else "nobody"])
	minute = {}
	sounds = {}


## The ways from place to place, as long as asked and no longer: [points, names].
func _way(rl: RoadLife, k: int) -> Array:
	var net := rl.net()
	var nodes: Array = []
	for sid: int in net["sids"]:
		nodes.append(String(net["sids"][sid]))
	nodes.sort()
	var ways: Array = []
	for i in nodes.size():
		for j in range(i + 1, nodes.size()):
			var w := RoadRoutes.way(net, nodes[i], nodes[j])
			if not w.is_empty() and RoadRoutes.length(w) > 700.0:
				ways.append([RoadRoutes.length(w), nodes[i], nodes[j], w])
	ways.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and String(a[1]) + String(a[2]) < String(b[1]) + String(b[2])))
	if ways.is_empty():
		return []
	var to: Array = ways[k % ways.size()]
	var pts := PackedVector2Array()
	for leg: Dictionary in to[3]:
		var p: PackedVector2Array = (rl.roads(v)[leg["road"]]["pts"] as PackedVector2Array).duplicate()
		if not bool(leg["fwd"]):
			p.reverse()
		pts.append_array(p)
	return [pts, "%s to %s, %.0f m (%d ways)" % [to[1], to[2], to[0], ways.size()]]


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	for s: String in OS.get_cmdline_user_args():
		opt[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var j := await ZJ.begin(self, "we_between_%s_%s_%s_%s" % [opt["seed"], opt["from"], opt["how"], opt["sky"]], String(opt["preset"]), int(opt["seed"]), "market_craft", {"time.days_per_season": 30})
	v = j.get("v")
	if not bool(j["ok"]) or v.world.region == null:
		print("no journey: ", j.get("error"))
		quit(1)
		return
	await _frames(60)
	var hook := v.hud.shown_hook
	v.hud.shown_hook = func(s2: String) -> void:
		_new("told", s2, s2.replace("\n", " / "))
		if hook.is_valid():
			hook.call(s2)
	v.ai_director.gate.said.connect(func(who: String, line: String, _o: Dictionary) -> void: _new("said", who + line, "%s: %s" % [who, line]))
	v.sound_bank.sound_played.connect(_heard)
	var way := _way(ValleyLife.of(v).provider("roadlife") as RoadLife, int(opt["from"]))
	if way.is_empty():
		print("no way")
		quit(1)
		return
	var pts: PackedVector2Array = way[0]
	var sky: Array = SKY[opt["sky"]]
	var ws := v.session.weather_sim
	var guard := 0
	while ws.season_on_day(ws.day) != String(sky[1]) and guard < 130:      # HARNESS: the days before
		ValleyOrientation.pass_minutes(v, 1440)
		guard += 1
		if guard % 10 == 0:
			await _frames(1)
	ValleyOrientation.pass_minutes(v, int(fposmod(float(sky[2]) - WildEncounters.hour_of(v), 24.0) * 60.0))
	LJ.stand(v, Vector3(pts[0].x, 0, pts[0].y))                             # HARNESS: set down at the first place
	await _frames(20)
	while v.world.is_held(v.player_actor):
		await process_frame
	v.set_live_weather(String(sky[0]))
	await _frames(60)
	var a := v.player_actor
	var m := ValleyMounts.of(v)
	if opt["how"] == "horse":
		m.grant_horse(v.local_slot, "bramble", "earned")
		for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
			m.body(v.local_slot).mode = &"idle"
			m.body(v.local_slot).place(LJ.ground(v, a.global_position + side), 0.0)
			await _frames(10)
			if bool(m.mount(v.local_slot)["ok"]):
				break
	print("WAY seed %s, %s, %s, %s, season %s, day %d%s" % [opt["seed"], way[1], opt["how"], opt["sky"], ws.season_on_day(ws.day), ws.day, "" if opt["how"] == "foot" or m.is_mounted(v.local_slot) else " NOT MOUNTED"])
	if float(opt["played"]) > 0.0:
		var st := WildEncounterLog.of(v.session).slot(v.local_slot)
		st["play_s"] = float(st["play_s"]) + float(opt["played"])
		st["walked_m"] = float(st["walked_m"]) + float(opt["played"])
		if not (st.get("evening", {}) as Dictionary).is_empty():      # and that it is not his first day: the world's own first meeting holds the others back then
			st["evening"]["from_min"] = roundi(WildEncounters.now_min(v)) - 1440
	known.clear()
	minute = {}
	sounds = {}
	var wall := Time.get_ticks_msec()
	var last := a.global_position
	var k := 1
	var n := 0
	var stuck := 0
	var harness := 0
	var tried := {}
	Input.action_press(&"move_forward")
	if opt["how"] == "horse":
		Input.action_press(&"sprint")
	while k < pts.size() and t < float(opt["play"]) * 60.0:
		var q := pts[k]
		if _xz(a.global_position).distance_to(q) < 4.0:
			k += 1
			continue
		v.player_ctrl.cam_yaw = atan2(-(q.x - a.global_position.x), -(q.y - a.global_position.z))
		await physics_frame
		n += 1
		t = n / 60.0
		var step := _xz(a.global_position).distance_to(_xz(last))
		last = a.global_position
		walked += step if step < 2.0 else 0.0
		if n % 15 == 0:
			_look()
		var ld := (ValleyLife.of(v).provider("wild") as WildEncounters).last_draw
		if ld.has("from") and str(ld["from"]) != str(_draw_from):
			_draw_from = ld["from"]
			var said_why := String(ld.get("reason", ""))
			why[said_why] = int(why.get(said_why, 0)) + 1
			if said_why == "drawn":
				stood.append([roundi(t), ld["kind"]])
			var said_we := _weather_says(said_why)
			why_we[said_we] = int(why_we.get(said_we, 0)) + 1
		if n % 3600 == 0:
			_close_minute()
			if WeatherActs.state(v) != String(sky[0]):
				v.set_live_weather(String(sky[0]))                        # HARNESS: held
		if v._is_any_modal_open():
			var ids := LJ.card_ids(v)
			if not ids.is_empty():
				_new("asked", "card" + str(ids) + str(roundi(t)), "a card: %s" % ", ".join(ids))
				if not await LJ.answer_official(self, v):
					LJ.press_card(v, ids[-1])
			else:
				await LJ.press(self, v, &"ui_cancel")
			await _frames(4)
		var e := (ValleyLife.of(v).provider("wild") as WildEncounters).live_of(v.local_slot)
		if not e.is_empty() and String(e["state"]) == "waiting" and not tried.has(e["id"]) and _xz(e["pos"]).distance_to(_xz(a.global_position)) < 4.0:
			tried[e["id"]] = true
			await LJ.press(self, v, &"interact")
		stuck = stuck + 1 if step < 0.01 else 0
		if stuck > 240:
			stuck = 0
			harness += 1
			k = mini(k + 2, pts.size() - 1)
			v.world.teleport_player(a, Vector3(pts[k].x, v.world.ground_y_at(pts[k].x, pts[k].y) + 0.1, pts[k].y))      # HARNESS: he stuck
			last = a.global_position
		if a.is_down() or v._downed_t >= 0.0:
			print("DOWN at ", a.global_position)
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	if n % 3600 > 600:
		_close_minute()
	_gap(gaps, last_new)
	_gap(deed_gaps, last_deed)
	var empty := rows.filter(func(r: Dictionary) -> bool: return r.keys().all(func(c: String) -> bool: return c == "small")).size()
	print("SUM %s" % JSON.stringify({"seed": opt["seed"], "way": way[1], "how": opt["how"], "sky": opt["sky"], "play_s": roundi(t), "walked_m": roundi(walked), "arrived": k >= pts.size(), "minutes": rows.size(),
		"empty_minutes": empty, "gaps_over_2min": gaps, "nothing_to_answer_over_2min": deed_gaps, "met": _count("met"), "seen": _count("seen"), "told": _count("told"), "said": _count("said"), "asked": _count("asked"), "stuck": harness, "stood": stood, "road_says": why, "weather_says": why_we,
		"wall_s": (Time.get_ticks_msec() - wall) / 1000}))
	await LJ.finish(self, j)
	quit(0)


func _count(c: String) -> int:
	var n := 0
	for r: Dictionary in rows:
		n += (r.get(c, []) as Array).size()
	return n
