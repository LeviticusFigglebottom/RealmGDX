class_name BarterPriceEngine
extends RefCounted
## Currency-Agnostic Supply/Demand Exchange Engine (SIM_CONTRACT §6.4).
## Runs the EXACT same underlying supply/demand price curve from live `Chronicle` across:
##   - Scalar unit-of-account themes (`numeraire_kind = "unit"`)
##   - Pure commodity barter themes (`mode = "barter"`, `numeraire_kind = "good_role"`)
## Zero setting nouns or denominations are hardcoded anywhere in this module.

const CANONICAL_BASE_PRICES := [1.0, 1.5, 1.2, 2.0, 4.0, 8.0, 3.0, 20.0]
const DEFAULT_PRICE_BAND := 4.0
const DEFAULT_EMA_ALPHA := 0.1
const DEFAULT_EPSILON := 1.0


## Pull live settlement supply/demand/price state directly from a C++ `Chronicle` GDExtension.
static func snapshot_from_chronicle(chronicle: Object, settlement_id: int) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	var raw: Dictionary = chronicle.call("prices", settlement_id)
	if raw.is_empty() or not raw.has("goods"):
		return {"ok": false, "error": "empty_price_board"}
	var goods_raw: Array = raw["goods"]
	if goods_raw.size() != 8:
		return {"ok": false, "error": "unexpected_goods_count:%d" % goods_raw.size()}

	var rows: Array[Dictionary] = []
	for i in 8:
		var r: Dictionary = goods_raw[i]
		rows.append({
			"index": i,
			"core_token": String(r.get("core_token", ThemeRegistry.CORE_GOOD_TOKENS[i])),
			"base": float(r.get("base", CANONICAL_BASE_PRICES[i])),
			"stock": maxf(0.0, float(r.get("stock", 100.0))),
			"demand": maxf(0.0, float(r.get("demand", 100.0))),
			"price": maxf(0.0001, float(r.get("price", CANONICAL_BASE_PRICES[i]))),
			"price_smoothed": maxf(0.0001, float(r.get("price_smoothed", CANONICAL_BASE_PRICES[i]))),
			"index_ratio": float(r.get("index_ratio", 1.0)),
			"trend": float(r.get("trend", 0.0)),
			"band": String(r.get("band", "fair")),
			"last_shock_event": int(r.get("last_shock_event", 0)),
		})

	return {
		"ok": true,
		"source": "live_chronicle",
		"settlement": int(raw.get("settlement", settlement_id)),
		"tick": int(raw.get("tick", 0)),
		"price_band": float(raw.get("price_band", DEFAULT_PRICE_BAND)),
		"goods": rows,
	}


## Deterministic daily supply/demand price curve (matches chronicle/src/sys_economy.cpp §3):
##   spot = base * clamp((demand + 1) / (stock + 1), 1 / price_band, price_band) * (1 + noise)
##   price_smoothed = prev_smoothed + 0.1 * (spot - prev_smoothed)
static func step_daily_prices(
	prev_state: Dictionary,
	stock_overrides: Dictionary,
	demand_overrides: Dictionary,
	world_seed: int,
	tick: int,
	volatility: float = 0.0
) -> Dictionary:
	var band := float(prev_state.get("price_band", DEFAULT_PRICE_BAND))
	var band_lo := 1.0 / band
	var settlement_id := int(prev_state.get("settlement", 1))
	var prev_goods: Array = prev_state.get("goods", [])
	var next_goods: Array[Dictionary] = []

	for i in 8:
		var base_p := float(CANONICAL_BASE_PRICES[i])
		var prev_row: Dictionary = prev_goods[i] if i < prev_goods.size() else {}
		var stock := float(stock_overrides.get(i, prev_row.get("stock", 100.0)))
		var demand := float(demand_overrides.get(i, prev_row.get("demand", 100.0)))
		var prev_smooth := float(prev_row.get("price_smoothed", base_p))

		var raw_ratio := (demand + DEFAULT_EPSILON) / (stock + DEFAULT_EPSILON)
		var clamped := clampf(raw_ratio, band_lo, band)
		var noise := 0.0
		if volatility > 0.0:
			noise = RealmRng.draw_bell(world_seed, settlement_id * 16 + i, RealmRng.STREAM_ECO_PRICE, tick, 0.03 * volatility, i)
		var spot := maxf(0.0001, base_p * clamped * (1.0 + noise))
		var smoothed := prev_smooth + DEFAULT_EMA_ALPHA * (spot - prev_smooth)
		var idx_ratio := spot / base_p
		var trend := (spot - smoothed) / maxf(0.0001, smoothed)

		next_goods.append({
			"index": i,
			"core_token": ThemeRegistry.CORE_GOOD_TOKENS[i],
			"base": base_p,
			"stock": stock,
			"demand": demand,
			"price": spot,
			"price_smoothed": smoothed,
			"index_ratio": idx_ratio,
			"trend": trend,
			"band": _classify_band(idx_ratio),
			"last_shock_event": int(prev_row.get("last_shock_event", 0)),
		})

	return {
		"ok": true,
		"source": "formula_step",
		"settlement": settlement_id,
		"tick": tick,
		"price_band": band,
		"goods": next_goods,
	}


static func _classify_band(index_ratio: float) -> String:
	if index_ratio <= 0.60:
		return "glut"
	if index_ratio <= 0.85:
		return "cheap"
	if index_ratio <= 1.20:
		return "fair"
	if index_ratio < 1.80:
		return "dear"
	return "scarce"


## Present the UNCHANGED underlying price vector through the active pack's exchange model.
static func present_market(price_snapshot: Dictionary, pack: Dictionary, use_smoothed: bool = false) -> Dictionary:
	var goods_raw: Array = price_snapshot.get("goods", [])
	if goods_raw.size() != 8:
		return {"ok": false, "error": "invalid_price_snapshot"}

	var cur: Dictionary = pack.get("currency", {})
	var mode := String(cur.get("mode", "unit"))
	var is_barter := (mode == "barter") or (String(cur.get("numeraire_kind", "")) == "good_role")

	var raw_prices: Array[float] = []
	for i in 8:
		var r: Dictionary = goods_raw[i]
		var pv := float(r["price_smoothed"]) if use_smoothed else float(r["price"])
		raw_prices.append(maxf(0.0001, pv))

	var numeraire_idx := -1
	var numeraire_price := float(cur.get("numeraire_value", 1.0))
	var numeraire_label := String(cur.get("unit_plural", "units"))
	var numeraire_singular := String(cur.get("unit_singular", "unit"))
	var numeraire_good_id := ""
	var numeraire_role := ""

	if is_barter:
		numeraire_role = String(cur.get("numeraire_role", "food"))
		var ng := ThemeRegistry.resolve_good_by_role(pack, numeraire_role)
		numeraire_idx = int(ng.get("index", int(cur.get("numeraire_good_index", 0))))
		numeraire_idx = clampi(numeraire_idx, 0, 7)
		numeraire_price = raw_prices[numeraire_idx]
		numeraire_good_id = String(ng.get("id", "staple"))
		numeraire_singular = String(ng.get("measure_singular", ng.get("name", "measure")))
		numeraire_label = String(ng.get("measure_plural", ng.get("name", "measures")))

	# Build 8x8 exact exchange ratio matrix directly from the unchanged core price vector:
	# matrix[a][b] = raw_prices[a] / raw_prices[b]  (units of good b equal to 1 unit of good a)
	var ratio_matrix: Array = []
	for a in 8:
		var row_ratios: Array[float] = []
		for b in 8:
			if a == b:
				row_ratios.append(1.0)
			else:
				row_ratios.append(raw_prices[a] / raw_prices[b])
		ratio_matrix.append(row_ratios)

	var entries: Array[Dictionary] = []
	for i in 8:
		var raw_row: Dictionary = goods_raw[i]
		var theme_good := ThemeRegistry.resolve_good_by_index(pack, i)
		var g_id := String(theme_good.get("id", raw_row["core_token"]))
		var g_name := String(theme_good.get("name", g_id))
		var g_role := String(theme_good.get("role", ""))
		var g_unit := String(theme_good.get("unit", "unit"))
		var quote_val := raw_prices[i] / numeraire_price
		if is_barter and i == numeraire_idx:
			quote_val = 1.0

		var formatted := ""
		if is_barter:
			if i == numeraire_idx:
				formatted = "1.00 %s (base)" % numeraire_singular
			else:
				formatted = "%.2f %s" % [quote_val, numeraire_label]
		else:
			var unit_word := numeraire_singular if absf(quote_val - 1.0) < 0.005 else numeraire_label
			formatted = "%.2f %s" % [quote_val, unit_word]

		entries.append({
			"index": i,
			"core_token": String(raw_row["core_token"]),
			"role": g_role,
			"id": g_id,
			"name": g_name,
			"unit": g_unit,
			"raw_price": raw_prices[i],
			"base_price": float(raw_row["base"]),
			"stock": float(raw_row["stock"]),
			"demand": float(raw_row["demand"]),
			"band": String(raw_row["band"]),
			"index_ratio": float(raw_row["index_ratio"]),
			"quote_value": quote_val,
			"formatted_quote": formatted,
		})

	return {
		"ok": true,
		"theme_id": String(pack.get("id", "")),
		"settlement": int(price_snapshot.get("settlement", 0)),
		"tick": int(price_snapshot.get("tick", 0)),
		"exchange_mode": mode,
		"is_barter": is_barter,
		"currency_minted": not is_barter,
		"minted_units": 0 if is_barter else 1,
		"numeraire_index": numeraire_idx,
		"numeraire_role": numeraire_role,
		"numeraire_good_id": numeraire_good_id,
		"numeraire_label": numeraire_label,
		"raw_prices": raw_prices,
		"entries": entries,
		"ratio_matrix": ratio_matrix,
	}


## Quote an exchange of `offer_qty` units of `offer_idx` for `request_idx` using the exact price vector.
static func quote_trade(
	market_view: Dictionary,
	offer_idx: int,
	offer_qty: float,
	request_idx: int
) -> Dictionary:
	if not bool(market_view.get("ok", false)):
		return {"ok": false, "error": "invalid_market"}
	if offer_idx < 0 or offer_idx >= 8 or request_idx < 0 or request_idx >= 8:
		return {"ok": false, "error": "good_index_out_of_range"}
	if offer_qty <= 0.0 or not is_finite(offer_qty):
		return {"ok": false, "error": "non_positive_qty"}

	var entries: Array = market_view["entries"]
	var matrix: Array = market_view["ratio_matrix"]
	var unit_ratio := float((matrix[offer_idx] as Array)[request_idx])
	var receive_qty := offer_qty * unit_ratio
	var offer_entry: Dictionary = entries[offer_idx]
	var req_entry: Dictionary = entries[request_idx]
	var is_barter := bool(market_view["is_barter"])

	var summary := ""
	if is_barter:
		summary = "%.2f %s (%s) <-> %.2f %s (%s) [ratio 1:%.3f]" % [
			offer_qty, String(offer_entry["name"]), String(offer_entry["unit"]),
			receive_qty, String(req_entry["name"]), String(req_entry["unit"]),
			unit_ratio,
		]
	else:
		var total_units := offer_qty * float(offer_entry["quote_value"])
		summary = "%.2f %s = %.2f %s (= %.2f %s)" % [
			offer_qty, String(offer_entry["name"]),
			total_units, String(market_view["numeraire_label"]),
			receive_qty, String(req_entry["name"]),
		]

	return {
		"ok": true,
		"is_barter": is_barter,
		"currency_exchanged": 0.0 if is_barter else (offer_qty * float(offer_entry["quote_value"])),
		"offer_index": offer_idx,
		"offer_id": String(offer_entry["id"]),
		"offer_qty": offer_qty,
		"request_index": request_idx,
		"request_id": String(req_entry["id"]),
		"receive_qty": receive_qty,
		"unit_ratio": unit_ratio,
		"summary": summary,
	}


## Quote a trade by theme good IDs (convenience wrapper over quote_trade).
static func quote_trade_by_id(
	market_view: Dictionary,
	pack: Dictionary,
	offer_good_id: String,
	offer_qty: float,
	request_good_id: String
) -> Dictionary:
	var og := ThemeRegistry.resolve_good_by_id(pack, offer_good_id)
	var rg := ThemeRegistry.resolve_good_by_id(pack, request_good_id)
	if og.is_empty():
		return {"ok": false, "error": "unknown_offer_good:%s" % offer_good_id}
	if rg.is_empty():
		return {"ok": false, "error": "unknown_request_good:%s" % request_good_id}
	return quote_trade(market_view, int(og["index"]), offer_qty, int(rg["index"]))


## Execute an isolated trade strictly on a single slot's inventory dictionary (zero cross-slot coupling).
static func execute_slot_trade(
	slot_state: Dictionary,
	market_view: Dictionary,
	offer_idx: int,
	offer_qty: float,
	request_idx: int,
	tick: int = 0
) -> Dictionary:
	var inv: Dictionary = slot_state.get("inventory", {})
	var have := float(inv.get(str(offer_idx), 0.0))
	if offer_qty <= 0.0 or not is_finite(offer_qty) or have < offer_qty:
		return {"ok": false, "error": "insufficient_stock"}
	var q := quote_trade(market_view, offer_idx, offer_qty, request_idx)
	if not bool(q.get("ok", false)):
		return q
	inv[str(offer_idx)] = have - offer_qty
	inv[str(request_idx)] = float(inv.get(str(request_idx), 0.0)) + float(q["receive_qty"])
	slot_state["inventory"] = inv
	var history: Array = slot_state.get("trade_history", [])
	history.append({
		"tick": tick,
		"offer_index": offer_idx,
		"offer_id": String(q["offer_id"]),
		"offer_qty": offer_qty,
		"request_index": request_idx,
		"request_id": String(q["request_id"]),
		"receive_qty": float(q["receive_qty"]),
		"currency_exchanged": float(q["currency_exchanged"]),
	})
	slot_state["trade_history"] = history
	return {"ok": true, "quote": q}
