extends "res://tests/z/probe_reach.gd"
## Cloud Z, 1 January (docs/cloud/z/REACH.md): the first evening and the first morning in a place that is NOT Belorgard, drawn by the seed.
## New Journey by its buttons, the place pressed on the page; then by feet, keys and the cards' own buttons.
##   RE1  he stands on the road of the place he chose (planted: a journey that puts everybody on Belorgard's lane)
##   RE2  no word on his screen speaks of Belorgard's inn, its people or its square (planted: the old goal line)
##   RE3  the guided road, which lies in Belorgard, holds nothing of his: it waits
##   RE4  the houses: wares to buy, a healer, somebody who teaches, work for pay, each on a card of its own
##   RE5  three people of the place answer him
##   RE6  a meal for his coin; a bed from dusk, and he wakes in the morning in the same town
##   RE8  the page offers no life of Belorgard's people under the other town's name
##   RE7  saved and loaded he stands where he stood, and the first line waits as before
## Exit code = failures.
## Run: godot --headless --path game --script res://tests/z/test_reach_evening.gd [-- --seed=5]

const ScreenWords := preload("res://ui/kit/screen_words.gd")

var _checks := 0
var _fails := 0
var _sid := 0


func _ok(row: String, what: String, good: bool, more := "") -> bool:
	_checks += 1
	_fails += int(not good)
	print("  %s %s: %s%s" % ["ok  " if good else "FAIL", row, what, (" (%s)" % more.left(500)) if more != "" else ""])
	return good


func _run() -> void:
	print("== the first evening where it is not Belorgard ==")
	E = Eyes.new(self)
	opt["place"] = "drawn"
	if not _ok("RE1", "New Journey begins, the place pressed on its page", await _begin(), str(opt["place"])):
		quit(1)
		return
	_ok("RE8", "the page shows nobody of Belorgard's as a life to be had there (for Belorgard itself it shows them)", lives.size() == 2 and lives[0] > 0 and lives[1] == 0, str(lives))
	v.enable_autosave = false
	E.seen.clear()                      # the page offers Belorgard too, and may name it: from here on he is elsewhere
	E.found.clear()
	await D.wait_ground()
	await D.frames(30)
	rec = SettlementPlanner.start_record(SettlementServices.design_of(v), String(opt["place"]))
	_sid = int(rec.get("settlement_id", 0))
	_neighbours()
	_ok("RE1", "he stands on the road of %s" % rec.get("name", "?"), _off() <= float(rec.get("radius", 60.0)) + 60.0, "%.0f m from its middle" % _off())
	for _i in 8:
		E.look("arrival")
		await D.frames(60)
	await _shut()
	var l := OrientationLine.of(v.session)
	_ok("RE3", "the guided road waits for him in Belorgard", l.status(v.local_slot) != "active", l.status(v.local_slot))
	await _houses()
	await _folk()
	await _night()
	await _saved(l)
	# The town of Belorgard itself lies on this country's roads, and its news and carts may be spoken of: but not as the place he is in.
	var here := RegEx.create_from_string("([Tt]his is|[Yy]ou come to|reach|[Hh]ere in|[Ww]elcome to) Belorgard")
	var wrong: Array = E.found.keys().filter(func(t: String) -> bool: return E.found[t][1] != ["Belorgard"] or here.search(t) != null or t == "Belorgard")
	_ok("RE2", "no word on his screen speaks of Belorgard's inn or its people, or of Belorgard as the place he is in", wrong.is_empty(), str(wrong))
	_ok("RE2", "planted: the old first card would be seen", here.search(ScreenWords.w("quest.wilkin.card.body")) != null, ScreenWords.w("quest.wilkin.card.body"))
	var eye: RefCounted = Eyes.new(self)
	var lb := Label.new()
	lb.text = ScreenWords.w("quest.wilkin.aim.flagon")
	get_root().add_child(lb)
	eye.look("planted")
	_ok("RE2", "planted: the goal line of the guided road would be seen", not eye.found.is_empty(), lb.text)
	lb.queue_free()
	ValleyArrival.planted_always_here = true
	ValleyArrival.of(v).call(&"_stand")
	await D.frames(2)
	_ok("RE1", "planted: put on Belorgard's lane he is not where he chose", _off() > float(rec.get("radius", 60.0)) + 60.0, "%.0f m" % _off())
	ValleyArrival.planted_always_here = false
	print("reach_evening: %d/%d checks pass" % [_checks - _fails, _checks])
	await D.finish()
	quit(1 if _fails > 0 else 0)


func _off() -> float:
	var p := v.player_actor.global_position
	return Vector2(p.x, p.z).distance_to(rec.get("pos", Vector2(1e6, 1e6)))


func _mine() -> Dictionary:
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	for e: Dictionary in tl.towns(v):
		if int((e["town"] as Dictionary).get("settlement_id", -1)) == _sid:
			return e
	return {}


## Every kind of house once: what its card offers.
func _houses() -> void:
	var has := {"wares": "", "healer": "", "teacher": "", "work": ""}
	var n := 0
	var kinds := TD.kinds_of(_mine())
	for k: String in kinds:
		await _shut()
		await D.go_to(kinds[k])
		await D.press(&"interact")
		await D.frames(4)
		var ids := _card()
		n += int(not ids.is_empty())
		E.look(k)
		if ids.has("buy"):
			has["wares"] = k
		if ids.has("service:healer") or k == "hospital":      # a hospital has its wards on the card itself
			has["healer"] = k
		if ids.has("school:ask"):
			has["teacher"] = k
		for id: String in ids:
			if id.begins_with("act:") and _pays(k, id.substr(4)):
				has["work"] = "%s: %s" % [k, id]
	await _shut()
	_ok("RE4", "every kind of house has its card", n == kinds.size() and n >= 4, "%d of %d" % [n, kinds.size()])
	for w: String in has:
		_ok("RE4", "%s in the place" % w, has[w] != "", has[w])


## Does this piece of work on a house's card pay coin? (its row in towns/kinds)
static func _pays(kind: String, act: String) -> bool:
	for a: Dictionary in TownCatalog.kind(kind).get("acts", []):
		if String(a.get("id", "")) == act:
			for e: Dictionary in a.get("effects", []):
				if (e.get("coin") is float or e.get("coin") is int) and int(e["coin"]) > 0:
					return true
	return false


func _folk() -> void:
	var cr: Object = ValleyLawLife.of(v).towns_of(v)
	var tw: Variant = null
	await D.run_to(LJ.ground(v, Vector3(rec["pos"].x, 0.0, rec["pos"].y)))
	for _i in 900:
		tw = cr.call(&"town", _sid)
		if tw != null and tw.live and not tw.agents.is_empty():
			break
		await physics_frame
	var said := 0
	for a: Variant in (tw.agents if tw != null else []):
		if said >= 3 or String(a.age) == "child" or a.phase == SettlementCrowd.PH_INDOORS:
			continue
		await D.run_to(Vector3(a.pos.x, 0.0, a.pos.z), a.pos, 1.3)
		if SettlementTalk.of(v).use_key(String(a.key)):
			await D.frames(6)
			said += int(not (SettlementTalk.of(v).last_response.get("lines", []) as Array).is_empty())
			E.look("talk with %s" % a.key)
			SettlementTalk.of(v).close()
			await D.frames(4)
	_ok("RE5", "three people of the place answer him", said == 3, str(said))


func _night() -> void:
	var inn: Dictionary = TD.kinds_of(_mine()).get("inn", {})
	if not _ok("RE6", "the place has an inn", not inn.is_empty()):
		return
	await _shut()
	await D.go_to(inn)
	await D.to_dusk()
	await D.go_to(inn)
	await D.press(&"interact")
	await D.frames(4)
	if _card().has("wares") and _card().has("talk") and not _card().has("beds"):      # somebody's stall stands before the door: round it
		await _shut()
		await D.run_to((inn["pos"] as Vector3) + Vector3(1.0, 0.0, 0.0), inn["pos"])
		await D.press(&"interact")
		await D.frames(4)
	var purse := TownLife.money_of(v.session, v.local_slot)
	var meal := ""
	if await D.click("buy"):
		for id: String in _card():
			if id.contains("supper") or id.contains("pie") or id.contains("stew") or id.contains("bread"):
				meal = id
				break
		if meal != "":
			await D.click(meal)
		await D.click("back")
	_ok("RE6", "a meal for his coin", meal != "" and TownLife.money_of(v.session, v.local_slot) < purse, "%s, %d to %d" % [meal, purse, TownLife.money_of(v.session, v.local_slot)])
	var slept := false
	if await D.click("beds"):
		var t0 := TownLife.now_min(v)
		for id: String in _card():
			if id.begins_with("buy:") and (TownModel.row_of(inn, id.substr(4)).get("use", {}) as Dictionary).has("sleep"):
				await D.click(id)
				break
		await D.frames(20)
		slept = TownLife.now_min(v) - t0 >= 240.0
	E.look("the morning")
	var h := TownLife.hour_of(v)
	_ok("RE6", "a bed from dusk, and the morning", slept and h >= 4.0 and h <= 11.0, "%.1f h" % h)
	_ok("RE6", "he wakes in the same town", _off() <= float(rec.get("radius", 60.0)) + 60.0, "%.0f m from its middle" % _off())
	await _shut()


func _saved(l: OrientationLine) -> void:
	var p0 := v.player_actor.global_position
	var was := l.status(v.local_slot)
	var sv: Dictionary = v.action_quick_save(true)
	var ld: Dictionary = v.action_quick_load(true)
	await D.frames(60)
	await D.wait_ground()
	E.look("after the load")
	_ok("RE7", "saved and loaded he stands where he stood", bool(sv.get("ok")) and bool(ld.get("ok")) and v.player_actor.global_position.distance_to(p0) < 1.0, "%.1f m" % v.player_actor.global_position.distance_to(p0))
	_ok("RE7", "and the guided road waits as before", OrientationLine.of(v.session).status(v.local_slot) == was, was)
