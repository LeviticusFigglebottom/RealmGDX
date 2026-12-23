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
	pl.live_to_today(v)
	var ch: Object = v.session.chronicle
	var sid := int(v.session.active_settlement_id)
	var ns := pl.nest_state(v, DEN)
	var den := pl.history_den(v)
	u.check(int(den.get("beasts", 0)) > 0 and String(ns.get("history_den", "")) == str(den["id"]), "LD01 the den in the wood is the history's den", [den, ns])
	print("den %s" % str(den))
	# LD02: the days go by and nobody goes there.
	var ev0 := int(ch.call(&"event_count"))
	var raid := {}
	for _i in 60:
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 10 * 1440)
		for e: Dictionary in ch.call(&"events_since", ev0, 0.0, false):
			if String(e.get("kind_token", "")) == "monster_raid" and int(e.get("place", 0)) == sid:
				raid = e
		if not raid.is_empty():
			break
	v.session.sync_all()
	v.session.deeds.sync()
	v.session.deeds.take_town_news(int(raid.get("tick", 0)) - 1, int(raid.get("tick", 0)))
	var heard := 0
	var st: Object = v.session.deeds.store
	for e_v: Variant in st.events.values():
		heard += 1 if int(e_v.get("kind", 0)) == int(raid.get("kind", -1)) else 0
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
	u.check(pl.wn.is_cleared(ns) and int(gone.get("beasts", 0)) == 0 and _threat(ch, sid).is_empty() and left.is_empty(), "LD03 the den he emptied is empty in the history, and the notice is answered", [tries, said, ns, gone, left])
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
	u.check(not pl.wn.is_cleared(old) and is_equal_approx(pl.wn.k_eff(DEN, f2), float(pl.wn.rec(DEN)["capacity"])), "LD06 with no dens in the Chronicle the wolves live as before", old)
	# LD07
	var n1 := int(ch.call(&"event_count"))
	pl.clear_nest(v, "alder_boar_wallow")
	u.check(int(ch.call(&"event_count")) == n1, "LD07 planted fault: another nest is not the history's den")
	await LJ.finish(self, j)
	quit(u.finish())
