class_name ThemeSitesLedger
extends RefCounted
## What a player has at the active theme's own places (ThemeSites, game/world/theme_sites/theme_sites.gd): the goods
## they carry for barter and the trades they made. Generic: every word, good and rule comes from the active theme's
## data (`economy/exchange.json`, the goods of its `theme.json`); no theme is named here.
##
## One per ValleySession, registered on its GameSession as the PLYR subsystem `theme_sites` (docs/SAVES.md), so a
## save keeps each slot's trades and a load gives them back. Per player slot, no player singletons, no RNG:
## a barter's worth is the live Chronicle's relative price of the two goods (BarterPriceEngine), no currency moves.
##
## The goods themselves are not kept here: they are ItemLedger goods stacks (src "t_theme", by the theme's good id)
## on the slot's body, so they show in the one inventory, weigh, and are carried, stolen and lost by its rules
## (cloud W ledger, docs/cloud/z/OWNERS.md). A barter's worth is fractional (a hide may fetch 0.73 of a blade) and a
## ledger stack counts whole units, so the part of a unit not yet whole stays here as `fraction` (good index ->
## [0, 1)): what the slot carries of a good is the ledger's count plus that fraction, and nothing is rounded away.
## A save from before the ledger (schema 1, `inventory`: good index -> float) is kept as `pending` and moved into
## the ledger once, the first time the slot is asked after the load (the ledger loads after PLYR).

const SUB_NAME := "theme_sites"
const SCHEMA_VERSION := 2
const EXCHANGE_DOC := "economy/exchange.json"
const MAX_HISTORY := 64
const GOODS_SRC := "t_theme"
const EPS := 0.000001

var _session_ref: WeakRef = null
## slot -> {fraction: {"<good index>": part of a unit, [0, 1)}, trade_history: [..], seeded: bool,
##          pending?: {"<good index>": qty} (an old save's goods not yet in the ledger)}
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


## A word of the theme's exchange rule (`words` in economy/exchange.json), `fallback` when it has none.
static func word(key: String, fallback: String) -> String:
	return String((exchange_rule().get("words", {}) as Dictionary).get(key, fallback))


static func is_barter() -> bool:
	return String(exchange_rule().get("mode", "")) == "barter"


func good_index(good_id: String) -> int:
	var g := ThemeRegistry.resolve_good_by_id(pack(), good_id)
	return int(g.get("index", -1)) if not g.is_empty() else -1


func good_name(idx: int) -> String:
	var g := ThemeRegistry.resolve_good_by_index(pack(), idx)
	return String(g.get("name", "")).to_lower() if not g.is_empty() else ""


## `qty` of good `idx` as it is counted ("2 mammoth hides"): the good's own measure, else its name.
func good_count_words(idx: int, qty: float) -> String:
	var g := ThemeRegistry.resolve_good_by_index(pack(), idx)
	var n := str(int(round(qty))) if absf(qty - round(qty)) < 0.05 else "%.1f" % qty
	var w := String(g.get("measure_singular" if n == "1" else "measure_plural", g.get("name", ""))).replace("-", " ").to_lower()
	return "%s %s" % [n, w]


# ------------------------------------------------------------------ a slot's goods

## The ItemLedger that holds the slot's goods, or null when the slot is not (yet) in one.
func item_ledger(slot: int) -> ItemLedger:
	var s := session()
	var w: Variant = s.get(&"m9_world") if s != null else null
	var led: Variant = (w as Object).get(&"item_ledger") if w is Object else null
	if led is ItemLedger and (led as ItemLedger).is_slot_active(slot):
		return led as ItemLedger
	return null


## A slot's state: an old save's goods moved into the ledger once, the theme's newcomer `pack` given once.
func slot_state(slot: int) -> Dictionary:
	if not slots.has(slot):
		slots[slot] = {"fraction": {}, "trade_history": [], "seeded": false}
	var st: Dictionary = slots[slot]
	if not (st.get("fraction") is Dictionary):
		st["fraction"] = {}
	if st.has("pending") and item_ledger(slot) != null and not pack().is_empty():
		var old: Dictionary = st["pending"]
		st.erase("pending")
		for k: Variant in old:
			_add(slot, int(str(k).to_int()), float(old[k]))
	if not bool(st.get("seeded", false)) and not pack().is_empty() and item_ledger(slot) != null:
		var start: Dictionary = exchange_rule().get("pack", {})
		for gid: Variant in start:
			var idx := good_index(String(gid))
			if idx >= 0:
				_add(slot, idx, float(start[gid]))
		st["seeded"] = true
	return st


## How much of good `idx` the slot carries: the ledger's whole units plus the fraction kept here.
func carried_idx(slot: int, idx: int) -> float:
	var st := slot_state(slot)
	if st.has("pending"):   # an old save not yet moved (no ledger to move it into): its goods as they were
		return float((st["pending"] as Dictionary).get(str(idx), 0.0))
	var id := _good_id(idx)
	if id == "":
		return 0.0
	var led := item_ledger(slot)
	return (float(led.goods_count(slot, id)) if led != null else 0.0) + float((st["fraction"] as Dictionary).get(str(idx), 0.0))


func carried(slot: int, good_id: String) -> float:
	var idx := good_index(good_id)
	return carried_idx(slot, idx) if idx >= 0 else 0.0


## [{id, name, qty}] the slot carries, by good index.
func carried_list(slot: int) -> Array:
	var out: Array = []
	for i in 8:
		var q := carried_idx(slot, i)
		if q > 0.004:
			out.append({"id": _good_id(i), "name": good_name(i), "qty": q})
	return out


func _good_id(idx: int) -> String:
	return String(ThemeRegistry.resolve_good_by_index(pack(), idx).get("id", ""))


## Gives the slot `qty` of good `idx`: whole units become ledger goods (src t_theme), the rest waits as a fraction
## until it makes a whole one. Returns false when there is no ledger for the slot (nothing is given).
func _add(slot: int, idx: int, qty: float) -> bool:
	var led := item_ledger(slot)
	var id := _good_id(idx)
	if led == null or id == "" or qty <= 0.0 or not is_finite(qty):
		return led != null and qty == 0.0
	var fr: Dictionary = slots[slot]["fraction"]
	var f := float(fr.get(str(idx), 0.0)) + qty
	var whole := int(floorf(f + EPS))
	if whole > 0:
		var g := ThemeRegistry.resolve_good_by_index(pack(), idx)
		led.add_goods(slot, id, whole, {"src": GOODS_SRC, "unit_kg": float(g.get("unit_kg", ItemLedger.GOODS_DEFAULT_UNIT_KG))})
	_set_fraction(fr, idx, f - float(whole))
	return true


## Takes `qty` of good `idx` from the slot: first from the fraction, then whole ledger units (honest stacks first),
## the change of a broken unit kept as the fraction. False (nothing taken) when the slot carries less than `qty`.
func _take(slot: int, idx: int, qty: float) -> bool:
	var led := item_ledger(slot)
	var id := _good_id(idx)
	if led == null or id == "" or qty < 0.0 or not is_finite(qty) or carried_idx(slot, idx) + 0.0001 < qty:
		return false
	var fr: Dictionary = slots[slot]["fraction"]
	var f := float(fr.get(str(idx), 0.0)) - qty
	if f < -EPS:
		var need := int(ceilf(-f - EPS))
		for r: Dictionary in led.take_goods(slot, id, need):
			f += float(r.get("count", 0))
	_set_fraction(fr, idx, f)
	return true


## Gives or takes `qty` of the theme's good `good_id` (ThemeLife: what is gathered, asked for and given back).
func give_good(slot: int, good_id: String, qty: float) -> bool:
	slot_state(slot)
	var idx := good_index(good_id)
	return idx >= 0 and _add(slot, idx, qty)


func take_good(slot: int, good_id: String, qty: float) -> bool:
	slot_state(slot)
	var idx := good_index(good_id)
	return idx >= 0 and _take(slot, idx, qty)


static func _set_fraction(fr: Dictionary, idx: int, f: float) -> void:
	if f <= EPS or f >= 1.0 - EPS:   # a tolerance's worth either side of a whole unit is the whole unit
		fr.erase(str(idx))
	else:
		fr[str(idx)] = f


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
	var give_qty := float(o.get("qty", 1))
	var q := BarterPriceEngine.quote_trade_by_id(mk, pack(), String(o.get("give", "")), give_qty, String(o.get("take", "")))
	var rate := float(q.get("receive_qty", 0.0))
	if bool(exchange_rule().get("whole", false)) and bool(q.get("ok", false)) and rate > 0.0:
		# Nobody cuts a hide in fifths: the fewest whole goods that fetch at least one whole good, the odd part of the
		# worth left with the keeper.
		if rate < 1.0:
			give_qty *= ceilf(1.0 / rate - 0.0001)
			q = BarterPriceEngine.quote_trade_by_id(mk, pack(), String(o.get("give", "")), give_qty, String(o.get("take", "")))
		q["receive_qty"] = maxf(1.0, floorf(float(q.get("receive_qty", 0.0)) + 0.0001))
	return {"ok": bool(q.get("ok", false)), "give_id": String(o.get("give", "")), "give_qty": give_qty,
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
	if item_ledger(slot) == null:
		return {"ok": false, "error": "no pack to trade from", "quote": qo}
	var gi := good_index(String(qo.give_id))
	var ti := good_index(String(qo.take_id))
	# The engine reckons on a view of what the slot carries and writes the trade into its history; the goods then
	# move in the ledger (the view is thrown away).
	var view := {"inventory": {str(gi): carried_idx(slot, gi)}, "trade_history": st["trade_history"]}
	var r := BarterPriceEngine.execute_slot_trade(view, qo.market as Dictionary, gi, float(qo.give_qty), ti, tick)
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "trade refused")), "quote": qo}
	_take(slot, gi, float(qo.give_qty))
	_add(slot, ti, float(qo.take_qty))
	var hist: Array = st["trade_history"]
	if not hist.is_empty():
		(hist[-1] as Dictionary)["receive_qty"] = float(qo.take_qty)      # what changed hands (`whole` keeps the odd part)
	while hist.size() > MAX_HISTORY:
		hist.pop_front()
	return {"ok": true, "given": {"id": qo.give_id, "qty": qo.give_qty}, "received": {"id": qo.take_id, "qty": float(qo.take_qty)},
		"currency_exchanged": float(r.quote.currency_exchanged), "quote": r.quote}


# ------------------------------------------------------------------ the valley's market under barter (ValleySurfaces.exchange)

## What one unit of the theme's good `idx` is worth in the market's reckoning (its base price): the good whose
## place in ValleySurfaces.BASE_PRICES matches the core good index (staple, fare, fuel, build, metal, tool, cloth,
## luxury). A barter market weighs goods against goods by these.
static func worth_cp(idx: int) -> float:
	var vals: Array = ValleySurfaces.BASE_PRICES.values()
	return float(vals[idx]) if idx >= 0 and idx < vals.size() else 0.0


## The goods a slot pays with, in the theme's order (`pays_with` in economy/exchange.json; else by good index).
func _pay_order() -> Array[int]:
	var out: Array[int] = []
	for gid: Variant in exchange_rule().get("pays_with", []):
		var i := good_index(String(gid))
		if i >= 0 and not out.has(i):
			out.append(i)
	for i in 8:
		if not out.has(i):
			out.append(i)
	return out


## The one good (by the pay order) the slot can pay `total_cp` with: {idx, qty}, or {} when none suffices.
func _payment(slot: int, total_cp: int) -> Dictionary:
	if item_ledger(slot) == null:
		return {}
	for i: int in _pay_order():
		var w := worth_cp(i)
		if w <= 0.0:
			continue
		var need := ceilf(float(total_cp) / w * 100.0) / 100.0
		if carried_idx(slot, i) + 0.0001 >= need:
			return {"idx": i, "qty": need}
	return {}


func can_pay(slot: int, total_cp: int) -> bool:
	return is_barter() and not _payment(slot, total_cp).is_empty()


## A market buy worth `total_cp`, paid in goods: {ok, id, qty, name} or {ok: false, reason}.
func settle_buy(slot: int, total_cp: int) -> Dictionary:
	var pay := _payment(slot, total_cp)
	if pay.is_empty():
		return {"ok": false, "reason": String((exchange_rule().get("words", {}) as Dictionary).get("cannot_pay", "nothing worth enough to trade"))}
	_take(slot, int(pay.idx), float(pay.qty))
	return {"ok": true, "id": String(ThemeRegistry.resolve_good_by_index(pack(), int(pay.idx)).get("id", "")), "qty": float(pay.qty), "name": good_name(int(pay.idx))}


## A market sale worth `payout_cp`, paid to the slot in the theme's numeraire good (its currency's `numeraire_role`).
func settle_sell(slot: int, payout_cp: int) -> Dictionary:
	var cur: Dictionary = pack().get("currency", {})
	var g := ThemeRegistry.resolve_good_by_role(pack(), String(cur.get("numeraire_role", "food")))
	var idx := int(g.get("index", 0)) if not g.is_empty() else 0
	var w := worth_cp(idx)
	if w <= 0.0 or payout_cp <= 0:
		return {"ok": false, "reason": "nothing offered"}
	slot_state(slot)
	var qty := floorf(float(payout_cp) / w * 100.0) / 100.0
	if not _add(slot, idx, qty):
		return {"ok": false, "reason": "nothing offered"}
	return {"ok": true, "id": String(g.get("id", "")), "qty": qty, "name": good_name(idx)}


# ------------------------------------------------------------------ save (PLYR subsystem `theme_sites`)

func save_chunk_tag() -> String:
	return "PLYR"


## Schema 2: {schema_version, fraction, trade_history, seeded, life?} (+ `inventory` only while an old save's goods wait to
## move into the ledger). The whole units are in the ledger's own chunk (LDGR), saved there.
func to_dict(slot: int) -> Dictionary:
	var out := {"schema_version": SCHEMA_VERSION}
	if slots.has(slot):
		var st: Dictionary = slots[slot]
		out["fraction"] = (st.get("fraction", {}) as Dictionary).duplicate(true)
		out["trade_history"] = (st.get("trade_history", []) as Array).duplicate(true)
		out["seeded"] = bool(st.get("seeded", false))
		if st.get("life") is Dictionary and not (st["life"] as Dictionary).is_empty():
			out["life"] = (st["life"] as Dictionary).duplicate(true)     # ThemeLife: flags, works, what was told
		if st.has("pending"):
			out["inventory"] = (st["pending"] as Dictionary).duplicate(true)
	return out


## Reads schema 2, or schema 1 (before the ledger): its `inventory` is kept as `pending` and moved into the ledger
## once, when the slot is first asked (slot_state), after the ledger has loaded.
func from_dict(slot: int, raw: Variant) -> Dictionary:
	var ver := int((raw as Dictionary).get("schema_version", 0)) if raw is Dictionary else 0
	if ver != 1 and ver != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR.theme_sites slot %d: bad payload" % slot}
	var d: Dictionary = raw
	if not d.has("inventory") and not d.has("seeded"):
		slots.erase(slot)
		return {"ok": true, "error": ""}
	if not (d.get("inventory", {}) is Dictionary) or not (d.get("fraction", {}) is Dictionary) or not (d.get("trade_history", []) is Array):
		return {"ok": false, "error": "PLYR.theme_sites slot %d: inventory or history malformed" % slot}
	var st := {"fraction": (d.get("fraction", {}) as Dictionary).duplicate(true),
		"trade_history": (d.get("trade_history", []) as Array).duplicate(true), "seeded": bool(d.get("seeded", true))}
	if d.get("life") is Dictionary:
		st["life"] = (d["life"] as Dictionary).duplicate(true)
	if d.has("inventory"):
		st["pending"] = (d["inventory"] as Dictionary).duplicate(true)
	slots[slot] = st
	return {"ok": true, "error": ""}
