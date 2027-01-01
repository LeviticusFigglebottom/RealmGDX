extends SceneTree
## Cloud MQ (Z's REACH.md, "silent": the boards of other towns had no paid work). New Journey with the country on; by keys to the board of every
## place near by, one after the other:
##   BW0  the near country stands, and has boards
##   per place (a, b, ...):
##   BWx1 the board says there is work, and its page has something the town pays for, or a house that asks for hands
##   in the first two that pay for something:
##   BWx2 taken by the card's button: it is in the journal, the line names what to buy and a town, and the mark is a stall that sells it
##   BWx3 with the goods in his pack the line names the board of that town and the mark is that board; handed in there by the button: the purse
##        has what the notice promised, the journal closes, the board no longer has it
##   BW4  who goes to another town and comes back the same day finds the notices he left, and what he has taken is kept while he is away
##   BW5  saved and loaded: the same notices
##   BW6  planted: the board as it was has no row for work
## Said plainly: he runs in a straight line (town_drive.gd), the hour is set by the wait's own rule, and the goods are bought by the stall's own
## trade (SettlementServices.buy), not by its window.
##   godot --headless --path game --script res://tests/townlife/test_town_board_work.gd -- seed=1 [preset=free_cities]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const Goal := preload("res://quests/quest_goal.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var checks := 0
var fails := 0
var paid := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


func _run() -> void:
	var seed_v := 1
	var knobs := {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("preset="):
			knobs["preset"] = a.get_slice("=", 1)
	D = TD.new(self, "town_board_work_%d" % seed_v)
	var j: Dictionary = await D.boot("", seed_v, knobs)
	v = D.v
	var design := SettlementServices.design_of(v) if bool(j.get("ok", false)) else null
	var at: Array = TownBoard.boards(design)
	_gate("BW0", at.size() >= 2, "New Journey, seed %d: the near country has boards" % seed_v, at)
	if at.size() < 2:
		await _end()
		return
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	ValleyOrientation.of(v).choose("skip")
	v.session.surfaces.credit_coin(v.local_slot, 2000)      # scaffolding: a purse for the goods
	await D.frames(20)
	for i in at.size():
		await _place("abcdefgh"[i], at[i])
	_gate("BW3", paid >= 1, "at least one town paid him for work from its board", paid)
	await _again(at)
	await _end()


func _to(hour: float) -> void:
	ValleyOrientation.pass_minutes(v, int(fposmod(hour - TownLife.hour_of(v), 24.0) * 60.0))
	await D.frames(30)


func _close() -> void:
	for _i in 3:
		if tl.card_open():
			await D.press(&"ui_cancel")
			await D.frames(5)


## The key at a board: its page "Is there work?", the ids of its rows. [] when it has none.
func _work_page(b: Dictionary) -> Array:
	var to := LJ.ground(v, Vector3((b["pos"] as Vector2).x, 0.0, (b["pos"] as Vector2).y))
	for _i in 4:
		await D.go_to({"pos": to})
		await D.press(&"interact")
		if tl.card_open() and Array(D.card_ids()).has("board:find"):
			break
		await _close()
		await D.frames(60)
	if not Array(D.card_ids()).has("board:work") or not await D.click("board:work"):
		return []
	return Array(D.card_ids())


func _line() -> String:
	return ValleyFirstHour.of(v).goal()


func _near(a: Vector3, b: Vector3) -> bool:
	return a.is_finite() and b.is_finite() and Vector2(a.x - b.x, a.z - b.z).length() < 1.0


func _place(tag: String, b: Dictionary) -> void:
	var s := v.session
	var town := int(String(b["sid"]).trim_prefix("s"))
	var name := s.settlement_name(town)
	await D.run_to(LJ.ground(v, Vector3((b["pos"] as Vector2).x, 0.0, (b["pos"] as Vector2).y)))
	await _to(11.0)
	var ids := await _work_page(b)
	var rows: Array = tl.last_card.get("choices", []) if tl.card_open() else []
	for r: Dictionary in rows:
		print("  WORK %s | %s | %s" % [name, r["text"], r.get("hint", "")])
	_gate("BW%s1" % tag, ids.any(func(i: String) -> bool: return i.begins_with("board:take:") or i.begins_with("board:at:")), "%s: the board says who has work" % name, ids)
	if tag == "a":
		TownBoard.planted_no_work = true
		_gate("BW6", TownBoard._work_row(tl, v, String(b["sid"])).is_empty(), "planted: a board without work, as it was")
		TownBoard.planted_no_work = false
	var take: Array = ids.filter(func(i: String) -> bool: return i.begins_with("board:take:" + ValleyErrands.ERRAND_PREFIX))
	if take.is_empty() or paid >= 2:
		await _close()
		return
	var qid := String(take[0]).trim_prefix("board:take:")
	var clicked: bool = await D.click(String(take[0]))
	await _close()
	s.quest_log.pin_quest(v.local_slot, qid)
	var r2 := s.quest_board.errand_book().row(qid.trim_prefix(ValleyErrands.ERRAND_PREFIX))
	var good := String((r2["goal"] as Dictionary)["good"])
	var n := int((r2["goal"] as Dictionary)["count"])
	var from := int(r2.get("from", town))
	var line := _line()
	var g := Goal.goal(v, v.local_slot)
	_gate("BW%s2" % tag, clicked and String(s.quest_log.get_entry(v.local_slot, qid).get("status", "")) == "active" and line.contains(s.settlement_name(from)) and line.length() <= 96
		and TownWorkPlace.sells(s, from, good) and _near(g.get("pos", Vector3.INF), TownWorkPlace.stall_pos(s, from, good, v.player_actor.global_position)),
		"%s: taken; the line and the mark lead to who sells it" % name, [line, g, r2["offer"]])
	var rec := TownWorkPlace.rec_of(s, from)
	var before := TownLife.money_of(s, v.local_slot)
	var got := SettlementServices.buy(s.surfaces, v.local_slot, rec, good, n, s.chronicle, s)
	var cost := before - TownLife.money_of(s, v.local_slot)
	var line2 := _line()
	var g2 := Goal.goal(v, v.local_slot)
	var board := TownWorkPlace.board_pos(s, town)
	await _work_page(b)
	var purse := TownLife.money_of(s, v.local_slot)
	var stock := _stock(town, good)
	var handed: bool = await D.click("board:hand:" + qid)
	await D.frames(5)
	var pay := TownLife.money_of(s, v.local_slot) - purse
	var gone := not Array(D.card_ids()).any(func(i: String) -> bool: return i.ends_with(qid))
	_gate("BW%s3" % tag, bool(got.get("ok", false)) and line2.contains(name) and _near(g2.get("pos", Vector3.INF), board) and handed and pay == int((r2["reward"] as Dictionary)["pay"]) and pay > cost
		and String(s.quest_log.get_entry(v.local_slot, qid).get("status", "")) == "completed" and gone and _stock(town, good) > stock,
		"%s: handed in at its board, paid as promised, more than it cost" % name, [line2, g2, got, "cost %d pay %d" % [cost, pay], tl.last_card.get("body", ""), stock, _stock(town, good)])
	paid += int(handed and pay > 0)
	await _close()


func _stock(town: int, good: String) -> float:
	for g: Dictionary in v.session.price_board(town)["goods"]:
		if String(g["theme_id"]) == good:
			return float(g["stock"])
	return -1.0


func _again(at: Array) -> void:
	var s := v.session
	var book := s.quest_board.errand_book()
	var ids := func() -> Array: return book.open_for(v.local_slot).map(func(q: Dictionary) -> String: return String(q["quest_id"])).filter(func(i: String) -> bool: return i.contains(ValleyErrands.TOWN_PREFIX))
	var home := int(s.active_settlement_id)
	var towns: Array = at.map(func(b: Dictionary) -> int: return int(String(b["sid"]).trim_prefix("s")))
	var first := {}
	for t: int in towns:
		s.active_settlement_id = t
		first[t] = ids.call()
	var wrong: Array = []
	for t2: int in towns:
		s.active_settlement_id = t2
		if ids.call() != first[t2]:
			wrong.append([t2, first[t2], ids.call()])
	_gate("BW4", wrong.is_empty() and first.values().any(func(x: Array) -> bool: return not x.is_empty()), "there and back: every town has the notices it had", [wrong, first])
	s.active_settlement_id = home
	var path := ProjectSettings.globalize_path("user://board_work_test.rlmsav")
	var sv: Dictionary = s.save_valley(path)
	var s2 := ValleySession.new()
	var ld: Dictionary = s2.load_valley(path)
	_gate("BW5", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and str(s2.quest_board.town_work) == str(s.quest_board.town_work), "saved and loaded: the same notices", [sv.get("error", ""), ld.get("error", "")])
	s2.release()


func _end() -> void:
	print("TOWN BOARD WORK: %d/%d passed" % [checks - fails, checks])
	if D != null:
		await D.finish()
	quit(1 if fails > 0 else 0)
