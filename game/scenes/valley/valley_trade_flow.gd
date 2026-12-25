class_name ValleyTradeFlow
extends RefCounted
## What the player sells and buys reaches the Chronicle's own economy (cloud W; VISION P8: "your livelihoods feed and are
## fed by them"). The stall's day price is ValleyLand's glut, gone in a few days; the goods themselves went nowhere, so a
## town short of cloth stayed as short after twenty bolts of the player's. Every trade at a market is now also the
## Chronicle's own player command (SIM_CONTRACT 20.2: buy, sell), in its journal like any deed: the town's stock moves,
## its price follows, and hunger eases where food was sold.
##
## How much of the town's stock one measure is: data/ai/land.json market.chronicle_units.

const OP_TRAVEL := 0            # Chronicle.submit's order: travel, buy, sell, pay, rest
const OP_BUY := 1
const OP_SELL := 2
## The Chronicle's own order of goods (core_tokens.h GOOD_*), by the market's name for them.
const GOODS: Array[StringName] = [&"grain", &"meat_fish", &"timber", &"stone", &"iron", &"tools_weapons", &"cloth", &"luxury"]
const SELL_MOST := 10000        # what one command may carry (players.cpp)
const BUY_MOST := 1000
const FELT_DAYS := 21           # how long the board names the player's trade as the reason
const FELT_SHARE := 0.1         # of what the town wants of it: less is nobody's reason

static var planted_deaf := false        # tests: the economy hears of no trade, as before

var _session: WeakRef = null
var _bound: WeakRef = null              # the surfaces it listens to (a load brings new ones)
var _moved: Dictionary = {}             # "<settlement>|<good>" -> [units sold less units bought, day of the last]; not saved
var last: Dictionary = {}               # the last trade sent: {slot, op, good, units, settlement, ok}


func _init(p_session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	_session = weakref(p_session)


## Listens to the session's surfaces; called again whenever they may have been replaced.
func bind(surfaces: ValleySurfaces) -> void:
	var zzt := Time.get_ticks_usec()
	var old: Object = _bound.get_ref() if _bound != null else null
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd bind:36")
	if old == surfaces:
		return
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd bind:38")
	if old != null and (old as ValleySurfaces).command_applied.is_connected(_on_command):
		(old as ValleySurfaces).command_applied.disconnect(_on_command)
		(old as ValleySurfaces).sold_aside.disconnect(_on_sold_aside)
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd bind:41")
	_bound = weakref(surfaces)
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd bind:42")
	surfaces.command_applied.connect(_on_command)
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd bind:43")
	surfaces.sold_aside.connect(_on_sold_aside)


static func units_of(good: StringName) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, int((ValleyLand.cfg("market").get("chronicle_units", {}) as Dictionary).get(String(good), 1)))


## The settlement whose market `market` is: the walked town's own when it has no name.
func settlement_of(market: String) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = _session.get_ref()
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd settlement_of:53")
	if market == "":
		return int(s.get(&"active_settlement_id")) if s != null else 0
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd settlement_of:55")
	var sf: Object = _bound.get_ref() if _bound != null else null
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd settlement_of:56")
	return int(((sf as ValleySurfaces).market_of(StringName(market))).get("settlement", 0)) if sf != null else 0


func _on_command(rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var op := StringName(rec.get("op", &""))
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd _on_command:61")
	if planted_deaf or not (op in [&"buy", &"sell"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd _on_command:63")
	var a: Dictionary = rec.get("args", {})
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd _on_command:64")
	var good := StringName(str(a.get("good", a.get("item", ""))))
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd _on_command:65")
	send(int(rec.get("player_slot", -1)), op == &"sell", good, int(a.get("qty", 1)), settlement_of(str(a.get("market", ""))))


func _on_sold_aside(slot: int, good: StringName, qty: int, market_id: StringName = &"") -> void:
	var zzt := Time.get_ticks_usec()
	if not planted_deaf:
		send(slot, true, good, qty, settlement_of(String(market_id)))


## One trade as the Chronicle's player command. Its trader has to stand in that town, so he is brought there first.
func send(slot: int, sold: bool, good: StringName, qty: int, sid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = _session.get_ref()
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:76")
	var g := GOODS.find(good)
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:77")
	if s == null or s.get(&"chronicle") == null or s.get(&"quest_director") == null or g < 0 or qty <= 0 or sid == 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:79")
	var ch: Object = s.get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:80")
	var qd: Object = s.get(&"quest_director")
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:81")
	var ql: Variant = s.get(&"quest_log")
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:82")
	qd.call(&"submit_command_for_slot", ch, slot, OP_TRAVEL, PackedInt64Array([sid, 0, 0, 0]), ql)
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:83")
	var units := mini(qty * units_of(good), SELL_MOST if sold else BUY_MOST)
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:84")
	var r: Dictionary = qd.call(&"submit_command_for_slot", ch, slot, OP_SELL if sold else OP_BUY, PackedInt64Array([sid, g, units, 0]), ql)
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:85")
	last = {"slot": slot, "op": "sell" if sold else "buy", "good": String(good), "units": units, "settlement": sid, "ok": bool(r.get("ok", false))}
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:86")
	if bool(last.ok):
		var k := "%d|%s" % [sid, good]
		_moved[k] = [int((_moved.get(k, [0, 0]) as Array)[0]) + (units if sold else -units), _day(ch)]
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd send:89")
	return bool(last.ok)


static func _day(ch: Object) -> int:
	var zzt := Time.get_ticks_usec()
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd _day:94")
	return int(ch.call(&"get_tick")) / 1440


## Why the price of `good` moved by `pct` percent in `sid`, when it is the player's own trade ("" when it is not).
## `demand`: what the town wants of it (the board's row).
func cause(sid: int, good: String, pct: float, demand: float) -> String:
	var zzt := Time.get_ticks_usec()
	var m: Array = _moved.get("%d|%s" % [sid, good], [])
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd cause:101")
	var s: Object = _session.get_ref()
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd cause:102")
	if m.is_empty() or s == null or _day(s.get(&"chronicle")) - int(m[1]) > FELT_DAYS or absf(float(m[0])) < demand * FELT_SHARE:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd cause:104")
	var words: Dictionary = ValleyLand.cfg("market").get("own_trade", {})
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd cause:105")
	if pct < 0.0 and int(m[0]) > 0:
		return String(words.get("sold", ""))
	zzt = LoadTrace.zz(zzt, "valley_trade_flow.gd cause:107")
	return String(words.get("bought", "")) if pct > 0.0 and int(m[0]) < 0 else ""
