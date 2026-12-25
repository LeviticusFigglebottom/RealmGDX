class_name PlaceTrade
extends RefCounted
## What the working places of the country make reaches the towns (cloud W, docs/cloud/PLACE_BODIES.md point 3; data
## data/surfacing/place_trade.json). Two ways, both through what stands already:
##   help   a day's work at a mill, a weir, a camp adds to what goes to the nearest town that evening: the Chronicle's own
##          stock there moves (ValleyTradeFlow), as when the player sells there himself
##   load   the keeper sells the player one load a day under that town's price; it is market goods in the one ledger, and
##          he carries it to whom he likes. The load is cut so that it leaves a small gain at most.
## Kept in the place's shared state: `load_day` (WildPlacesStore, saved as every other day there).

const REL := "surfacing/place_trade.json"
const LOAD := "trade_load"
const BP := 10000

static var _data: Dictionary = {}
static var planted_silent := false          # tests: what is made goes nowhere, as before


static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _data.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		_data = v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "place_trade.gd data:23")
	return _data


static func kind(poi: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (data().get("kinds", {}) as Dictionary).get(poi, {})


static func word(k: String, vars := {}) -> String:
	var zzt := Time.get_ticks_usec()
	return WildPlaces.fill(String((data().get("words", {}) as Dictionary).get(k, "")), vars)


## The town nearest to `at` that the Chronicle knows: the walked one with the wide country off.
static func town_of(lv: Node, at: Vector3) -> int:
	var zzt := Time.get_ticks_usec()
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "place_trade.gd town_of:37")
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "place_trade.gd town_of:38")
	var home := int(s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "place_trade.gd town_of:39")
	if w == null or w.hamlet_places.is_empty():
		return home
	zzt = LoadTrace.zz(zzt, "place_trade.gd town_of:41")
	var best := home
	zzt = LoadTrace.zz(zzt, "place_trade.gd town_of:42")
	var far := INF
	zzt = LoadTrace.zz(zzt, "place_trade.gd town_of:43")
	for p: Dictionary in w.hamlet_places:
		var d := (p["pos"] as Vector2).distance_to(Vector2(at.x, at.z))
		if d < far and s.settlement_name(int(p["settlement_id"])) != "":
			far = d
			best = int(p["settlement_id"])
	zzt = LoadTrace.zz(zzt, "place_trade.gd town_of:48")
	return best


## What `sid` pays `slot` for a measure of `good` today.
static func worth(s: ValleySession, slot: int, sid: int, good: String) -> int:
	var zzt := Time.get_ticks_usec()
	if sid == int(s.active_settlement_id):                       # the walked town: its stalls' own price
		return s.surfaces.sell_price_for(slot, StringName(good))
	zzt = LoadTrace.zz(zzt, "place_trade.gd worth:55")
	var ratios := SettlementServices.board_ratios({"settlement_id": sid}, s.chronicle)
	zzt = LoadTrace.zz(zzt, "place_trade.gd worth:56")
	return s.surfaces.sell_price_at(slot, StringName(good), roundi(float(ratios.get(good, 1.0)) * ValleyWeSeasons.worth(s, good) * BP))


## Today's load at the place `p`: {good, n, cost, worth, sid} or {} where nothing is made for a market.
static func load_of(lv: Node, slot: int, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k := kind(String(p.get("poi", "")))
	zzt = LoadTrace.zz(zzt, "place_trade.gd load_of:62")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "place_trade.gd load_of:63")
	if k.is_empty() or s == null or s.surfaces == null or not is_instance_valid(s.chronicle):
		return {}
	zzt = LoadTrace.zz(zzt, "place_trade.gd load_of:65")
	var sid := town_of(lv, p["pos"])
	zzt = LoadTrace.zz(zzt, "place_trade.gd load_of:66")
	return priced(worth(s, slot, sid, String(k["good"])), int(k["load"]), String(k["good"]), sid)


## The load's size and price where the town pays `unit` a measure.
static func priced(unit: int, most: int, good: String, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var share := int(data().get("share_bp", BP))
	zzt = LoadTrace.zz(zzt, "place_trade.gd priced:72")
	var gain := int(data().get("gain_cp", 0))
	zzt = LoadTrace.zz(zzt, "place_trade.gd priced:73")
	var n := most
	zzt = LoadTrace.zz(zzt, "place_trade.gd priced:74")
	while n > 1 and unit * n - ceili(float(unit * n * share) / BP) > gain:
		n -= 1
	# One measure of a dear ware may still leave more than it should: then the keeper knows its price too.
	zzt = LoadTrace.zz(zzt, "place_trade.gd priced:77")
	return {"good": good, "n": n, "cost": maxi(ceili(float(unit * n * share) / BP), unit * n - gain), "worth": unit * n, "sid": sid}


## The card's row, [] where none is due.
static func choices(lv: Node, slot: int, p: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var l := load_of(lv, slot, p)
	zzt = LoadTrace.zz(zzt, "place_trade.gd choices:83")
	if l.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "place_trade.gd choices:85")
	var v := _vars(lv, p, l)
	zzt = LoadTrace.zz(zzt, "place_trade.gd choices:86")
	return [{"id": LOAD, "text": word("choice", v), "hint": word("hint", v), "enabled": true}]


static func _vars(lv: Node, p: Dictionary, l: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "place_trade.gd _vars:91")
	return {"n": str(l["n"]), "noun": String(kind(String(p["poi"])).get("noun", "")), "cost": VoiceWords.money(int(l["cost"])),
		"worth": VoiceWords.money(int(l["worth"])), "town": s.settlement_name(int(l["sid"]))}


## The load is bought: {ok, text, refused, cost_cp}. `st` is the place's shared state.
static func buy(lv: Node, slot: int, p: Dictionary, st: Dictionary, day: int, by_day: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"ok": false, "text": "", "refused": "", "choice": LOAD, "poi": String(p["poi"]), "set": {}, "cost_cp": 0}
	zzt = LoadTrace.zz(zzt, "place_trade.gd buy:98")
	var l := load_of(lv, slot, p)
	zzt = LoadTrace.zz(zzt, "place_trade.gd buy:99")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "place_trade.gd buy:100")
	if l.is_empty():
		out["refused"] = "unknown"
	elif not by_day:
		out["refused"] = "hours"
		out["text"] = word("dark")
	elif int(st.get("load_day", -1)) == day:
		out["refused"] = "today"
		out["text"] = word("sold_out")
	elif int(s.surfaces.call(&"coin_of", slot)) < int(l["cost"]):  # theme-lint: ok (ValleySurfaces API name)
		out["refused"] = "broke"
		out["text"] = word("broke")
	else:
		s.surfaces.call(&"credit_coin", slot, -int(l["cost"]))  # theme-lint: ok (ValleySurfaces API name)
		s.surfaces.credit_goods(slot, StringName(String(l["good"])), int(l["n"]))
		if s.purse != null:
			s.purse.reconcile(slot)
		st["load_day"] = day
		out["ok"] = true
		out["cost_cp"] = int(l["cost"])
		out["load"] = l
		out["text"] = word("bought", _vars(lv, p, l))
	zzt = LoadTrace.zz(zzt, "place_trade.gd buy:121")
	return out


## The player lent a hand for a day: what he made goes to the town. The words to add, "" where nothing goes.
static func helped(lv: Node, slot: int, p: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var k := kind(String(p.get("poi", "")))
	zzt = LoadTrace.zz(zzt, "place_trade.gd helped:127")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "place_trade.gd helped:128")
	var flow: ValleyTradeFlow = s.trade_flow if s != null and s.get(&"trade_flow") is ValleyTradeFlow else null
	zzt = LoadTrace.zz(zzt, "place_trade.gd helped:129")
	if k.is_empty() or flow == null or planted_silent:
		return ""
	zzt = LoadTrace.zz(zzt, "place_trade.gd helped:131")
	var sid := town_of(lv, p["pos"])
	zzt = LoadTrace.zz(zzt, "place_trade.gd helped:132")
	if not flow.send(slot, true, StringName(String(k["good"])), int(k["helped"]), sid):
		return ""
	zzt = LoadTrace.zz(zzt, "place_trade.gd helped:134")
	return word("helped", {"town": s.settlement_name(sid)})
