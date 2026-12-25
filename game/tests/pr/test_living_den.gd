extends SceneTree
## Cloud PR gate (spec ledger P38): the wolf den by the town is a den of the Chronicle. New Journey, a Dark Age.
##   LD01 the town has a living den in the history, and the den in the wood lives by it
##   LD02 left alone it raids the town: food gone, the people hear of it, the notice board asks for help against its wolves
##   LD03 he goes there on foot, presses E and fights until the den is empty: it is empty in the history too, the
##        notice is answered and the board drops it
##   LD04 F5 and F9: still empty, and nothing settles there while nobody lives there in the history
##   LD05 a den the town's men emptied is empty in the wood as well, and people say who did it
##   LD06 an older world, whose Chronicle has no dens: the wolves live by themselves, as before
##   LD07 planted fault: a nest that is not the history's den leaves the history alone when he clears it
##   LD08 by night a strong den's pack hunts on a road outside the town: he meets it there; by day, or with a weak den, it
##        is at home, and it is the same road all night
##   LD09 a prophet and beasts driven from their ground (G032) come in the history, and a townsman tells of each
##   LD10 the shocks nothing reads (omen, flood, blight) are not offered in New Journey's rules
##
##   godot --headless --path game --script res://tests/pr/test_living_den.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const DEN := "deepwood_wolf_den"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## The threats on the board that name the beasts of a den: [{title, objective, settlement_id}].
func _asked(v: LivingValley) -> Array:
	var out: Array = []
	for q: Dictionary in v.session.quest_director.get_quests_by_state("active"):
		if String(q.get("situation_kind", q.get("kind", ""))).contains("threat") and int(q.get("settlement_id", 0)) == int(v.session.active_settlement_id):
			out.append((q.get("surfaces", {}) as Dictionary).get("title", ""))
	return out


func _threat(ch: Object, sid: int) -> Dictionary:
	for s: Variant in ch.call(&"get_active_situations", sid):
		if s is Dictionary and String((s as Dictionary).get("kind_token", "")) == "threat" and String((s as Dictionary).get("state_token", "open")) == "open":
			return s
	return {}


func _go() -> void:
	await process_frame
	var u = U.new("living_den")
	var j: Dictionary = await LJ.begin(self, "living_den", "dark_age", 11)
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		u.check(false, "New Journey boots", j.get("error", ""))
		quit(u.finish())
		return
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var ch: Object = v.session.chronicle
	var sid := int(v.session.active_settlement_id)
	# Dens come and go in the history: the years run (sixty at most) until a strong one hunts round this town.
	for _m in 720:
		if int(pl.history_den(v).get("beasts", 0)) >= 14:
			break
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 30 * 1440)
	v.session.sync_all()
	pl.live_to_today(v)
	var ns := pl.nest_state(v, DEN)
	var den := pl.history_den(v)
	u.check(int(den.get("beasts", 0)) > 0 and String(ns.get("history_den", "")) == str(den["id"]), "LD01 the den in the wood is the history's den", [den, ns])
	print("den %s" % str(den))
	await _prowl(u, v, pl)
	# LD02: the days go by, one by one as he lives them, and nobody goes there. A strong den raids about once a year.
	var ev0 := int(ch.call(&"event_count"))
	var raid := {}
	for _d in 7200:
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1440)
		for e: Dictionary in ch.call(&"events_since", ev0, 0.0, false):
			if String(e.get("text", "")).contains("beasts out of the wild fall on") and int(e.get("place", 0)) == sid:
				raid = e
		ev0 = int(ch.call(&"event_count"))
		v.session.deeds.sync()                             # the town hears its news day by day
		if not raid.is_empty() and int(_threat(ch, sid).get("subkind", 0)) == 1:
			break
	v.session.sync_all()
	var heard := 0
	var st: Object = v.session.deeds.store
	for e_v: Variant in st.events.values():
		heard += 1 if int((e_v.get("payload", [0]) as Array)[0]) == int(raid.get("id", -1)) else 0
	var th := _threat(ch, sid)
	var asked := _asked(v)
	u.check(not raid.is_empty() and heard > 0 and int(th.get("subkind", 0)) == 1 and not asked.is_empty(), "LD02 left alone it raids, people hear, the board asks", [raid.get("text", ""), raid.get("date", ""), heard, th.get("subjects", []), asked])
	print("raid %s | board %s" % [str(raid.get("text", "")), str(asked)])
	# LD03: on foot, by keys, until nothing lives there.
	pl.live_to_today(v)
	ns = pl.nest_state(v, DEN)
	var ce: Object = v.combat_encounters
	for wid: String in ValleyPlaces.WOLF_IDS:           # the three that lie before the den fall in the game's own fight
		if bool((ce.call(&"get_target_status", wid) as Dictionary).get("alive", false)):
			ce.call(&"apply_ally_melee_hit", wid, {"damage": 999.0})
	await _frames(20)
	var at := pl.pos_of(v, DEN)
	await LJ.walk_to(self, v, at, 1.4)
	await _frames(10)
	var ev1 := int(ch.call(&"event_count"))
	var tries := 0
	var said := ""
	while not pl.wn.is_cleared(ns) and tries < 12:
		tries += 1
		if LJ.card_ids(v).is_empty():
			await LJ.press(self, v, &"interact")
		LJ.press_card(v, "fight")
		await _frames(3)
		said = String(pl.last_outcome.get("text", ""))
		pl._heal(v, 1.0)                                # he binds his wounds between two bouts
	LJ.press_card(v, "leave")
	await _frames(30)
	var gone := pl.history_den(v)
	var left := _asked(v)
	var told := (ch.call(&"events_since", ev1, 0.0, false) as Array).filter(func(e: Dictionary) -> bool: return int(e.get("place", 0)) == sid).map(func(e: Dictionary) -> String: return String(e.get("text", "")))
	print("the history's word on it: ", told)
	u.check(pl.wn.is_cleared(ns) and int(gone.get("beasts", 0)) == 0 and _threat(ch, sid).is_empty() and left.is_empty() and not told.any(func(t: String) -> bool: return t.contains("nobody")), "LD03 the den he emptied is empty in the history, and the notice is answered", [tries, said, ns, gone, left])
	# LD04
	await LJ.press(self, v, &"quick_save")
	await _frames(6)
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	ns = pl.nest_state(v, DEN)
	var facts := {"famine": false, "war": false, "den": 0}
	var c0 := pl.wn.is_cleared(ns)
	pl.wn.advance(DEN, ns, int(ns["day"]) + 200, facts)
	var c1 := pl.wn.is_cleared(ns)
	facts["den"] = 9
	pl.wn.advance(DEN, ns, int(ns["day"]) + 300, facts)
	u.check(c0 and c1 and not pl.wn.is_cleared(ns) and int(pl.history_den(v).get("beasts", 0)) == 0, "LD04 after F9 it is empty, and settled again only when beasts are back in the history", [c0, c1, ns])
	# LD05
	ns["history_den"] = "123"
	facts.erase("den")
	pl._live_with_history(v, DEN, ns, facts)
	var ru := str(v.session.quest_log.get_rumors(v.local_slot) if v.session.quest_log.has_method(&"get_rumors") else [])
	u.check(pl.wn.is_cleared(ns) and String(ns["history_den"]) == "" and int(facts["den"]) == 0, "LD05 the town's men emptied it: empty here too", [ns, ru.length()])
	# LD06
	var old := pl.wn.fresh_state(DEN)
	var f2 := {"famine": false, "war": false}
	old["day"] = 10
	pl.wn.clear(DEN, old, 10)
	pl.wn.advance(DEN, old, 400, f2)
	# As many as the rules for beasts allow: a Dark Age keeps more of them than the ground alone would.
	u.check(not pl.wn.is_cleared(old) and is_equal_approx(pl.wn.k_eff(DEN, f2), float(pl.wn.rec(DEN)["capacity"]) * pl.wn._keep_of(DEN)), "LD06 with no dens in the Chronicle the wolves live as before", old)
	# LD07
	var n1 := int(ch.call(&"event_count"))
	pl.clear_nest(v, "alder_boar_wallow")
	u.check(int(ch.call(&"event_count")) == n1, "LD07 planted fault: another nest is not the history's den")
	_shocks(u, v)
	_offer(u)
	await LJ.finish(self, j)
	quit(u.finish())


## The next time it is `h` o'clock (the wild reads the Chronicle's hour).
func _to_hour(v: LivingValley, h: float) -> void:
	var ch: Object = v.session.chronicle
	var t := int(ch.call(&"get_tick"))
	ch.call(&"run_to_tick", t + posmod(int(h * 60.0) - t % 1440, 1440))


func _prowl(u: Object, v: LivingValley, pl: ValleyPlaces) -> void:
	var ce: ValleyCombatEncounters = v.combat_encounters
	var home := ce._wolf_home
	var had: int = int(pl.wn.model["prowl_beasts"])
	pl.wn.model["prowl_beasts"] = 1
	_to_hour(v, 23.0)
	await _frames(40)
	var out := ce._wolf_home
	var spot := pl.prowl_spot(v)
	_to_hour(v, 1.0)
	var w: ValleyWorld = v.world
	var edge := w.road_edge_at(out.x, out.z)
	var howled := false
	LJ.stand(v, LJ.ground(v, Vector3(out.x + 12.0, 0.0, out.z)))
	for _i in 400:                                      # they trot down from the wood: 3 m a second
		await process_frame
		howled = howled or ce._wolves.any(func(x: Dictionary) -> bool: return bool(x["aggro"]))
		if howled:
			break
		for x: Dictionary in ce._wolves:                # the walk itself is not what is tested here
			if String(x["state"]) == "return":
				x["pos"] = x["home_pos"]
	u.check(spot.is_finite() and out.distance_to(home) > 40.0 and edge < 3.0 and Vector2(out.x, out.z).length() >= 70.0 and howled, "LD08 by night the pack hunts on a road, and he meets it there", [home, out, edge, howled])
	print("prowl: from %s to %s" % [str(home), str(out)])
	for x: Dictionary in ce._wolves:
		x["aggro"] = false
	LJ.stand(v, LJ.ground(v, Vector3(6.5, 0.0, -20.0)))
	_to_hour(v, 12.0)
	await _frames(40)
	var by_day := ce._wolf_home
	pl.wn.model["prowl_beasts"] = 99
	_to_hour(v, 23.0)
	u.check(by_day.distance_to(home) < 2.0 and not pl.prowl_spot(v).is_finite(), "LD08 by day, or with a weak den, it is at home", [by_day, home])
	pl.wn.model["prowl_beasts"] = had
	_to_hour(v, 12.0)
	await _frames(20)


func _shocks(u: Object, v: LivingValley) -> void:
	var st: Object = v.session.deeds.store
	var gr: Object = v.session.deeds.dialogue.grammar
	var Ctx: GDScript = load("res://dialogue/dialogue_context.gd")
	var who := 0
	for id: int in st.persons.keys():
		if who == 0 and String(st.token(int(st.persons[id].get("role", 0)))).begins_with("role."):
			who = id
	var said := {}
	for kind: StringName in [&"prophet", &"monster_migration", &"chronicle"]:
		var ev: int = st.emit_event(&"InjectorStarted", [], int(st.settlement_id), 65536, kind)
		st.add_info(who, ev, 1, 190, 0, 0, 100)
		var row := {}
		for r: Dictionary in st.info_of(who):
			if int(r.event) == ev:
				row = r
		var c: Dictionary = Ctx.world(st, {})
		c.speaker = Ctx.speaker(st, who)
		c.fact = Ctx.fact(st, who, row, 0, gr)
		said[kind] = gr.realise("rumour.body", c, 7, {"transforms": false})
	print("told: %s" % str(said))
	for kind: StringName in said.keys():                       # a word may stand at the head of its sentence
		said[kind] = String(said[kind]).to_lower()
	# The Chronicle's own: years go by until both have happened somewhere.
	var ch: Object = v.session.chronicle
	var n0 := int(ch.call(&"event_count"))
	var seen := {}
	for _y in 60:
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 360 * 1440)
		for e: Dictionary in ch.call(&"events_since", n0, 0.0, false):
			if String(e.get("text", "")).contains("preaches in"):
				seen[4] = int(e.get("subkind", 0))
			elif String(e.get("text", "")).contains("driven from their ground"):
				seen[3] = int(e.get("subkind", 0))
		n0 = int(ch.call(&"event_count"))
		if seen.size() == 2:
			break
	u.check(seen == {3: 3, 4: 4} or seen == {4: 4, 3: 3}, "LD09 both come in the history", seen)
	u.check((String(said[&"prophet"]).contains("preacher") or String(said[&"prophet"]).contains("prophet")) and String(said[&"monster_migration"]).contains("beasts have come down")
		and ValleyDeeds.SHOCKS[3] == &"monster_migration" and ValleyDeeds.SHOCKS[4] == &"prophet" and not ValleyDeeds.NEWS_SKIP.has(&"InjectorStarted"), "LD09 a townsman tells of each", said)
	u.check(not String(said[&"chronicle"]).contains("prophet") and not String(said[&"chronicle"]).contains("beasts have"), "LD09 planted fault: a shock without its name is not told as one", said)


func _offer(u: Object) -> void:
	var sc := M6SchemaConfig.new()
	sc.load_all()
	var host := Control.new()
	root.add_child(host)
	var ui: Dictionary = sc.build_ui(host, {"default_tier": "all"})
	var boxes: Dictionary = ((ui["widget_registry"]["sim.injector_set"] as Dictionary)["controls"] as Dictionary)["set_boxes"]
	u.check(boxes.has("prophet") and boxes.has("monster_migration") and boxes.has("plague") and not boxes.has("omen") and not boxes.has("flood") and not boxes.has("blight_spread"), "LD10 no dead shock is offered", boxes.keys())
	host.queue_free()
