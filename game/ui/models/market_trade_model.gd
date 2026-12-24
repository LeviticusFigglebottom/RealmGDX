class_name MarketTradeModel
extends SessionCardsModel
## Headless Market Price Board, Trade Arbitrage, Lodging & Day-Labour Model (pure RefCounted, per player slot).
##
## Reads live `ValleySession.price_board(settlement_id)` (all 8 canonical goods), `ValleySurfaces`
## carry quantities / shop stock / room leases / day-labour workplaces, and `ValleyMap.hamlets`
## cross-hamlet price differentials for best-sell arbitrage hints.
## Every mutation routes strictly through `ValleySession.submit_sim_command()` via `CommandBus`
## (`buy`, `sell`, `rent_room`, `day_labour`).

const FORMAT := "realm-market-trade-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ backend readers

func _surfaces() -> ValleySurfaces:
	if session == null:
		return null
	var surf: Variant = session.get(&"surfaces")
	return surf as ValleySurfaces if surf is ValleySurfaces else null


func _resolve_settlement_id(settlement_id: int = 0) -> int:
	if settlement_id != 0:
		return settlement_id
	if session == null:
		return 0
	var locs: Variant = session.get(&"slot_locations")
	if locs is Dictionary and (locs as Dictionary).has(player_slot):
		return int((locs as Dictionary)[player_slot])
	return int(session.get(&"active_settlement_id"))


func _band_status(band: String) -> Dictionary:
	match band:
		"scarce":
			return status("critical", "market.band.scarce")
		"dear":
			return status("warning", "market.band.dear")
		"cheap":
			return status("active", "market.band.cheap")
		"glut":
			return status("ready", "market.band.glut")
		_:
			return status("info", "market.band.fair")


static func _sell_cp_from_ratio(good_id: String, ratio_in: float) -> int:
	var gsn := StringName(good_id)
	var base_cp := int(ValleySurfaces.BASE_PRICES.get(gsn, 12))
	var ratio := clampf(ratio_in, 0.25, 4.0)
	var mult_bp := clampi(
		int(round(ratio * float(ValleySurfaces.BP))),
		ValleySurfaces.MIN_PRICE_MULT_BP,
		ValleySurfaces.MAX_PRICE_MULT_BP
	)
	@warning_ignore("integer_division")
	return maxi(1, (base_cp * mult_bp * ValleySurfaces.SELL_RATIO_BP) / (ValleySurfaces.BP * ValleySurfaces.BP))


func _hamlet_sell_tables() -> Array:
	var out: Array = []
	if session == null:
		return out
	var vm_v: Variant = session.get(&"valley_map")
	if not (vm_v is Object):
		return out
	var hamlets_v: Variant = (vm_v as Object).get(&"hamlets")
	if not (hamlets_v is Array):
		return out
	for h_v: Variant in (hamlets_v as Array):
		if not (h_v is Dictionary):
			continue
		var h: Dictionary = h_v
		var h_sid := int(h.get("settlement_id", 0))
		if h_sid == 0:
			continue
		var h_name := String(h.get("name", "")).strip_edges()
		if h_name == "" and session.has_method(&"settlement_name"):
			h_name = String(session.call(&"settlement_name", h_sid))
		var sell_map := {}
		var prices_v: Variant = h.get("prices", {})
		if prices_v is Dictionary and not (prices_v as Dictionary).is_empty():
			var prices: Dictionary = prices_v
			for tid_v: Variant in prices.keys():
				var tid := String(tid_v)
				var row_v: Variant = prices[tid_v]
				if row_v is Dictionary:
					sell_map[tid] = _sell_cp_from_ratio(tid, float((row_v as Dictionary).get("index_ratio", 1.0)))
		elif session.has_method(&"price_board"):
			var hpb: Dictionary = session.call(&"price_board", h_sid)
			for g_v: Variant in hpb.get("goods", []):
				if g_v is Dictionary:
					var gd: Dictionary = g_v
					sell_map[String(gd.get("theme_id", ""))] = int(gd.get("shop_sell_cp", 1))
		out.append({
			"settlement_id": h_sid,
			"settlement_name": h_name,
			"sell_by_good": sell_map,
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["settlement_id"]) < int(b["settlement_id"]))
	return out


static func _best_sell_hint(good_id: String, current_sid: int, local_buy: int, local_sell: int, tables: Array) -> Dictionary:
	var best_sid := 0
	var best_name := ""
	var best_sell := -1
	for row_v: Variant in tables:
		var row: Dictionary = row_v
		var h_sid := int(row["settlement_id"])
		if h_sid == current_sid:
			continue
		var smap: Dictionary = row["sell_by_good"]
		if not smap.has(good_id):
			continue
		var sp := int(smap[good_id])
		if sp > best_sell:
			best_sell = sp
			best_sid = h_sid
			best_name = String(row["settlement_name"])
	if best_sid == 0:
		return {
			"settlement_id": 0,
			"settlement_name": "",
			"sell_cp": 0,
			"buy_here_profit_cp": 0,
			"sell_delta_cp": 0,
		}
	return {
		"settlement_id": best_sid,
		"settlement_name": best_name,
		"sell_cp": best_sell,
		"buy_here_profit_cp": best_sell - local_buy,
		"sell_delta_cp": best_sell - local_sell,
	}


# ------------------------------------------------------------------ cards

func market_summary_card(settlement_id: int = 0) -> Dictionary:
	var sid := _resolve_settlement_id(settlement_id)
	if session == null or not session.has_method(&"price_board"):
		return card("market.summary", t("market.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))
	var pb: Dictionary = session.call(&"price_board", sid)
	if pb.is_empty():
		return card("market.summary", t("market.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))

	var sname := String(pb.get("settlement_name", "")).strip_edges()
	var band := String(pb.get("price_band", "fair"))
	var surf := _surfaces()
	var merchant_funds := 0
	var total_carry := 0
	var room_active := false
	var room_nights := 0
	var shifts_worked := 0
	var room_rate_cp := ValleySurfaces.INN_ROOM_RATE
	if surf != null:
		room_rate_cp = surf.room_rate(&"")
		merchant_funds = int(surf.market.get("merchant_coin", 0))  # theme-lint: ok (ValleySurfaces market field)
		if surf.has_player(player_slot):
			var ps := surf.player_state(player_slot)
			var inv: Dictionary = ps.get("inventory", {}) if ps.get("inventory") is Dictionary else {}
			for qty_v: Variant in inv.values():
				total_carry += int(qty_v)
			var rr: Dictionary = ps.get("rented_room", {}) if ps.get("rented_room") is Dictionary else {}
			room_active = bool(rr.get("active", false))
			room_nights = maxi(0, int(rr.get("nights_left", 0)))
			shifts_worked = int(ps.get("shifts_worked", 0))

	var workplaces: Array = []
	var wp_keys := ValleySurfaces.WORKPLACES.keys()
	wp_keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	for wp_v: Variant in wp_keys:
		var spec: Dictionary = ValleySurfaces.WORKPLACES[wp_v]
		workplaces.append({
			"workplace_id": String(wp_v),
			"wage_cp": int(spec.get("wage", 0)),
			"hours": int(spec.get("hours", 6)),
			"output_good": String(spec.get("output", "")),
			"output_qty": int(spec.get("out_qty", 1)),
		})

	var title := t("market.place_title", {"place": sname}) if sname != "" else t("market.title")
	var lines: Array = [
		purse_line(),
		t("market.merchant_funds", {"amount": merchant_funds}),
		tp("market.summary.carrying", total_carry),
		tp("market.summary.room_nights", room_nights) if (room_active and room_nights > 0) else t("market.summary.no_room"),
		tp("market.summary.shifts", shifts_worked),
	]
	var c := card("market.summary.%d" % sid, title, lines, _band_status(band), true)
	c["settlement_id"] = sid
	c["settlement_name"] = sname
	c["price_band"] = band
	c["funds"] = coin()
	c["merchant_funds"] = merchant_funds
	c["total_carry"] = total_carry
	c["room_active"] = room_active
	c["room_nights"] = room_nights
	c["room_rate_cp"] = room_rate_cp
	c["shifts_worked"] = shifts_worked
	c["workplaces"] = workplaces
	return c


## All 8 canonical goods from session.price_board(sid) with buy/sell prices, CVD-safe status,
## player carry quantity, price_preview, and best-sell arbitrage hint across valley_map.hamlets.
func good_cards(settlement_id: int = 0) -> Array:
	var out: Array = []
	if session == null or not session.has_method(&"price_board"):
		return out
	var sid := _resolve_settlement_id(settlement_id)
	var pb: Dictionary = session.call(&"price_board", sid)
	var goods_v: Variant = pb.get("goods", [])
	if not (goods_v is Array):
		return out

	var surf := _surfaces()
	var cur_sid := _resolve_settlement_id(0)
	var hamlet_tables := _hamlet_sell_tables()

	for g_v: Variant in (goods_v as Array):
		if not (g_v is Dictionary):
			continue
		var r: Dictionary = g_v
		var tid := String(r.get("theme_id", ""))
		if tid == "":
			continue
		var gsn := StringName(tid)
		var buy_cp := maxi(1, int(r.get("shop_buy_cp", 1)))
		var sell_cp := maxi(1, int(r.get("shop_sell_cp", 1)))
		var ratio := snappedf(float(r.get("index_ratio", 1.0)), 0.01)
		var band := String(r.get("band", "fair"))
		var chron_stock := snappedf(float(r.get("stock", 0.0)), 0.1)
		var demand := snappedf(float(r.get("demand", 0.0)), 0.1)

		var stock_shop := 0
		if surf != null and sid == cur_sid:
			stock_shop = int(surf.market.stock.get(gsn, 0))
		else:
			stock_shop = clampi(int(round(chron_stock / 50.0)), 0, 250)

		var carry_qty := surf.goods_of(player_slot, gsn) if surf != null else 0
		var pv := price_preview(buy_cp)
		var affordable := bool(pv["affordable"])
		var can_buy := affordable and stock_shop > 0
		var can_sell := carry_qty > 0
		var arb := _best_sell_hint(tid, sid, buy_cp, sell_cp, hamlet_tables)

		var gkey := "screen.market.good_%s" % tid
		var title := t(gkey) if strings.has_key(gkey) else String(r.get("label", tid))
		var lines: Array = [
			t("market.good.prices", {"buy": buy_cp, "sell": sell_cp, "ratio": ratio}),
			String(pv["text"]),
			tp("market.good.carry", carry_qty),
			tp("screen.market.stock_count", stock_shop),
		]
		var arb_sid := int(arb["settlement_id"])
		var arb_profit := int(arb["buy_here_profit_cp"])
		var arb_delta := int(arb["sell_delta_cp"])
		if arb_sid != 0:
			if arb_profit > 0:
				lines.append(t("market.arbitrage.profit", {
					"place": String(arb["settlement_name"]),
					"price": int(arb["sell_cp"]),
					"profit": arb_profit,
				}))
			elif arb_delta > 0:
				lines.append(t("market.arbitrage.higher_sell", {
					"place": String(arb["settlement_name"]),
					"price": int(arb["sell_cp"]),
				}))

		var reason := ""
		if not can_buy:
			reason = t("market.out_of_stock") if stock_shop <= 0 else t("error.action.short_of_funds")

		var actions: Array[String] = []
		if can_buy:
			actions.append("buy")
		if can_sell:
			actions.append("sell")

		var c := card("market.good.%s" % tid, title, lines, _band_status(band), can_buy or can_sell, reason if not (can_buy or can_sell) else "")
		c["good"] = tid
		c["settlement_id"] = sid
		c["buy_cp"] = buy_cp
		c["sell_cp"] = sell_cp
		c["index_ratio"] = ratio
		c["band"] = band
		c["stock"] = stock_shop
		c["chronicle_stock"] = chron_stock
		c["demand"] = demand
		c["carry_qty"] = carry_qty
		c["price"] = pv
		c["can_buy"] = can_buy
		c["can_sell"] = can_sell
		c["arbitrage"] = arb
		c["actions"] = actions
		out.append(c)
	return out


# ------------------------------------------------------------------ verbs (CommandBus)

func buy(good: String, qty: int = 1, market_id: String = "") -> Dictionary:
	var args := {"item": good, "good": good, "qty": qty}
	if market_id != "":
		args["market"] = market_id
	return submit("buy", args)


func sell(good: String, qty: int = 1, market_id: String = "") -> Dictionary:
	var args := {"item": good, "good": good, "qty": qty}
	if market_id != "":
		args["market"] = market_id
	return submit("sell", args)


func rent_room(inn_id: String = "sunken_flagon", nights: int = 1) -> Dictionary:
	var args := {"nights": nights}
	args["inn_id"] = inn_id  # theme-lint: ok (ValleySurfaces rent_room arg)
	return submit("rent_room", args)


func work_shift(workplace_id: String = "farmstead", hours: int = 6) -> Dictionary:
	if hours <= 0:
		var err := error_message("invalid hours")
		var c := coin()
		return {
			"ok": false,
			"message": String(err["text"]),
			"funds_before": c,
			"funds_after": c,
			"funds_delta": 0,
			"error": err,
			"result": {},
		}
	return submit("day_labour", {"workplace": workplace_id, "hours": hours})


func snapshot(settlement_id: int = 0) -> Dictionary:
	var sid := _resolve_settlement_id(settlement_id)
	return {
		"format": FORMAT,
		"slot": player_slot,
		"settlement_id": sid,
		"funds": coin(),
		"summary": market_summary_card(sid),
		"goods": good_cards(sid),
	}
