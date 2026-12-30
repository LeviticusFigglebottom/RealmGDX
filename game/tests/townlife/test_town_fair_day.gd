extends SceneTree
## Cloud CT, row A110: a fair in Belorgard. From New Journey, by player commands (walk, face, interact, a card's buttons, the wait
## key, quick save and quick load): the player lives till the fair, hears of it days before, buys a rare thing, shoots at the butts
## and wrestles in the ring.
##   FD1  days before, the keepers and the notice board name the fair and count the days; planted: a week before nobody does
##   FD2  the evening before, the inn's card names the fair, the traders who come and the games
##   FD3  the day: four traders and two games apart from one another; before the hour no game is held
##   FD4  a trader has his one rare thing: bought, it is gone; what it does is done
##   FD5  the butts: paid for once; each button tells the odds, the wind and what must be beaten; an arrow is loosed
##   FD6  quick save after the first arrow, the rest shot, quick load: one arrow shot, as it was, and the same arrows fly again
##   FD7  the ring: a bout to its end by the buttons; the purse by the prize or not, the hour passed
##   FD8  one try each: the cards have no more to pay for; planted: with the old fault a second try is sold
##   FD9  in the evening the games are gone, and it is told who took the prizes
##   FD10 the next market day is a market day: no rare thing, no game
##   FD11 planted: under siege, and in a plague, there is no fair
## Run: godot --headless --path game --script res://tests/townlife/test_town_fair_day.gd

const TD := preload("res://tests/townlife/town_drive.gd")


class Troubled extends TownLife:
	var real: TownLife = null
	var crisis := ""

	func town_of(lv: Node, sid: String) -> Dictionary:
		return real.town_of(lv, sid)

	func crises_at(_lv: Node, _sid: String) -> Array:
		return [crisis] if crisis != "" else []


var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var fa: TownFair = null
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _open(b: Dictionary) -> String:
	for _i in 6:
		await D.go_to(b)
		var pr: String = D.prompt()
		await D.press(&"interact")
		await D.frames(2)
		if tl.card_open() and String((tl._talk as Dictionary).get("bid", "")) == String(b["bid"]):
			return pr
		if not await D.click("leave"):
			await D.click("close")       # somebody with a request of his own stands there: his card is shut otherwise
		await D.frames(30)            # somebody stands in the way: a moment later
	return ""


## Walks up to a game from the square's side and opens its card. Returns the prompt.
func _game(g: String) -> String:
	var at: Dictionary = fa.spots(tl, v)[g]
	for i in 6:
		var yaw := float(at["yaw"]) + 0.4 * i * (1 if i % 2 == 0 else -1)
		await D.run_to(at["pos"] + Vector3(sin(yaw), 0.0, cos(yaw)) * 1.8, at["pos"])
		var pr: String = D.prompt()
		await D.press(&"interact")
		await D.frames(2)
		if tl.card_open() and String((tl._talk as Dictionary).get("bid", "")) == "fair:" + g:
			return pr
		if not await D.click("leave"):
			await D.click("close")       # somebody with a request of his own stands there: his card is shut otherwise
		await D.frames(30)
	return ""


func _inn() -> Dictionary:
	for b: Dictionary in tl.businesses(v):
		if String(b["kind"]) == "inn":
			return b
	return {}


func _night() -> void:
	await D.to_dusk()
	var inn := _inn()
	await _open(inn)
	await D.click("beds")
	for id: String in D.card_ids():
		if id.begins_with("buy:") and (TownModel.row_of(inn, id.substr(4)).get("use", {}) as Dictionary).has("sleep") and await D.click(id):
			break
	await D.click("back")
	await D.click("leave")
	await D.frames(4)


func _wait_until(hour: float) -> void:
	for _i in 14:
		if TownLife.hour_of(v) >= hour:
			return
		await D.press(&"rest_wait")
		var rq := ValleyRest.of(v)
		if rq.card_open():
			rq._card.choice_selected.emit("wait_hour")
		await D.frames(8)


func _here() -> Array:
	return tl.businesses(v).filter(func(b: Dictionary) -> bool: return bool(b.get("visiting", false)))


func _body() -> String:
	return String(tl.last_card.get("body", ""))


func _row(id: String) -> Dictionary:
	for c: Dictionary in (tl.last_card.get("choices", []) as Array):
		if String(c["id"]) == id:
			return c
	return {}


func _purse() -> int:
	return TownLife.money_of(v.session, v.local_slot)


func _rec() -> Dictionary:
	return TownFair.record(TownLifeLog.of(v.session), 0, TownLife.today(v))


func _left() -> int:
	return int(TownFair.coming(tl, v, TownLife.today(v))["day"]) - TownLife.today(v)


func _refind() -> void:
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	fa = tl.handlers["fair"] as TownFair


## Shoots what arrows are left at the mark with the best worth by the odds on the buttons. Returns what was said.
func _shoot_out() -> Array:
	var said: Array = []
	for _i in 4:
		var best := ""
		var worth := -1.0
		for m: Dictionary in (TownFair.doc()["butts"]["marks"] as Array):
			var c := _row("fair:butts:mark:" + String(m["id"]))
			if not c.is_empty() and float(m["points"]) * String(c["hint"]).get_slice(", ", 1).to_int() > worth:
				worth = float(m["points"]) * String(c["hint"]).get_slice(", ", 1).to_int()
				best = String(c["id"])
		if best == "":
			break
		await D.click(best)
		said.append(_body())
	return said


func _run() -> void:
	D = TD.new(self, "town_fair_day")
	var j: Dictionary = await D.boot()
	v = D.v
	_gate("FD0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if bool(j.get("ok", false)):
		_refind()
		v.session.surfaces.credit_coin(v.local_slot, 900)   # scaffolding: some weeks' beds, a rare thing, two games
		await _fair()
	TownFair.planted_twice = false
	await D.finish()
	print("TOWN FAIR DAY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _fair() -> void:
	print("  day %d, %d days to %s" % [TownLife.today(v), _left(), TownFair.coming(tl, v, TownLife.today(v))])
	if _left() < 4:                    # some worlds open on a fair, or just before one: the next is lived through
		while _left() < 20:
			await _night()
	while _left() > 5:                 # scaffolding: the weeks between go by on the valley's own clock, five days at a time
		ValleyOrientation.pass_minutes(v, mini(5, _left() - 5) * 1440)
		await D.frames(20)
	print("  day %d, %d days to %s, %d ms" % [TownLife.today(v), _left(), TownFair.coming(tl, v, TownLife.today(v)), Time.get_ticks_msec()])
	await _night()
	var name := String(TownFair.coming(tl, v, TownLife.today(v))["name"])
	await _open(_inn())
	var before := _left()
	var early := _body()
	var early_board := TownFair.notice(v)
	await D.click("leave")
	while _left() > 2:
		await _night()
	await _open(_inn())
	var soon := _body()
	await D.click("leave")
	var pres: ValleyDeedsPresenter = v.deeds_presenter
	var bp := ValleyDeeds.NOTICE_BOARD_POS
	for _i in 6:
		await D.run_to(bp + Vector3(0.0, 0.0, 1.6), bp)
		await D.press(&"interact")
		await D.frames(3)
		if pres.is_card_open():
			break
		if not await D.click("leave"):
			await D.click("close")       # somebody with a request of his own stands there: his card is shut otherwise
		await D.frames(30)
	var board := str(pres._card.card().get("_spec")) if pres.is_card_open() else ""
	pres.close_card()
	await D.frames(3)
	_gate("FD1", soon.to_lower().contains(name.to_lower() + " is in 2 days") and board.to_lower().contains(name.to_lower()), "two days before, a keeper and the notice board speak of it", soon.left(160))
	_gate("FD1p", before != 4 or (not early.to_lower().contains(name.to_lower()) and early_board.is_empty()), "planted: %d days before nobody does" % before)
	while _left() > 1:
		await _night()
	await D.to_dusk()
	await _open(_inn())
	var eve := _body()
	await D.click("leave")
	var vis: TownVisitors = tl.handlers["visitors"]
	var names: Array = vis.on_day(tl, v, TownLife.today(v) + 1).map(func(b: Dictionary) -> String: return String(b["name"]))
	_gate("FD2", names.size() == 4 and names.all(func(n: String) -> bool: return eve.contains(n)) and eve.contains(name) and eve.contains("butts") and eve.contains("ring"), "the evening before, all of it", eve.left(330))
	# ---- the day
	await _night()
	await D.frames(4)
	var none := fa.look.is_empty() and TownLife.hour_of(v) < 8.0
	await _wait_until(8.0)
	await D.frames(8)
	var here := _here()
	var at: Array = here.map(func(b: Dictionary) -> Vector3: return b["pos"])
	at.append_array((fa.look as Dictionary).values().map(func(x: Dictionary) -> Vector3: return x["pos"]))
	var apart := at.size() == 6
	for i in at.size():
		for k in i:
			apart = apart and Vector2(at[i].x - at[k].x, at[i].z - at[k].z).length() >= 3.9
	_gate("FD3", none and _left() == 0 and here.size() == 4 and fa.look.size() == 2 and apart, "%s: four traders and two games on the square" % name, str(at))
	if fa.look.size() != 2 or here.is_empty():
		return
	# ---- a rare thing
	var b0: Dictionary = here[0]
	var rare: Dictionary = TownCatalog.kind(String(b0["kind"]))["rare"]
	await _open(b0)
	await D.click("buy")
	var m0 := _purse()
	var got: bool = await D.click("buy:" + String(rare["id"]))
	var m1 := _purse()
	var gone := not bool(_row("buy:" + String(rare["id"])).get("enabled", true))
	await D.click("back")
	await D.click("leave")
	_gate("FD4", got and gone and m0 - m1 >= 15, "%s sells %s, once" % [b0["name"], rare["words"]], "purse %d -> %d; %s" % [m0, m1, rare["use"]])
	# ---- the butts
	var pr := await _game("butts")
	var beat := str(tl.last_card["facts"])
	var paid: bool = await D.click("fair:butts:enter")
	var m2 := _purse()
	var tells := ["ring", "inner", "peg"].map(func(m: String) -> String: return String(_row("fair:butts:mark:" + m).get("hint", "")))
	var facts := str(tl.last_card["facts"])
	print("  '%s' | %s | %s | %s" % [pr, beat, tells, facts])
	await D.click("fair:butts:mark:inner")
	var one: Array = (_rec()["shots"] as Array).duplicate()
	var said1 := _body()
	_gate("FD5", pr.contains("The butts") and paid and m1 - m2 == int(TownFair.doc()["entry"]) and tells.all(func(t: String) -> bool: return t.contains(" in 10") and t.contains("points")) and facts.contains("Wind") and facts.contains("To beat")
		and one.size() == 1 and said1 != "", "three arrows for a few coppers, the odds on every mark", said1)
	await D.click("leave")
	# ---- quick save, the rest, quick load
	await D.press(&"quick_save")
	await D.frames(30)
	await _game("butts")
	var first := await _shoot_out()
	var shots: Array = (_rec()["shots"] as Array).duplicate()
	var m3 := _purse()
	await D.click("leave")
	await D.press(&"quick_load")
	await D.frames(90)
	_refind()
	var back: Array = (_rec()["shots"] as Array).duplicate()
	var m4 := _purse()
	var t0 := ValleyOrientation.visible_minute(v)
	await _game("butts")
	var again := await _shoot_out()
	var took := ValleyOrientation.visible_minute(v) - t0
	var won: bool = TownFair._took_butts(_rec(), TownFair.field(int(v.session.world_seed), TownLife.today(v), fa._names(v)))
	_gate("FD6", back == one and m4 == m2 and shots.size() == 3 and _rec()["shots"] == shots and again == first and _purse() == m3 and m3 - m2 == (int(TownFair.doc()["prize"]["sum"]) if won else 0) and took >= 28,
		"loaded, one arrow is shot and the same arrows fly; %s" % ("the prize is his" if won else "one of the town keeps it"), "%s -> %s; %s; %d min" % [one, shots, again.back() if not again.is_empty() else "", took])
	var last := D.card_ids() as PackedStringArray
	await D.click("leave")
	# ---- the ring
	var prr := await _game("ring")
	var m5 := _purse()
	var odds := str(tl.last_card["facts"])
	await D.click("fair:ring:enter")
	var opp := TownFair.opponent(int(v.session.world_seed), TownLife.today(v), fa._names(v))
	var counter := String(((TownFair.ring_cfg()["habits"] as Dictionary)[String(opp["habit"])] as Dictionary)["counter"])
	var rounds := 0
	while await D.click("fair:ring:move:" + counter):
		rounds += 1
		print("  round %d: %s" % [rounds, _body()])
	var ring_won := bool(_rec()["ring_won"])
	_gate("FD7", prr.contains("The ring") and odds.contains(" in 10") and rounds >= 2 and bool(_rec()["duel"]["over"]) and _purse() - m5 == (int(TownFair.doc()["prize"]["sum"]) if ring_won else 0) - int(TownFair.doc()["entry"]),
		"%d rounds with %s: %s" % [rounds, opp["name"], "thrown" if ring_won else "he keeps the ring"], "%s | %s" % [odds, _body()])
	var ring_last := D.card_ids() as PackedStringArray
	await D.click("leave")
	# ---- once
	var bag: Dictionary = TownLifeLog.of(v.session).slot(0)["bag"]
	TownFair.planted_twice = true
	await _game("ring")
	var sold := not _row("fair:ring:enter").is_empty()
	TownFair.planted_twice = false
	await D.click("leave")
	_gate("FD8", last == PackedStringArray(["leave"]) and ring_last == PackedStringArray(["leave"]) and int(bag.get("silver_arrow", 0)) == int(won) and int(bag.get("ram_horn", 0)) == int(ring_won), "one try at each, a keepsake for each won", str(bag))
	_gate("FD8p", sold, "planted: with the old fault the ring takes his coppers again")
	# ---- trouble
	var tr := Troubled.new()
	tr.real = tl
	var calm := not TownFair.here_on(tr, v, TownLife.today(v)).is_empty()
	var kept: Array = []
	for cr: String in ["siege", "plague"]:
		tr.crisis = cr
		kept.append(TownFair.here_on(tr, v, TownLife.today(v)).is_empty() and fa.now(tr, v).is_empty())
	_gate("FD11", calm and kept == [true, true], "planted: under siege or in a plague there is no fair")
	# ---- evening
	await _wait_until(17.0)
	await D.frames(8)
	await _open(_inn())
	var over := _body()
	await D.click("leave")
	var own := over.contains("went to you") or over.contains("the ring to you")
	_gate("FD9", fa.look.is_empty() and over.contains("is over") and own == (won or ring_won) and bool(_rec()["told"]), "at %.1f h the games are gone and the prizes told" % TownLife.hour_of(v), over.left(200))
	# ---- the next market
	for _i in 7:
		await _night()
		if TownVisitors.is_market(int(v.session.world_seed), tl.town_of(v, TownLife.VALLEY_SID), TownLife.today(v)):
			break
	var next := _here()
	_gate("FD10", next.size() == 3 and TownFair.here_on(tl, v, TownLife.today(v)).is_empty() and next.all(func(b: Dictionary) -> bool: return TownModel.row_of(b, String((TownCatalog.kind(String(b["kind"]))["rare"] as Dictionary)["id"])).is_empty()) and fa.look.is_empty(),
		"a week on it is a market day like another", str(next.map(func(b: Dictionary) -> String: return b["name"])))
