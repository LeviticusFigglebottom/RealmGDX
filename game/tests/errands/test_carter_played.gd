extends SceneTree
## Bread for another village, played from New Journey by keys and clicks only (story_play_lib: the title's buttons, held W,
## E, F5, F9, the cards' buttons), seed 1, the country closed as the game ships. Nothing is called: the session is read only to grade.
##   CP1  the first evening's board carries "Bread for Fenarfell" with its size and its way, and he takes it there
##   CP2  the grain is bought at a stall in the morning, from his own purse
##   CP3  E at the granary, "give your grain": he is asked whose bread it is; for Fenarfell, by the carter
##   CP4  a cart of the valley's road rolls out with it; F5, F9: the cart, its place on the road and the load are as they were
##   CP5  the days pass (the Flagon's bed): Fenarfell is credited, by his deed, and the journal has the errand settled
##   CP6  the board's card says so
##   CP7  somebody he talks to names it
##   robbed: CP8  (in place of CP5 to CP7) he walks after the cart and falls on it: the errand stands, the board and somebody tell of
##                the cart and what can be done, and a second load by another cart ends the hunger
##   CP9  no script errors
##   godot --headless --path game --script res://tests/errands/test_carter_played.gd -- [robbed] [--planted]
## --planted: ValleyCarter.planted_home_only: the grain goes to the home granary, as before 2026-12-23 (CP3 on: red).

const PL := preload("res://tests/stories/story_play_lib.gd")
const TOWN := "Fenarfell"
const BOARD := Vector3(6.5, 0.0, -22.5)
const BOARD_FRONT := Vector3(6.5, 0.0, -20.2)
const GRANARY_FRONT := Vector3(24.0, 0.0, -14.6)


class ErrorTrap extends Logger:
	var lines: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _b: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT and lines.size() < 20:
			lines.append("%s:%d %s %s" % [file.get_file(), line, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var p: PL = null
var trap := ErrorTrap.new()
var _ok_n := 0
var _bad := 0
var qid := ""
var sid := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	if ok:
		_ok_n += 1
	else:
		_bad += 1
	print("GATE %s %s: %s | %s" % [id, "PASS" if ok else "FAIL", what, str(detail).left(700)])


func _hint(id: String) -> String:
	for c: Variant in (p.card_spec().get("choices", []) as Array):
		if String((c as Dictionary).get("id", "")) == id:
			return "%s | %s" % [(c as Dictionary).get("text", ""), (c as Dictionary).get("hint", "")]
	return ""


func _card_words() -> String:
	var sp := p.card_spec()
	return "%s %s %s %s" % [sp.get("title", ""), sp.get("body", ""), str(sp.get("notice", "")), str(sp.get("facts", []))]


## Walks up to `at` and presses E until a card with choice `want` is open.
func _use(at: Vector3, front: Vector3, want: String) -> bool:
	for off: Vector3 in [Vector3.ZERO, Vector3(1.2, 0, 0.6), Vector3(-1.2, 0, 0.6), Vector3(0, 0, 1.5)]:
		await p.close_all()
		await p.go(front + off, 0.9)
		p.look_at(at)
		await p.frames(6)
		await p.key(KEY_E)
		await p.frames(10)
		for id: String in p.card_ids():
			if id.begins_with(want):
				return true
		p.step("E at (%d,%d)" % [roundi(at.x), roundi(at.z)], "no '%s' on the card: %s" % [want, p.card_line()])
	return false


func _load() -> Dictionary:
	var rs: Array = ValleyCarter.of(p.v.session).runs(p.v.local_slot)
	return rs.back() if not rs.is_empty() else {}


func _cart(tid: int) -> Dictionary:
	for g: Dictionary in p.v.ai_director.traffic.roster():
		if int(g["id"]) == tid:
			return g
	return {}


## Buys grain by the stall's own button until he carries `n` measures.
func _buy(n: int) -> int:
	var s: ValleySession = p.v.session
	var places: Object = p.v.ai_director.residents.get(&"places")
	for i in int(places.call(&"anchor_count", "market", "stall_front")):
		var f: Vector2 = places.call(&"anchor", "market", "stall_front", i)
		await p.close_all()
		await p.go(Vector3(f.x, 0.0, f.y), 0.8)
		await p.key(KEY_E)
		await p.frames(10)
		if not ("buy_grain" in p.card_enabled()):
			p.step("stall %d" % i, p.card_line())
			continue
		for _k in n + 2:
			if s.surfaces.goods_of(p.v.local_slot, &"grain") >= n:
				break
			await p.press_card("buy_grain")
			await p.frames(6)
			if not p.card_open():
				await p.key(KEY_E)
				await p.frames(8)
		break
	await p.close_all()
	return s.surfaces.goods_of(p.v.local_slot, &"grain")


func _give() -> bool:
	if not await _use(ValleyDeeds.GRANARY_POS, GRANARY_FRONT, "deliver"):
		return false
	p.step("the granary's card", _card_words())
	await p.press_card("deliver")
	await p.frames(10)
	var ids := p.card_enabled()
	p.step("whose bread", _card_words() + " " + str(ids) + " " + _hint(ValleyCarter.GIVE + qid))
	if not ((ValleyCarter.GIVE + qid) in ids):
		return false
	await p.press_card(ValleyCarter.GIVE + qid)
	await p.frames(10)
	return String(_load().get("state", "")) == "road"


## Talks to whoever stands nearest until somebody's words hold `what`.
func _hears(what: String) -> String:
	for _try in 8:
		var ags: Array = []
		for a: ValleyResidents.Agent in p.v.ai_director.residents.agents:
			if a.phase == ValleyResidents.PH_AT and a.activity != "stall_front" and p.pos().distance_to(a.pos) < 90.0:
				ags.append(a)
		ags.sort_custom(func(a: ValleyResidents.Agent, b: ValleyResidents.Agent) -> bool: return p.pos().distance_to(a.pos) < p.pos().distance_to(b.pos))
		if _try >= ags.size():
			break
		var who: ValleyResidents.Agent = ags[_try]
		await p.close_all()
		await p.go(who.pos, 1.8)
		await p.key(KEY_E)
		await p.frames(20)
		var t := ValleyTalk.of(p.v)
		if t.is_open():
			var w := p.screen_words(t.panel)
			p.step("talk to %s" % who.speaker, w.left(400))
			if w.contains(what):
				await p.close_all()
				return w
	await p.close_all()
	return ""


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	ValleyCarter.planted_home_only = "--planted" in args
	p = PL.new(self, "carter")
	if not await p.boot(1):
		_gate("CP0", false, "New Journey, seed 1")
		await _end()
		return
	await _play("robbed" in args)
	_gate("CP9", trap.lines.is_empty(), "no script errors", trap.lines)
	await _end()


func _play(robbed: bool) -> void:
	await p.close_all()
	var found := await _use(BOARD, BOARD_FRONT, "accept:q_")
	var hint := ""
	for id: String in p.card_ids():
		if id.begins_with("accept:q_") and _hint(id).contains(TOWN):
			qid = id.trim_prefix("accept:")
			hint = _hint(id)
	p.step("the notice board", hint + " // " + _card_words())
	await p.press_card("accept:" + qid)
	await p.frames(10)
	var s: ValleySession = p.v.session
	var e := s.quest_log.get_entry(0, qid)
	sid = int(e.get("settlement_id", 0))
	_gate("CP1", found and String(e.get("status", "")) == "active" and hint.contains("the carter by the granary") and hint.contains("measure"),
		"the first evening's board names the size and the way; taken", [hint, e.get("objective", "")])
	if sid == 0:
		return
	await p.close_all()
	await p.sleep_flagon("for the stalls")
	for _i in 6:
		if posmod(p.chron(), 1440) >= 480:
			break
		await p.wait_key()
		if p.chron() % 1440 < 480:
			await p.idle(10.0)
	var want := ValleyCarter.of(s).measures_wanted(0, sid)
	while p.purse() < want * s.surfaces.buy_price_for(0, &"grain") + 10 and p.day() < 5:
		await p.work_forge()
		await p.sleep_flagon("to work again")
	var purse0 := p.purse()
	var got := await _buy(want)
	_gate("CP2", got >= 1 and p.purse() < purse0, "%d of %d measures bought from the purse" % [got, want], [purse0, p.purse()])
	var before := float(ValleyDeedConsequences.snapshot(s, sid)["stock"])
	var gave := await _give()
	var r := _load()
	_gate("CP3", gave and int(r.get("sid", 0)) == sid and s.surfaces.goods_of(0, &"grain") == 0, "asked whose bread it is; into the carter's hands for %s" % TOWN, r)
	if not gave:
		await p.sleep_flagon()
		await p.sleep_flagon()
		_gate("CP5", String(s.quest_log.get_entry(0, qid)["status"]) == "completed", "%s is credited" % TOWN, s.quest_log.get_entry(0, qid)["status"])
		return
	var tid := int(r["cart"])
	var a := _cart(tid)
	await p.idle(14.0)
	var b := _cart(tid)
	var rolled := float(b.get("s", 0.0)) - float(a.get("s", 0.0))
	await p.quick_save_load()
	s = p.v.session
	await p.idle(1.5)
	var c := _cart(tid)
	var r2 := _load()
	_gate("CP4", rolled > 3.0 and int(r2.get("arrive", 0)) == int(r["arrive"]) and int(r2.get("n", 0)) == int(r["n"]) and int(r2.get("cart", 0)) == tid
		and absf(float(c.get("s", 0.0)) - float(b.get("s", 0.0))) < 25.0, "the cart rolls out; after F5 and F9 it is where it was, with the same load",
		["rolled %.1f m" % rolled, "at %.1f m, after the load %.1f m" % [b.get("s", 0.0), c.get("s", 0.0)], r2])
	if robbed:
		await _rob(tid)
		s = p.v.session
	for _i in 4:
		if String(s.quest_log.get_entry(0, qid)["status"]) != "active":
			break
		await p.sleep_flagon("while the cart drives")
		if String(_load()["state"]) == "lost" and not robbed:
			p.step("the road took it", ValleyCarter.of(s).outcome_line(0, _load()))
			await _buy(ValleyCarter.of(s).measures_wanted(0, sid))
			await _give()
	var q := s.quest_director.get_quest(qid)
	_gate("CP5", String(q["state"]) == "resolved" and int(q["resolved_by_slot"]) == 0 and String(s.quest_log.get_entry(0, qid)["status"]) == "completed"
		and float(ValleyDeedConsequences.snapshot(s, sid)["stock"]) > before, "%s is credited by his deed; the journal has it settled" % TOWN,
		[q["state"], before, ValleyDeedConsequences.snapshot(s, sid)["stock"], _load()])
	await _use(BOARD, BOARD_FRONT, "accept")
	_gate("CP6", _card_words().contains(TOWN) and _card_words().contains("by cart from"), "the board's card says so", _card_words())
	await p.close_all()
	for _i in 4:
		if posmod(p.chron(), 1440) >= 480:
			break
		await p.wait_key()
	var heard := await _hears(TOWN)
	_gate("CP7", heard != "", "somebody names it", heard)


func _rob(tid: int) -> void:
	var s: ValleySession = p.v.session
	var out := ""
	for _i in 40:
		var g := _cart(tid)
		if not bool(g.get("moving", false)):
			break
		var ahead: Vector3 = g["pos"]
		await p.close_all()
		await p.walk_keys(ahead, 3.0, 12.0)
		p.look_at(_cart(tid)["pos"])
		await p.key(KEY_E)
		await p.frames(8)
		if "raid" in p.card_enabled():
			await p.press_card("raid")
			await p.frames(8)
			out = String(((p.card_spec().get("notice", {}) as Dictionary)).get("title", ""))
			p.step("fall on the cart", _card_words())
			if String(_load()["state"]) == "lost":
				break
	await p.close_all()
	await p.idle(2.0)
	_gate("CP8a", String(_load()["state"]) == "lost" and String(s.quest_log.get_entry(0, qid)["status"]) == "active" and s.surfaces.goods_of(0, &"grain") > 0,
		"the cart fallen upon: the errand stands, the grain is in his hands again", [out, _load()])
	await _use(BOARD, BOARD_FRONT, "accept")
	_gate("CP8b", _card_words().contains("stripped on our own road"), "the board tells of the cart", _card_words())
	await p.close_all()
	var heard := await _hears("by the carter would still do it")
	_gate("CP8c", heard != "", "somebody tells him what he can do now", heard)
	_gate("CP8d", await _give(), "given again to another carter", _load())


func _end() -> void:
	print("CARTER_PLAYED: %d pass, %d fail" % [_ok_n, _bad])
	await p.finish()
	quit(mini(_bad, 100))
