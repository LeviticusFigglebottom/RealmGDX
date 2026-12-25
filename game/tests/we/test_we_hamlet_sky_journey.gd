extends SceneTree
## Cloud WE: a hamlet of the open country and Belorgard in a cloudburst, from New Journey (docs/cloud/we/hamlet_sky.md).
##   HJ1  he walks into a hamlet (W) on a dry forenoon: people about, beasts in the open, each larger herd with a roof in its pen
##   HJ2  a cloudburst: who is out goes in, nobody vanishes before him, the well is empty, the beasts stand under their roof
##   HJ3  F5, F9 in the middle of it: the same, and nobody walks in a second time
##   HJ4  it passes: the beasts come out, people are about again
##   HJ5  (fault) weather.consequences 0: the same storm moves nobody, HJ2 would fail
##   HJ6  Belorgard: rain, then a storm: nobody at the well, the farm's beasts under their roofs; dry again they come out
## WE_HAMLET_PLANT=deaf  PLANTED: the hamlets hear nothing of the weather; HJ2 and HJ6 must fail
## Run: godot --headless --path game --script res://tests/we/test_we_hamlet_sky_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley = null
var deaf := OS.get_environment("WE_HAMLET_PLANT") == "deaf"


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


func _until(f: Callable, seconds: float) -> bool:
	for _i in int(seconds * 60.0):
		if bool(f.call()):
			return true
		await process_frame
	return bool(f.call())


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "we_hamlet_sky", "old_empire", int(OS.get_environment("WE_SEED")) if OS.get_environment("WE_SEED") != "" else 1)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("HJ0", false, "New Journey boots with the country on", String(j.get("error", "")))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		await _frames(20)
		await _story()
		await _home()
	await LJ.finish(self, j)
	print("WE HAMLET SKY JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _sky(state: String) -> void:
	if deaf:
		v.session.weather_sim.knob_consequences = 0.0
	v.set_live_weather(state)


func _crowd() -> SettlementCrowd:
	return v.ai_director.settlements


func _hour(h: int) -> void:
	ValleyOrientation.pass_minutes(v, posmod(h * 60 - posmod(ValleyOrientation.visible_minute(v), 1440), 1440))
	await _frames(20)


## The largest hamlet with a well and larger beasts: its record.
func _hamlet() -> Dictionary:
	var best := {}
	var least := -INF
	for rec: Dictionary in v.world.region.design.settlement_recs:
		var well := (rec.get("centre_pieces", []) as Array).any(func(p: Dictionary) -> bool: return String(p["type"]) in SettlementCrowd.WELLS)
		var herds := SettlementAnimals.plan(rec, v.ai_director.settlement_animals.seed_val).filter(func(f: Dictionary) -> bool: return (HamletSky.rules()["byre"] as Dictionary).has(String(f["species"])))
		var folk := float((rec["buildings"] as Array).size()) + (1000.0 if well else 0.0)
		print("     %s: well %s, %d herds, %d buildings" % [rec["id"], well, herds.size(), (rec["buildings"] as Array).size()])
		if not herds.is_empty() and folk > least:
			least = folk
			best = {"rec": rec, "well": well}
	return best


func _yard(id: String) -> YardAnimals:
	for y: YardAnimals in v.ai_director._yards():
		if y.settlement == id:
			return y
	return null


func _under(y: YardAnimals) -> Array:
	var n := 0
	for b: YardAnimals.Beast in y.beasts:
		n += 1 if y.under_roof(b) else 0
	return [n, y._stalls.size()]


## Those out of doors in the hamlet, and who stands at its well: [out, at the well].
func _people(rec: Dictionary) -> Array:
	var out := 0
	var well := 0
	for a: SettlementCrowd.Agent in _crowd()._all:
		if String(a.town.rec["id"]) != String(rec["id"]) or a.phase == SettlementCrowd.PH_INDOORS or a.on_duty:
			continue
		out += 1
		well += 1 if a.phase == SettlementCrowd.PH_AT and bool((a.spots[a.entry] as Dictionary).get("well", false)) else 0
	return [out, well]


func _story() -> void:
	var h := _hamlet()
	_gate("HJ1", bool(h.get("well", false)), "a hamlet with beasts and a well", "" if h.is_empty() else "%s, a well %s" % [h["rec"]["id"], h["well"]])
	if h.is_empty():
		return
	var rec: Dictionary = h["rec"]
	var id := String(rec["id"])
	v.set_live_weather("clear")
	await _hour(10)
	var c: Vector2 = rec["pos"]
	var st: Array = (rec["streets"] as Array)[0]["points"]
	var from: Vector2 = st[0]
	LJ.stand(v, Vector3(from.x, 0.0, from.y), Vector3(c.x, 0.0, c.y))
	await _until(func() -> bool: return not v.world.is_held(v.player_actor) and _yard(id) != null and not (_crowd().live_towns() as Array).is_empty(), 90.0)
	v.player_ctrl.cam_yaw = atan2(from.x - c.x, from.y - c.y)
	var was := v.player_actor.global_position
	Input.action_press(&"move_forward")
	await _frames(60 * 6)
	Input.action_release(&"move_forward")
	await _until(func() -> bool: return _yard(id)._byre_todo.is_empty() and _yard(id)._lived >= YardAnimals.FRESH_S, 20.0)
	var full := 11                       # the hour at which most stand at the well
	var most := 0
	for hh in range(8, 18):
		var n := _crowd().roster_at(float(hh) * 60.0 + 40.0).filter(func(r: Dictionary) -> bool:
			var a := _crowd().agent(r["key"])
			return String(a.town.rec["id"]) == id and r["phase"] == SettlementCrowd.PH_AT and not a.on_duty and bool((a.spots[a.entry] as Dictionary).get("well", false))).size()
		if n > most:
			most = n
			full = hh
	await _hour(full)
	ValleyOrientation.pass_minutes(v, 40)
	await _frames(240)
	var y := _yard(id)
	print("     %d at the well at %d:40; beasts %d, herds without a roof yet %d" % [most, full, y.beasts.size(), y._byre_todo.size()])
	var dry := _people(rec)
	var u0 := _under(y)
	_gate("HJ1", int(dry[1]) > 0, "somebody stands at the well", dry)
	_gate("HJ1", was.distance_to(v.player_actor.global_position) > 5.0 and int(dry[0]) > 1 and y.byres.size() > 0 and int(u0[0]) < int(u0[1]), "he walks in on a dry forenoon: people about, beasts in the open",
		"%.0f m; out and at the well %s; under a roof %s of %d herds' roofs" % [was.distance_to(v.player_actor.global_position), dry, u0, y.byres.size()])
	# the cloudburst
	_sky("storm")
	var seen := {}
	var gone_from_sight: Array = []
	var me := v.player_actor
	for _i in 60 * 170:
		await process_frame
		for a: SettlementCrowd.Agent in _crowd()._all:
			var near := a.pos2.distance_to(Vector2(me.global_position.x, me.global_position.z)) < 40.0
			if a.phase == SettlementCrowd.PH_INDOORS and seen.has(a.key):
				var door: Vector2 = (a.spots[a.entry] as Dictionary)["pt"]
				if (seen[a.key] as Vector2).distance_to(door) > 2.5:
					gone_from_sight.append([a.key, seen[a.key], door])
			if a.phase != SettlementCrowd.PH_INDOORS and near and a.drawn:
				seen[a.key] = a.pos2
			else:
				seen.erase(a.key)
	var wet := _people(rec)
	var u1 := _under(y)
	_gate("HJ2", int(wet[1]) == 0 and int(wet[0]) < int(dry[0]) and v.ai_director.weather_life.hamlet.shut() and v.ai_director.weather_life.hamlet.washing_in(), "a cloudburst: they go in, nobody at the well, washing in and shutters to", [dry, wet])
	_gate("HJ2", gone_from_sight.is_empty(), "nobody vanishes before him: they go in at a door", str(gone_from_sight.slice(0, 4)))
	_gate("HJ2", int(u1[0]) >= int(u1[1]) - 1 and int(u1[1]) > 0, "the beasts stand under their roof", u1)
	# F5, F9
	var ch := v.session.chronicle.get_instance_id()
	await LJ.press(self, v, &"quick_save")
	await _frames(40)
	await LJ.press(self, v, &"quick_load")
	await _until(func() -> bool: return v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch and v._ready_done and not v.world.is_held(v.player_actor), 60.0)
	await _until(func() -> bool: return _yard(id) != null and _yard(id)._byre_todo.is_empty() and _yard(id)._lived >= YardAnimals.FRESH_S, 40.0)
	await _frames(60)
	y = _yard(id)
	var wet2 := _people(rec)
	var u2 := _under(y)
	_gate("HJ3", int(wet2[1]) == 0 and int(wet2[0]) <= int(wet[0]) + 1 and int(u2[0]) >= int(u2[1]) - 1 and int(u2[1]) == int(u1[1]) and v.ai_director.weather_life.hamlet.shut(), "F5 and F9 in it: the same", "%s, %s, %d beasts, %d roofs, %d herds without yet" % [wet2, u2, y.beasts.size(), y.byres.size(), y._byre_todo.size()])
	# over
	_sky("clear")
	await _frames(60 * 150)
	await _hour(full)
	ValleyOrientation.pass_minutes(v, 40)
	await _frames(120)
	_gate("HJ4", int(_under(y)[0]) <= int(u1[1]) / 2 and int(_people(rec)[0]) > int(wet[0]) and not v.ai_director.weather_life.hamlet.washing_in(), "it passes: beasts and people come out", "%s, %s" % [_under(y), _people(rec)])
	v.session.weather_sim.knob_consequences = 0.0
	v.set_live_weather("storm")
	await _frames(60 * 60)
	_gate("HJ5", int(_people(rec)[0]) > int(wet[0]) and not v.ai_director.weather_life.hamlet.washing_in() and int(_under(y)[0]) < int(u1[1]), "(fault) weather without consequences moves nobody: HJ2 would fail", "%s, %s" % [_people(rec), _under(y)])
	v.session.weather_sim.knob_consequences = 1.0
	v.set_live_weather("clear")


func _home() -> void:
	LJ.stand(v, v.world.player_spawn)
	await _until(func() -> bool: return not v.world.is_held(v.player_actor), 60.0)
	await _hour(12)
	await _frames(120)
	var y := v.ai_director.yard
	await _until(func() -> bool: return y._byre_todo.is_empty(), 20.0)
	var r := v.ai_director.residents
	var at_well := func() -> Array:
		return r.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase == ValleyResidents.PH_AT and a.zone == "well").map(func(a: ValleyResidents.Agent) -> String: return a.key)
	var dry: Array = at_well.call()
	_sky("rain")
	await _frames(60 * 60)
	var wet: Array = at_well.call()
	_sky("storm")
	# HARNESS: beasts far from him stand still (draw_m); he goes to the farm to see them
	var b0 := (y.byres[0]["at"] as Array)[0] as Vector2 if not y.byres.is_empty() else Vector2.ZERO
	LJ.stand(v, Vector3(b0.x + 9.0, 0.0, b0.y + 9.0), Vector3(b0.x, 0.0, b0.y))
	await _frames(60 * 200)
	var hard: Array = at_well.call()
	var u := _under(y)
	_gate("HJ6", not dry.is_empty() and wet.is_empty() and hard.is_empty(), "Belorgard: rain and storm: nobody at the well", [dry, wet, hard])
	_gate("HJ6", y.byres.size() >= 3 and int(u[0]) >= int(u[1]) * 3 / 4, "the farm's beasts stand under their roofs", "%s, %d roofs" % [u, y.byres.size()])
	_sky("clear")
	await _frames(60 * 150)
	_gate("HJ6", int(_under(y)[0]) <= int(u[1]) / 2, "dry again they come out", _under(y))
