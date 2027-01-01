extends SceneTree
## How long the town keeps its errands back (the lead, 1 January): a newcomer hears none until his first evening is done OR two days of
## the clock have gone by, whichever comes first; after that they may come while Wilkin is still missing. Every other beginning: only the
## first ten minutes of play.
##   EW1  a newcomer, his first minute: nobody asks an errand of him
##   EW2  an hour short of two days, his evening not begun: still nobody; PLANTED (OrientationLine.planted_all_at_once): somebody does
##   EW3  two days gone by: somebody asks, with Wilkin's matter still open; the same after F5 and F9
##   EW3b while Wilkin is missing one errand at a time: with one in hand nobody asks another; planted: they do
##   EW4  another newcomer, the night at Marta's behind him: next morning somebody asks, with Wilkin's matter still open
##   EW5  he goes his own way from the first: nobody in the first ten minutes of play, somebody after them
##   godot --headless --path game --script res://tests/life/test_errands_wait.gd

const LJ := preload("res://tests/life/life_journey.gd")
const DAY := 1440

var _n := 0
var _fails := 0
var v: LivingValley


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_n += 1
	_fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(400)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Everybody who would ask an errand of him now.
func _askers() -> Array:
	var book: ValleyErrands = v.session.quest_board.errand_book()
	var out := {}
	for r: Dictionary in book.asked_rows():
		if not book.asks(0, String(r["giver"])).is_empty():
			out[String(r["giver"])] = true
	return out.keys()


func _line() -> OrientationLine:
	return OrientationLine.of(v.session)


func _begin(tag: String, way: String) -> Dictionary:
	var j: Dictionary = await LJ.begin(self, tag)
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_ok("EW0", false, "New Journey", j.get("error", ""))
		return {}
	await _frames(30)
	var o := ValleyOrientation.of(v)
	if o.line().offer_pending(0) or way == "skip":      # (the offer may have been read by now: his own way he can still go)
		o.choose(way)
	await _frames(30)
	return j


func _pass(minutes: int) -> void:
	ValleyLawLife.pass_minutes(v, minutes)
	await _frames(40)


func _go() -> void:
	var j := await _begin("errands_wait", "begin")
	if j.is_empty():
		quit(1)
		return
	_ok("EW1", _line().is_active(0) and _askers().is_empty(), "a newcomer's first minute: nobody asks an errand of him", _askers())
	await _pass(2 * DAY - 60)
	var early := _askers()
	OrientationLine.planted_all_at_once = true
	var crowd := _askers()
	OrientationLine.planted_all_at_once = false
	_ok("EW2", _line().is_active(0) and early.is_empty() and not crowd.is_empty(), "an hour short of two days nobody does; planted: they all do", [early, crowd])
	await _pass(90)
	var after := _askers()
	await LJ.press(self, v, &"quick_save")
	await _frames(10)
	await LJ.press(self, v, &"quick_load")
	await _frames(60)
	_ok("EW3", _line().is_active(0) and not after.is_empty() and not _askers().is_empty(), "two days gone by: somebody may ask, Wilkin still missing, and after a load too", [after, _askers(), _line().current_step_id(0)])
	var book: ValleyErrands = v.session.quest_board.errand_book()
	var one: Dictionary = {}
	for r: Dictionary in book.asked_rows():
		if one.is_empty():
			one = book.asks(0, String(r["giver"]))
	var took: bool = not one.is_empty() and book.take_asked(0, String(one["id"]))
	var next := _askers()
	OrientationLine.planted_all_at_once = true
	var crowd2 := _askers()
	OrientationLine.planted_all_at_once = false
	_ok("EW3b", took and next.is_empty() and not crowd2.is_empty(), "one in hand and Wilkin still missing: nobody has a second; planted: they do", [one.get("id", ""), next, crowd2])
	await LJ.finish(self, j)
	await _frames(10)

	j = await _begin("errands_night", "begin")
	if not j.is_empty():
		var stands: bool = await LJ.stand_for_rest(self, v, 3)
		await LJ.press(self, v, &"interact")
		await _frames(6)
		var slept: bool = await LJ.answer_inn(self, v)
		await _frames(90)
		_ok("EW4", stands and slept and _line().is_active(0) and not _askers().is_empty(), "his first evening is done: somebody may ask, Wilkin still missing",
			[stands, slept, _line().current_step_id(0), _line().facts(0), _askers()])
		await LJ.finish(self, j)
		await _frames(10)

	j = await _begin("errands_own_way", "skip")
	if not j.is_empty():
		var fh := ValleyFirstHour.of(v)
		_ok("EW5", not OrientationLine.holds(v.session, 0), "he has gone his own way", _line().status(0))
		var at_once := _askers()
		await _pass(maxi(0, 8 - fh.played_min()))
		var eight := _askers()
		await _pass(4)
		_ok("EW5", at_once.is_empty() and eight.is_empty() and fh.played_min() >= 10 and not _askers().is_empty(), "his own way: nobody in the first ten minutes, somebody after them",
			[at_once, eight, fh.played_min(), _askers()])
		await LJ.finish(self, j)
	print("ERRANDS WAIT: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)
