extends SceneTree
## Cloud WE, a driver and no gate: one day in each season out in the open country, by keys on horseback along the roads from Belorgard to the second village.
## Each day is the first of its season on which the weather asked for falls there by itself (spring rain, summer storm, autumn fog, winter snow); where none comes
## in 26 days it is set, and that is written. Halfway he saves and loads. At the village he looks at it in the weather, then the sky is cleared (written) and he looks again.
## Prints one line a season with what he met: how the people, carts, herds, fires, river, snow and shelter on his way were.
##   seed=1  seasons=spring,summer,autumn,winter  m=1500
## godot --headless --fixed-fps 60 --path game --script res://tests/we/we_four_seasons.gd -- seed=1

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const WANT := {"spring": ["rain"], "summer": ["storm"], "autumn": ["fog"], "winter": ["snow", "blizzard"]}

var v: LivingValley = null
var opt := {"seed": "1", "seasons": "spring,summer,autumn,winter", "m": "1500", "preset": "old_empire"}
var said: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _until(ok: Callable, secs: float) -> bool:
	for _i in int(secs * 60.0):
		if ok.call():
			return true
		await process_frame
	return false


func _flat(a: Vector3) -> Vector2:
	return Vector2(a.x, a.z)


## The way by road from `a` to `b`: every road's points, joined where two roads come within 16 m.
func _way(roads: Dictionary, a: Vector2, b: Vector2) -> PackedVector2Array:
	var g := AStar2D.new()
	var cells := {}
	var n := 0
	for id: String in roads:
		var r: Dictionary = roads[id]
		var s := float(r["s0"])
		var last := -1
		var end := float(r["s1"])
		while s <= end:
			var p: Vector2 = WildEncounters._road_xz(r, s)
			g.add_point(n, p)
			if last >= 0:
				g.connect_points(last, n)
			var c := Vector2i((p / 16.0).floor())
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					for o: int in cells.get(c + Vector2i(dx, dz), []):
						if g.get_point_position(o).distance_to(p) < 16.0:
							g.connect_points(o, n)
			if not cells.has(c):
				cells[c] = []
			(cells[c] as Array).append(n)
			last = n
			n += 1
			s = end if s < end and s + 7.0 > end else s + 7.0      # its very end too: there the next one begins
	# From wherever near `a` one gets nearest to `b`: of the points within 260 m of it those whose road really leads there.
	var to := g.get_closest_point(b)
	var best := PackedVector2Array()
	var least := INF
	for pid in g.get_point_ids():
		if g.get_point_position(pid).distance_to(a) > 260.0 or pid % 5 != 0:
			continue
		var w := g.get_point_path(pid, to, false)
		if w.is_empty():
			continue
		var long := 0.0
		for i in range(1, w.size()):
			long += w[i].distance_to(w[i - 1])
		long += g.get_point_position(pid).distance_to(a)
		if long < least:
			least = long
			best = w
	if best.is_empty():
		print("  no road from the first to the second: %d points, nearest to it %s" % [n, g.get_point_position(to).round()])
		for id: String in roads:
			print("    %s %s %.0f to %.0f: %s .. %s" % [id, roads[id].get("klass", ""), float(roads[id]["s0"]), float(roads[id]["s1"]), WildEncounters._road_xz(roads[id], float(roads[id]["s0"])).round(), WildEncounters._road_xz(roads[id], float(roads[id]["s1"])).round()])
	return best


func _yard(id: String) -> YardAnimals:
	for y: YardAnimals in v.ai_director._yards():
		if y.settlement == id:
			return y
	return null


## The village as he sees it: {out, well, under, roofs, washing_in, shut}.
func _village(rec: Dictionary) -> Dictionary:
	var out := {"out": 0, "well": 0, "under": 0, "stalls": 0, "washing_in": v.ai_director.weather_life.hamlet.washing_in(), "shut": v.ai_director.weather_life.hamlet.shut()}
	for a: SettlementCrowd.Agent in v.ai_director.settlements._all:
		if String(a.town.rec["id"]) == String(rec["id"]) and a.phase != SettlementCrowd.PH_INDOORS and not a.on_duty:
			out["out"] += 1
			out["well"] += 1 if a.phase == SettlementCrowd.PH_AT and bool((a.spots[a.entry] as Dictionary).get("well", false)) else 0
	var y := _yard(String(rec["id"]))
	if y != null:
		out["stalls"] = y._stalls.size()
		for b: YardAnimals.Beast in y.beasts:
			out["under"] += 1 if y.under_roof(b) else 0
	return out


## What stands about him now, gathered over the ride.
func _look(seen: Dictionary, pl: ValleyPlaces) -> void:
	var me := v.player_actor.global_position
	var needs: Dictionary = v.session.needs.state_of(v.local_slot)
	seen["wet"] = maxf(float(seen.get("wet", 0.0)), float(needs["wetness"]))
	seen["cold"] = maxf(float(seen.get("cold", 0.0)), float(needs["cold"]))
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	for q: Dictionary in rl.near():
		if (q["pos"] as Vector3).distance_to(me) < 60.0:
			var k := String(q["sid"])
			var was: Array = (seen["parties"] as Dictionary).get(k, [String(q["kind"]), q["pos"], 0.0, false])
			was[2] = maxf(float(was[2]), (was[1] as Vector3).distance_to(q["pos"]))
			was[3] = bool(was[3]) or String(q.get("state", "")) == "shelter"
			if bool(q.get("chronicle", false)):
				was[0] = "the history's " + String(q["kind"])
			seen["parties"][k] = was
	var ways := ValleyLife.of(v).provider("wayside") as WaysideLife
	for sc: Dictionary in ways.scenes_now(v):
		if (sc["pos"] as Vector2).distance_to(_flat(me)) < 60.0:
			seen["wayside"][String(sc["id"])] = String(sc["kind"]) + (" with a fire" if bool(sc.get("fire", false)) else "")
			if String(sc["kind"]) == "charcoal" or bool(sc.get("fire", false)):
				var b: Dictionary = ways._bodies.get(String(sc["id"]), {})
				var smoke: Node = (b["root"] as Node).get_node_or_null(^"Smoke") if not b.is_empty() else null
				seen["fires"][String(sc["id"])] = "%s, smoke %s" % [sc["kind"], (smoke as CPUParticles3D).emitting if smoke is CPUParticles3D else "none"]
	var w := WaysideLife._wildlife(v)
	if w != null:
		for a: WildlifeHerds.Animal in w.animals:
			if a.pos.distance_to(_flat(me)) < 80.0:
				seen["herds"][a.herd] = a.species
	var best := INF
	for id: String in pl.bodies.rows:
		if pl.bodies.is_up(id) and not ValleyShelter.dry_spots(pl.bodies, id).is_empty():
			best = minf(best, _flat(pl.bodies.rows[id]["pos"]).distance_to(_flat(me)))
	(seen["roof_m"] as Array).append(best)
	var look: RegionBiomeLook = v.world.region.look
	var ov: Object = v.world.overworld
	if look != null and ov != null:
		var mat := int(v.world.ground_mat_at(me.x, me.z)) if v.world.has_method(&"ground_mat_at") else 0
		seen["snow_road"] = maxf(float(seen["snow_road"]), look.snow_at(me.x, me.y, me.z, mat * 4 + 1))
		seen["snow_land"] = maxf(float(seen["snow_land"]), look.snow_at(me.x, me.y, me.z, VoxelTerrainField.Mat.MEADOW * 4 + 1))


func _sky_now() -> Array:
	var ws := v.session.weather_sim
	return [WeatherActs.state(ws), ws.surface_land(), ws.season_on_day(ws.day), snappedf(WeatherActs.river01(ws), 0.01), snappedf(WeatherActs.mud01(ws), 0.01), snappedf(WeatherActs.snow01(ws), 0.01), roundi(WeatherActs.air_c(ws))]


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	for s: String in OS.get_cmdline_user_args():
		opt[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var j := await ZJ.begin(self, "we_four_seasons_" + String(opt["seed"]) + String(opt["seasons"]).left(6), String(opt["preset"]), int(opt["seed"]), "market_craft", {"time.days_per_season": 30, "time.start_season": "spring"})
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
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var m := ValleyMounts.of(v)
	m.grant_horse(v.local_slot, "bramble", "earned")
	var recs: Array = (v.world.region.design.settlement_recs as Array).duplicate()
	recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector2).length() < (b["pos"] as Vector2).length())
	var rec: Dictionary = recs[1]
	var roads := (ValleyLife.of(v).provider("wild") as WildEncounters).roads(v)
	var way := _way(roads, Vector2.ZERO, rec["pos"])
	var long := 0.0
	for i in range(1, way.size()):
		long += way[i].distance_to(way[i - 1])
	print("WAY seed %s: to %s at %s, %.0f m by road, it ends %.0f m from its middle" % [opt["seed"], rec["id"], (rec["pos"] as Vector2).round(), long, way[-1].distance_to(rec["pos"]) if not way.is_empty() else -1.0])
	if way.size() < 10 or opt.has("way"):
		await LJ.finish(self, j)
		quit(1)
		return
	for season: String in String(opt["seasons"]).split(","):
		await _season(season, way, rec, pl, m)
	await LJ.finish(self, j)
	quit(0)


func _to_hour(h: float) -> void:
	ValleyOrientation.pass_minutes(v, int(fposmod(h - WildEncounters.hour_of(v), 24.0) * 60.0))
	await _frames(20)
	v.apply_live_weather_to_scene()


func _season(season: String, way: PackedVector2Array, rec: Dictionary, pl: ValleyPlaces, m: ValleyMounts) -> void:
	var ws := v.session.weather_sim
	var a := v.player_actor
	m = ValleyMounts.of(v)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	v.set_live_weather("auto")
	if m.is_mounted(v.local_slot):
		m.dismount(v.local_slot, true)
	# he begins where the road has left Belorgard's own page of streets
	var i := 0
	while i < way.size() - 2 and way[i].length() < 150.0:
		i += 1
	LJ.stand(v, Vector3(way[i].x, 0.0, way[i].y))                    # HARNESS: set down on the road outside Belorgard
	await _until(func() -> bool: return not v.world.is_held(a), 60.0)
	await _to_hour(9.0)
	var guard := 0
	while ws.season_on_day(ws.day).to_lower() != season and guard < 130:
		ValleyOrientation.pass_minutes(v, 1440)
		guard += 1
		await _frames(2)
	var days := 0
	while WeatherActs.state(v) not in (WANT[season] as Array) and days < 26 and ws.season_on_day(ws.day).to_lower() == season:
		ValleyOrientation.pass_minutes(v, 1440)
		days += 1
		await _frames(3)
		v.apply_live_weather_to_scene()
	var forced := WeatherActs.state(v) not in (WANT[season] as Array)
	if forced:
		v.set_live_weather(String(WANT[season][0]))
	await _frames(60)
	v.session.needs.warm_and_dry(v.local_slot)
	a.vitals.hp = a.vitals.max_hp
	said.clear()
	var sky0 := _sky_now()
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		m.body(v.local_slot).mode = &"idle"
		m.body(v.local_slot).place(LJ.ground(v, a.global_position + side), 0.0)
		await _frames(10)
		if bool(m.mount(v.local_slot)["ok"]):
			break
	var seen := {"parties": {}, "wayside": {}, "fires": {}, "herds": {}, "roof_m": [], "snow_road": 0.0, "snow_land": 0.0}
	var ridden := 0.0
	var pushed := 0
	var saved := ""
	var last := a.global_position
	var stuck := 0
	var tick := 0
	var half := mini(way.size() - 1, i + (way.size() - i) / 2)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while i < way.size() and ridden < float(opt["m"]):
		var q := way[i]
		if _flat(a.global_position).distance_to(q) < 6.0:
			i += 1
			if i == half and saved == "":
				Input.action_release(&"move_forward")
				Input.action_release(&"sprint")
				saved = await _over_a_load(m)
				a = v.player_actor                                        # the journey that was loaded has its own of everything
				m = ValleyMounts.of(v)
				pl = ValleyLife.of(v).provider("places") as ValleyPlaces
				last = a.global_position
				Input.action_press(&"move_forward")
				Input.action_press(&"sprint")
			continue
		v.player_ctrl.cam_yaw = atan2(-(q.x - a.global_position.x), -(q.y - a.global_position.z))
		await physics_frame
		tick += 1
		if tick % 60 == 0:
			_look(seen, pl)
		var step := _flat(a.global_position).distance_to(_flat(last))
		last = a.global_position
		ridden += step if step < 2.0 else 0.0
		stuck = stuck + 1 if step < 0.01 else 0
		if stuck > 180:
			stuck = 0
			pushed += 1
			var card := (v.hud_orchestrator.interaction_card_owner as Object) if v._is_any_modal_open() and v.hud_orchestrator.interaction_card_owner != null else null
			if card != null and is_instance_valid(card) and card.has_method(&"dismiss"):
				card.call(&"dismiss")
			i = mini(i + 2, way.size() - 1)
			v.world.teleport_player(a, Vector3(way[i].x, v.world.ground_y_at(way[i].x, way[i].y) + 0.1, way[i].y))      # HARNESS: he stuck
			await _frames(30)
			last = a.global_position
			if pushed > 25:
				break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	var c: Vector2 = rec["pos"]
	var arrived := _flat(a.global_position).distance_to(c)
	if arrived > 60.0:
		LJ.stand(v, Vector3(way[-1].x, 0.0, way[-1].y))              # HARNESS: the rest of the way
		await _until(func() -> bool: return not v.world.is_held(a), 60.0)
	await _until(func() -> bool: return _yard(String(rec["id"])) != null and _yard(String(rec["id"]))._byre_todo.is_empty(), 40.0)
	if WeatherActs.state(v) not in (WANT[season] as Array):
		v.set_live_weather(String(WANT[season][0]))                  # HARNESS: it had turned on the way
	await _frames(60 * 60)
	var in_it := _village(rec)
	v.set_live_weather("clear")
	await _frames(60 * 60)
	var after := _village(rec)
	v.set_live_weather("auto")
	var roofs: Array = seen["roof_m"]
	var close := roofs.filter(func(d: float) -> bool: return d <= 160.0).size()
	var fair := roofs.filter(func(d: float) -> bool: return d <= 300.0).size()
	print("SEASON seed %s %s%s: sky %s, then %s | ridden %.0f m, pushed on %d times, short of the village %.0f m | on the road %s | beside it %s | fires %s | herds %s | a roof within 160 m on %d of 100, within 300 m on %d of 100 | snow on the road %.2f, on the land %.2f | wet %.0f cold %.0f | F9: %s | the village in it %s, after %s | told %s" % [
		opt["seed"], season, " (weather SET)" if forced else "", sky0, _sky_now(), ridden, pushed, arrived,
		(seen["parties"] as Dictionary).values().map(func(x: Array) -> String: return "%s%s" % [x[0], " stands at the verge" if bool(x[3]) else ""]), (seen["wayside"] as Dictionary).values(), (seen["fires"] as Dictionary).values(), (seen["herds"] as Dictionary).values(),
		roundi(100.0 * close / maxi(1, roofs.size())), roundi(100.0 * fair / maxi(1, roofs.size())), float(seen["snow_road"]), float(seen["snow_land"]),
		float(seen.get("wet", 0.0)), float(seen.get("cold", 0.0)), saved, in_it, after, said])


## F5 and F9 where he stands: is it the same weather, ground and season? "same", or what is not.
func _over_a_load(m: ValleyMounts) -> String:
	var before := _sky_now()
	var on_her := m.is_mounted(v.local_slot)
	var ch := v.session.chronicle.get_instance_id()
	await LJ.press(self, v, &"quick_save")
	await _frames(40)
	await LJ.press(self, v, &"quick_load")
	var ok := await _until(func() -> bool: return v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch and v._ready_done and not v.world.is_held(v.player_actor), 90.0)
	await _frames(60)
	var after := _sky_now()
	var out := "same" if str(before) == str(after) else "%s, now %s" % [before, after]
	return out + ("" if ok else " (no load)") + ("" if on_her == ValleyMounts.of(v).is_mounted(v.local_slot) else " (was mounted %s)" % on_her)
