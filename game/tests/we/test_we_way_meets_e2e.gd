extends SceneTree
## Cloud WE: what the weather makes of the road between two places (ValleyWayMeets, docs/cloud/we/between.md), from New Journey with the country
## on, by keys: W held along a road, E at whoever stands there, the card's own buttons, F5 and F9. Three parts; without part= all of them:
##   part=mud   WJ1 in deep mud a cart stands on the road; WJ2 F5, F9: the same one, named the same, at the same spot; WJ3 a shoulder to the wheel:
##              paid, half an hour gone, muddy, the name kept, not a second cart that day; WJ4 F5, F9: still so; WJ5 the next fair day the carter
##              stands there again and says what it was; the thanks are taken and it is done
##   part=fog   WJ6 a bell is heard in the fog long before anybody can be spoken with; WJ7 a sheep stolen; WJ8 the next fair day the shepherd wants it back:
##              paid, and it is done; WJ9 somebody not spoken with goes home when the fog has lifted
##   part=spots WJ10 rain: under a tree; a storm: under a tree; the river up: at a bridge; frost: a fire off the road. Each stands where the words say,
##              has its card and takes an answer
##   part=ride  WJ12 in the saddle, in fog, along the road at a trot: somebody stands before him in time to draw rein. Nothing is called off but the
##              quiet stretch: the road waits for its silence as it does in play. WJ12p planted: with the saddle's own line ("Dismount")
##              counted as words, as it was, nobody is ever set down for a rider
## Planted (WJ0p): with the provider off, as it was, the same walk in the same weather brings none of them.
## The road's quiet stretch is called off for the test (HARNESS), and the ordinary kinds count as met this hour.
## godot --headless --fixed-fps 60 --path game --script res://tests/we/test_we_way_meets_e2e.gd -- part=mud    (some minutes)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
var part := "all"
var sd := 7                            # a country with a bridge on its roads (5 has none in play)
var only := ""                          # only=river: that row of the spots alone
var checks := 0
var fails := 0
var p: Variant = null
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(600)])


func _wild() -> WildEncounters:
	return ValleyLife.of(v).provider("wild") as WildEncounters


func _live() -> Dictionary:
	return _wild().live_of(v.local_slot)


func _st() -> Dictionary:
	return WildEncounterLog.of(v.session).slot(v.local_slot)


func _coin() -> int:
	return int(p.purse())


func _wet() -> float:
	return float(v.session.needs.state_of(v.local_slot)["wetness"])


## HARNESS: the quiet stretch is over, every other kind was met this hour, and nothing had words lately.
func _eager(kind: String, silence := true) -> void:
	var st := _st()
	st["play_s"] = maxf(float(st["play_s"]), 10000.0)
	st["last_play_s"] = 0.0
	st["last_m"] = -1.0e6
	st["last_min"] = 0.0
	st["hold_until_s"] = 0.0
	st["evening"] = {}
	st["memory"] = []
	st["recent"] = {}
	for k: String in WildEncounterDirector.doc()["kinds"]:
		if k != kind:
			st["recent"][k] = float(st["play_s"])
	if not silence:
		return
	var q := ValleyLife.of(v).quiet
	q._deed = -1.0e6
	q._any = -1.0e6


## A road he can walk for 120 m and more with nothing of a town near, and where on it; `near`: one that passes this point.
func _road(near := Vector2.INF) -> Array:
	var roads := _wild().roads(v)
	var best := []
	var least := INF
	for id: String in roads:
		var r: Dictionary = roads[id]
		var s := float(r["s0"]) + 10.0
		while s < float(r["s1"]) - 130.0:
			var a := WildEncounters._road_xz(r, s)
			var ok := true
			for m: float in [0.0, 40.0, 80.0, 120.0]:
				var q := WildEncounters._road_xz(r, s + m)
				ok = ok and not bool(WildEncounters.town_at(v, Vector3(q.x, 0, q.y))["in_town"])
			if ok:
				var d := WildEncounters._road_xz(r, s + 95.0).distance_to(near) if near.is_finite() else 0.0
				if d < least:
					least = d
					best = [r, s]
			s += 10.0
	return best if near == Vector2.INF or least < 30.0 else []


## He walks the road by keys until `kind` stands there: the encounter, or {}.
func _until_met(kind: String, road: Array, seconds := 40.0, still_off := false) -> Dictionary:
	var r: Dictionary = road[0]
	var s: float = road[1]
	var at := WildEncounters._road_xz(r, s)
	LJ.stand(v, Vector3(at.x, 0, at.y))                       # HARNESS: set down on the road
	await p.frames(20)
	await p.set_down()
	_wild()._clear(v, v.local_slot)
	_wild()._last_s.clear()                                   # which way he went before he was set down says nothing
	await p.frames(5)
	Input.action_press(&"move_forward")
	var out := {}
	var said := {}
	var from: Variant = null
	var most := int(seconds * 60.0)
	for n in most:
		if n % 60 == 0:
			_eager(kind)
		var q := WildEncounters._road_xz(r, s + 6.0)
		var a := v.player_actor
		while Vector2(a.global_position.x, a.global_position.z).distance_to(q) < 5.0 and s < float(r["s1"]) - 8.0:
			s += 1.0
			q = WildEncounters._road_xz(r, s + 6.0)
		v.player_ctrl.cam_yaw = atan2(-(q.x - a.global_position.x), -(q.y - a.global_position.z))
		await physics_frame
		if v._is_any_modal_open():
			Input.action_release(&"move_forward")
			await p.close_all()
			Input.action_press(&"move_forward")
		var ld := _wild().last_draw
		if str(ld.get("from")) != str(from):
			from = ld.get("from")
			said[ld.get("reason", "")] = int(said.get(ld.get("reason", ""), 0)) + 1
		var e := _live()
		if not e.is_empty() and String(e["state"]) == "waiting":
			if String(e["kind"]) == kind or still_off:
				out = e
				break
			_wild()._clear(v, v.local_slot)
	Input.action_release(&"move_forward")
	await p.frames(10)
	if out.is_empty():
		var a := v.player_actor.global_position
		print("  nobody: he walked from %s to %s, road %.0f of %.0f m; checks %s; sky %s" % [at.round(), a.snappedf(1.0), s, r["s1"], said, ValleyWayMeets.sky_of(v)])
		for m: float in [20.0, 35.0, 50.0]:
			var q2 := WildEncounters._road_xz(r, float(road[1]) + m)
			var pl := _wild().place_info(v, Vector3(q2.x, 0, q2.y))
			pl["s_dir"] = 1.0
			print("    at %.0f m on %s (%.1f m off): would stand at %s" % [m, pl["road"], pl["dist"], ValleyWayMeets.of(v)._spot(v, _wild(), pl, kind)])
	return out


## Up to them by keys, E, and the card's button `id`. The card's words.
func _answer(e: Dictionary, id: String) -> String:
	await p.close_all()
	await p.walk_keys(e["pos"], 2.2, 30.0)
	p.look_at(e["pos"])
	await p.frames(20)
	var pr: String = LJ.prompt(v)
	if pr == "":
		var a := v.player_actor.global_position
		print("  no prompt: he is at %s, they at %s, %.1f m; there now: %s; held %s, open %s, down %s" % [a.snappedf(0.1), (e["pos"] as Vector3).snappedf(0.1), a.distance_to(e["pos"]), _live().get("state", "nobody"), v.world.is_held(v.player_actor), v._is_any_modal_open(), v.player_actor.is_down()])
	await p.key("E")
	await p.frames(10)
	var words: String = pr + " | " + p.card_text() + " | " + str(p.card_ids())
	var ok: bool = await p.press_card(id)
	await p.frames(20)
	await p.close_all()
	return words if ok else "NOT PRESSED: " + words


func _save_load() -> void:
	await p.close_all()
	await p.key("F5")
	await p.frames(30)
	await p.key("F9")
	await p.frames(60)
	for _i in 4000:
		if v._ready_done and not v.world.is_held(v.player_actor):
			break
		await process_frame
	await p.frames(30)


func _weather(state: String, soak := 0, river := 0) -> void:
	v.set_live_weather(state)
	v.session.weather_sim.ground_soak_bps = soak                 # HARNESS: days of rain, or dry ground
	v.session.weather_sim.ground_river_bps = river
	v.session.weather_sim.ground_snow_bps = 0
	v.session.weather_sim.ground_ice_bps = 0


func _to_hour(h: float, days := 0) -> void:
	ValleyOrientation.pass_minutes(v, days * 1440 + int(fposmod(h - WildEncounters.hour_of(v), 24.0) * 60.0))
	await p.frames(10)


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = a.get_slice("=", 1)
		if a.begins_with("seed="):
			sd = int(a.get_slice("=", 1))
		if a.begins_with("only="):
			only = a.get_slice("=", 1)
	p = QP.new(self, "we_way_" + part)
	var ok: bool = await p.boot(false, "old_empire", sd, {})
	v = p.v if ok else null
	if v == null or v.world == null or v.world.region == null:
		_gate("WJ0", false, "New Journey boots with the country on")
	else:
		await _to_hour(10.0)
		if part in ["mud", "all"]:
			await _mud()
		if part in ["fog", "all"]:
			await _to_hour(10.0, 0 if part == "fog" else 1)
			await _fog()
		if part in ["ride", "all"]:
			await _to_hour(10.0, 0 if part == "ride" else 6)
			await _ride()
		if part in ["spots", "all"]:
			await _to_hour(10.0, 0 if part == "spots" else 1)
			await _spots()
	print("WAY MEETS E2E %s: %d checks, %d failed" % [part, checks, fails])
	await p.finish()
	quit(1 if fails > 0 else 0)


func _mud() -> void:
	var road := _road()
	_weather("clear", 9500)
	ValleyWayMeets.off = true
	var none := await _until_met("sky_cart", road, 15.0, false)
	ValleyWayMeets.off = false
	_gate("WJ0p", none.is_empty(), "planted: with the provider off nothing of the kind stands there")
	var e := await _until_met("sky_cart", road)
	_gate("WJ1", not e.is_empty(), "in deep mud a cart stands on the road", e.get("vars", {}).get("name", ""))
	if e.is_empty():
		return
	var was := RealmRng.canonical_json(WildEncounterLog.pack_live(e).merged({"age_mmin": 0}, true))
	var nm := String(e["vars"]["name"])
	await _save_load()
	e = _live()
	var after := RealmRng.canonical_json(WildEncounterLog.pack_live(e).merged({"age_mmin": 0}, true)) if not e.is_empty() else "nobody"
	_gate("WJ2", after == was, "F5, F9: the same carter at the same spot", "" if after == was else was + "\n" + after)
	_weather("clear", 9500)
	var coin := _coin()
	var t0: int = p.tick()
	var words := await _answer(e, "help")
	var b: Array = (_st().get("way", {}) as Dictionary).get("bonds", [])
	_gate("WJ3", words.contains(nm) and _coin() > coin and p.tick() - t0 >= 29 and _wet() > 50.0 and b.size() == 1 and String(b[0]["name"]) == nm, "a shoulder to the wheel: paid, half an hour gone, wet, the name kept",
		"%d to %d, %d min, wet %.0f, %s; %s" % [coin, _coin(), p.tick() - t0, _wet(), b, words])
	_gate("WJ3b", not RoadWeather.may_come(_st(), "sky_cart", ValleyWayMeets._day(v)), "no second cart that day")
	await _save_load()
	b = (_st().get("way", {}) as Dictionary).get("bonds", [])
	_gate("WJ4", b.size() == 1 and String(b[0]["name"]) == nm and not RoadWeather.may_come(_st(), "sky_cart", ValleyWayMeets._day(v)), "F5, F9: the name and the day are kept", b)
	await _to_hour(10.0, 1)
	_weather("clear")
	e = await _until_met("sky_thanks", road)
	_gate("WJ5", not e.is_empty() and String(e["vars"]["name"]) == nm, "the next fair day the carter stands there again", e.get("vars", {}).get("deed", ""))
	if not e.is_empty():
		coin = _coin()
		words = await _answer(e, "take")
		_gate("WJ5b", words.contains("in to the axle") and _coin() > coin and RoadWeather.again(_st(), ValleyWayMeets._day(v) + 1).is_empty(), "says what it was, thanks him, and it is done", "%d to %d; %s" % [coin, _coin(), words])


func _fog() -> void:
	var road := _road()
	_weather("fog")
	var wm := ValleyWayMeets.of(v)
	var e := await _until_met("sky_fog", road)
	var m := (e["pos"] as Vector3).distance_to(v.player_actor.global_position) if not e.is_empty() else 0.0
	await p.frames(60)
	_gate("WJ6", not e.is_empty() and m > 12.0 and wm.heard > 0 and LJ.prompt(v).find("bell") < 0, "the bell is heard before anybody can be spoken with", "%.0f m off, rung %d times" % [m, wm.heard])
	if e.is_empty():
		return
	var nm := String(e["vars"]["name"])
	var words := await _answer(e, "rob")
	var b: Array = (_st().get("way", {}) as Dictionary).get("bonds", [])
	_gate("WJ7", not b.is_empty() and String(b[-1]["how"]) == "wronged" and String(b[-1]["name"]) == nm, "a sheep stolen in the fog is remembered", "%s; %s" % [b, words])
	await _to_hour(10.0, 1)
	_weather("clear")
	e = await _until_met("sky_grudge", road)
	_gate("WJ8", not e.is_empty() and String(e["vars"]["name"]) == nm, "the next fair day they stand there and want it back", e.get("vars", {}).get("deed", ""))
	if not e.is_empty():
		p.v.session.surfaces.credit_coin(v.local_slot, 50)      # HARNESS: he can pay  # theme-lint: ok (existing one-purse API name)
		var coin := _coin()
		words = await _answer(e, "pay")
		_gate("WJ8b", _coin() < coin and RoadWeather.again(_st(), ValleyWayMeets._day(v) + 1).is_empty(), "paid, and it is done", "%d to %d; %s" % [coin, _coin(), words])
	await _to_hour(10.0, 1)
	_gate("WJ9a", not RoadWeather.may_come(_st(), "sky_fog", ValleyWayMeets._day(v)), "not the same one again so soon")
	await _to_hour(10.0, 5)
	_weather("fog")
	e = await _until_met("sky_fog", road)
	_gate("WJ9", not e.is_empty(), "another day of fog, the bell again")
	if e.is_empty():
		return
	_weather("clear")
	await p.frames(5)
	var stays := not _live().is_empty()
	for _i in 60 * 60:
		if _live().is_empty():
			break
		await physics_frame
	_gate("WJ9b", stays and _live().is_empty(), "the fog has lifted: whoever he has not spoken with goes home, not at once")


## The longest stretch of road with no town on it: [road, from, metres].
func _long_road() -> Array:
	var best := [{}, 0.0, 0.0]
	for id: String in _wild().roads(v):
		var r: Dictionary = _wild().roads(v)[id]
		var from := float(r["s0"]) + 10.0
		var s := from
		while s < float(r["s1"]) - 10.0:
			var q := WildEncounters._road_xz(r, s)
			if bool(WildEncounters.town_at(v, Vector3(q.x, 0, q.y))["in_town"]):
				from = s + 10.0
			elif s - from > float(best[2]):
				best = [r, from, s - from]
			s += 10.0
	return best


func _ride() -> void:
	var road := _long_road()
	var a := v.player_actor
	var m := ValleyMounts.of(v)
	var at := WildEncounters._road_xz(road[0], road[1])
	LJ.stand(v, Vector3(at.x, 0, at.y))                       # HARNESS: set down on the road, a horse beside him
	await p.frames(20)
	await p.set_down()
	m.grant_horse(v.local_slot, "bramble", "earned")
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		m.body(v.local_slot).mode = &"idle"
		m.body(v.local_slot).place(LJ.ground(v, a.global_position + side), 0.0)
		await p.frames(10)
		if bool(m.mount(v.local_slot)["ok"]):
			break
	await p.frames(120)
	_weather("fog")
	ValleyMounts.planted_saddle_speaks = true
	var none := await _ride_along(road)
	ValleyMounts.planted_saddle_speaks = false
	_gate("WJ12p", m.is_mounted(v.local_slot) and none.is_empty(), "planted: with the saddle's line taken for words a rider meets nobody", "%.0f m of road" % road[2])
	var e := await _ride_along(road)
	var d := (e["pos"] as Vector3).distance_to(a.global_position) if not e.is_empty() else 0.0
	_gate("WJ12", m.is_mounted(v.local_slot) and not e.is_empty() and d > 30.0, "a rider meets somebody, and has room to draw rein", "%.0f m before him, %.1f m/s" % [d, m.body(v.local_slot).speed])
	m.dismount(v.local_slot, true)
	await p.frames(90)


## In the saddle from the road's first metre to its last by keys: the first that stands there, or {}.
func _ride_along(road: Array) -> Dictionary:
	var r: Dictionary = road[0]
	var a := v.player_actor
	var hb := ValleyMounts.of(v).body(v.local_slot)
	_wild()._clear(v, v.local_slot)
	_wild()._last_s.clear()
	var s := WildEncounters._road_xz(r, float(road[1])).distance_to(Vector2(a.global_position.x, a.global_position.z))
	var back := s > float(road[2]) * 0.5                     # he is at its far end: home again by the same road
	var end := float(road[1]) if back else float(road[1]) + float(road[2])
	s = float(road[1]) + float(road[2]) if back else float(road[1])
	var way := -1.0 if back else 1.0
	Input.action_press(&"move_forward")
	var out := {}
	for n in 60 * 240:
		if n % 60 == 0:
			_eager("sky_fog", false)
		var q := WildEncounters._road_xz(r, s + way * 8.0)
		while Vector2(a.global_position.x, a.global_position.z).distance_to(q) < 7.0 and (end - s) * way > 8.0:
			s += way
			q = WildEncounters._road_xz(r, s + way * 8.0)
		v.player_ctrl.cam_yaw = atan2(-(q.x - a.global_position.x), -(q.y - a.global_position.z))
		await physics_frame
		if v._is_any_modal_open():
			Input.action_release(&"move_forward")
			await p.close_all()
			Input.action_press(&"move_forward")
		out = _live()
		if not out.is_empty() or (end - s) * way <= 8.0:
			break
	Input.action_release(&"move_forward")
	if out.is_empty():
		print("  nobody by %.0f of %.0f m, %.1f m/s, %s" % [s, end, hb.speed, _wild().last_draw.get("reason")])
	await p.frames(5)
	return out


## Tree places a wood would have here: headless grows none (HARNESS).
func _plant(road: Array) -> void:
	var ow := v.world.overworld as VoxelOverworld
	for m: float in [30.0, 60.0, 90.0]:
		var q := WildEncounters._road_xz(road[0], float(road[1]) + m)
		var d := (WildEncounters._road_xz(road[0], float(road[1]) + m + 1.0) - q).normalized()
		q += Vector2(-d.y, d.x) * 5.0
		var ck := Vector2i(floori(q.x / VoxelOverworld.SHADOW_CELL_M), floori(q.y / VoxelOverworld.SHADOW_CELL_M))
		(ow._tree_hash.get_or_add("oak_0", {}) as Dictionary).get_or_add(ck, []).append(Transform3D(Basis.IDENTITY, Vector3(q.x, v.world.ground_y_at(q.x, q.y), q.y)))


func _spots() -> void:
	var road := _road()
	_plant(road)
	var day := 0
	print("  bridges: ", v.world.region.design.bridges.map(func(b: Dictionary) -> String: return "%s half %.0f" % [(b["pos"] as Vector2).round(), b["half_len"]]))
	for row: Array in [["sky_oak", "rain", 0, 0, "talk"], ["sky_storm_oak", "storm", 0, 0, "help"], ["sky_river", "clear", 0, 9000, "help"], ["sky_fire", "clear", 0, 0, "rest"]]:
		if only != "" and not String(row[0]).contains(only):
			continue
		var kind: String = row[0]
		await _to_hour(19.0 if kind == "sky_fire" else 10.0, day)
		day = 1
		_weather(row[1], row[2], row[3])
		var here := road
		var bridge := Vector2.INF
		if kind == "sky_river":
			for b: Dictionary in v.world.region.design.bridges:
				here = _road(b["pos"])
				if not here.is_empty():
					bridge = b["pos"]
					break
			if here.is_empty():
				_gate("WJ10 " + kind, false, "a bridge with a road to walk to it")
				continue
		var e := await _until_met(kind, here)
		if e.is_empty():
			_gate("WJ10 " + kind, false, "somebody stands there")
			continue
		var at := Vector2((e["pos"] as Vector3).x, (e["pos"] as Vector3).z)
		var by := true
		var says := ""
		match kind:
			"sky_oak", "sky_storm_oak":
				var tree := ValleyOpenSky.tree_near(v.world, at, 3.0)
				by = tree.is_finite()
				says = "a tree %.1f m off" % at.distance_to(tree)
			"sky_river":
				by = at.distance_to(bridge) < 30.0 and v.world.region.design._query_river_info(at.x, at.y).x > 0.0
				says = "the bridge %.1f m off, dry ground" % at.distance_to(bridge)
			"sky_fire":
				var pl := _wild().place_info(v, e["pos"])
				by = float(pl["dist"]) > 2.5
				says = "%.1f m off the road" % float(pl["dist"])
		if kind == "sky_fire":
			v.session.needs.soak(v.local_slot, 80.0)
		var words := await _answer(e, row[4])
		var done := String(_st()["log"][-1]["kind"]) == kind if not (_st()["log"] as Array).is_empty() else false
		_gate("WJ10 " + kind, by and done and not words.begins_with("NOT"), "stands where the words say, has a card, takes an answer", says + "; " + words)
		if kind == "sky_fire":
			var stones := v.find_children("WaystoneBody_*", "StaticBody3D", true, false)
			var beside := stones.filter(func(b: Node3D) -> bool: return ValleyWayMeets._clear(v.world, LJ.ground(v, b.global_position + Vector3(2.6, 0.0, 0.0))))
			_gate("WJ13", not stones.is_empty() and beside.is_empty() and ValleyWayMeets._clear(v.world, e["pos"]), "there is room where they sit, and none 2.6 m from a waystone", "%d stones, room by %d" % [stones.size(), beside.size()])
			_gate("WJ11", _wet() < 5.0, "he gets up from the fire dry", _wet())
