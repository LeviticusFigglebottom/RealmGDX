extends "res://tests/wild/test_place_bodies_stand.gd"
## Cloud WE: a roof as a reason to stop (ValleyShelter, docs/cloud/we/shelter.md), from New Journey with the country on. At a place of the country's
## own that has a room (the first of KINDS it has); he is set down some 34 m off and walks in with his own keys.
##   SJ0  the place stands, and the body says where in it one is dry
##   SJ1  a storm, in the open: he gets wet, the wind chills him, and the roof he looks at is told as a roof
##   SJ2  the wait key there: "Shelter: none", his horse stands out in it; no fire takes, and the card says why
##   SJ3  he walks in by keys: dry, the card says a roof and walls
##   SJ4  somebody else has come in out of it: the key speaks to them, both questions are answered
##   SJ5  F5, F9 in there: the same person at the same spot, he is still dry
##   SJ6  wet through, a small fire under the roof by the card: dry and warm, half an hour gone
##   SJ7  two hours waited out in the open: wet and cold, the horse stiff; two hours under the roof: dry, she is not
##   SJ8  (planted) with no roof keeping anything off, as it was, he gets wet in there
##   SJ9  weather.consequences 0: no sign, no word on the card, nobody shelters
##   SJ10 no SCRIPT ERROR, never through the floor
## Run: godot --headless --path game --script res://tests/we/test_we_shelter_journey.gd    (some minutes)

const KINDS: Array[String] = ["shepherd_hut", "hermit_cottage", "windmill", "hunting_lodge", "witch_hut", "lighthouse", "beehive_garden", "nomad_camp", "caravanserai", "ruined_tower", "cliff_dwellings", "waterfall_grotto"]      # the first of them this country has
var _id := ""


func _say_gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	_gate(id, ok, what, str(detail).left(700))


func _until(p: Variant, ok: Callable, n := 1500) -> bool:
	for _i in n:
		if ok.call():
			return true
		await p.frames(1)
	return false


func _wet(v: LivingValley) -> float:
	return float(v.session.needs.state_of(v.local_slot)["wetness"])


func _cold(v: LivingValley) -> float:
	return float(v.session.needs.state_of(v.local_slot)["cold"])


## The wait key's card, every word of it, and it is closed again.
func _wait_card(p: Variant) -> Array:
	await p.key("N")
	await p.frames(6)
	var r := ValleyRest.of(p.v)
	var seen: Array = []                      # every word of the card, as it stands on the screen
	p._collect_text((p.v as LivingValley).hud_orchestrator.interaction_card, seen)
	var out := [" | ".join(PackedStringArray(seen.map(func(t: Variant) -> String: return str(t)))), r.card_choices.duplicate(true)]
	await p.close_all()
	return out


## Takes choice `id` of the wait key's card (its button's own call).
func _wait_take(p: Variant, id: String) -> bool:
	await p.key("N")
	await p.frames(6)
	var r := ValleyRest.of(p.v)
	if id not in Array(r.choice_ids()):
		await p.close_all()
		return false
	r._on_choice(id)
	await p.frames(30)
	return true


func _walk_in(p: Variant, pl: ValleyPlaces, at: Vector3) -> bool:
	var sh := ValleyShelter.of(p.v)
	print("  goes in from %s; a card open: %s" % [(p.v as LivingValley).player_actor.global_position.snappedf(0.1), (p.v as LivingValley)._is_any_modal_open()])
	await p.close_all()
	for _t in 4:
		await p.walk_keys(at, 0.8, 20.0, true)
		for w: Dictionary in pl.bodies.hooks_of(_id, "way"):
			await p.walk_keys(w["pos"], 0.5, 12.0, true)
		var ins := pl.bodies.hooks_of(_id, "inside")
		if not ins.is_empty():
			await p.walk_keys(ins[0]["pos"], 0.7, 12.0, true)
		sh._age = INF
		if bool(sh.read(p.v)["roof"]):
			return true
		var me: Vector3 = (p.v as LivingValley).player_actor.global_position
		var dry := ValleyShelter.dry_spots(pl.bodies, _id)          # or in at the nearest side
		dry.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector3).distance_to(me) < (b["pos"] as Vector3).distance_to(me))
		print("  he stands at %s; ways %s; nearest dry %s" % [me.snappedf(0.1), pl.bodies.hooks_of(_id, "way").map(func(h: Dictionary) -> Vector3: return (h["pos"] as Vector3).snappedf(0.1)), dry.slice(0, 4)])
		for r: Dictionary in dry.slice(0, 6):
			await p.walk_keys(r["pos"], 0.4, 8.0, true)
			sh._age = INF
			if bool(sh.read(p.v)["roof"]):
				return true
	return false


func _run() -> void:
	var p := QP.new(self, "we_shelter")
	var booted: bool = await p.boot(true, "old_empire", 5, {"travel.encounter_rate": 0.0})
	var v: LivingValley = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_say_gate("SJ0", false, "New Journey boots with the country on")
		_end(p)
		return
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var wear := {}
	var own: Array = []
	for k in KINDS:
		own = pl.country_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == k)
		if not own.is_empty():
			print("  this country's own %s" % k)
			break
	if own.is_empty():
		_say_gate("SJ0", false, "the country has one place with a room", pl.country_list.map(func(r: Dictionary) -> String: return String(r["poi"])))
		_end(p)
		return
	_id = String(own[0]["id"])
	_dress(pl, v, wear)
	var falls := v.world.respawns
	var at: Vector3 = pl.plan_row(_id)["pos"]
	var yaw := float((pl.bodies.rows[_id]["lie"] as Dictionary)["yaw"])
	ValleyOrientation.pass_minutes(v, posmod(10 * 60 - posmod(p.tick(), 1440), 1440))
	var sh := ValleyShelter.of(v)
	sh.planted = "always"                                # HARNESS: somebody comes in out of it in every turn of the weather
	v.set_live_weather("storm")
	await _stand_near(p, at, yaw, 34.0)
	print("  he is set down at %s, the place at %s" % [v.player_actor.global_position.snappedf(0.1), at.snappedf(0.1)])
	var up := await _up(p, pl, _id)
	var dry := ValleyShelter.dry_spots(pl.bodies, _id)
	_say_gate("SJ0", up and not dry.is_empty(), "the place stands, and says where one is dry", "%d spots, the best %s" % [dry.size(), dry[0] if not dry.is_empty() else {}])
	if dry.is_empty():
		_end(p)
		return
	# the horse beside him, in the open
	var vm := ValleyMounts.of(v)
	vm.grant_horse(v.local_slot, "bramble", "test")
	var hb := vm.body(v.local_slot)
	var me := v.player_actor.global_position
	hb.place(LJ.ground(v, me + Vector3(2.5, 0, 0)), yaw)
	hb.mode = &"idle"
	v.session.needs.warm_and_dry(v.local_slot)
	p.look_at(dry[0]["pos"])
	await p.frames(900)
	var e := ValleyShelter.env(v, v.local_slot, {"rain": 1.0, "ambient_temp_c": 5.0})
	print("  out there: wet %.0f, cold %.0f, gale %.2f, env %s; told %s" % [_wet(v), _cold(v), float(WeatherActs.loads(v)[&"gale"]), e, sh.said])
	_say_gate("SJ1", _wet(v) > 40.0 and float(e["rain"]) == 1.0 and (float(e.get("wind_chill", 0.0)) > 0.0 or float(WeatherActs.loads(v)[&"gale"]) <= 0.0), "a storm in the open wets him, and the wind goes through him", _wet(v))
	_say_gate("SJ1", sh.said.any(func(t: String) -> bool: return t.begins_with("There is a roof")), "the roof he looks at is told as a roof", sh.said)
	var card := await _wait_card(p)
	_say_gate("SJ2", String(card[0]).contains(ValleyShelter.word("roof_open")) and String(card[0]).contains(ValleyShelter.word("horse_out")), "the card says how he and his horse would sit", String(card[0]).left(500))
	var fire: Array = (card[1] as Array).filter(func(c: Dictionary) -> bool: return String(c["id"]) == "shelter_fire")
	_say_gate("SJ2", fire.size() == 1 and not bool(fire[0]["enabled"]) and String(fire[0]["hint"]) == ValleyShelter.word("no_fire_wet") and String(card[0]).contains(ValleyShelter.word("no_fire_wet")), "no fire takes in the rain, and it says why", fire)
	# out here two hours
	hb.stamina = 100.0
	v.session.needs.warm_and_dry(v.local_slot)
	var took := await _wait_two(p)
	_say_gate("SJ7", took and _wet(v) >= 60.0 and _cold(v) > 10.0 and hb.stamina <= 80.0 and sh.said.has(ValleyShelter.word("horse_stiff")), "two hours in the open: wet, cold, the horse stiff", "%s wet %.0f cold %.0f horse %.0f, %s" % [took, _wet(v), _cold(v), hb.stamina, sh.last_wait])
	# in
	v.set_live_weather("storm")
	var in_it := await _walk_in(p, pl, at)
	_say_gate("SJ3", in_it, "he walks in under the roof by keys", "%s at %s" % [sh.now, v.player_actor.global_position.snappedf(0.1)])
	card = await _wait_card(p)
	_say_gate("SJ3", String(card[0]).contains(ValleyShelter.word("roof_" + String(sh.now["kind"]))) and String(card[0]).contains("What falls, falls outside"), "and the card says so", String(card[0]).left(500))
	var w0 := _wet(v)
	await p.frames(600)
	_say_gate("SJ3", _wet(v) < w0 or w0 <= 0.0, "in there he dries", "%.1f, then %.1f" % [w0, _wet(v)])
	await _talk(p, pl, sh)
	# F5, F9
	var was: Dictionary = (sh.company.get(_id, {}) as Dictionary).duplicate(true)
	await p.key("F5")
	await p.frames(20)
	await p.key("F9")
	await p.frames(60)
	await _until(p, func() -> bool: return v._ready_done and not v.world.is_held(v.player_actor), 3000)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	_dress(pl, v, wear)
	await _up(p, pl, _id)
	v.set_live_weather("storm")
	sh = ValleyShelter.of(v)
	sh.planted = "always"
	await _until(p, func() -> bool: return sh.company.has(_id), 900)
	var again: Dictionary = sh.company.get(_id, {})
	sh._age = INF
	_say_gate("SJ5", bool(sh.read(v)["roof"]) and not was.is_empty() and str(again.get("who")) == str(was["who"]) and (again["at"] as Vector3).distance_to(was["at"]) < 0.1,
		"F9 in there: under the roof, and the same person beside him", "%s | %s at %s, %s at %s" % [sh.now, (was.get("who", {}) as Dictionary).get("name"), was.get("at"), (again.get("who", {}) as Dictionary).get("name"), again.get("at")])
	# a fire
	v.session.needs.soak(v.local_slot, 90.0)
	v.session.needs.chill(v.local_slot, 60.0)
	var t0: int = p.tick()
	var lit := await _wait_take(p, "shelter_fire")
	await _until(p, func() -> bool: return int(p.tick()) - t0 >= 30 and _wet(v) < 5.0, 900)
	_say_gate("SJ6", lit and _wet(v) < 5.0 and _cold(v) < 20.0 and int(p.tick()) - t0 >= 30, "a small fire under the roof: dry and warm, half an hour gone", "%s wet %.0f cold %.0f, %d min; %s" % [lit, _wet(v), _cold(v), int(p.tick()) - t0, sh.said.slice(-2)])
	v.set_live_weather("storm")
	v.session.needs.soak(v.local_slot, 80.0)
	took = await _wait_two(p)
	_say_gate("SJ7", took and _wet(v) < 45.0, "two hours under the roof: his clothes have dried", "%s wet %.0f, %s" % [took, _wet(v), sh.last_wait])
	# planted
	v.set_live_weather("storm")
	v.session.needs.warm_and_dry(v.local_slot)
	sh._put_out()
	sh.planted = "open"
	await p.frames(300)
	_say_gate("SJ8", _wet(v) > 20.0, "(planted) as it was, he gets wet in there: SJ3 would fail", _wet(v))
	sh.planted = ""
	v.session.weather_sim.knob_consequences = 0.0
	v.session.needs.warm_and_dry(v.local_slot)
	sh._told.clear()
	var n := sh.said.size()
	card = await _wait_card(p)
	await p.frames(200)
	_say_gate("SJ9", not String(card[0]).contains(ValleyShelter.word("fact_roof") + ":") and (card[1] as Array).all(func(c: Dictionary) -> bool: return String(c["id"]) not in ["wait_fair", "shelter_fire"]) and sh.said.size() == n,
		"with harmless weather nothing is said of roofs", String(card[0]).left(300))
	v.session.weather_sim.knob_consequences = 1.0
	_say_gate("SJ10", p.trap.count == 0 and v.world.respawns == falls, "no SCRIPT ERROR; never through the floor", "%d %s" % [p.trap.count, str(p.trap.lines.slice(0, 4))])
	_end(p)


func _wait_two(p: Variant) -> bool:
	var sh := ValleyShelter.of(p.v)
	var t0: int = p.tick()
	var ok := await _wait_take(p, "wait_hour")
	await _until(p, func() -> bool: return int(p.tick()) - t0 >= 60, 900)
	(p.v as LivingValley).set_live_weather("storm")
	ok = ok and await _wait_take(p, "wait_hour")
	await _until(p, func() -> bool: return int(p.tick()) - t0 >= 120 and not sh.last_wait.is_empty(), 900)
	await p.frames(5)
	return ok


func _talk(p: Variant, pl: ValleyPlaces, sh: ValleyShelter) -> void:
	var c: Dictionary = sh.company.get(_id, {})
	if c.is_empty():
		_say_gate("SJ4", false, "somebody has come in out of the storm", "%s up %s" % [sh.company.keys(), pl.bodies.is_up(_id)])
		return
	var to: Vector3 = c["at"]
	await p.walk_keys(to, 1.4, 12.0, true)
	p.look_at(to + Vector3(0, 1.2, 0))
	await p.frames(12)
	var prompt: String = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	var greets: String = p.card_text()
	var a1 := sh.answer(p.v, _id, "weather")
	var a2 := sh.answer(p.v, _id, "road")
	sh._on_choice("weather", weakref(p.v))
	await p.frames(4)
	var said: String = p.card_text()
	await p.close_all()
	_say_gate("SJ4", prompt.contains(String((c["who"] as Dictionary)["name"])) and greets.contains(String((c["who"] as Dictionary)["title"])) and greets.contains("\"") and said.contains(a1.left(30)) and a2.length() > 20,
		"the key speaks to whoever stands there, and both questions are answered", "'%s' | %s | %s | %s" % [prompt, greets.left(200), a1, a2])


func _end(p: Variant) -> void:
	print("RESULT test_we_shelter_journey: %d of %d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)
