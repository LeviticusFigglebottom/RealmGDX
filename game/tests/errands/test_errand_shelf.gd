extends SceneTree
## Cloud MQ, order V88: the errands' shelf (ErrandShelf, ValleyErrands; docs/QUESTS.md "Errands") in a real journey's session.
##   ES1  the validator: the ten are sound; every planted fault (planted_faults.json) is named; a row at fault is left out
##   ES2  the shelf: three seeds, twelve days, nobody takes anything: one quiet board notice the first evening, one or two after,
##        never none, never a taken person twice, three different within three days; the same seed gives the same shelf
##   ES3  only what is true: no errand whose price, war, siege or person is not there; a taken one whose person marches is let go
##   ES4  all ten, both ways, to the end and through what is said days later, by the moves its people offer; each move does what its
##        numbers say to purse, goods, herbs, the made thing, minds, standing and price, and what it cannot pay changes nothing
##   ES5  the planted fault: words without deeds are caught by ES4's measure
##   ES6  left lying it lapses, and the giver minds; a plain pack row is as it was; the board never turns a shelf errand in
##   ES7  saved in the middle: the run, the offers and the prices come back from JSON as they were
##   ES8  the other theme: every errand in its own words, the same numbers
##   godot --headless --path game --script res://tests/errands/test_errand_shelf.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0
var v: LivingValley
var s: ValleySession
var b: ValleyErrands
var sh: ErrandShelf
var slot := 0
var bad: Array[String] = []


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var j := await LJ.begin(self, "errand_shelf")
	if not bool(j.ok):
		_ok("ES0", false, "New Journey", j.error)
	else:
		v = j.v
		s = v.session
		slot = v.local_slot
		b = s.quest_board.errand_book()
		sh = b.shelf()
		v.set_process(false)                      # the days here are the test's own
		_validator()
		_days()
		_truth()
		_all_ten()
		_lapse()
		_save()
		_theme()
	print("ERRAND SHELF: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)


func _doc() -> Dictionary:
	return DataRoot.load_json(ValleyErrands.REL) as Dictionary


static func _plant(doc: Dictionary, f: Dictionary) -> Dictionary:
	var out: Dictionary = doc.duplicate(true)
	var cur: Variant = null
	for r: Dictionary in out["errands"]:
		if String(r["id"]) == String(f["errand"]):
			cur = r
	var at: Array = f["at"]
	for i in at.size() - 1:
		cur = cur[int(at[i])] if cur is Array else cur[at[i]]
	if f.has("drop"):
		(cur as Dictionary).erase(at.back())
	else:
		cur[at.back()] = f["set"]
	return out


func _validator() -> void:
	var known: Array = b._people().keys()
	var ids := b.rows().filter(ErrandShelf.stepped).map(func(r: Dictionary) -> String: return r["id"])
	_ok("ES1", ids.size() == 10 and ErrandShelf.faults(_doc(), known).is_empty(), "ten errands, all sound", [ids, ErrandShelf.faults(_doc(), known)])
	var planted: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/errands/planted_faults.json"))
	var missed: Array = []
	for f: Dictionary in planted["faults"]:
		if not ErrandShelf.faults(_plant(_doc(), f), known).any(func(x: String) -> bool: return x.contains(String(f["says"]))):
			missed.append([f, ErrandShelf.faults(_plant(_doc(), f), known)])
	_ok("ES1", missed.is_empty() and (planted["faults"] as Array).size() >= 15, "%d planted faults, each named" % (planted["faults"] as Array).size(), missed)


## A shelf of its own through `days` days: what is on offer each day.
func _shelf_days(seed_v: int, days: int, snap: Dictionary) -> Array:
	var t := ErrandShelf.new()
	var out: Array = []
	for d in days:
		t.roll(0, b.rows(), 100 + d, seed_v, snap)
		out.append(ErrandShelf._sorted(t.slot(0)["offers"]))
	return out


const TRUE_TODAY := {"bands": {"luxury": "fair"}, "war": false, "siege": false, "away": []}


func _days() -> void:
	var firsts := {}
	var fine := true
	var seen: Array = []
	for seed_v: int in [7, 11, 13]:
		var ds := _shelf_days(seed_v, 12, TRUE_TODAY)
		var first := b.row(ds[0][0]) if (ds[0] as Array).size() == 1 else {}
		firsts[ds[0][0]] = true
		fine = fine and bool((first.get("when", {}) as Dictionary).get("first", false)) and String(first.get("ask", "board")) == "board"
		var three := {}
		for i in ds.size():
			fine = fine and (ds[i] as Array).size() >= 1 and (ds[i] as Array).size() <= 2 and (ds[i] as Array).any(func(id: String) -> bool: return String(b.row(id).get("ask", "board")) == "board")
			if i < 3:
				for id: String in ds[i]:
					three[id] = true
		fine = fine and three.size() >= 3
		seen.append([seed_v, ds])
	_ok("ES2", fine, "one quiet notice the first evening, then one or two, one of them on the board, three different in three days", seen)
	_ok("ES2", _shelf_days(11, 12, TRUE_TODAY) == _shelf_days(11, 12, TRUE_TODAY) and _shelf_days(7, 12, TRUE_TODAY) != _shelf_days(13, 12, TRUE_TODAY), "the seed decides, the same each time")


func _truth() -> void:
	var glut := TRUE_TODAY.duplicate(true)
	glut["bands"] = {"luxury": "glut"}
	glut["away"] = ["dain_copper"]
	var ids := {}
	for d: Array in _shelf_days(11, 40, glut):
		for id: String in d:
			ids[id] = true
	var siege := TRUE_TODAY.duplicate(true)
	siege["siege"] = true
	_ok("ES3", not ids.has("parcel") and not ids.has("slate") and not ids.has("knife") and ids.has("salve") and _shelf_days(11, 6, siege).all(func(d: Array) -> bool: return d.is_empty()),
		"nothing on offer that is not true, or whose person marches, or in a siege", ids.keys())
	var t := ErrandShelf.new()
	t.slot(0)["offers"]["slate"] = 100
	t.take(0, "slate", 100)
	t.roll(0, b.rows(), 101, 11, glut)
	_ok("ES3", String(t.run_of(0, "slate")["state"]) == "moot", "one he has taken is let go when its person marches")


# ------------------------------------------------------------------ all ten

func _fresh() -> void:
	sh._slots.erase(slot)
	b.sync(slot)
	var acc: Dictionary = s.quest_log.ensure_slot(slot)["accepted"]
	for q: Variant in acc.keys():
		if ValleyErrands.is_errand_quest(String(q)):
			acc.erase(q)


func _pid(key: String) -> int:
	return s.deeds.person_by_key(key)


func _state(r: Dictionary) -> Dictionary:
	var out := {"money": int(s.surfaces.coin_of(slot)), "standing": RealmRng.hash_variant(s.progression.faction_ledger.get_faction_rep(slot, ValleyRankVerbs.of(s).home_faction(slot))), "price": sh.slot(slot)["prices"].size(), "made": b._made(slot, "knife")}
	for g: String in ValleySurfaces.BASE_PRICES:
		out[g] = s.surfaces.goods_of(slot, StringName(g))
		out["ledger " + g] = s.m9_world.item_ledger.goods_count(slot, g)
	out["herbs"] = StationCraft.flora_count(s, slot, "herbs")
	for a: String in r["cast"]:
		out["mind " + a] = s.deeds.store.opinion(_pid(r["cast"][a]), s.deeds.join_slot(slot))
	return out


## Did the move do what its numbers say, and nothing else of these?
func _did(at: String, r: Dictionary, what: Dictionary, was: Dictionary, now: Dictionary) -> void:
	var want := {}
	for side: Array in [["costs", -1], ["gives", 1]]:
		var d: Dictionary = what.get(side[0], {})
		want["money"] = int(want.get("money", 0)) + int(side[1]) * int(d.get("money", 0))
		for g: String in d.get("goods", {}):
			want[g] = int(side[1]) * int(d["goods"][g])
			want["ledger " + g] = want[g]
		for g: String in d.get("flora", {}):
			want[g] = int(side[1]) * int(d["flora"][g])
	var e: Dictionary = what.get("eff", {})
	for a: String in e.get("mind", {}):
		want["mind " + a] = int(e["mind"][a])
	for k: String in was:
		if k in ["standing", "price", "made"]:
			continue
		var delta := int(now[k]) - int(was[k])
		if k.begins_with("mind ") and absi(int(now[k])) == 1000:
			continue
		if delta != int(want.get(k, 0)):
			bad.append("%s: %s moved %d, not %d" % [at, k, delta, int(want.get(k, 0))])
	if (was["standing"] != now["standing"]) != e.has("standing"):
		bad.append("%s: standing" % at)
	if (int(now["price"]) > int(was["price"])) != e.has("price"):
		bad.append("%s: price" % at)
	if (what.get("costs", {}) as Dictionary).has("made") and int(now["made"]) != 0:
		bad.append("%s: he still has the knife" % at)


func _provide(costs: Dictionary) -> void:
	for g: String in costs.get("goods", {}):
		s.surfaces.credit_goods(slot, StringName(g), maxi(0, int(costs["goods"][g]) - s.surfaces.goods_of(slot, StringName(g))))
	s.purse.reconcile(slot)
	for f: String in costs.get("flora", {}):
		s.m9_world.item_ledger.add_goods(slot, f, maxi(0, int(costs["flora"][f]) - StationCraft.flora_count(s, slot, f)), {"unit_kg": 0.1})
	if costs.has("made") and b._made(slot, String(costs["made"])) == 0:
		for g: StringName in [&"iron", &"timber"]:
			s.surfaces.credit_goods(slot, g, 1)
		s.purse.reconcile(slot)
		StationCraft.of(s)._cmd_craft(s, slot, {"station": "forge", "recipe": String(costs["made"]), "material": "bloom", "process": "oil"})


## The one move `act` as the person offers it; does it and measures it.
func _move(r: Dictionary, key: String, act: String, what: Dictionary) -> bool:
	var id := String(r["id"])
	var at := "%s %s" % [id, act]
	if not (what.get("costs", {}) as Dictionary).is_empty() and not (r.has("with_it") and act.begins_with("way")):
		var costs: Dictionary = what["costs"]
		if costs.has("goods") or costs.has("flora"):
			for g: String in costs.get("goods", {}):
				s.surfaces.credit_goods(slot, StringName(g), -s.surfaces.goods_of(slot, StringName(g)))
			s.purse.reconcile(slot)
			StationCraft.take_flora(s, slot, "herbs", StationCraft.flora_count(s, slot, "herbs"))
			var was0 := _state(r)
			if bool(b.do(slot, id, act)["ok"]) or _state(r) != was0:
				bad.append("%s: done without what it costs" % at)
	_provide(what.get("costs", {}))
	_provide(what.get("needs", {}))
	var offered := false
	for w: Dictionary in b.with(slot, key):
		for m: Dictionary in w["moves"]:
			offered = offered or (String(w["id"]) == id and String(m["act"]) == act and bool(m["ok"]))
	if not offered and act != "hear":
		bad.append("%s: %s does not offer it" % [at, key])
		return false
	var was := _state(r)
	var res := b.do(slot, id, act)
	if not bool(res["ok"]) or String(res["text"]) == "" or String(res["text"]).contains("{"):
		bad.append("%s: %s" % [at, res])
		return false
	_did(at, r, what, was, _state(r))
	return true


func _play(id: String, way: String, answer: String) -> String:
	_fresh()
	var r := b.row(id)
	sh.slot(slot)["offers"][id] = b._day()
	var talk := String(r.get("ask", "board")) == "talk"
	if not talk and not s.quest_board.notices(slot).any(func(n: Dictionary) -> bool: return n["quest_id"] == "errand_" + id and not n["accepted"]):
		bad.append(id + ": not on the board")
	for a: String in r["cast"]:                      # the children join the town's people when first spoken with
		if _pid(r["cast"][a]) == 0:
			ValleyTalk.of(v)._add_generated({"key": r["cast"][a], "name": b._people()[r["cast"][a]], "role": "child", "age": "child"})
	if talk:
		_move(r, r["cast"][r["giver"]], "take", {"gives": r.get("with_it", {})})
	else:
		s.quest_board.accept(slot, "errand_" + id)
	var told: PackedStringArray = []
	for _i in 12:
		var run := sh.run_of(slot, id)
		var g := ErrandShelf.stage(r, run)
		if g.is_empty():
			break
		if String(s.quest_log.get_entry(slot, "errand_" + id)["objective"]) != b.goal_text(slot, r) or b.goal_text(slot, r).contains("{") or b.goal_text(slot, r).length() > 96:
			bad.append("%s: the journal's task: %s" % [id, b.goal_text(slot, r)])
		if bool(g.get("choice", false)):
			var w: Dictionary = g["ways"][way]
			if not _move(r, r["cast"][w.get("who", g.get("who", ""))], "way:" + way, w):
				return ""
		elif String(g["do"]) == "talk":
			if not _move(r, r["cast"][g["who"]], "step", g):
				return ""
		else:
			if b.places(slot).size() != 1:
				bad.append(id + ": no place")
			var was := _state(r)
			b.do(slot, id, "step")
			_did(id + " place", r, g, was, _state(r))
	var run := sh.run_of(slot, id)
	if String(run["state"]) != "done" or String(s.quest_log.get_entry(slot, "errand_" + id)["status"]) != "completed":
		bad.append("%s/%s: does not end: %s" % [id, way, run])
		return ""
	var l := ErrandShelf.later_of(r, run)
	if b.with(slot, r["cast"][l["who"]]).any(func(w: Dictionary) -> bool: return String(w["id"]) == id):
		bad.append("%s/%s: answered for before its day" % [id, way])
	run["end_day"] = int(run["end_day"]) - int(l["days"])
	sh.slot(slot)["day"] = b._day() - 1
	var due := b.sync(slot)
	if not due.any(func(e: Dictionary) -> bool: return e.get("due", "") == id):
		bad.append("%s/%s: nobody comes back to it: %s" % [id, way, due])
	var says := b.with(slot, r["cast"][l["who"]]).filter(func(w: Dictionary) -> bool: return String(w["id"]) == id)
	if says.size() == 1:
		told.append(String(says[0]["say"]))
	if l.has("ways"):
		_move(r, r["cast"][l["who"]], "later:" + answer, l["ways"][answer])
	else:
		_move(r, r["cast"][l["who"]], "hear", l)
	if String(sh.run_of(slot, id)["later"]["state"]) != "told" or not b.with(slot, r["cast"][l["who"]]).filter(func(w: Dictionary) -> bool: return String(w["id"]) == id).is_empty():
		bad.append("%s/%s: said again" % [id, way])
	return " ".join(told)


func _all_ten() -> void:
	s.surfaces.credit_coin(slot, 500)
	s.purse.reconcile(slot)
	for r: Dictionary in b.rows():
		if not ErrandShelf.stepped(r):
			continue
		bad.clear()
		var id := String(r["id"])
		var a := _play(id, "a", "a")
		var c := _play(id, "b", "a")
		_play(id, "a" if (r["choice"]["ways"]["a"]["later"] as Dictionary).has("ways") else "b", "b")
		_ok("ES4", bad.is_empty() and a != "" and c != "" and a != c, "%s ends both ways and is answered for both ways" % id, bad if not bad.is_empty() else [a.left(80), c.left(80)] as Array)
	bad.clear()
	ValleyErrands.planted_only_words = true
	_play("stones", "a", "a")
	ValleyErrands.planted_only_words = false
	_ok("ES5", bad.any(func(x: String) -> bool: return x.contains("money moved 0, not 5")) and bad.any(func(x: String) -> bool: return x.contains("mind rowan")), "words without deeds are caught", bad)
	bad.clear()


func _price(good: String) -> int:
	s._sync_market_prices_from_chronicle(s.active_settlement_id)
	return int(s.surfaces.market.price_mult_bp[StringName(good)])


func _lapse() -> void:
	_fresh()
	var p0 := _price("cloth")
	sh.add_price(slot, "cloth", -900, b._day(), 7)
	var p1 := _price("cloth")
	_ok("ES4", p1 == clampi(p0 * 9100 / 10000, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP) and p1 < p0, "a price an ending moves is the stall's own price", [p0, p1])
	_fresh()
	sh.slot(slot)["offers"]["parcel"] = b._day()
	b.do(slot, "parcel", "take")
	var tessa := s.deeds.store.opinion(_pid("tessa_road"), s.deeds.join_slot(slot))
	sh.run_of(slot, "parcel")["day"] = b._day() - 6
	sh.slot(slot)["day"] = b._day() - 1
	b.sync(slot)
	_ok("ES6", String(s.quest_log.get_entry(slot, "errand_parcel")["status"]) == "failed" and s.deeds.store.opinion(_pid("tessa_road"), s.deeds.join_slot(slot)) == maxi(-1000, tessa - 160),
		"let lie, it lapses, and the giver minds", s.quest_log.get_entry(slot, "errand_parcel")["status"])
	var plain := {"id": "old_way", "title": "Two of Timber", "offer": "Bring two.", "objective": "Bring 2 timber.", "done_line": "Thanks.", "days": 5, "goal": {"good": "timber", "count": 2}, "reward": {"pay": 12}}
	b._rows.append(plain)
	s.surfaces.credit_goods(slot, &"timber", 2)
	s.purse.reconcile(slot)
	var on: bool = s.quest_board.notices(slot).any(func(n: Dictionary) -> bool: return n["quest_id"] == "errand_old_way" and not n["accepted"])
	var took: bool = bool(s.quest_board.accept(slot, "errand_old_way")["ok"])
	var ready: bool = s.quest_board.notices(slot).any(func(n: Dictionary) -> bool: return n["quest_id"] == "errand_old_way" and bool(n.get("ready", false)))
	var c0 := int(s.surfaces.coin_of(slot))
	var res: Dictionary = s.quest_board.turn_in(slot, "errand_old_way")
	b._rows.pop_back()
	_ok("ES6", on and took and ready and bool(res["ok"]) and int(s.surfaces.coin_of(slot)) == c0 + 12 and not bool(s.quest_board.turn_in(slot, "errand_cheese")["ok"]), "a plain row works as it did; the board turns in no shelf errand", res)


func _save() -> void:
	_fresh()
	sh.slot(slot)["offers"]["button"] = b._day()
	b.do(slot, "button", "take")
	b.do(slot, "button", "step")
	b.do(slot, "button", "way:a")
	sh.add_price(slot, "cloth", -500, b._day(), 5)
	var d: Dictionary = JSON.parse_string(JSON.stringify(sh.to_dict(slot)))
	var h := sh.state_hash()
	var goal := b.goal_text(slot, b.row("button"))
	sh._slots.clear()
	var res := sh.from_dict(slot, d)
	_ok("ES7", bool(res["ok"]) and sh.state_hash() == h and b.goal_text(slot, b.row("button")) == goal and String(sh.run_of(slot, "button")["way"]) == "a", "saved in the middle, the same after", [res, goal])
	_ok("ES7", not bool(ErrandShelf.new().from_dict(0, {"schema_version": 9, "runs": {}, "offers": {}})["ok"]) and bool(ErrandShelf.new().from_dict(0, {})["ok"]), "a strange save is refused, an empty one begins afresh")


func _theme() -> void:
	var was := ThemeData.active_id()
	ThemeData.set_active("prehistoric")
	var t := ValleyErrands.new(s)
	var same: Array = []
	var odd: Array = []
	for r: Dictionary in b.rows():
		var o := t.row(String(r["id"]))
		if o.is_empty() or String(o["offer"]) == String(r["offer"]) and String(r["id"]) != "salve":
			same.append(r["id"])
		if not ErrandShelf.row_faults(o, b._people().keys()).is_empty() or _bones(o) != _bones(r):
			odd.append(r["id"])
		var all := JSON.stringify(o).to_lower()
		for w: String in ["cheese", "mule", "button", "coin", "copper", "priest", "psalm", "sergeant", "captain", "clerk", "toll", "slate", "clove", "knight", "helmet", "market"]:
			if all.contains(w) and not (w == "cheese" and all.count("cheese") == 1) and not (w == "button" and all.count("button") == 1) and not (w == "slate" and all.count("slate") == 1):
				odd.append([r["id"], w])
	ThemeData.set_active(was)
	_ok("ES8", same.is_empty() and odd.is_empty(), "every errand in the other theme's words, with the same numbers", [same, odd])


## A row with every word taken out.
static func _bones(x: Variant) -> Variant:
	if x is Dictionary:
		var out := {}
		for k: String in x:
			if not (k in ["title", "offer", "objective", "asked", "goal", "label", "say", "hint", "ask"]) or not (x[k] is String):
				out[k] = _bones(x[k])
		return out
	if x is Array:
		return (x as Array).map(_bones)
	return x
