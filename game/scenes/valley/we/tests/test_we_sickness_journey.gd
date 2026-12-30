extends SceneTree
## Cloud WE, sickness, from New Journey by the player's keys (docs/cloud/we/sickness.md; ledger A59): a world whose own
## Chronicle has a plague on the town he begins in (seed 78 with the rule sim.injector_rate at 2: nothing is injected
## here, the history rolled it), "Needs: Full", E at the healer's, F5 and F9.
##   SJ1  the plague of the history is in the walked town: he is told, a few lie sick, the town speaks of it
##   SJ2  he sees them: about at noon, coughing; two stalls shut and covered, others trade on; the shut stall says why
##   SJ3  by one of them he catches it; it shows on his body only when its signs do
##   SJ4  people step back from him and say so; somebody tells him where the healer is
##   SJ5  F5 and F9: as sick as he was, the same people sick, and he is not told of the plague a second time
##   SJ6  the healer's draught, dearer while it lasts, cures him: he looks hale and nobody backs off
##   SJ7  the Chronicle's plague ends, and the town's with it: told once, nobody sick, the market back
##   SJ9  a winter's wet under the real sky, in what he wears: chilled, told, and only hours later a fever; indoors not
##   SJ8  with needs off he sees the same and can catch none
## Planted faults are marked (fault) beside the check that has to catch them.
##   godot --headless --path game --script res://scenes/valley/we/tests/test_we_sickness_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const SEED := 78

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail)])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## The New Journey wizard with its two rules set as the option rows set them.
func _begin(tag: String, needs: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("we_sick_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, tag)
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(SEED)
	menu.schema_config.set_knob("player.needs", needs)
	menu.schema_config.set_knob("sim.injector_rate", 2.0)
	var ok := bool(menu.start_watch_world(5).get("ok", false))
	if ok:
		var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
		var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, int((roster[0] as Dictionary)["id"]), 0)
		menu.spawn_picker.select_background(0, String(((gen["backgrounds"] as Array)[0] as Dictionary)["id"]))
		ok = bool(menu.launch_new_world().get("ok", false))
	await _frames(4)
	v = launcher.active_world as LivingValley
	ok = ok and v != null and v.session != null
	if ok:
		v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour(), true)      # the clock moves only when it is moved here
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
	return {"ok": ok, "launcher": launcher}


func _run() -> void:
	var j := await _begin("full", "full")
	if not bool(j["ok"]):
		_ok("SJ0", false, "New Journey boots")
	else:
		await _story()
	await LJ.finish(self, j)
	var j2 := await _begin("off", "off")
	if bool(j2["ok"]):
		await _unfelt()
	await LJ.finish(self, j2)
	print("WE SICKNESS JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(mini(fails, 1))


# ------------------------------------------------------------------ helpers

func _sick() -> ValleySickness:
	return ValleySickness.of(v)


func _state() -> Dictionary:
	return v.session.livelihoods.needs_disease.state_of(v.local_slot)


func _live() -> Dictionary:
	return v.session.livelihoods.needs_disease.ensure_slot(v.local_slot)


func _stage() -> String:
	return String(((_state()["diseases"] as Dictionary).get("camp_pox", {}) as Dictionary).get("stage", ""))


func _row() -> bool:
	return ValleySickness.plagued(v.session.chronicle).has(v.session.active_settlement_id)


## The valley's clock and its sky run on by `minutes`, an hour at a time.
func _pass(minutes: int) -> void:
	var left := minutes
	while left > 0:
		ValleyOrientation.pass_minutes(v, mini(60, left))
		left -= 60
		await _frames(2)
	await _frames(4)


func _to_hour(h: int) -> void:
	for _i in 3:
		var left := posmod(h * 60 - int(v.ai_director.clock.minute_f()), 1440)
		if left == 0 or left > 1430:
			break
		await _pass(left)
	_sick().look(0.5)
	v.ai_director.residents.settle()
	await _frames(3)


func _out(who: Callable) -> Array:
	return v.ai_director.residents.agents.filter(func(a: ValleyResidents.Agent) -> bool:
		return (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and bool(who.call(a)))


func _is_sick(a: ValleyResidents.Agent) -> bool:
	return _sick().sick.has(a.key)


func _is_hale(a: ValleyResidents.Agent) -> bool:
	return not _sick().sick.has(a.key) and a.age == "adult" and a.key != ValleyNeeds.HEALER_KEY and a.phase == ValleyResidents.PH_AT and not a.seated \
		and not a.hidden_as_duelist


## Beside one after another of the hale, some seconds each, until `enough` lines were said to him.
func _among_people(enough: int, rounds: int) -> void:
	for _r in rounds:
		for a: ValleyResidents.Agent in _out(_is_hale):
			if _sick().barks.size() >= enough:
				return
			LJ.stand(v, a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.6, a.pos)
			var gate := v.ai_director.gate
			var until := gate.now_s + 2.5                               # seconds of the game's, however fast the box draws
			while gate.now_s < until:
				await process_frame
			_sick()._shun_wait = minf(_sick()._shun_wait, 0.5)      # the pause between two lines is judged in _pause
			v.ai_director.gate._last_caption_end_s = -1000.0


func _loaded(ch_was: int) -> void:
	for _i in 2400:
		await process_frame
		if v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch_was and v._ready_done and not v.world.is_held(v.player_actor):
			break
	await _frames(40)


# ------------------------------------------------------------------ the story

func _story() -> void:
	var s := v.session
	_ok("SJ0", _row(), "the history itself has a plague on his town", s.settlement_name())
	var t0 := Time.get_ticks_msec()
	while _sick().notices.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	var ws := _sick()
	_ok("SJ1", ws.plague and ws.notices.size() == 1 and ws.notices[0].contains(s.settlement_name()) and not ws.notices[0].contains("{"), "he is told", ws.notices)
	_ok("SJ1", ws.sick.size() >= 1 and ws.sick.size() <= 3 and not ws.sick.has(ValleyNeeds.HEALER_KEY), "a few lie sick", ws.sick)
	s.deeds.update_town_pressure()
	var said := ""
	for a: ValleyResidents.Agent in v.ai_director.residents.agents:
		for k in 6:
			var tl := s.deeds.town_line(v.local_slot, s.deeds.person_by_key(a.key), "talk", k * 31)
			if String(tl.get("reason", "")) == "plague":
				said = String(tl["text"])
	_ok("SJ1", "plague" in s.deeds.store.town_reasons and said != "", "the town feels it and speaks of it", [s.deeds.store.town_reasons, said])
	_ok("SJ1", s.quest_board.proclamations.any(func(p: Dictionary) -> bool: return String(p.get("reason", "")) == "plague"), "and it is on the notice board")

	# ---- noon
	v.set_live_weather("clear")
	s.set_weather_mode("clear")
	await _to_hour(12)
	var ill := _out(_is_sick)
	_ok("SJ2", not ill.is_empty() and v.ai_director.residents.sick.size() == ws.sick.size(), "the sick are about at noon",
		"%s, %s: %s" % [v.ai_director.clock.hhmm(), WeatherActs.state(v), ws.sick.keys().map(func(k: String) -> String:
			var a := v.ai_director.residents.agent(k)
			return "%s %s %s" % [k, a.activity, a.phase])])
	if ill.is_empty():
		return
	var one: ValleyResidents.Agent = ill[0]
	var line := v.ai_director.weather_life.sign_line(one.key, 30)
	_ok("SJ2", line.contains("cough") or line in (ValleySickness.doc()["cough"] as Array), "and cough when they speak", line)
	await _to_hour(14)
	await _frames(10)
	v.ai_director.weather_life._cover_stalls()
	var kept := _out(func(a: ValleyResidents.Agent) -> bool: return a.activity == "stall_front").size()
	_ok("SJ2", kept >= 1 and kept <= 2 and v.ai_director.weather_life.covered() >= 1 and v.ai_director.weather_life.shut_stall_line().contains("sickness"),
		"the market is thin, the shut stalls covered and he reads why", [kept, v.ai_director.weather_life.covered(), v.ai_director.weather_life.shut_stall_line()])

	# ---- caught
	await _to_hour(12)
	var tries := 0
	while _stage() == "" and tries < 24:
		tries += 1
		var near := _out(_is_sick)
		if near.is_empty():
			await _to_hour(11)
			continue
		await LJ.walk_to(self, v, (near[0] as ValleyResidents.Agent).pos, 1.4)
		await _until_sample()
		await _pass(20)
	_ok("SJ3", _stage() == "incubating", "by a sick one he catches it", "%d times twenty minutes: \"%s\"" % [tries, _stage()])
	ws.look(0.5)
	_ok("SJ3", v.player_actor.illness == 0.0, "nothing to see yet")
	LJ.stand(v, ValleyNeeds.of(v).point("well") + Vector3(3, 0, 3))
	await _pass(30 * 60)
	await _to_hour(10)
	ws.look(0.5)
	_ok("SJ3", _stage() in ["symptomatic", "acute"] and v.player_actor.illness >= 0.6, "a day on it shows on him", [_stage(), v.player_actor.illness])

	# ---- shunned
	ValleySickness.planted = "mute"
	await _among_people(1, 1)
	_ok("SJ4", ws.barks.is_empty() and ws.stepped_back == 0, "(fault) people who do not mind him would fail the next check")
	ValleySickness.planted = ""
	await _among_people(4, 6)
	_ok("SJ4", ws.barks.size() >= 2 and ws.stepped_back >= 1, "they step back and say so", [ws.stepped_back, ws.barks])
	var told_way := ""
	for i in 60:
		var l: String = ws.barks[i] if i < ws.barks.size() else ws._shun_line(v.ai_director, {"child": false, "eid": 700 + i, "home": true, "pos": v.player_actor.global_position, "name": "Orin"}, i)
		if l.to_lower().contains("healer") and (ValleySickness.doc()["ways"] as Array).any(func(w: String) -> bool: return l.contains(w)):
			told_way = l
			break
	_ok("SJ4", told_way != "" and not told_way.contains("Edyth") and not told_way.contains("{"), "a kind one says where the healer is", told_way)
	var before := ws.barks.size()
	ws._shun_wait = 0.0
	ws._shunned.clear()
	for a: ValleyResidents.Agent in _out(_is_hale).slice(0, 2):
		LJ.stand(v, a.pos + Vector3(1.4, 0, 0), a.pos)
		await _frames(50)
	_ok("SJ4", ws.barks.size() - before <= 1, "now and then, not one after another", ws.barks.size() - before)

	# ---- F5, F9
	var was_sick := ws.sick.duplicate()
	var was_stage := _stage()
	var was_h := float((_state()["diseases"]["camp_pox"] as Dictionary)["hours_elapsed"])
	var told := ws.told.duplicate()
	await LJ.press(self, v, &"quick_save")
	await _frames(60)
	ws.told = {}
	s.livelihoods.needs_disease.apply_remedy(v.local_slot, "silverleaf_draught")
	ws.look(0.5)
	_ok("SJ5", _stage() == "" and v.player_actor.illness == 0.0, "(fault) a load that did not bring it back would be seen")
	var ch_was := s.chronicle.get_instance_id()
	await LJ.press(self, v, &"quick_load")
	await _loaded(ch_was)
	s = v.session
	ws = _sick()
	v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour(), true)
	var n0 := ws.notices.size()
	ws.look(0.5)
	await _frames(20)
	_ok("SJ5", _stage() == was_stage and absf(float((_state()["diseases"]["camp_pox"] as Dictionary)["hours_elapsed"]) - was_h) < 1.1 and v.player_actor.illness >= 0.6, "after F9 he is as sick as he was", [was_stage, _stage()])
	_ok("SJ5", ws.sick.keys() == was_sick.keys() and ws.told == told and ws.notices.size() == n0, "the same people sick, and no second telling", [was_sick, ws.sick, ws.told])

	# ---- the healer
	var needs := ValleyNeeds.of(v)
	s.surfaces.credit_coin(v.local_slot, 60)
	s.purse.reconcile(v.local_slot)
	var hd := needs.point("healer_door")
	await LJ.walk_to(self, v, hd, 0.9)
	await _frames(4)
	var coin := s.surfaces.coin_of(v.local_slot)
	await LJ.press(self, v, &"interact")
	await _frames(4)
	var price := needs.remedy_price("silverleaf_draught", v.local_slot)
	var bought := LJ.press_card(v, "rem:silverleaf_draught")
	await _frames(4)
	ws.look(0.5)
	_ok("SJ6", bought and _stage() == "" and v.player_actor.illness == 0.0 and coin - s.surfaces.coin_of(v.local_slot) == price and price > int(ValleyNeeds.REMEDY_PRICES["silverleaf_draught"]),
		"the healer's draught cures him, at the price of the days", "%d paid, %d on a plain day, card %s" % [coin - s.surfaces.coin_of(v.local_slot), int(ValleyNeeds.REMEDY_PRICES["silverleaf_draught"]), LJ.card_ids(v)])
	LJ.press_card(v, "leave")
	await _frames(4)
	ws.barks.clear()
	ws._shunned.clear()
	var steps := ws.stepped_back
	await _among_people(1, 1)
	_ok("SJ6", ws.barks.is_empty() and ws.stepped_back == steps, "nobody backs off from a hale man")

	# ---- the winter's wet
	(s.weather_sim as WeatherClimateSim).apply_knobs({"time.start_season": "winter"})
	s.set_weather_mode("snow")
	# By the well under the open sky: on another world's ground a crown may hang over the first spot.
	for k in 12:
		LJ.stand(v, needs.point("well") + Vector3(3, 0, 3).rotated(Vector3.UP, TAU * k / 12.0) * (1.0 + 0.25 * k))
		await _frames(4)
		if not ValleyWeRoads.of(v)._roofed(v.player_actor):
			break
	print("    he stands at %s, a roof over him: %s, the air %s" % [v.player_actor.global_position, ValleyWeRoads.of(v)._roofed(v.player_actor), WeatherActs.state(s)])
	await _pass(120)
	s.set_weather_mode("snow")
	var thin := ValleySickness.chill_env(v, {"ambient_temp_c": WeatherActs.air_c(s), "insulation": 0.15}, false, 60)
	var warm := ValleySickness.chill_env(v, {"ambient_temp_c": WeatherActs.air_c(s), "insulation": 0.6}, false, 60)
	var bed := ValleySickness.chill_env(v, {"ambient_temp_c": WeatherActs.air_c(s), "insulation": 0.15}, true, 60)
	_ok("SJ9", float(thin["chill"]) >= FullNeedsDiseaseSim.CHILL_FROM and float(warm["chill"]) < FullNeedsDiseaseSim.CHILL_FROM and float(bed["chill"]) == 0.0,
		"the falling snow goes through thin clothes, not through warm ones, and nobody is chilled in bed", [WeatherActs.air_c(s), thin["chill"], warm["chill"]])
	# under a roof what falls does not reach him
	var roof := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(6.0, 0.4, 6.0)
	cs.shape = bx
	roof.add_child(cs)
	v.add_child(roof)
	roof.global_position = v.player_actor.global_position + Vector3(0.0, 4.0, 0.0)
	await _frames(4)
	var soaked := float(needs.state_of(v.local_slot).get("wetness", 0.0)) if needs.has_method(&"state_of") else 0.0
	s.needs.ensure_slot(v.local_slot)["wetness"] = 0.0
	var porch := ValleySickness.chill_env(v, {"ambient_temp_c": WeatherActs.air_c(s), "insulation": 0.15}, false, 60)
	# a crown over his head is no roof (in the country a tree stands by the well); planted: as it was
	roof.name = SoundFacts.CROWNS + "9_9_open"
	await _frames(2)
	var crown := ValleySickness.chill_env(v, {"ambient_temp_c": WeatherActs.air_c(s), "insulation": 0.15}, false, 60)
	ValleyWeRoads.of(v).planted_crowns = true
	var was := ValleySickness.chill_env(v, {"ambient_temp_c": WeatherActs.air_c(s), "insulation": 0.15}, false, 60)
	ValleyWeRoads.of(v).planted_crowns = false
	_ok("SJ9", float(crown["chill"]) >= FullNeedsDiseaseSim.CHILL_FROM and float(was["chill"]) < FullNeedsDiseaseSim.CHILL_FROM, "snow comes through a tree's crown", [crown["chill"], was["chill"]])
	roof.free()
	await _frames(4)
	var open_sky := ValleySickness.chill_env(v, {"ambient_temp_c": WeatherActs.air_c(s), "insulation": 0.15}, false, 60)
	_ok("SJ9", float(porch["chill"]) < FullNeedsDiseaseSim.CHILL_FROM and float(open_sky["chill"]) >= FullNeedsDiseaseSim.CHILL_FROM,
		"dry under a roof the snow does not chill him; a step out into it does", [porch["chill"], open_sky["chill"], soaked])
	needs.after_sleep(v.local_slot, -1)                              # dried and warmed: the hours begin anew
	(_live()["warning_flags"] as Dictionary).erase("chilled")
	_live()["chill_h"] = 0.0
	ws.notices.clear()
	var worn: Array = []
	var gear := PlayerGear.of(s, v.local_slot)
	for where: String in WornLook.ORDER:
		if gear.worn(where) != null:
			worn.append(where)
	var road := ValleyWeRoads.of(v)
	var told_h := -1
	var ill_h := -1
	for h in 60:
		road._warm[v.local_slot] = 0.15                              # in his shirt
		road._warm_at[v.local_slot] = Time.get_ticks_msec() + 60000
		s.set_weather_mode("snow")
		await _pass(60)
		if told_h < 0 and ws.notices.has(String(ValleySickness.doc()["chilled"])):
			told_h = h
		if (_state()["diseases"] as Dictionary).has("chill_fever"):
			ill_h = h
			break
	road._warm_at.clear()
	_ok("SJ9", told_h >= 0 and (ill_h < 0 or ill_h - told_h >= 3), "hours in it: told that he is chilled, and hours later the fever", "told in hour %d, sick in hour %d; wears %s; %s, %s" % [told_h, ill_h, worn, ws.notices, (_state()["warnings"] as Array).slice(-3)])
	_ok("SJ9", ill_h >= 0, "and it does come to a man who stays out in it")
	s.livelihoods.needs_disease.apply_remedy(v.local_slot, "apothecary_purge")

	# ---- the end of it
	ValleySickness.planted = "forever"
	var months := 0
	while _row() and months < 14:
		s.deeds.advance_days(30)
		months += 1
		await _frames(2)
	ws.look(0.5)
	_ok("SJ7", not _row() and ws.plague, "(fault) a town that stays sick after the history's plague is caught", "%d months" % months)
	ValleySickness.planted = ""
	ws._read_key = ""
	ws.look(0.5)
	s.deeds.update_town_pressure()
	_ok("SJ7", not ws.plague and ws.sick.is_empty() and ws.told.is_empty() and ws.notices[-1].contains("left") and not ("plague" in s.deeds.store.town_reasons),
		"it ends with the Chronicle's: told, and nobody sick", [ws.notices[-1], s.deeds.store.town_reasons])
	_ok("SJ7", v.ai_director.weather_life.shut_stall_line() == "" and not ValleyNeeds.of(v).outbreak.is_active(), "no stall is shut for it, the draughts cost what they did")


## Until ValleyNeeds has looked who stands by him.
func _until_sample() -> void:
	for _i in 40:
		await process_frame
		if bool(ValleyNeeds.of(v)._near_sick.get(v.local_slot, false)):
			return


func _unfelt() -> void:
	var ws := _sick()
	ws.look(0.5)
	await _to_hour(12)
	var near := _out(_is_sick)
	_ok("SJ8", ws.plague and not near.is_empty() and v.session.player_needs_mode != FullNeedsDiseaseSim.MODE_FULL, "needs off: he sees the sick all the same", ws.sick)
	for _i in 12:
		if near.is_empty():
			break
		LJ.stand(v, (near[0] as ValleyResidents.Agent).pos + Vector3(1, 0, 0))
		await _frames(20)
		await _pass(60)
	ws.look(0.5)
	_ok("SJ8", (_state().get("diseases", {}) as Dictionary).is_empty() and v.player_actor.illness == 0.0, "and catches nothing in twelve hours beside them")
