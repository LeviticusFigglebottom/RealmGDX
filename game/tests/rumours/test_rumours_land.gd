extends "res://tests/z/test_reach_evening.gd"
## Cloud U, 1 January (docs/cloud/u/WEEK.md): rumours where it is not Belorgard. New Journey by its buttons, a place drawn by the seed
## pressed on the page; then by feet, E and the talk's own rows.
##   RL1  the people of the place, asked for the news, tell of a place near by: a rumour, its way from there, a mark on his map
##        (planted: as it was until 1 January, nobody outside Belorgard has one)
##   RL2  what they tell of lies within a walk of that town, and is not told as Belorgard's
##   RL3  no answer holds more than three pieces of news
##   RL4  he goes there, and the rumour has its end; whoever told him of it hears from him how it was, once
##   RL5  who keeps the inn or trades sells a map of the roads about that town: his purse pays, its roads are on his map, and it is sold once
##   RL6  saved and loaded, rumour, mark and map are as they were
## Exit code = failures.
## Run: godot --headless --path game --script res://tests/rumours/test_rumours_land.gd [-- --seed=5]

var ru: ValleyRumours
var tw: Variant = null
var _most := 0


func _run() -> void:
	print("== rumours where it is not Belorgard ==")
	E = Eyes.new(self)
	if not opt.has("place") or String(opt["place"]) == "hamlet_1":
		opt["place"] = "drawn"
	if not _ok("RL0", "New Journey begins elsewhere", await _begin(), str(opt["place"])):
		quit(1)
		return
	v.enable_autosave = false
	await D.wait_ground()
	rec = SettlementPlanner.start_record(SettlementServices.design_of(v), String(opt["place"]))
	_sid = int(rec["settlement_id"])
	ru = ValleyLife.of(v).provider("rumours") as ValleyRumours
	await D.frames(120)
	await _shut()
	await _to_town()
	await _until_day()
	ValleyRumours.planted_mute_land = true
	var mute := await _ask_round(4, false)
	_ok("RL1", "planted: as it was, nobody here tells of any place", mute.is_empty(), str(mute))
	ValleyRumours.planted_mute_land = false
	var told := await _ask_round(12, true)
	if _ok("RL1", "asked for the news, somebody of %s tells of a place near by" % rec["name"], not told.is_empty(), str(told.get("line", ""))):
		await _follow(told)
	_ok("RL3", "no answer holds more than three pieces of news", _most > 0 and _most <= ValleyRumours.NEWS_MOST, str(_most))
	await _map()
	await _kept()
	print("rumours_land: %d/%d checks pass" % [_checks - _fails, _checks])
	await D.finish()
	quit(1 if _fails > 0 else 0)


func _to_town() -> void:
	await D.run_to(LJ.ground(v, Vector3(rec["pos"].x, 0.0, rec["pos"].y)))
	var cr: Object = ValleyLawLife.of(v).towns_of(v)
	for _i in 900:
		tw = cr.call(&"town", _sid)
		if tw != null and tw.live and not tw.agents.is_empty():
			return
		await physics_frame


## He came in the afternoon; people are out of doors till the evening, and from the morning on.
func _until_day() -> void:
	for _n in 20:
		var h := TownLife.hour_of(v)
		if h >= 9.0 and h < 18.0:
			return
		await D.press(&"rest_wait")
		await D.frames(3)
		var rq := ValleyRest.of(v)
		if rq.card_open() and rq.choice_ids().has("wait_hour"):
			rq._card.choice_selected.emit("wait_hour")
		await D.frames(8)
		await _shut()


func _row(st: SettlementTalk, id: String) -> bool:
	for _i in 6:
		var menu: Array = st.last_response.get("menu", [])
		for m: Dictionary in menu:
			if String(m["id"]) == id:
				st.panel.call(&"_pick", id, String(m["label"]))
				await D.frames(8)
				return true
		var turned := false
		for turn: String in [TalkMenu.QUESTIONS, "menu:group:goods", TalkMenu.MORE]:
			for m: Dictionary in menu:
				if not turned and String(m["id"]) == turn:
					st.panel.call(&"_pick", turn, String(m["label"]))
					await D.frames(6)
					turned = true
		if not turned:
			return false
	return false


func _talk_to(a: Variant) -> bool:
	await _shut()
	await D.run_to(Vector3(a.pos.x, 0.0, a.pos.z), a.pos, 1.3)
	var st := SettlementTalk.of(v)
	if not st.use_key(String(a.key)):
		return false
	await D.frames(6)
	return st.is_open()


var _asked := {}

## Goes from one to the next and asks for the news; {} or {key, subject, pos, line} of the first rumour of a place.
func _ask_round(n: int, want: bool) -> Dictionary:
	var st := SettlementTalk.of(v)
	var asked_n := 0
	for a: Variant in tw.agents:
		if asked_n >= n:
			break
		if String(a.age) == "child" or a.phase == SettlementCrowd.PH_INDOORS or _asked.has(a.key) or not await _talk_to(a):
			continue
		_asked[a.key] = true
		asked_n += 1
		ru.last_told = {}
		if await _row(st, "topic:rumours"):
			_most = maxi(_most, (st.last_response.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) in ["rumour", "topic", "news"]).size())
		var got: Dictionary = ru.last_told
		st.close()
		await D.frames(4)
		if got.has("rumour_id") and not got.has("retold"):
			var r := ru.book(v).rumour(v.local_slot, String(got["rumour_id"]))
			print("    %s (%s): %s" % [a.name, a.r.get("role", ""), got["line"]])
			if want:
				return {"key": a.key, "rid": got["rumour_id"], "pos": Vector2(float(r["pos"][0]), float(r["pos"][1])), "line": got["line"], "agent": a}
			return got
	return {}


func _follow(t: Dictionary) -> void:
	var slot := v.local_slot
	var mk := MapKnowledge.of(v.session)
	_ok("RL1", "and his map has its mark", not mk.mark_of(slot, t["rid"]).is_empty(), str(mk.mark_of(slot, t["rid"])))
	var far := (t["pos"] as Vector2).distance_to(rec["pos"])
	_ok("RL2", "it lies within a walk of %s, and nothing in it is Belorgard's" % rec["name"], far < 2100.0 and not String(t["line"]).contains("Belorgard"), "%.0f m" % far)
	await D.run_to(LJ.ground(v, Vector3(t["pos"].x, 0.0, t["pos"].y)))
	for _i in 40:
		if String(ru.book(v).rumour(slot, t["rid"]).get("state", "")) in ["true", "exaggerated", "false"]:
			break
		await D.frames(10)
	var state := String(ru.book(v).rumour(slot, t["rid"]).get("state", ""))
	_ok("RL4", "he goes there, and the rumour has its end", state in ["true", "exaggerated", "false"], state)
	await _to_town()
	await _until_day()
	var heard := 0
	for _n in 2:
		if await _talk_to(t["agent"]):
			heard += (SettlementTalk.of(v).last_response.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "rumour_end").size()
			print("    back with %s: %s" % [t["agent"].name, (SettlementTalk.of(v).last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return "[%s] %s" % [l.get("kind", ""), l.get("text", "")])])
			SettlementTalk.of(v).close()
			await D.frames(6)
	_ok("RL4", "whoever told him of it hears how it was, once", heard == 1, str(heard))


func _map() -> void:
	var st := SettlementTalk.of(v)
	var slot := v.local_slot
	var seller: Variant = null
	for a: Variant in tw.agents:
		if seller == null and bool(ru.mill.teller_row(ru.mill.teller_kind_of_role(String(a.r.get("role", "")), a.age)).get("sells", false)) and a.phase != SettlementCrowd.PH_INDOORS:
			seller = a
	if seller == null:
		print("    (nobody who sells a map is out of doors here)")
		return
	var purse := TownLife.money_of(v.session, slot)
	var ways := ValleyRumours.roads_of_town(v, String(rec["name"]))
	var open_ := await _talk_to(seller)
	var sold: bool = open_ and await _row(st, "rumours:map")
	var said := " ".join((st.last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.get("text", ""))))
	var left := TownLife.money_of(v.session, slot)
	_ok("RL5", "%s (%s) sells him a map of the roads about %s for coin" % [seller.name, seller.r.get("role", ""), rec["name"]], sold and left < purse, "%d to %d: %s" % [purse, left, said])
	_ok("RL5", "its roads are on his map", not ways.is_empty() and ways.all(func(id: String) -> bool: return MapKnowledge.of(v.session).knows_road(slot, id)), str(ways))
	var again: bool = await _row(st, "rumours:map")
	_ok("RL5", "and it is sold once, and not offered again", TownLife.money_of(v.session, slot) == left and not again, "offered again: %s" % again)
	st.close()
	await D.frames(4)


func _kept() -> void:
	var slot := v.local_slot
	var was := [ru.book(v).to_dict(slot), MapKnowledge.of(v.session).to_dict(slot)]
	var ok_: bool = bool((v.action_quick_save(true) as Dictionary).get("ok")) and bool((v.action_quick_load(true) as Dictionary).get("ok"))
	await D.frames(20)
	var b: Dictionary = ru.book(v).to_dict(slot)
	_ok("RL6", "saved and loaded, his rumours and what he has bought are as they were", ok_ and JSON.stringify(b["rumours"]) == JSON.stringify(was[0]["rumours"]) and b["bought"] == was[0]["bought"], "%d rumours" % (b["rumours"] as Dictionary).size())
