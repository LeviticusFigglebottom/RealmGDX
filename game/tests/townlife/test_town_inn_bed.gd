extends SceneTree
## Cloud W (QA's audit 10, rows 2, 3 and its small ones): a bed at a country town's inn by either card of its door, by keys from New
## Journey, and a shop that says why it is shut. The row, its page and the morning's words are lane X's (TownLife `beds`).
##   IB0  New Journey boots the near country; a place in it has an inn
##   IB1  by day the first page's row says from when a bed is let; after dusk it opens the beds, and with too few coppers they say so
##   IB2  the door's other card (SettlementServices), which answers a step to the side, leads to the same beds at the same prices
##   IB3  one press there: he pays that price once, wakes in the morning with no card open, and is told a word of the night
##   IB4  the dawn bell names the town he lies in, and no other
##   IB5  a shop shut on the day of rest says so at its door, on its card and on the board
## Planted (TownLife.planted): "two_prices" is caught by IB2's check, "no_why" by IB5's.
## Said plainly: he runs in a straight line (town_drive.gd), the hour is set by the wait's own rule, the purse is set; the other card is
## opened as that key opens it (open_inn_card). The nights pass behind the loading card, as in a window.
## With let=1 the inn is a dwelling of a small place where somebody has a bed to let (Quarter), and beside the nights:
##   IL1  by day and after dusk its door offers a room under a name of its own
##   IL2  after dusk its host is in the house, and is one of the place's people, at home there
##   IL3  he goes in by that door, stands on its floor, and a bed is on it, or the stair up to one
##   godot --headless --path game --script res://tests/townlife/test_town_inn_bed.gd [-- seed=1] [let=1]

const Craft := preload("res://world/grammar/voxel_craft.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var inn := {}
var let_only := false
var town := ""                    # the inn's town by name
var heard := {}                   # every line the HUD's toast has shown -> true
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail.replace("\n", " / ") + "]") if detail != "" else ""])


func _listen() -> void:
	if v == null or not is_instance_valid(v) or v.hud == null:
		return
	var l: Variant = v.hud.get(&"_status_toast_lbl")
	for line: String in ((l as Label).text if l is Label else "").split("\n", false):
		heard[line] = true


func _to(hour: float) -> void:
	ValleyOrientation.pass_minutes(v, roundi(fposmod(hour - TownLife.hour_of(v), 24.0) * 60.0))
	await D.frames(60)


func _purse(n: int) -> void:
	v.session.surfaces.credit_coin(v.local_slot, n - TownLife.money_of(v.session, v.local_slot))


func _money() -> int:
	return TownLife.money_of(v.session, v.local_slot)


func _shut() -> void:
	for id: String in ["back", "leave"]:
		if tl.card_open():
			await D.click(id)


## E at the door of `b` until its own card is up; the prompt he read there. Somebody may stand before the door and be spoken to by the
## same key: then he steps to the side until the key names the house.
func _door(b: Dictionary) -> String:
	var pr := ""
	await _shut()
	for i in 24:
		var at: Vector3 = b["pos"]
		var a := TAU * float(i) / 8.0
		if i % 8 == 0:
			await D.go_to({"pos": at})
		else:
			await D.run_to(at + Vector3(sin(a), 0.0, cos(a)) * 1.4, at)
		await D.frames(20)
		pr = D.prompt()
		if not pr.contains(String(b["name"])):
			continue
		await D.press(&"interact")
		if tl.card_open() and String(tl._talk.get("bid", "")) == String(b["bid"]):
			return pr
		await D.press(&"ui_cancel")
		await D.frames(30)
	print("  NOTE at %s, %.1f h: no card, '%s', %s (a window: %s)" % [b["name"], TownLife.hour_of(v), pr, str(D.card_ids()), v._is_any_modal_open()])
	return pr


func _choice(id: String) -> Dictionary:
	for c: Dictionary in (tl.last_card.get("choices", []) as Array):
		if String(c["id"]) == id:
			return c
	return {}


func _sum(text: String) -> int:
	var m := RegEx.create_from_string("(\\d+)").search(text)
	return int(m.get_string(1)) if m != null else -1


## The night goes by behind the loading card; until he may move again.
func _slept_until_morning(day: int) -> void:
	for _i in 6000:
		await process_frame
		if TownLife.today(v) > day and not ValleyPassage.is_running(v):
			break
	await D.frames(150)


## The bells he heard, by the towns they name: whether it was this one and no other.
func _bell_ok() -> bool:
	var bells := heard.keys().filter(func(l: String) -> bool: return l.contains("dawn bell"))
	return not bells.is_empty() and bells.all(func(l: String) -> bool: return l.contains(town))


func _run() -> void:
	var seed_v := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		let_only = let_only or a == "let=1"
	D = TD.new(self, "town_inn_bed_%d" % seed_v)
	var j: Dictionary = await D.boot("", seed_v)
	v = D.v
	if bool(j.get("ok", false)):
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		for t: Dictionary in tl.towns(v):
			for b: Dictionary in t["businesses"]:
				if inn.is_empty() and String(b["sid"]) != TownLife.VALLEY_SID and (_is_let(b) if let_only else String(b["kind"]) == "inn" and TownCatalog.tier_index(String(t["town"]["tier"])) >= TownCatalog.tier_index("village")):
					inn = b
					town = String(t["town"]["name"])
	_gate("IB0", not inn.is_empty(), "New Journey, seed %d: %s in %s" % [seed_v, inn.get("name", "no inn"), town])
	if not inn.is_empty():
		process_frame.connect(_listen)
		var orient := ValleyOrientation.of(v)
		if orient != null:
			orient.choose("skip")
		v.hours_behind_card = true
		if let_only:
			await _house()
		if String(inn["kind"]) == "inn":
			await _nights()
		else:
			await _guest_night()
		await _rest_day()
	print("TOWN INN BED: %d/%d passed" % [checks - fails, checks])
	TownLife.planted = ""
	await D.finish()
	quit(1 if fails > 0 else 0)


## Whether the house of `b` is somebody's dwelling with a bed to let.
func _is_let(b: Dictionary) -> bool:
	return bool(TownEvening._building(TownEvening._town(v, String(b["sid"])), String(b["building_id"])).get("let", false)) if TownEvening._town(v, String(b["sid"])) != null else false


## The dwelling itself, as a guest finds it: its door, its host, its bed.
func _house() -> void:
	await D.run_to(LJ.ground(v, inn["pos"]), Vector3.INF, 3.0)
	await _to(20.7)
	var pr := await _door(inn)
	var offers := not _choice("beds").is_empty() or not _choice("service:bed").is_empty()
	_gate("IL1", pr.contains(String(inn["name"])) and offers, "its door is the house's, and the host's card has a bed", "%s | %s" % [pr, str(D.card_ids())])
	await _shut()
	var tw := TownEvening._town(v, String(inn["sid"]))
	var bid := String(inn["building_id"])
	var host := tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return TownEvening._keeps(a, bid))
	var home := host.filter(func(a: SettlementCrowd.Agent) -> bool: return TownEvening._in_house(a, bid) and String(a.r.get("home", "")) == bid)
	_gate("IL2", not home.is_empty(), "its host is in", "%s; %s keeps it by its card" % [host.map(func(a: SettlementCrowd.Agent) -> String: return "%s, %s" % [a.name, a.phase]), inn["keeper"]])
	var d := SettlementServices.design_of(v)
	var part: Dictionary = SettlementDoors.part_of(d, TownEvening._building(tw, bid))
	# (a house of the country names the beds of its ground floor and the foot of its stair where it is grown; the prefab does not hand them on)
	var ctx: Dictionary = (part.get("look", part.get("style", {})) as Dictionary).duplicate()
	if part.has("rooms"):
		ctx["rooms"] = int(part["rooms"])
	var grown: Dictionary = Craft.new().grow_structure(String(part["type"]), int(part["seed"]), ctx)
	var uses: Array = (grown["meta"] as Dictionary).get("uses", []).map(func(u: Array) -> String: return String(u[0]))
	var beds := uses.filter(func(k: String) -> bool: return k.begins_with("bed") or k == "stair_foot")
	var dr: Dictionary = tw.doors.get(bid, {})
	HomeVisits.set_down(v, dr["door"], dr["out_dir"], true)
	await D.frames(90)
	var in_m := -(v.player_actor.global_position - (dr["door"] as Vector3)).dot(dr["out_dir"])
	var up := v.player_actor.global_position.y - (dr["door"] as Vector3).y
	_gate("IL3", bool(dr.get("walk_in", false)) and in_m > 0.3 and absf(up) < 0.8 and not beds.is_empty(), "inside, on its floor, and a bed or the stair to it is there",
		"%.1f m in, %.2f m over the sill, %s of %s" % [in_m, up, beds, uses])
	HomeVisits.set_down(v, dr["door"], dr["out_dir"], false)
	await D.frames(30)


## A night in a house that keeps an alehouse and no inn: the bed is the host's own row (TownDuties "bed"). By day it says from when, by night it is
## slept in at the price told, and the door's other card leads to the same row.
func _guest_night() -> void:
	_purse(300)
	await _to(15.0)
	await _door(inn)
	await D.click("service:bed")
	var row := _choice("service:bed:sleep")
	_gate("IL4", not row.is_empty() and not bool(row["enabled"]) and String(row["hint"]) != "", "by day the bed is shown, and why not yet", str(row))
	await _shut()
	await _to(20.7)
	await _door(inn)
	await D.click("service:bed")
	row = _choice("service:bed:sleep")
	var text := String(row.get("text", ""))
	var other := await _host_by_the_other_card()
	_gate("IL5", text != "" and text == other, "by either card the same bed at the same price", "%s | %s" % [text, other])
	var day := TownLife.today(v)
	var price := ValleyTownHouse.bed_rate(inn)
	var went: bool = await D.click("service:bed:sleep")
	await _slept_until_morning(day)
	var h := TownLife.hour_of(v)
	_gate("IL6", went and text.contains(str(price)) and TownLife.today(v) == day + 1 and h > 6.5 and h < 8.0 and _money() == 300 - price and not v._is_any_modal_open(),
		"he sleeps there for %d coppers and wakes in the morning" % price, "day %d to %d, %.1f h, paid %d, '%s'" % [day, TownLife.today(v), h, 300 - _money(), text])
	await _to(21.0)
	TownLife.planted = "two_prices"
	other = await _host_by_the_other_card()
	TownLife.planted = ""
	_gate("IL5p", other == "", "planted: a second way to a bed is seen", other)
	await _slept_until_morning(TownLife.today(v) - 1)


## The door's other card, its row for a bed, and the text of the host's bed it leads to; "" when it leads elsewhere.
func _host_by_the_other_card() -> String:
	await _by_the_other_card()
	if not tl.card_open() or not await D.click("service:bed"):
		return ""
	return String(_choice("service:bed:sleep").get("text", ""))


## The beds on the open page: row id -> its text.
func _beds() -> Dictionary:
	var out := {}
	for c: Dictionary in (tl.last_card.get("choices", []) as Array):
		if tl.card_open() and String(c["id"]).begins_with("buy:") and TownModel.sleeps(TownModel.row_of(inn, String(c["id"]).substr(4)).get("use", {})):
			out[String(c["id"])] = String(c["text"])
	return out


## The door's other card, and what its row for a bed leads to.
func _by_the_other_card() -> Dictionary:
	await _shut()
	var svc := SettlementServices.of(v)
	for p: Dictionary in SettlementServices.points_of(SettlementServices.design_of(v), SettlementServices.kit_of(v), Vector2(inn["pos"].x, inn["pos"].z)):
		if String(p["kind"]) == "bed" and String((p["service"] as Dictionary)["building"]) == String(inn["building_id"]):
			svc.open_inn_card(p)
			await D.frames(4)
			await D.click("sleep")
			return _beds()
	return {}


func _nights() -> void:
	_purse(300)
	await D.run_to(LJ.ground(v, inn["pos"]), Vector3.INF, 3.0)
	await _to(15.0)
	var pr := await _door(inn)
	var row := _choice("beds")
	_gate("IB1", pr.contains("Take a room") and not row.is_empty() and not bool(row["enabled"]) and String(row["hint"]).contains("18:00"), "by day the first page has the bed, and says from when", "%s | %s" % [pr, str(row)])
	await _shut()
	await _to(20.7)
	_purse(1)
	await _door(inn)
	await D.click("beds")
	var poor: Array = (tl.last_card["choices"] as Array).filter(func(c: Dictionary) -> bool: return String(c["id"]).begins_with("buy:"))
	_gate("IB1", not poor.is_empty() and poor.all(func(c: Dictionary) -> bool: return not bool(c["enabled"]) and String(c["hint"]).contains("cannot pay")), "with one copper every bed says what is wrong", str(poor))
	await _shut()
	_purse(300)
	await _door(inn)
	await D.click("beds")
	var beds := _beds()
	var other := await _by_the_other_card()
	_gate("IB2", not beds.is_empty() and beds == other, "by either card the same beds at the same prices", "%s | %s" % [str(beds), str(other)])
	var day := TownLife.today(v)
	heard.clear()
	var id := String(beds.keys()[0]) if not beds.is_empty() else ""
	var price := _sum(String(beds.get(id, "")).get_slice("—", 1))
	var went: bool = await D.click(id)
	await _slept_until_morning(day)
	var h := TownLife.hour_of(v)
	_gate("IB3", went and TownLife.today(v) == day + 1 and h > 6.5 and h < 8.0 and _money() == 300 - price and not v._is_any_modal_open() and heard.has(TownLife.woke_words(v, inn)),
		"one press, %d coppers, and he wakes with a word of the night" % price, "day %d to %d, %.1f h, paid %d, window %s, %s" % [day, TownLife.today(v), h, 300 - _money(), v._is_any_modal_open(), str(heard.keys())])
	_gate("IB4", _bell_ok(), "the bell of %s, and no other" % town, str(heard.keys()))
	# ---- planted: the other card lets a bed of its own
	await _to(21.0)
	TownLife.planted = "two_prices"
	other = await _by_the_other_card()
	_gate("IB2p", other.is_empty(), "planted: a second way to a bed is seen", str(other))
	TownLife.planted = ""
	await _slept_until_morning(TownLife.today(v) - 1)


## The next day of rest of a place that keeps one: a house shut for it, at noon.
func _rest_day() -> void:
	var shop := {}
	for _d in 8:
		await _to(12.9)
		for t: Dictionary in tl.towns(v):
			for b: Dictionary in t["businesses"]:
				if shop.is_empty() and String(b["sid"]) != TownLife.VALLEY_SID and String(b["kind"]) == "general_shop" and bool(tl.rhythm_at(v, String(b["sid"])).get("rest_day", false)) and not tl.is_open_now(v, b):
					shop = b
		if not shop.is_empty():
			break
		await _to(5.0)
	if shop.is_empty():
		print("  NOTE nobody here keeps a day of rest: IB5 is not asked")
		return
	await D.run_to(LJ.ground(v, shop["pos"]), Vector3.INF, 3.0)
	for plant: String in ["", "no_why"]:
		TownLife.planted = plant
		await _shut()
		var pr := await _door(shop)
		var card := String(tl.last_card.get("body", ""))
		await _shut()
		(tl.handlers["board"] as Object).call(&"_find", tl, v, {"bid": "", "sid": shop["sid"], "keeper": ""}, "")
		var on_board := String(_choice("board:go:market").get("hint", ""))
		await _shut()
		var ok := pr.contains("day of rest") and card.contains("day of rest") and on_board.contains("day of rest")
		_gate("IB5" + ("p" if plant != "" else ""), ok == (plant == ""), "shut at noon, and why" if plant == "" else "planted: shut without a why is caught", "%s | %s | %s" % [pr, card, on_board])
	TownLife.planted = ""
