class_name ThemeSitesLedger
extends RefCounted
## What a player has at the active theme's own places (ThemeSites, game/world/theme_sites/theme_sites.gd): the goods
## they carry for barter and the trades they made. Generic: every word, good and rule comes from the active theme's
## data (`economy/exchange.json`, the goods of its `theme.json`); no theme is named here.
##
## One per ValleySession, registered on its GameSession as the PLYR subsystem `theme_sites` (docs/SAVES.md), so a
## save keeps each slot's goods and trades and a load gives them back. Per player slot, no player singletons, no RNG:
## a barter's worth is the live Chronicle's relative price of the two goods (BarterPriceEngine), no currency moves.

const SUB_NAME := "theme_sites"
const SCHEMA_VERSION := 1
const EXCHANGE_DOC := "economy/exchange.json"
const MAX_HISTORY := 64

var _session_ref: WeakRef = null
## slot -> {inventory: {"<good index>": qty (float)}, trade_history: [..], seeded: bool}
var slots: Dictionary = {}
var _pack: Dictionary = {}
var _pack_theme := ""


static func of(p_session: Object) -> ThemeSitesLedger:
	var gs: Variant = p_session.get(&"game_session") if p_session != null else null
	if not (gs is Object) or gs == null:
		return null
	var cur: Object = (gs as Object).call(&"get_subsystem", SUB_NAME)
	if cur is ThemeSitesLedger:
		return cur as ThemeSitesLedger
	var l := ThemeSitesLedger.new()
	l._session_ref = weakref(p_session)
	(gs as Object).call(&"register_subsystem", SUB_NAME, l)
	return l


func session() -> Object:
	return _session_ref.get_ref() if _session_ref != null else null


# ------------------------------------------------------------------ the theme's rules (data)

## The active theme's pack (its `theme.json`, validated by ThemeRegistry), {} when the theme has no manifest.
func pack() -> Dictionary:
	if _pack_theme != ThemeData.active_id() or _pack.is_empty():
		_pack_theme = ThemeData.active_id()
		_pack = load_active_pack()
	return _pack


static func load_active_pack() -> Dictionary:
	var rel := ThemeRegistry.data_manifest_rel(ThemeData.active_id())
	if not FileAccess.file_exists(DataRoot.path(rel)):
		return {}
	var reg := ThemeRegistry.new()
	var res := reg.load_pack_from_file(rel)
	return reg.get_pack(ThemeData.active_id()) if bool(res.get("ok", false)) else {}


## The active theme's exchange rule (`economy/exchange.json`), {} when it has none.
static func exchange_rule() -> Dictionary:
	return ThemeData.table(EXCHANGE_DOC) if theme_ships(EXCHANGE_DOC) else {}


## True when the active theme (or the default theme it falls back to) ships `sub`: asked before reading an
## optional theme document, so a theme without it is quietly left alone.
static func theme_ships(sub: String) -> bool:
	return FileAccess.file_exists(DataRoot.path(ThemeData.resolve_rel(sub)))


static func is_barter() -> bool:
	return String(exchange_rule().get("mode", "")) == "barter"


func good_index(good_id: String) -> int:
	var g := ThemeRegistry.resolve_good_by_id(pack(), good_id)
	return int(g.get("index", -1)) if not g.is_empty() else -1


func good_name(idx: int) -> String:
	var g := ThemeRegistry.resolve_good_by_index(pack(), idx)
	return String(g.get("name", "")).to_lower() if not g.is_empty() else ""


# ------------------------------------------------------------------ a slot's goods

## A slot's state, seeded once with the theme's newcomer `pack` of goods.
func slot_state(slot: int) -> Dictionary:
	if not slots.has(slot):
		slots[slot] = {"inventory": {}, "trade_history": [], "seeded": false}
	var st: Dictionary = slots[slot]
	if not bool(st.get("seeded", false)) and not pack().is_empty():
		var inv: Dictionary = st["inventory"]
		var start: Dictionary = exchange_rule().get("pack", {})
		for gid: Variant in start:
			var idx := good_index(String(gid))
			if idx >= 0:
				inv[str(idx)] = float(inv.get(str(idx), 0.0)) + float(start[gid])
		st["seeded"] = true
	return st


func carried(slot: int, good_id: String) -> float:
	var idx := good_index(good_id)
	return float((slot_state(slot)["inventory"] as Dictionary).get(str(idx), 0.0)) if idx >= 0 else 0.0


## [{id, name, qty}] the slot carries, by good index.
func carried_list(slot: int) -> Array:
	var out: Array = []
	var inv: Dictionary = slot_state(slot)["inventory"]
	for i in 8:
		var q := float(inv.get(str(i), 0.0))
		if q > 0.004:
			var g := ThemeRegistry.resolve_good_by_index(pack(), i)
			out.append({"id": String(g.get("id", "")), "name": good_name(i), "qty": q})
	return out


# ------------------------------------------------------------------ barter

## Today's market at `settlement_id` in the theme's goods: BarterPriceEngine over the live Chronicle's prices.
func market(settlement_id: int) -> Dictionary:
	var s := session()
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	if ch == null or pack().is_empty():
		return {"ok": false, "error": "no market"}
	var snap := BarterPriceEngine.snapshot_from_chronicle(ch, settlement_id)
	if not bool(snap.get("ok", false)):
		return {"ok": false, "error": String(snap.get("error", "no prices"))}
	return BarterPriceEngine.present_market(snap, pack())


## The quote for one of the exchange rule's `offers` (index), {ok, give_id, give_qty, take_id, take_qty, quote}.
func quote_offer(settlement_id: int, offer_i: int) -> Dictionary:
	var offers: Array = exchange_rule().get("offers", [])
	if offer_i < 0 or offer_i >= offers.size():
		return {"ok": false, "error": "no such offer"}
	var o: Dictionary = offers[offer_i]
	var mk := market(settlement_id)
	if not bool(mk.get("ok", false)):
		return mk
	var q := BarterPriceEngine.quote_trade_by_id(mk, pack(), String(o.get("give", "")), float(o.get("qty", 1)), String(o.get("take", "")))
	return {"ok": bool(q.get("ok", false)), "give_id": String(o.get("give", "")), "give_qty": float(o.get("qty", 1)),
		"take_id": String(o.get("take", "")), "take_qty": float(q.get("receive_qty", 0.0)), "quote": q, "market": mk,
		"error": String(q.get("error", ""))}


## The player verb: `slot` trades offer `offer_i` at `settlement_id`. Goods for goods; no currency is minted or
## moved, and the Chronicle is not touched (its prices only set the worth). {ok, error?, given, received, quote}.
func barter(slot: int, settlement_id: int, offer_i: int, tick: int = 0) -> Dictionary:
	if not is_barter():
		return {"ok": false, "error": "this theme does not barter"}
	var qo := quote_offer(settlement_id, offer_i)
	if not bool(qo.get("ok", false)):
		return qo
	var st := slot_state(slot)
	var gi := good_index(String(qo.give_id))
	var ti := good_index(String(qo.take_id))
	var r := BarterPriceEngine.execute_slot_trade(st, qo.market as Dictionary, gi, float(qo.give_qty), ti, tick)
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "trade refused")), "quote": qo}
	var hist: Array = st["trade_history"]
	while hist.size() > MAX_HISTORY:
		hist.pop_front()
	return {"ok": true, "given": {"id": qo.give_id, "qty": qo.give_qty}, "received": {"id": qo.take_id, "qty": float(r.quote.receive_qty)},
		"currency_exchanged": float(r.quote.currency_exchanged), "quote": r.quote}


# ------------------------------------------------------------------ save (PLYR subsystem `theme_sites`)

func save_chunk_tag() -> String:
	return "PLYR"


func to_dict(slot: int) -> Dictionary:
	var out := {"schema_version": SCHEMA_VERSION}
	if slots.has(slot):
		var st: Dictionary = slots[slot]
		out["inventory"] = (st.get("inventory", {}) as Dictionary).duplicate(true)
		out["trade_history"] = (st.get("trade_history", []) as Array).duplicate(true)
		out["seeded"] = bool(st.get("seeded", false))
	return out


func from_dict(slot: int, raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or int((raw as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR.theme_sites slot %d: bad payload" % slot}
	var d: Dictionary = raw
	if not d.has("inventory"):
		slots.erase(slot)
		return {"ok": true, "error": ""}
	if not (d["inventory"] is Dictionary) or not (d.get("trade_history", []) is Array):
		return {"ok": false, "error": "PLYR.theme_sites slot %d: inventory or history malformed" % slot}
	slots[slot] = {"inventory": (d["inventory"] as Dictionary).duplicate(true),
		"trade_history": (d.get("trade_history", []) as Array).duplicate(true), "seeded": bool(d.get("seeded", true))}
	return {"ok": true, "error": ""}
