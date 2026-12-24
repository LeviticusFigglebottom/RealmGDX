extends SceneTree
## Cloud W (VISION P8: "your livelihoods feed and are fed by them"): what the player trades at a market moves the
## Chronicle's own stock and price there, not only the stall's price of the day. A merchant from New Journey, by keys.
##   TF1  cloth sold at the stall is in the town's own stock an hour later, measure for measure
##   TF2  the town's own price of it falls, and it is lower still a week on than in the same world without the sale
##   TF3  grain bought at the stall is gone from the town's stock
##   TF4  after F5 and F9 a trade still arrives (the player's commands stay in step)
##   TF5  a week of trade is no flood: the town's price of what he sold stays inside the band, and above its floor
##   TF7  the board gives his own sale as the reason, and not in the town where he sold nothing
##   TF6  planted: an economy that hears of no trade is caught by TF1's check
##   godot --headless --path game --script res://tests/w_travel/test_w_trade_felt.gd   (exit 0 = all pass)

const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const SOLD := &"cloth"
const MEASURES := 16         # a merchant's load

var p: QP
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s%s" % ["PASS" if good else "FAIL", id, what, "  -- " + detail if detail != "" else ""])


func _town() -> int:
	return int(p.v.session.active_settlement_id)


## The Chronicle's own row of `good` in the walked town: {stock, index_ratio, ...}.
static func _board(ch: Object, sid: int, good: StringName) -> Dictionary:
	for g: Dictionary in (ch.call(&"prices", sid) as Dictionary).get("goods", []):
		if String(g.theme_id) == String(good):
			return g
	return {}


func _stock(good: StringName) -> float:
	return float(_board(p.v.session.chronicle, _town(), good).get("stock", -1.0))


## The Chronicle takes a command in at its next tick: an hour on, well short of the day's own reckoning.
func _hour() -> void:
	p.v.session.deeds.take_in_deed()
	await p.frames(2)


func _card(id: String) -> bool:
	for c: Dictionary in p.read_card().get("choices", []):
		if String(c.id) == id and bool(c.on):
			await p.click_choice([id])
			await p.frames(2)
			return true
	return false


func _at_stall() -> bool:
	var dp: ValleyDeedsPresenter = p.v.deeds_presenter
	var places: Object = dp._residents().get(&"places")
	for i in int(places.call(&"anchor_count", "market", "stall_front")):
		await p.close_all()
		var front := dp.stall_front_at(i, 0.0)
		var vd: Vector2 = places.call(&"anchor", "market", "stall_vendor", i)
		await p.run_to(front)
		LJ.face(p.v, Vector3(vd.x, 0.0, vd.y))
		await p.frames(2)
		await p.press(&"interact")
		await p.frames(3)
		if p.read_card().get("choices", []).any(func(c: Dictionary) -> bool: return String(c.id) == "steal"):
			return true
	return false


## `n` measures of `good` through the open stall card; how many moved.
func _trade(id: String, good: StringName, n: int) -> int:
	var sf: ValleySurfaces = p.v.session.surfaces
	var g0 := sf.goods_of(p.v.local_slot, good)
	for _i in n:
		if not await _card(id):
			break
	return absi(sf.goods_of(p.v.local_slot, good) - g0)


func _run() -> void:
	p = QP.new(self, "felt")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		_ok("TF0", false, "A Merchant's Life begins", str(b))
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	var ch: Object = p.v.session.chronicle
	var sf: ValleySurfaces = p.v.session.surfaces
	var had := sf.goods_of(p.v.local_slot, SOLD)
	if had < MEASURES + 2:
		sf.credit_goods(p.v.local_slot, SOLD, MEASURES + 2 - had)      # the pack's own cloth is not what is tried here
	if not await _at_stall():
		_ok("TF0", false, "he stands at a kept stall", p.clock())
		quit(1)
		return

	var path := OS.get_user_data_dir().path_join("felt_twin.bin")
	ch.call(&"save_snapshot", path)
	var twin: Object = ClassDB.instantiate(&"Chronicle")
	var twin_ok := bool(twin.call(&"load_snapshot", path, DataRoot.schema_path()))

	var s0 := _stock(SOLD)
	var r0 := float(_board(ch, _town(), SOLD).get("index_ratio", 0.0))
	var sold := await _trade("sell:" + String(SOLD), SOLD, MEASURES)
	await _hour()
	var s1 := _stock(SOLD)
	var r1 := float(_board(ch, _town(), SOLD).get("index_ratio", 0.0))
	var want := float(sold * ValleyTradeFlow.units_of(SOLD))
	_ok("TF1", sold >= 12 and is_equal_approx(s1 - s0, want), "%d measures of cloth sold are in the town's own stock" % sold, "%.0f -> %.0f, wanted +%.0f; %s" % [s0, s1, want, p.v.session.trade_flow.last])

	var news := ValleyEconomyNews.new(p.v.session)
	var why := String((news.price_reasons(_town()).get(String(SOLD), {}) as Dictionary).get("cause", ""))
	var other := 0
	for s: Dictionary in ch.call(&"get_settlements"):
		if int(s.id) != _town():
			other = int(s.id)
			break
	var why_other := String((news.price_reasons(other).get(String(SOLD), {}) as Dictionary).get("cause", ""))
	_ok("TF7", why.contains("you sold") and not why_other.contains("you sold"), "the board gives his own sale as the reason", "'%s'; elsewhere '%s'" % [why, why_other])

	var t := int(ch.call(&"get_tick")) + 7 * 1440
	twin.call(&"run_to_tick", t)
	var alone := float(_board(twin, _town(), SOLD).get("index_ratio", 0.0))

	var g0 := _stock(&"grain")
	var bought := 0
	if await _at_stall():
		bought = await _trade("buy_grain", &"grain", 3)
	await _hour()
	var g1 := _stock(&"grain")
	_ok("TF3", bought == 3 and is_equal_approx(g0 - g1, float(bought * ValleyTradeFlow.units_of(&"grain"))), "grain bought is gone from the town's stock", "%.0f -> %.0f for %d" % [g0, g1, bought])

	await p.close_all()
	var d := await p.quick_save_load()
	ch = p.v.session.chronicle
	var s2 := _stock(SOLD)
	var again := 0
	if await _at_stall():
		again = await _trade("sell:" + String(SOLD), SOLD, 1)
	await _hour()
	_ok("TF4", again == 1 and is_equal_approx(_stock(SOLD) - s2, float(ValleyTradeFlow.units_of(SOLD))), "after F5 and F9 a trade still arrives", "%.0f -> %.0f (%s)" % [s2, _stock(SOLD), d])

	ValleyTradeFlow.planted_deaf = true
	var s3 := _stock(SOLD)
	var deaf := 0
	if await _at_stall():
		deaf = await _trade("sell:" + String(SOLD), SOLD, 1)
	await _hour()
	ValleyTradeFlow.planted_deaf = false
	_ok("TF6", deaf == 1 and is_equal_approx(_stock(SOLD), s3), "PLANTED FAULT: an economy that hears of no trade is caught", "%.0f -> %.0f" % [s3, _stock(SOLD)])

	await p.close_all()
	if int(ch.call(&"get_tick")) < t:
		ch.call(&"run_to_tick", t)
	var felt := float(_board(ch, _town(), SOLD).get("index_ratio", 0.0))
	_ok("TF2", twin_ok and r1 < r0 and felt < alone, "the town's own price fell, and is lower a week on than in the same world without the sale",
		"%.2f -> %.2f; after a week %.2f against %.2f" % [r0, r1, felt, alone])
	_ok("TF5", felt > 0.3, "and one merchant's load does not break the market", "%.2f" % felt)
	print("W_TRADE_FELT: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
