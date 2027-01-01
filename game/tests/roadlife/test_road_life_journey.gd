extends SceneTree
## Cloud U part 1 (RJ): traffic on the road, end to end from New Journey with player commands only (walk, face, press
## interact, press a card's button): walk out of Belorgard on the highroad and the valley's other roads, meet several
## kinds of party (bodies drawn near the player, none popping up in plain view), face one: the HUD prompt names it and
## where it is bound; interact opens the card; greet, ask for news, ask the way; find a pedlar and buy from the pack
## through the one purse; share food (helped, remembered); a save and a load keep the memory; threaten a party (it
## flees, the road thins there, it shies from the player after); outlaws on the road send the travellers near them
## running back the way they came.
## The journey's traffic density (travel.traffic_density, a data knob read from the journey's overrides) is put at 3 so
## the walk is short, and the road encounter rate at 0 so the staged encounters stay out of the way until the test
## places one. Planted faults: a forged party id, a ware not in the pack, a corrupt saved section.
##
## Run: godot --headless --path game --script res://tests/roadlife/test_road_life_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")
const STEP_M := 6.0
const WALK_LIMIT_M := 2600.0
const MET_M := 12.0

var checks := 0
var fails := 0
var walked := 0.0
var met_kinds: Dictionary = {}
var met_sids: Dictionary = {}
var popped := 0
var drawn_max := 0
var _came: Dictionary = {}               # who came into being in his sight and is there still
var _looked := false
var _prev_near: Dictionary = {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "roadlife_journey")
	var v: LivingValley = j.get("v")
	_gate("RJ0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	var s := v.session
	var ov: Dictionary = s.game_session.config_overrides
	ov["travel.traffic_density"] = 3.0
	ov["travel.encounter_rate"] = 0.0
	# The valley draws its people only with a display; the test asks for the drawn stack (as a window would have it)
	# so the bodies, their caps and the no-pop-in rule are exercised too. Scaffolding, not a player command.
	v._mount_ai_stack(true)
	for _i in 3:
		await process_frame
	var rl: RoadLife = ValleyLife.of(v).provider("roadlife") as RoadLife
	_gate("RJ1", rl != null, "the 'roadlife' provider is registered on the valley's life hook")
	if rl == null:
		await _end(j)
		return
	var roads := rl.roads(v)
	var hr: Dictionary = roads.get("east_caravan_highroad", {})
	var outer_words: Array = (hr.get("outer", []) as Array).map(func(o: Dictionary) -> String: return String(o["words"]))
	_gate("RJ2", not hr.is_empty() and roads.size() >= 6 and String(hr["inner_words"]) != "" and not ("" in outer_words),
		"the valley's roads lead from %s to named places" % String(hr.get("inner_words", "")), "%d roads; highroad: %s" % [roads.size(), str(outer_words)])
	# ---- walk out on the highroad, then the other roads, meeting whoever is on them
	var pops := _look_for_pops.bind(rl)
	process_frame.connect(pops)
	var order := ["east_caravan_highroad", "east_farmland_lane", "west_bridge_mill", "north_quarry_road", "south_watchtower_switchback", "deepwood_glade_trail"]
	var rounds := 0
	while (met_kinds.size() < 4 or not _has_trader(rl, v)) and walked < WALK_LIMIT_M and rounds < 3:
		rounds += 1
		for rid: String in order:
			if not roads.has(rid):
				continue
			await _walk_road(v, rl, roads[rid])
			if met_kinds.size() >= 4 and _has_trader(rl, v):
				break
	_gate("RJ3", met_kinds.size() >= 3, "walking %.0f m of road out of Belorgard, the player meets %d kinds of party (%d parties)" % [walked, met_kinds.size(), met_sids.size()],
		str(met_kinds.keys()))
	process_frame.disconnect(pops)
	var has_view := rl.view != null and is_instance_valid(rl.view)
	_gate("RJ4", has_view and drawn_max > 0 and drawn_max <= int((RoadLifeMix.doc()["view"] as Dictionary)["max_parties_drawn"]), "near the player they are bodies (crowd rigs and their animals)", "most drawn at once: %d parties" % drawn_max if has_view else "headless: no view")
	_gate("RJ5", popped == 0, "no body appeared in plain view near the player", "popped %d, deferred %d" % [popped, rl.view.deferred_total if has_view else 0])
	# ---- face a party: the prompt names it and where it is bound; interact opens the card
	var p := await _approach(v, rl, func(q: Dictionary) -> bool: return String(q["state"]) != "flee")
	var want := ""
	if not p.is_empty():
		want = RoadLife.fill(String(RoadLifeMix.doc()["talk"]["prompt" if String(p["state"]) == "moving" or String(p["state"]) == "halt" else ("prompt_camp" if String(p["state"]) == "camp" else "prompt_shelter")]), rl.vars_of(p))
	var pr := LJ.prompt(v)
	_gate("RJ6", not p.is_empty() and pr.begins_with("[@interact] Talk to ") and pr.contains(String((p["names"] as Array)[0])) and (pr.contains(String(p["to"])) or String(p["state"]) == "shelter"),
		"facing a %s, the HUD says so" % String(p.get("kind", "")), pr)
	if p.is_empty():
		await _end(j)
		return
	await LJ.press(self, v, &"interact")
	var ids := LJ.card_ids(v)
	_gate("RJ7", Array(ids).has("greet") and Array(ids).has("news") and Array(ids).has("way") and Array(ids).has("leave"), "interact opens the card: greet, news, the way, farewell", str(ids))
	var halted := rl.party(String(p["sid"]))
	_gate("RJ8", String(halted.get("state", "")) == "halt", "the party stops while it is talked to", String(halted.get("state", "")))
	var slot := v.local_slot
	var log := RoadLifeLog.of(s)
	LJ.press_card(v, "greet")
	await process_frame
	var greet_text := String(rl.last_outcome.get("text", ""))
	LJ.press_card(v, "news")
	await process_frame
	var news_text := String(rl.last_outcome.get("text", ""))
	LJ.press_card(v, "way")
	await process_frame
	var way_text := String(rl.last_outcome.get("text", ""))
	var mem := log.memory_of(slot, String(p["sid"]))
	_gate("RJ9", greet_text != "" and news_text != "" and way_text.contains(String(p["to"])) and Array(mem.get("did", [])) == ["greet", "news", "way"],
		"greet, news and the way are answered and remembered", "%s | %s | %s" % [greet_text, news_text, way_text])
	LJ.press_card(v, "leave")
	await process_frame
	_gate("RJ10", LJ.card_ids(v).is_empty(), "farewell closes the card")
	# ---- a pedlar: see the wares, buy through the one purse
	var ped := await _approach(v, rl, func(q: Dictionary) -> bool: return bool(q.get("trades", false)) and not bool(q.get("chronicle", false)) and String(q["state"]) != "flee", 2)
	if ped.is_empty():
		ped = await _approach(v, rl, func(q: Dictionary) -> bool: return bool(q.get("trades", false)) and String(q["state"]) != "flee")
	_gate("RJ11", not ped.is_empty(), "a trader is found on the road", String(ped.get("kind", "")))
	if not ped.is_empty():
		await LJ.press(self, v, &"interact")
		_gate("RJ12", Array(LJ.card_ids(v)).has("trade"), "a %s offers to show the wares" % String(ped["kind"]), str(LJ.card_ids(v)))
		LJ.press_card(v, "trade")
		await process_frame
		var buys := Array(LJ.card_ids(v)).filter(func(x: String) -> bool: return x.begins_with("buy:"))
		var purse0 := RoadLife.money_of(s, slot)
		var good := String(buys[0]).trim_prefix("buy:") if not buys.is_empty() else ""
		var goods0 := int(s.surfaces.goods_of(slot, StringName(good))) if good != "" else 0
		_gate("RJ13p", not LJ.press_card(v, "buy:nothing") and not bool(rl.choose(v, "buy:nothing").get("ok", true)), "planted fault: a ware not in the pack is refused")
		var ok_buy := good != "" and LJ.press_card(v, "buy:" + good)
		await process_frame
		var purse1 := RoadLife.money_of(s, slot)
		var bought := int((log.memory_of(slot, String(ped["sid"])).get("bought", {}) as Dictionary).get(good, 0))
		_gate("RJ13", ok_buy and purse1 < purse0 and int(s.surfaces.goods_of(slot, StringName(good))) == goods0 + 1 and bought == 1,
			"buying %s: the purse pays, the goods are carried, the pack remembers" % good, "%d -> %d" % [purse0, purse1])
		LJ.press_card(v, "back")
		await process_frame
		var purse2 := RoadLife.money_of(s, slot)
		LJ.press_card(v, "help")
		await process_frame
		var m2 := log.memory_of(slot, String(ped["sid"]))
		_gate("RJ14", bool(m2.get("helped", false)) and RoadLife.money_of(s, slot) == purse2 - int(RoadLifeMix.doc()["help_cost"]),
			"sharing food costs a little and they remember it", str(m2.get("did", [])))
		LJ.press_card(v, "leave")
		await process_frame
		# Meeting them again: they know the player.
		# They have gone on, or he looks another way by now: he turns to them and presses again, as anybody does when nothing opens.
		for _try in 5:
			await LJ.press(self, v, &"interact")
			if LJ.card_ids(v).size() > 0:
				break
			var now: Dictionary = rl.party(String(ped["sid"]))
			print("  no card at the press: the words '%s', they are %s" % [v.hud.prompt_text(), "gone" if now.is_empty() else "%.1f m off, %s" % [Vector2(now["pos"].x - v.player_actor.global_position.x, now["pos"].z - v.player_actor.global_position.z).length() if now.get("pos") is Vector3 else -1.0, now.get("state", "")]])
			if now.is_empty() or not (now.get("pos") is Vector3):
				break
			await LJ.walk_to(self, v, now["pos"], 1.6)
			LJ.face(v, now["pos"])
			for _f in 20:
				await process_frame
		var again := String(rl.last_card.get("body", ""))
		var name0 := String((ped["names"] as Array)[0])
		var want_again := RoadLife.fill(String(RoadLifeMix.doc()["talk"]["body_again_helped"]), rl.vars_of(rl.party(String(ped["sid"])) if not rl.party(String(ped["sid"])).is_empty() else ped))
		_gate("RJ15", LJ.card_ids(v).size() > 0 and int(log.memory_of(slot, String(ped["sid"])).get("times", 0)) >= 2 and again.begins_with(want_again.substr(0, 20)),
			"meeting %s again, they know the player" % name0, again)
		LJ.press_card(v, "leave")
		await process_frame
	# ---- save and load keep the memory
	var path := String(j["tmp"]).path_join("roadlife.rlmsav")
	var sv := s.save_valley(path)
	var before := log.to_dict(slot)
	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	var after := RoadLifeLog.of(s2).to_dict(slot)
	var same := RealmRng.canonical_json(after) == RealmRng.canonical_json(before)
	_gate("RJ16", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and same and not (after.get("met", {}) as Dictionary).is_empty(),
		"a save and a load keep who was met and what was done", "%d met%s" % [(after.get("met", {}) as Dictionary).size(), "" if same else "\n  before %s\n  after  %s" % [str(before), str(after)]])
	var bad := RoadLifeLog.new().from_dict(slot, {"schema_version": 99, "met": "x"})
	_gate("RJ16p", not bool(bad.get("ok", true)), "planted fault: a corrupt saved section is refused", String(bad.get("error", "")))
	s2.release()
	# ---- threaten a party: it flees, the road thins there, it shies from the player after
	var vic := await _approach(v, rl, func(q: Dictionary) -> bool: return String(q["state"]) in ["moving", "camp", "shelter", "halt"] and not bool(q.get("chronicle", false)))
	if not vic.is_empty():
		await LJ.press(self, v, &"interact")
		var purse3 := RoadLife.money_of(s, slot)
		# The parties are worked out anew between the card and the threat, as happens now and then: they flee all the same.
		rl._near = rl.parties_near(v, v.player_actor.global_position, 200.0)
		LJ.press_card(v, "threaten")
		for _i in 3:
			await process_frame
		var fled_p := rl.party(String(vic["sid"]))
		var mem3 := log.memory_of(slot, String(vic["sid"]))
		var dng := RoadParties.danger_at(RoadLifeMix.doc(), log.danger_reports(slot, String(vic["road"])), RoadLife.now_min(v))
		_gate("RJ17", bool(mem3.get("harmed", false)) and RoadLife.money_of(s, slot) >= purse3 and (fled_p.is_empty() or String(fled_p["state"]) == "flee") and dng > 0.0,
			"threatened, the %s drop a little and flee; the road is the more dangerous for it" % String(vic["kind"]), "danger %.2f" % dng)
		var forged := {"kind": ValleyLife.KIND, "provider": "roadlife", "id": "roadlife:" + String(vic["sid"])}
		_gate("RJ18p", not v.use_interact_target(forged), "planted fault: a fleeing party cannot be made to talk")
	var forged2 := {"kind": ValleyLife.KIND, "provider": "roadlife", "id": "roadlife:999999999"}
	_gate("RJ19p", not v.use_interact_target(forged2), "planted fault: a forged party id is refused")
	# ---- outlaws on the road: the travellers near them run back the way they came
	await _outlaws(v, rl)
	# ---- the weather turns, and with it who sets out: the roads near him are drawn anew before that look, a few a frame
	if float(rl._facts.get("storm", 0.0)) > 0.0:      # it storms already (the hour a run comes here hangs on its clock): nothing would turn
		print("  INFO RJ21 it stormed already: cleared first %s" % str(await _turned(v, rl, "clear", true)))
	var ahead := await _turned(v, rl, "storm", true)
	var at_once := await _turned(v, rl, "clear", false)
	_gate("RJ21", int(ahead[0]) >= 0 and int(ahead[0]) <= 4 * roads.size() and int(at_once[0]) > 40 * int(maxi(int(ahead[0]), 1)) / roads.size() and int(at_once[0]) > 200,
		"a storm comes up: %d numbers drawn in the frame that turns, %d before it; planted, nothing drawn ahead, %d" % [ahead[0], ahead[1], at_once[0]])
	v.session.weather_sim.set(&"_manual_override_active", false)
	await _end(j)


func _has_trader(rl: RoadLife, v: LivingValley) -> bool:
	for q: Dictionary in rl.parties_near(v, Vector3.ZERO, 420.0):
		if bool(q.get("trades", false)):
			return true
	return false


## Walks a road from its inner end out and back, a step at a time, noting who is met (within MET_M).
func _walk_road(v: LivingValley, rl: RoadLife, r: Dictionary) -> void:
	var s0 := float(r["s0"]) + 4.0
	var s1 := float(r["s1"]) - 4.0
	var sc := s0
	await _step_to(v, rl, _pt(v, rl, r, sc))
	for leg in 2:
		var dir := 1.0 if leg == 0 else -1.0
		while (sc < s1 if dir > 0.0 else sc > s0):
			sc = clampf(sc + dir * STEP_M, s0, s1)
			await _step_to(v, rl, _pt(v, rl, r, sc))


func _step_to(v: LivingValley, rl: RoadLife, to: Vector3) -> void:
	var from := v.player_actor.global_position
	var view := rl.view
	await LJ.walk_to(self, v, to, 0.0)
	await process_frame
	walked += Vector2(to.x - from.x, to.z - from.z).length()
	var pos := v.player_actor.global_position
	for q: Dictionary in rl.near():
		var qp: Vector3 = q["pos"]
		if Vector2(qp.x - pos.x, qp.z - pos.z).length() <= MET_M:
			met_sids[String(q["sid"])] = true
			met_kinds[String(q["kind"])] = int(met_kinds.get(String(q["kind"]), 0)) + 1
	if view != null and is_instance_valid(view):
		drawn_max = maxi(drawn_max, int(view.counts.get("drawn_parties", 0)))


## Every frame, by where he looked in it: a party that came into being in his sight, and was given a body before it was out of it.
func _look_for_pops(rl: RoadLife) -> void:
	var view := rl.view
	if view == null or not is_instance_valid(view) or view._eye == Vector3.INF:
		return
	var near: Dictionary = {}
	for q: Dictionary in rl.near():
		var sid := String(q["sid"])
		near[sid] = true
		if not RoadLifeView.in_sight(view._v, view._eye, view._fwd, q["pos"]):
			_came.erase(sid)
		elif _looked and not _prev_near.has(sid):
			_came[sid] = true
	for sid: String in _came.keys():
		if not near.has(sid):
			_came.erase(sid)
		elif view._bodies.has(sid):
			popped += 1
			_came.erase(sid)
			print("    popped: %s at %s, he at %s" % [sid, view.body_pos(sid).snappedf(0.1), view._eye.snappedf(0.1)])
	_prev_near = near
	_looked = true


func _pt(v: LivingValley, rl: RoadLife, r: Dictionary, s: float) -> Vector3:
	var xz: Vector2 = rl.road_point(r, s)["p"]
	return LJ.ground(v, Vector3(xz.x, 0.0, xz.y))


## Finds the nearest party that `want` accepts (walking the roads to find one), walks up to it and faces it until the
## interact key would pick it. Returns the party, or {}.
func _approach(v: LivingValley, rl: RoadLife, want: Callable, tries := 14) -> Dictionary:
	var roads := rl.roads(v)
	var ids: Array = roads.keys()
	ids.sort()
	for attempt in tries:
		var pos := v.player_actor.global_position
		var best: Dictionary = {}
		var bd := INF
		for q: Dictionary in rl.parties_near(v, pos, 450.0):
			if not bool(want.call(q)) or rl.view != null and rl.view.waits(String(q["sid"])):      # who waits to be seen is not there for him
				continue
			var d := (q["pos"] as Vector3).distance_to(pos)
			if d < bd:
				bd = d
				best = q
		if best.is_empty():
			await _walk_road(v, rl, roads[ids[attempt % ids.size()]])
			continue
		for _k in 6:
			var cur := rl.party(String(best["sid"]))
			if cur.is_empty():
				cur = best
			var tp: Vector3 = rl._body_pos(cur)
			if not tp.is_finite():
				tp = cur["pos"]
			var lead: Vector3 = (cur.get("vel", Vector3.ZERO) as Vector3) * 1.0
			await LJ.walk_to(self, v, tp + lead, 1.6)
			for _i in 2:
				await process_frame
			var now := rl.party(String(best["sid"]))
			if now.is_empty():
				break
			LJ.face(v, rl._body_pos(now))
			await process_frame
			var pick := v.interact_target() if v.has_method(&"interact_target") else {}
			if LJ.prompt(v).begins_with("[@interact] Talk to ") and (pick.is_empty() or String(pick.get("id", "")) == RoadLife.ID_PREFIX + String(now["sid"])):
				return now
	return {}


## Toll-takers placed on the road ahead (the draw is the director's job, tested by cloud Y): the travellers within
## reach of them flee, the road thins, the rumours (when there) hear of it.
func _outlaws(v: LivingValley, rl: RoadLife) -> void:
	var wild: WildEncounters = ValleyLife.of(v).provider("wild") as WildEncounters
	var slot := v.local_slot
	var target: Dictionary = {}
	for q: Dictionary in rl.parties_near(v, v.player_actor.global_position, 450.0):
		if String(q["state"]) in ["moving", "camp", "shelter"] and not bool(q.get("chronicle", false)):
			target = q
			break
	if target.is_empty() or wild == null:
		_gate("RJ20", false, "outlaws on the road send the travellers near them running", "no traveller to test with")
		return
	# He goes after whoever is nearest until he is by them: they walk on meanwhile, and one may be off the road's end before he comes.
	for _k in 6:
		await LJ.walk_to(self, v, target["pos"], 20.0)
		var me := v.player_actor.global_position
		var about := rl.parties_near(v, me, 450.0).filter(func(q: Dictionary) -> bool: return String(q["state"]) in ["moving", "camp", "shelter"] and not bool(q.get("chronicle", false)))
		about.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return me.distance_squared_to(a["pos"]) < me.distance_squared_to(b["pos"]))
		if about.is_empty():
			break
		target = about[0]
		if me.distance_to(target["pos"]) < 40.0:
			break
	if not wild.live_of(slot).is_empty():
		wild._clear(v, slot)
	var place := wild.place_info(v, v.player_actor.global_position)
	var e := wild._make(v, "highwaymen", wild.read_world(v, place), place, {}, 9101, WildEncounters.now_min(v))
	e["pos"] = target["pos"]
	wild._live[slot] = e
	var d0: int = (RoadLifeLog.of(v.session).slot(slot)["dangers"] as Array).size()
	# RoadLife reads dangers every TICK_S (0.25 s) of its own time, which falls behind the wall in long frames (the engine gives a frame no more
	# than four ticks): up to eight looks of its own, leaving as soon as the danger is noted.
	var t_end := rl._real_t + 8.0 * RoadLife.TICK_S
	while rl._real_t < t_end and (RoadLifeLog.of(v.session).slot(slot)["dangers"] as Array).size() == d0:
		await process_frame
	for _i in 3:
		await process_frame
	var after := rl.party(String(target["sid"]))
	var d1: int = (RoadLifeLog.of(v.session).slot(slot)["dangers"] as Array).size()
	_gate("RJ20", (after.is_empty() or String(after["state"]) == "flee") and d1 == d0 + 1,
		"toll-takers on the road: the %s near them flee back the way they came, and the danger is noted" % String(target["kind"]),
		"%s, dangers %d -> %d" % [String(after.get("state", "gone")), d0, d1])
	wild._clear(v, slot)


## [numbers drawn in the frame in which the facts turn (-1: they did not), numbers drawn in the frames before it].
func _turned(v: LivingValley, rl: RoadLife, weather: String, draws_ahead: bool) -> Array:
	rl.draws_ahead = draws_ahead
	RoadParties._set_out.clear()               # a sky that has been before is remembered: nobody would be drawn for it
	for _i in 20:
		await process_frame
	v.session.weather_sim.set_weather_override(weather)
	rl._facts_t = rl._real_t - RoadLife.FACTS_S + RoadLife.AHEAD_S + 0.3
	var was := float(rl._facts.get("storm", 0.0))
	var before := 0
	var until := rl._real_t + 20.0
	while rl._real_t < until:
		var n := RoadParties.drawn_n
		await process_frame
		if float(rl._facts.get("storm", 0.0)) != was:
			rl.draws_ahead = true
			return [RoadParties.drawn_n - n, before]
		before += RoadParties.drawn_n - n
	return [-1, before]


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("ROADLIFE JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
