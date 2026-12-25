extends SceneTree
## Cloud WE, a driver and no gate: one day in each season on the road from home to the second village of the open country, by the keys (W and
## Shift held, the mouse steering), from New Journey (docs/cloud/we/country_days.md). It prints what he meets: who is on the road and in the
## village and what the weather makes of them, fires, roofs, the ground, the river, what he is told, and whether a load keeps it.
##   seed=1  seasons=spring,summer,autumn,winter  m=4000 (metres a day at most)  preset=old_empire
## The day's weather is the season's own (spring rain, summer storm, autumn fog, winter snow): the first forenoon that brings it by itself; if
## none does before the season is over it is set (said so in the line).
## godot --headless --fixed-fps 60 --path game --script res://tests/we/we_country_days.gd -- seed=1

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const WANT := {"spring": ["rain"], "summer": ["storm"], "autumn": ["fog"], "winter": ["snow", "blizzard"]}
const SEE_M := 70.0

var v: LivingValley = null
var opt := {"preset": "old_empire", "seed": "1", "seasons": "spring,summer,autumn,winter", "m": "4000"}
var said: Array[String] = []
var met := {}                        # what -> {state: how many different ones}
var ids := {}
var roofs := {}                       # the roofs passed in foul weather
var most := {"wet": 0.0, "cold": 0.0}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _count(what: String, state: String, id: String) -> void:
	var key := what + "|" + state + "|" + id
	if ids.has(key):
		return
	ids[key] = true
	if not met.has(what):
		met[what] = {}
	met[what][state] = int(met[what].get(state, 0)) + 1


## The way from home to the second village: [points, its name, its record].
func _way(rl: RoadLife) -> Array:
	var net := rl.net()
	var home := "hub"
	var recs := {}
	for rec: Dictionary in v.world.region.design.settlement_recs:
		recs[String(rec.get("hamlet_id", ""))] = rec
	var far: Array = []
	for sid: int in net["sids"]:
		var node := String(net["sids"][sid])
		if node == home:
			continue
		var w := RoadRoutes.way(net, home, node)
		if not w.is_empty():
			far.append([RoadRoutes.length(w), sid, node, w])
	far.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	print("     villages by road: ", far.map(func(f: Array) -> String: return "%s %.0f m" % [f[2], f[0]]), " nodes ", (net["ways"] as Dictionary).keys().size())
	if far.is_empty():
		return []
	var to: Array = far[mini(1, far.size() - 1)]
	var pts := PackedVector2Array()
	for leg: Dictionary in to[3]:
		var p: PackedVector2Array = (rl.roads(v)[leg["road"]]["pts"] as PackedVector2Array).duplicate()
		if not bool(leg["fwd"]):
			p.reverse()
		pts.append_array(p)
	var rec2: Dictionary = {}
	for r: Dictionary in v.world.region.design.settlement_recs:
		if rec2.is_empty() or (r["pos"] as Vector2).distance_to(pts[-1]) < (rec2["pos"] as Vector2).distance_to(pts[-1]):
			rec2 = r
	return [pts, String(rec2.get("name", to[2])), rec2]


func _look() -> void:
	var me := v.player_actor.global_position
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	for p: Dictionary in rl.near():
		if _xz(p["pos"]).distance_to(_xz(me)) < SEE_M:
			_count("road party", "%s %s" % [p["kind"], p["state"]], String(p["sid"]))
	var tv := v.ai_director.roadside_travellers
	if tv != null and tv.tv != null:
		for d: Array in tv.drawn:
			var ag: Dictionary = tv.tv.roster[int(d[0])]
			if float(d[1]) < SEE_M:
				_count("roadside roster", "%s %s" % [ag["kind"], "stands" if tv.waits and String(ag["kind"]) != "patrol" else "walks"], str(d[0]))
	for b: Dictionary in v.ai_director.traffic.roster() if v.ai_director.traffic != null else []:
		if b.has("pos") and _xz(b["pos"]).distance_to(_xz(me)) < SEE_M:
			_count("home's traffic", String(b.get("type", "")), str(b.get("id", "")))
	var wl := ValleyLife.of(v).provider("wayside") as WaysideLife
	if wl != null:
		for sc: Dictionary in wl.scenes_now(v):
			if (sc["pos"] as Vector2).distance_to(_xz(me)) < SEE_M:
				_count("wayside", "%s%s" % [sc["kind"], " with a fire" if bool(sc["fire"]) else ""], String(sc["id"]))
	for a: WildlifeHerds.Animal in v.ai_director.wildlife.animals:
		if a.pos.distance_to(_xz(me)) < SEE_M:
			_count("beasts", "%s %s" % [a.species, "under a tree" if a.open != Vector2.INF else ["out", "wary", "flees"][a.state]], str(a.id))
	if v.ai_director.region_fauna != null:
		for f: Dictionary in v.ai_director.region_fauna.drawn:
			if String(f["cls"]) == "ground" and float(f["d"]) < SEE_M:
				_count("beasts of the land", String(f["kind"]), str(f["id"]))
	for y: YardAnimals in v.ai_director._yards():
		for b2: YardAnimals.Beast in y.beasts:
			if y.settlement != "" and b2.pos.distance_to(_xz(me)) < SEE_M:
				_count("village beasts", "%s %s" % [b2.species, "under a roof" if y.under_roof(b2) else "out"], y.settlement + str(b2.get_instance_id()))
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	var damp := WeatherActs.damp01(v)
	for id: String in pl.bodies.rows:
		if not pl.bodies.is_up(id) or _xz(pl.bodies.rows[id]["pos"]).distance_to(_xz(me)) > 160.0:
			continue
		var kind := String(pl.bodies.rows[id]["kind"])
		if not (pl.bodies.made_of(id).get("flames", []) as Array).is_empty():
			_count("place's fire", "%s at damp %.1f" % [kind, damp], id)
		var dry := ValleyShelter.dry_spots(pl.bodies, id)
		if not dry.is_empty():
			_count("roof", kind, id)
			if ValleyShelter.asks(v) != &"":
				var d := _xz(dry[0]["pos"]).distance_to(_xz(me))
				var seen := pl.sees(v, dry[0]["pos"], 160.0 * WeatherActs.sight(v, -1.0), PoiBody.tall_m(kind))
				var r: Dictionary = roofs.get_or_add(id, {"kind": kind, "least_m": INF, "seen": 0, "why": {}, "asked_in": ValleyShelter._asked_in(pl, id)})
				r["least_m"] = minf(r["least_m"], roundf(d))
				if bool(seen["seen"]):
					r["seen"] += 1
					var sky := ValleyOpenSky.of(v)
					var not_told := "in town" if ValleyShelter._in_town(v) else ("under a roof" if bool(ValleyShelter.of(v).now["roof"]) else ("a sign just before" if sky._quiet > 0.0 else ("other words up" if sky._others_speak(v) else "")))
					r[not_told] = int(r.get(not_told, 0)) + 1
				else:
					r["why"][seen.get("why", "")] = true


func _ground() -> String:
	var ws := v.session.weather_sim
	var land := ws.surface_land()
	var g := ws.ground_seen(land)
	var drawn := Color()
	var look: Object = v.world.region.get(&"look")
	if look != null and (look.get(&"slot_ids") as Array).has(land):
		drawn = (look.get(&"weather") as Dictionary).get((look.get(&"slot_ids") as Array).find(land), Color())
	return "%s %s: soak %.2f snow %.2f ice %.2f; handed to the look: snow %.2f wet %.2f; river %.2f; pace afoot %.2f mounted %.2f; sight %.2f" % [land, WeatherActs.state(v), g[0] / 10000.0, g[1] / 10000.0,
		g[2] / 10000.0, drawn.r, drawn.g, WeatherActs.river01(v), WeatherActs.pace(v), WeatherActs.pace(v, WeatherActs.MOUNT), WeatherActs.sight(v)]


func _village(rec: Dictionary) -> String:
	var id := String(rec["id"])
	var out := 0
	var well := 0
	var inside := 0
	for a: SettlementCrowd.Agent in v.ai_director.settlements._all:
		if String(a.town.rec["id"]) != id:
			continue
		if a.phase == SettlementCrowd.PH_INDOORS:
			inside += 1
			continue
		out += 1
		well += 1 if a.phase == SettlementCrowd.PH_AT and bool((a.spots[a.entry] as Dictionary).get("well", false)) else 0
	var h := v.ai_director.weather_life.hamlet
	return "%d out (%d at the well), %d in; washing in %s, shutters to %s" % [out, well, inside, h.washing_in(), h.shut()]


func _what_holds() -> Dictionary:
	var ws := v.session.weather_sim
	var parties: Array = []
	for p: Dictionary in (ValleyLife.of(v).provider("roadlife") as RoadLife).near():
		parties.append("%s %s" % [p["sid"], p["state"]])
	parties.sort()
	return {"land": ws.surface_land(), "state": WeatherActs.state(v), "ground": Array(ws.ground_seen(ws.surface_land())), "minute": ValleyOrientation.visible_minute(v), "parties": parties,
		"river": WeatherActs.river01(v), "turns_in": ws.land_turn_tick - ws.current_tick if ws.land_turn_tick > 0 else 0, "asks": String(v.ai_director.weather_life.shelter)}


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	for s: String in OS.get_cmdline_user_args():
		opt[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var j := await ZJ.begin(self, "we_days_" + String(opt["seed"]), String(opt["preset"]), int(opt["seed"]), "market_craft", {"time.days_per_season": 30})
	v = j.get("v")
	if not bool(j["ok"]) or v.world.region == null:
		print("no journey: ", j.get("error"))
		quit(1)
		return
	await _frames(60)
	var hook := v.hud.shown_hook
	v.hud.shown_hook = func(t: String) -> void:
		said.append(t)
		if hook.is_valid():
			hook.call(t)
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	var m := ValleyMounts.of(v)
	m.grant_horse(v.local_slot, "bramble", "earned")
	var way := _way(rl)
	if way.is_empty():
		print("no village by road")
		quit(1)
		return
	for season: String in String(opt["seasons"]).split(","):
		await _day(season, way, m)
	await LJ.finish(self, j)
	quit(0)


func _day(season: String, way: Array, m: ValleyMounts) -> void:
	var ws := v.session.weather_sim
	var a := v.player_actor
	if m.is_mounted(v.local_slot):
		m.dismount(v.local_slot, true)
	LJ.stand(v, v.world.player_spawn)                # HARNESS: home again
	await _frames(10)
	while v.world.is_held(a):
		await process_frame
	ValleyOrientation.pass_minutes(v, int(fposmod(9.0 - WildEncounters.hour_of(v), 24.0) * 60.0))
	var set_by_hand := false
	var in_it := 0
	while not (ws.season_on_day(ws.day) == season and WeatherActs.state(v) in WANT[season]):      # HARNESS: the days before
		if ws.season_on_day(ws.day) == season:
			in_it += 1
			if in_it > 24:
				v.set_live_weather(String(WANT[season][0]))
				set_by_hand = true
				break
		ValleyOrientation.pass_minutes(v, 1440)
		await _frames(2)
	v.apply_live_weather_to_scene()
	await _frames(30)
	print("DAY seed %s, %s, day %d%s, to %s" % [opt["seed"], season, ws.day, " (weather set by hand)" if set_by_hand else "", way[1]])
	print("     at home:   ", _ground())
	a.vitals.hp = a.vitals.max_hp
	v.session.needs.warm_and_dry(v.local_slot)
	met.clear()
	ids.clear()
	roofs.clear()
	most = {"wet": 0.0, "cold": 0.0}
	said.clear()
	var pts: PackedVector2Array = way[0]
	LJ.stand(v, Vector3(pts[0].x, 0, pts[0].y))
	await _frames(10)
	while v.world.is_held(a):
		await process_frame
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		m.body(v.local_slot).mode = &"idle"
		m.body(v.local_slot).place(LJ.ground(v, a.global_position + side), 0.0)
		await _frames(10)
		if bool(m.mount(v.local_slot)["ok"]):
			break
	var last := a.global_position
	var ridden := 0.0
	var low := a.vitals.hp
	var k := 1
	var n := 0
	var stuck := 0
	var stucks: Array = []
	var states := {}
	var loaded := false
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while k < pts.size() and ridden < float(opt["m"]):
		var q := pts[k]
		if _xz(a.global_position).distance_to(q) < 4.0:
			k += 1
			continue
		v.player_ctrl.cam_yaw = atan2(-(q.x - a.global_position.x), -(q.y - a.global_position.z))
		await physics_frame
		n += 1
		var step := _xz(a.global_position).distance_to(_xz(last))
		last = a.global_position
		ridden += step if step < 2.0 else 0.0
		low = minf(low, a.vitals.hp)
		if n % 30 == 0:
			_look()
			var ns: Dictionary = v.session.needs.state_of(v.local_slot)
			most["wet"] = maxf(most["wet"], float(ns["wetness"]))
			most["cold"] = maxf(most["cold"], float(ns["cold"]))
			var st := "%s %s" % [ws.surface_land(), WeatherActs.state(v)]
			if not states.has(st):
				states[st] = roundi(ridden)
		if not loaded and ridden > total * 0.38:
			loaded = true
			Input.action_release(&"move_forward")
			Input.action_release(&"sprint")
			await _load_here(m)
			a = v.player_actor
			ws = v.session.weather_sim
			last = a.global_position
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
		stuck = stuck + 1 if step < 0.01 else 0
		if stuck > 180:
			stuck = 0
			stucks.append("%.0f, %.0f%s" % [a.global_position.x, a.global_position.z, " (a card)" if v._is_any_modal_open() else ""])
			if v._is_any_modal_open():
				await LJ.press(self, v, &"ui_cancel")
			else:
				k = mini(k + 2, pts.size() - 1)
				v.world.teleport_player(a, Vector3(pts[k].x, v.world.ground_y_at(pts[k].x, pts[k].y) + 0.1, pts[k].y))      # HARNESS: he stuck
			last = a.global_position
		if a.is_down() or v._downed_t >= 0.0:
			print("     DOWN at ", a.global_position)
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _frames(300)
	_look()
	print("     rode %.0f m of %.0f in %.0f s, health at the lowest %.0f; stuck %s" % [ridden, total, n / 60.0, low, stucks])
	print("     weather on the way: ", states)
	print("     there:     ", _ground())
	print("     the village: ", _village(way[2]))
	for what: String in met:
		print("     met, %s: %s" % [what, met[what]])
	var st2: Dictionary = v.session.needs.state_of(v.local_slot)
	print("     he is: wet %.0f, cold %.0f; at the most %s" % [float(st2["wetness"]), float(st2["cold"]), most])
	print("     roofs passed in foul weather: ", roofs.values())
	for t: String in said:
		print("     told: ", t.replace("\n", " / "))


## F5 and F9 on the road: what is there after it that was there before.
func _load_here(m: ValleyMounts) -> void:
	for _i in 300:
		await physics_frame
		if absf(m.body(v.local_slot).speed) < 0.2:
			break
	await _frames(30)
	var before := _what_holds()
	var ch := v.session.chronicle.get_instance_id()
	await LJ.press(self, v, &"quick_save")
	await _frames(40)
	await LJ.press(self, v, &"quick_load")
	for _i in 6000:
		if v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch and v._ready_done and not v.world.is_held(v.player_actor):
			break
		await process_frame
	await _frames(60)
	var after := _what_holds()
	var odd: Array = []
	for k: String in before:
		if str(before[k]) != str(after[k]):
			odd.append("%s: %s -> %s" % [k, before[k], after[k]])
	print("     F5 and F9 on the way: ", "all as it was" if odd.is_empty() else str(odd), "" if m.is_mounted(v.local_slot) else " (he is off the horse)")
	if not m.is_mounted(v.local_slot):
		m.mount(v.local_slot)
