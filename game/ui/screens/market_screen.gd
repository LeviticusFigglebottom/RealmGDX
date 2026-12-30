class_name MarketScreen
extends Control
## G-55 Shop & Price Board Screen (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md §3.4).
##
## Features:
##   - Skinned to the merchant's / settlement's culture (e.g. Imperial whitewashed plaster + Tyrian
##     plum meander, Hearthfolk linen vellum, Goblin scavenged corners, or Dark place override)
##   - Left Chalk-on-Slate Price Board inset displaying local storehouse goods, live price index vs
##     base (`▼ CHEAP` / `● FAIR` / `▲ DEAR` / `◆ SCARCE`) with cause tags from Chronicle / NoticeFeed
##   - Right Merchant Office with player coin (ItemLedger), merchant purse, Buy/Sell switcher,
##     quantity stepper, stolen-item refusal (unless fence), and live inventory sell list
##   - Routes `&"buy"` and `&"sell"` cleanly through CommandBus / CommandOps
##
## Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int`, ZERO player singletons.

signal trade_command_emitted(player_slot: int, cmd: GameCommand)
signal trade_completed(player_slot: int, op: StringName, payload: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const FormatLib := preload("res://core/chronicle_format.gd")

const MODE_BUY := &"buy"
const MODE_SELL := &"sell"
const SELL_RATIO_BP := 7500      # 75% payout on sales (docs/UI_SCREENS.md §3.4)

const GOOD_LABELS := {
	"grain": "screen.market.good_grain",
	"meat_fish": "screen.market.good_meat_fish",
	"timber": "screen.market.good_timber",
	"stone": "screen.market.good_stone",
	"iron": "screen.market.good_iron",
	"tools_weapons": "screen.market.good_tools_weapons",
	"cloth": "screen.market.good_cloth",
	"luxury": "screen.market.good_luxury",
}

var player_slot: int = 0
var actor_id: int = 0
var settlement_culture: String = "imperial"
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0
var apply_local_trade: bool = true

var active_skin_id: String = "imperial"
var active_rot_ground: bool = false
var active_theme: Theme = null
var active_spec: Dictionary = {}
## Set by the hub host: the realm material this page is drawn in ("" = standing alone in its culture skin),
## and whether the page wears its culture skin inside the hub.
var page_material: String = ""
var page_culture_skin: bool = false
var _page_theme: Theme = null

var _ledger: ItemLedger = null
var _chronicle: Object = null
var _notice_feed: NoticeFeed = null
var _command_bus: CommandBus = null
var _seq_provider: Callable = Callable()
var _local_seq: int = 0

var _market_state: Dictionary = {}
var _goods_rows: Array[Dictionary] = []
var _sell_entries: Array[Dictionary] = []
var _mode: StringName = MODE_BUY
var _selected_good_id: String = ""
var _selected_sell_key: String = ""
var _qty: int = 1
var _error_message: String = ""

var _ui_built: bool = false
var _frame: MarginContainer
var _eyebrow_lbl: Label
var _purse_lbl: Label
var _title_lbl: Label
var _sub_lbl: Label
var _error_panel: PanelContainer
var _error_lbl: Label
var _slate_panel: PanelContainer
var _slate_list: VBoxContainer
var _office_panel: PanelContainer
var _office_box: VBoxContainer
var _btn_mode_buy: Button
var _btn_mode_sell: Button


static func tr_key(key: String) -> String:
	return ScreenWords.w(key)


static func classify_price_band(index_ratio: float, stock: float) -> Dictionary:
	if stock <= 0.0 or index_ratio >= 1.65:
		return {"band": "scarce", "symbol": "◆", "label": ScreenWords.w("screen.market.band_scarce")}
	if index_ratio >= 1.20:
		return {"band": "dear", "symbol": "▲", "label": ScreenWords.w("screen.market.band_dear")}
	if index_ratio <= 0.85:
		return {"band": "cheap", "symbol": "▼", "label": ScreenWords.w("screen.market.band_cheap")}
	return {"band": "fair", "symbol": "●", "label": ScreenWords.w("screen.market.band_fair")}


func _ready() -> void:
	name = "MarketScreen"
	rotation = 0.0
	_ensure_ui()
	apply_skin(settlement_culture, is_dark_place, is_rot_site)
	refresh()


func bind(
	p_player_slot: int,
	p_ledger: ItemLedger,
	p_market_state: Dictionary = {},
	p_chronicle: Object = null,
	p_notice_feed: NoticeFeed = null,
	p_command_bus: CommandBus = null,
	p_actor_id: int = 0,
	p_settlement_culture: String = "imperial",
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_seq_provider: Callable = Callable()
) -> void:
	player_slot = p_player_slot
	_ledger = p_ledger
	_market_state = p_market_state
	_chronicle = p_chronicle
	_notice_feed = p_notice_feed
	_command_bus = p_command_bus
	_seq_provider = p_seq_provider
	actor_id = p_actor_id
	if actor_id == 0 and _ledger != null:
		var st: Dictionary = _ledger.slot_state(player_slot)
		actor_id = int(st.get("person_id", 0))
	if actor_id == 0 and _command_bus != null and _command_bus.slots != null:
		actor_id = _command_bus.slots.person_of(player_slot)
	var m_cult: String = String(_market_state.get("culture", p_settlement_culture)).strip_edges()
	settlement_culture = m_cult if m_cult != "" else "imperial"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site
	_selected_good_id = ""
	_selected_sell_key = ""
	_qty = 1
	_error_message = ""
	_ensure_ui()
	apply_skin(settlement_culture, is_dark_place, is_rot_site)
	refresh()


func set_player_slot(p_slot: int, p_actor_id: int = -1) -> void:
	player_slot = p_slot
	if p_actor_id >= 0:
		actor_id = p_actor_id
	elif _ledger != null:
		var st: Dictionary = _ledger.slot_state(player_slot)
		actor_id = int(st.get("person_id", 0))
	_selected_sell_key = ""
	refresh()


func set_error(msg: String) -> void:
	_error_message = msg.strip_edges()
	_sync_error_banner()


func clear_error() -> void:
	_error_message = ""
	_sync_error_banner()


func get_error() -> String:
	return _error_message


func get_mode() -> StringName:
	return _mode


func get_goods_rows() -> Array[Dictionary]:
	return _goods_rows.duplicate(true)


func get_sell_entries() -> Array[Dictionary]:
	return _sell_entries.duplicate(true)


func get_selected_good() -> Dictionary:
	for g: Dictionary in _goods_rows:
		if String(g.get("id", "")) == _selected_good_id:
			return g.duplicate(true)
	return {}


func get_player_coin() -> int:
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		return 0
	return int(_ledger.slot_state(player_slot).get("coin", 0))


func get_merchant_coin() -> int:
	return int(_market_state.get("merchant_coin", 0))


func apply_skin(
	culture_id: String,
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0,
	p_viewport_h: int = 0
) -> String:
	_ensure_ui()
	settlement_culture = culture_id if culture_id.strip_edges() != "" else "imperial"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site and p_dark_place
	if p_text_scale > 0.0:
		text_scale = p_text_scale
	if p_viewport_h > 0:
		viewport_h_override = p_viewport_h

	var ctx := {
		"settlement_culture": settlement_culture,
		"is_dark_place": is_dark_place,
		"dark_place": is_dark_place,
		"is_rot_site": is_rot_site,
		"rot_site": is_rot_site,
	}
	active_skin_id = SkinLib.resolve_skin_id("market", ctx)
	active_rot_ground = active_skin_id == "dark" and SkinLib.is_rot_ground_context("market", ctx)
	var vh: int = _effective_viewport_h()
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", active_rot_ground)
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", active_rot_ground)

	_page_theme = Page.resolve_theme(page_material, page_culture_skin or active_skin_id == "dark", active_theme, text_scale)
	theme = _page_theme
	_frame.rotation = 0.0
	_style_chalk_slate()
	_render_all()
	return active_skin_id


func set_mode(mode: StringName) -> bool:
	if mode != MODE_BUY and mode != MODE_SELL:
		set_error(ScreenWords.w("screen.market.unknown_market_mode", {"mode": String(mode)}))
		return false
	_mode = mode
	clear_error()
	_render_office()
	return true


func select_good(good_id: String) -> bool:
	_selected_good_id = good_id
	_qty = 1
	clear_error()
	_render_slate()
	_render_office()
	return not get_selected_good().is_empty()


func select_sell_entry(sell_key: String) -> bool:
	_selected_sell_key = sell_key
	clear_error()
	_render_office()
	return true


func adjust_qty(delta: int) -> int:
	var g: Dictionary = get_selected_good()
	var max_q: int = maxi(1, int(g.get("stock", 1)))
	_qty = clampi(_qty + delta, 1, mini(99, max_q))
	_render_office()
	return _qty


## Buys `qty` units of `good_id` for `player_slot`, routing `&"buy"` through CommandBus/CommandOps.
func buy_good(good_id: String = "", qty: int = -1) -> Dictionary:
	if bool(_market_state.get("closed", false)):
		var err := tr_key("screen.market.closed")
		set_error(err)
		return {"ok": false, "error": err}
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		var err2 := ScreenWords.w("screen.market.player_slot_is_not_active", {"player_slot": player_slot})
		set_error(err2)
		return {"ok": false, "error": err2}
	var gid: String = good_id if good_id != "" else _selected_good_id
	var use_qty: int = qty if qty > 0 else _qty
	if use_qty <= 0:
		var err_q := ScreenWords.w("screen.market.quantity_must_be_positive")
		set_error(err_q)
		return {"ok": false, "error": err_q}

	var g: Dictionary = _find_good_row(gid)
	if g.is_empty():
		var err3 := ScreenWords.w("screen.market.good_is_not_offered_at_this", {"gid": gid})
		set_error(err3)
		return {"ok": false, "error": err3}
	var avail: int = int(g.get("stock", 0))
	if avail < use_qty:
		var err4 := tr_key("screen.market.out_of_stock_on_this_stall") if avail <= 0 else (ScreenWords.w("screen.market.only_left_in_stock", {"avail": avail, "label": String(g.get("label", gid))}))
		set_error(err4)
		return {"ok": false, "error": err4}

	var unit_cp: int = maxi(1, int(g.get("price_cp", 1)))
	var total_cp: int = _total_cp(MODE_BUY, gid, use_qty, unit_cp)
	var purse: int = get_player_coin()
	if purse < total_cp:
		var err5 := ScreenWords.w("screen.market.need_copper_you_carry", {"total_cp": total_cp, "purse": purse})
		set_error(err5)
		return {"ok": false, "error": err5}

	var args := {
		"item": gid,
		"qty": use_qty,
		"unit_price_cp": unit_cp,
		"total_cp": total_cp,
		"settlement_id": int(_market_state.get("settlement_id", 0)),
		"merchant_id": int(_market_state.get("merchant_id", 0)),
	}
	var cmd: GameCommand = _make_trade_command(&"buy", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	if apply_local_trade:
		_apply_local_buy(gid, use_qty, total_cp)

	clear_error()
	trade_command_emitted.emit(player_slot, cmd)
	trade_completed.emit(player_slot, &"buy", args)
	refresh()
	return {"ok": true, "op": &"buy", "item": gid, "qty": use_qty, "total_cp": total_cp, "command": cmd}


## Sells a commodity stack or ItemModel from `player_slot`, routing `&"sell"` through CommandBus/CommandOps.
func sell_entry(sell_key: String = "", qty: int = 1) -> Dictionary:
	if bool(_market_state.get("closed", false)):
		var err := tr_key("screen.market.closed")
		set_error(err)
		return {"ok": false, "error": err}
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		var err2 := ScreenWords.w("screen.market.player_slot_is_not_active", {"player_slot": player_slot})
		set_error(err2)
		return {"ok": false, "error": err2}
	var key: String = sell_key if sell_key != "" else _selected_sell_key
	var entry: Dictionary = {}
	for e: Dictionary in _sell_entries:
		if String(e.get("key", "")) == key:
			entry = e
			break
	if entry.is_empty():
		var err3 := tr_key("empty.market_sell")
		set_error(err3)
		return {"ok": false, "error": err3}

	var is_fence: bool = bool(_market_state.get("is_fence", false))
	if bool(entry.get("stolen", false)) and not is_fence:
		var err4 := tr_key("screen.market.honest_merchants_refuse_goods")
		set_error(err4)
		return {"ok": false, "error": err4}

	var use_qty: int = clampi(qty, 1, maxi(1, int(entry.get("count", 1))))
	var unit_cp: int = maxi(1, int(entry.get("sell_price_cp", 1)))
	var total_cp: int = _total_cp(MODE_SELL, String(entry.get("commodity_id", "")), use_qty, unit_cp)
	var m_coin: int = get_merchant_coin()
	if m_coin < total_cp:
		var err5 := ScreenWords.w("screen.market.merchant_purse_too_low_copper", {"m_coin": m_coin})
		set_error(err5)
		return {"ok": false, "error": err5}

	var item_token: Variant = int(entry["item_id"]) if String(entry.get("kind", "")) == "item" else String(entry.get("commodity_id", key))
	var args := {
		"item": item_token,
		"item_kind": String(entry.get("kind", "commodity")),
		"qty": use_qty,
		"unit_price_cp": unit_cp,
		"total_cp": total_cp,
		"settlement_id": int(_market_state.get("settlement_id", 0)),
		"merchant_id": int(_market_state.get("merchant_id", 0)),
	}
	var cmd: GameCommand = _make_trade_command(&"sell", args)
	var bus_err: String = _submit_bus_command(cmd)
	if bus_err != "":
		set_error(bus_err)
		return {"ok": false, "error": bus_err, "command": cmd}

	if apply_local_trade:
		_apply_local_sell(entry, use_qty, total_cp)

	clear_error()
	trade_command_emitted.emit(player_slot, cmd)
	trade_completed.emit(player_slot, &"sell", args)
	refresh()
	return {"ok": true, "op": &"sell", "item": item_token, "qty": use_qty, "total_cp": total_cp, "command": cmd}


func sell_item(item_id: int) -> Dictionary:
	return sell_entry("item:%d" % item_id, 1)


var held := false        # the host lays several things before it: it is made once, when all of them lie there (PlayerScreensHost._fill_held)


func refresh() -> void:
	if held:
		return
	_ensure_ui()
	_rebuild_goods_rows()
	_rebuild_sell_entries()
	_render_all()


# ------------------------------------------------------------------------------
# Internal data assembly & local trade mutation
# ------------------------------------------------------------------------------

func _rebuild_goods_rows() -> void:
	_goods_rows.clear()
	var setl_id: int = int(_market_state.get("settlement_id", 0))
	var notice_causes: Array[String] = _collect_notice_price_causes(setl_id)

	var raw_goods: Array = []
	if _market_state.get("goods") is Array and not (_market_state["goods"] as Array).is_empty():
		raw_goods = _market_state["goods"] as Array
	elif _chronicle != null and _chronicle.has_method(&"view") and setl_id != 0:
		var v: Object = _chronicle.view()
		if v != null and v.has_method(&"prices"):
			var pb: Dictionary = v.prices(setl_id)
			var g_arr: Array = pb.get("goods", [])
			for g_v in g_arr:
				if not (g_v is Dictionary):
					continue
				var g: Dictionary = g_v
				var gid: String = String(g.get("theme_id", g.get("core_token", "grain")))
				var base_p: float = maxf(0.1, float(g.get("base", 1.0)))
				var live_p: float = maxf(0.1, float(g.get("price", base_p)))
				var ratio: float = float(g.get("index_ratio", live_p / base_p))
				var shock_ev: int = int(g.get("last_shock_event", 0))
				var cause_s: String = ""
				if shock_ev != 0 and v.has_method(&"why"):
					var why_arr: Array = v.why(shock_ev)
					if not why_arr.is_empty():
						cause_s = String(FormatLib.parse_event_line(String(why_arr[0])).get("body", ""))
				raw_goods.append({
					"id": gid,
					"label": ScreenWords.w(GOOD_LABELS.get(gid, gid.replace("_", " ").capitalize())),
					"base_cp": maxi(2, int(round(base_p * 10.0))),
					"price_cp": maxi(2, int(round(live_p * 10.0))),
					"index_ratio": ratio,
					"stock": maxi(0, int(round(float(g.get("stock", 10.0))))),
					"cause": cause_s,
				})

	var notice_idx := 0
	for rg_v in raw_goods:
		if not (rg_v is Dictionary):
			continue
		var rg: Dictionary = rg_v
		var gid: String = String(rg.get("id", rg.get("theme_id", "grain")))
		var base_cp: int = maxi(1, int(rg.get("base_cp", int(round(float(rg.get("base", 1.0)) * 10.0)))))
		var price_cp: int = maxi(1, int(rg.get("price_cp", int(round(float(rg.get("price", float(base_cp) / 10.0)) * 10.0)))))
		var ratio: float = float(rg.get("index_ratio", float(price_cp) / float(base_cp)))
		var stock_v: int = maxi(0, int(rg.get("stock", 0)))
		var band_info: Dictionary = classify_price_band(ratio, float(stock_v))
		var cause_txt: String = String(rg.get("cause", "")).strip_edges()
		if cause_txt == "" and (String(band_info["band"]) in ["dear", "scarce"]) and notice_idx < notice_causes.size():
			cause_txt = notice_causes[notice_idx]
			notice_idx += 1
		_goods_rows.append({
			"id": gid,
			"label": ScreenWords.noun(String(rg.get("label", ScreenWords.w(GOOD_LABELS.get(gid, gid.replace("_", " ").capitalize()))))),
			"base_cp": base_cp,
			"price_cp": price_cp,
			"index_ratio": round(ratio * 100.0) / 100.0,
			"stock": stock_v,
			"band": String(band_info["band"]),
			"band_symbol": String(band_info["symbol"]),
			"band_label": String(band_info["label"]),
			"cause": cause_txt,
			# The stall's own payout when the host gives it (the valley: ValleySurfaces.sell_price), so the price
			# shown is the price paid; otherwise the page's 75% of the slate price.
			"sell_cp": int(rg.get("sell_cp", 0)),
			# Lane M: the change since yesterday ("▲ +38% since yesterday") when the host gives it.
			"trend_text": String(rg.get("trend_text", "")),
		})

	var sel_ok := false
	for r: Dictionary in _goods_rows:
		if String(r["id"]) == _selected_good_id:
			sel_ok = true
			break
	if not sel_ok:
		_selected_good_id = String(_goods_rows[0]["id"]) if not _goods_rows.is_empty() else ""


func _collect_notice_price_causes(setl_id: int) -> Array[String]:
	var out: Array[String] = []
	if _notice_feed == null or not _notice_feed.has_slot(player_slot):
		return out
	for j_v in _notice_feed.get_journal(player_slot):
		if not (j_v is Dictionary):
			continue
		var j: Dictionary = j_v
		var j_sid: int = int(j.get("settlement_id", 0))
		if setl_id != 0 and j_sid != 0 and j_sid != setl_id:
			continue
		var ekey: String = String(j.get("entry_key", "")).to_lower()
		if ekey.contains("shortage") or ekey.contains("famine") or ekey.contains("caravan") or ekey.contains("arson") or ekey.contains("price"):
			var txt: String = String(j.get("text", "")).strip_edges()
			if txt != "" and not (txt in out):
				out.append(txt)
	return out


func _rebuild_sell_entries() -> void:
	_sell_entries.clear()
	if _ledger == null or not _ledger.is_slot_active(player_slot):
		_selected_sell_key = ""
		return
	var st: Dictionary = _ledger.slot_state(player_slot)
	var is_fence: bool = bool(_market_state.get("is_fence", false))

	# 1. Commodities in player_slot's satchel
	var comms: Dictionary = st.get("commodities", {})
	var ckeys := comms.keys()
	ckeys.sort()
	for ck in ckeys:
		var c_v: Variant = comms[ck]
		if not (c_v is Dictionary):
			continue
		var c: Dictionary = c_v
		var cnt: int = int(c.get("count", 0))
		if cnt <= 0:
			continue
		var cid: String = String(c.get("id", ck))
		var sell_p: int = _sell_price_for_good(cid)
		_sell_entries.append({
			"key": "comm:%s" % String(ck),
			"stack_key": String(ck),
			"kind": "commodity",
			"commodity_id": cid,
			"label": ScreenWords.w(GOOD_LABELS.get(cid, cid.replace("_", " ").capitalize())),
			"count": cnt,
			"sell_price_cp": sell_p,
			"stolen": false,
		})

	# 2. Crafted / looted ItemModels in player_slot's satchel
	for it: ItemModel in _ledger.list_items(player_slot):
		var stats: Dictionary = it.craft_profile.get("stats", {})
		var val_mult: float = float(stats.get("economy_value_mult", it.craft_profile.get("value", 1.0)))
		var base_val: int = maxi(8, int(round(18.0 * maxf(0.4, val_mult))))
		@warning_ignore("integer_division")
		var sell_p: int = (base_val * (5000 if (it.is_stolen() and is_fence) else SELL_RATIO_BP)) / 10000
		sell_p = maxi(1, mini(sell_p, floori(float(GearCatalog.price_cp(it)) * ItemTrade.SHOP_PAYS)))      # never more than the smith's boards pay for it
		_sell_entries.append({
			"key": "item:%d" % it.item_id,
			"kind": "item",
			"item_id": it.item_id,
			"label": ScreenWords.noun(GearCatalog.title(it)),
			"count": 1,
			"sell_price_cp": sell_p,
			"stolen": it.is_stolen(),
		})

	var sel_ok := false
	for e: Dictionary in _sell_entries:
		if String(e["key"]) == _selected_sell_key:
			sel_ok = true
			break
	if not sel_ok:
		_selected_sell_key = String(_sell_entries[0]["key"]) if not _sell_entries.is_empty() else ""


func _find_good_row(gid: String) -> Dictionary:
	for g: Dictionary in _goods_rows:
		if String(g.get("id", "")) == gid:
			return g
	return {}


func _buy_price_for_good(gid: String) -> int:
	var g := _find_good_row(gid)
	if not g.is_empty():
		return maxi(1, int(g.get("price_cp", 10)))
	return 10


## What `qty` of a good come to in one trade: the host's own sum when it gives one (`total_of`: each unit moves the price of
## the next), else the price of one times the count.
func _total_cp(op: StringName, gid: String, qty: int, unit_cp: int) -> int:
	var sum: Variant = _market_state.get("total_of")
	return int((sum as Callable).call(op, gid, qty)) if sum is Callable and gid in GOOD_LABELS else unit_cp * qty


## What the stall pays for one `gid`: the host's own sell price when the goods row carries one, else 75% of the
## slate price (rounded down).
func _sell_price_for_good(gid: String) -> int:
	var g := _find_good_row(gid)
	if int(g.get("sell_cp", 0)) > 0:
		return int(g["sell_cp"])
	@warning_ignore("integer_division")
	return maxi(1, (_buy_price_for_good(gid) * SELL_RATIO_BP) / 10000)


func _apply_local_buy(gid: String, qty: int, total_cp: int) -> void:
	var st: Dictionary = _ledger.slot_state(player_slot)
	st["coin"] = maxi(0, int(st.get("coin", 0)) - total_cp)
	_market_state["merchant_coin"] = int(_market_state.get("merchant_coin", 0)) + total_cp
	if _market_state.get("goods") is Array:
		for rg_v in (_market_state["goods"] as Array):
			if rg_v is Dictionary and String((rg_v as Dictionary).get("id", "")) == gid:
				(rg_v as Dictionary)["stock"] = maxi(0, int((rg_v as Dictionary).get("stock", 0)) - qty)
				break
	var comms: Dictionary = st["commodities"]
	var skey: String = "%s|fresh|common" % gid
	if comms.has(skey):
		(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary).get("count", 0)) + qty
	else:
		comms[skey] = {
			"id": gid,
			"count": qty,
			"freshness_state": "fresh",
			"quality_band": "common",
			"unit_kg": 0.5,
		}


func _apply_local_sell(entry: Dictionary, qty: int, total_cp: int) -> void:
	var st: Dictionary = _ledger.slot_state(player_slot)
	st["coin"] = int(st.get("coin", 0)) + total_cp
	_market_state["merchant_coin"] = maxi(0, int(_market_state.get("merchant_coin", 0)) - total_cp)
	if String(entry.get("kind", "")) == "item":
		var iid: int = int(entry.get("item_id", 0))
		var items: Dictionary = st["items"]
		items.erase(iid)
		var eq: Dictionary = st.get("equipment", {})
		for ek in eq.keys():
			if int(eq[ek]) == iid:
				eq[ek] = 0
		var conts: Dictionary = st.get("containers", {})
		for ck in conts.keys():
			var cids: Array = (conts[ck] as Dictionary).get("item_ids", [])
			cids.erase(iid)
	else:
		var skey: String = String(entry.get("stack_key", ""))
		var comms: Dictionary = st["commodities"]
		if comms.has(skey):
			var rem: int = int((comms[skey] as Dictionary).get("count", 0)) - qty
			if rem <= 0:
				comms.erase(skey)
			else:
				(comms[skey] as Dictionary)["count"] = rem
		var cid: String = String(entry.get("commodity_id", ""))
		if _market_state.get("goods") is Array:
			for rg_v in (_market_state["goods"] as Array):
				if rg_v is Dictionary and String((rg_v as Dictionary).get("id", "")) == cid:
					(rg_v as Dictionary)["stock"] = int((rg_v as Dictionary).get("stock", 0)) + qty
					break


func _next_bus_seq() -> int:
	if _seq_provider.is_valid():
		return int(_seq_provider.call(player_slot))
	if _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		var row: Dictionary = _command_bus.slots.row(player_slot)
		return int(row.get("last_client_seq", 0)) + 1
	_local_seq += 1
	return _local_seq


func _make_trade_command(op: StringName, args: Dictionary) -> GameCommand:
	var aid: int = actor_id
	if aid == 0 and _command_bus != null and _command_bus.slots != null:
		aid = _command_bus.slots.person_of(player_slot)
	return GameCommand.make(aid, op, args, player_slot, _next_bus_seq())


func _submit_bus_command(cmd: GameCommand) -> String:
	var arg_err: String = CommandOps.check_args(cmd.op, cmd.args)
	if arg_err != "":
		return arg_err
	if _command_bus == null:
		return ""
	return _command_bus.submit(cmd)


# ------------------------------------------------------------------------------
# UI construction & rendering
# ------------------------------------------------------------------------------

func _effective_viewport_h() -> int:
	if viewport_h_override > 0:
		return viewport_h_override
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.y > 0.0:
			return int(round(sz.y))
	return 900


## The Theme this page is drawn with (the hub window's material, or the culture skin when it stands alone).
func page_theme() -> Theme:
	return _page_theme if _page_theme != null else active_theme


func page_title() -> String:
	return String(_market_state.get("market_name", tr_key("screen.market.title")))


func page_subtitle() -> String:
	return ScreenWords.w("screen.market.your_purse_the_stall_holds", {"get_player_coin": int(get_player_coin()), "get_merchant_coin": int(get_merchant_coin()), "money": Page.money()})


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	# The hub window is the frame and the title bar; this container only lays the page out.
	_frame = MarginContainer.new()
	_frame.name = "MarketFrame"
	_frame.anchor_right = 1.0
	_frame.anchor_bottom = 1.0
	Page.bare_frame(_frame)
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.rotation = 0.0
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "MarketColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 8)
	_frame.add_child(root_v)

	# Kept for callers that read them; the window shows the market's name and the purses.
	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "MarketEyebrow"
	_eyebrow_lbl.visible = false
	root_v.add_child(_eyebrow_lbl)
	_purse_lbl = Label.new()
	_purse_lbl.name = "MarketPurseLabel"
	_purse_lbl.visible = false
	root_v.add_child(_purse_lbl)
	_title_lbl = Label.new()
	_title_lbl.name = "MarketTitle"
	_title_lbl.text = tr_key("screen.market.title")
	_title_lbl.visible = false
	root_v.add_child(_title_lbl)

	# Toolbar: buy or sell, then the market's charter and the day's word.
	var mode_row := Page.WordRow.new()
	mode_row.name = "TradeModeRow"
	mode_row.separation = 6
	root_v.add_child(mode_row)

	_btn_mode_buy = Button.new()
	_btn_mode_buy.name = "BuyModeButton"
	_btn_mode_buy.text = tr_key("screen.market.tab_buy")
	_btn_mode_buy.custom_minimum_size = Vector2(120, 0)
	_btn_mode_buy.pressed.connect(set_mode.bind(MODE_BUY))
	mode_row.add_child(_btn_mode_buy)

	_btn_mode_sell = Button.new()
	_btn_mode_sell.name = "SellModeButton"
	_btn_mode_sell.text = tr_key("screen.market.btn_sell")
	_btn_mode_sell.custom_minimum_size = Vector2(120, 0)
	_btn_mode_sell.pressed.connect(set_mode.bind(MODE_SELL))
	mode_row.add_child(_btn_mode_sell)

	_sub_lbl = Label.new()
	_sub_lbl.name = "MarketSubtitle"
	_sub_lbl.theme_type_variation = "SubtitleLabel"
	_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # the whole charter line, on two lines when it must
	mode_row.add_child(_sub_lbl)

	_error_panel = PanelContainer.new()
	_error_panel.name = "ErrorBanner"
	_error_panel.theme_type_variation = "InnerRecessPanel"
	_error_panel.visible = false
	root_v.add_child(_error_panel)

	_error_lbl = Label.new()
	_error_lbl.name = "ErrorText"
	_error_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_lbl.custom_minimum_size = Vector2(120, 0)
	_error_panel.add_child(_error_lbl)

	# Main split: the chalked price slate on the left, the merchant's ledger on the right.
	var split := HBoxContainer.new()
	split.name = "MarketSplit"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	root_v.add_child(split)

	_slate_panel = PanelContainer.new()
	_slate_panel.name = "ChalkPriceSlate"
	_slate_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slate_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slate_panel.size_flags_stretch_ratio = 1.30
	_slate_panel.clip_contents = true
	split.add_child(_slate_panel)

	var slate_scroll := ScrollContainer.new()
	slate_scroll.name = "SlateScroll"
	slate_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slate_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slate_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_slate_panel.add_child(slate_scroll)

	_slate_list = VBoxContainer.new()
	_slate_list.name = "PriceBoardRows"
	_slate_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slate_list.add_theme_constant_override("separation", 2)
	slate_scroll.add_child(_slate_list)

	_office_panel = PanelContainer.new()
	_office_panel.name = "MerchantOfficePanel"
	_office_panel.theme_type_variation = "LeafPanel"
	_office_panel.clip_contents = true
	_office_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_office_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_office_panel.size_flags_stretch_ratio = 0.86
	split.add_child(_office_panel)

	var office_scroll := ScrollContainer.new()
	office_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	office_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	office_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_office_panel.add_child(office_scroll)

	_office_box = VBoxContainer.new()
	_office_box.name = "MerchantOfficeBody"
	_office_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_office_box.add_theme_constant_override("separation", 5)
	office_scroll.add_child(_office_box)


## The price board is a dark slate whatever the page wears: chalk colours are tuned to it.
func _style_chalk_slate() -> void:
	if _slate_panel == null:
		return
	_slate_panel.add_theme_stylebox_override("panel", Page.Art.slice("forge_iron/recess"))


func _sync_error_banner() -> void:
	if not _ui_built:
		return
	_error_panel.visible = _error_message != ""
	_error_lbl.text = _error_message


func _compact_btn(btn: Button, px_h: int = 10, px_v: int = 4) -> void:
	Page.compact(btn, page_theme(), px_h, px_v)


func _clear_box(box: Node) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()


func _render_all() -> void:
	if not _ui_built:
		return
	_sync_error_banner()

	_eyebrow_lbl.text = String(active_spec.get("display_name", active_skin_id))
	_purse_lbl.text = ScreenWords.w("screen.market.your_purse_the_stall_holds", {"get_player_coin": int(get_player_coin()), "get_merchant_coin": int(get_merchant_coin()), "money": Page.money()})

	var m_name: String = String(_market_state.get("market_name", tr_key("screen.market.title")))
	_title_lbl.text = m_name
	var licence: String = String(_market_state.get("licence", ScreenWords.w("screen.market.open_market")))
	var quote: String = String(_market_state.get("quote", ""))
	_sub_lbl.text = "%s%s" % [licence, VoiceWords.say(" · “%s”" % quote) if quote != "" else ""]

	Page.toolbar_button(_btn_mode_buy, page_theme(), text_scale, _mode == MODE_BUY)
	Page.toolbar_button(_btn_mode_sell, page_theme(), text_scale, _mode == MODE_SELL)

	_render_slate()
	_render_office()


func _render_slate() -> void:
	_clear_box(_slate_list)
	var chalk_ink := Color.html("#ede6d4")        # > 13:1 contrast on #1c2124 slate
	var chalk_muted := Color.html("#c4baa6")      # > 8.5:1 contrast on #1c2124 slate
	var chalk_dear := Color.html("#f0a486")       # > 7.8:1 contrast on #1c2124 slate
	var chalk_cheap := Color.html("#a4d8b4")      # > 9.6:1 contrast on #1c2124 slate
	var chalk_scarce := Color.html("#f6d076")     # > 11.1:1 contrast on #1c2124 slate

	var shdr := Label.new()
	shdr.theme_type_variation = "SectionLabel"
	shdr.text = tr_key("screen.market.sec_board") + (ScreenWords.w("screen.market.market_day") if bool(_market_state.get("is_market_day", false)) else "")
	shdr.add_theme_color_override("font_color", chalk_scarce)
	_slate_list.add_child(shdr)

	if bool(_market_state.get("closed", false)):
		var cl := Label.new()
		cl.text = "⊘ " + tr_key("screen.market.closed")
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cl.custom_minimum_size = Vector2(80, 0)
		cl.add_theme_color_override("font_color", chalk_dear)
		_slate_list.add_child(cl)
		return

	if _goods_rows.is_empty():
		var el := Label.new()
		el.text = tr_key("empty.market_board")
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		el.custom_minimum_size = Vector2(80, 0)
		el.add_theme_color_override("font_color", chalk_muted)
		_slate_list.add_child(Page.empty_state(el))
		return

	for g: Dictionary in _goods_rows:
		var gid: String = String(g["id"])
		var is_sel: bool = (gid == _selected_good_id)
		var band: String = String(g["band"])
		var b_col: Color = chalk_ink
		if band == "scarce":
			b_col = chalk_scarce
		elif band == "dear":
			b_col = chalk_dear
		elif band == "cheap":
			b_col = chalk_cheap

		var row_btn := Button.new()
		row_btn.name = "GoodRow_%s" % gid
		row_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cause_s: String = String(g.get("cause", "")).strip_edges()
		var cause_tag: String = (" — " + cause_s) if cause_s != "" else ""
		var stock_s: String = "OUT" if int(g["stock"]) <= 0 else (ScreenWords.w("screen.market.in_stock", {"stock": int(g["stock"])}))
		var trend_s: String = String(g.get("trend_text", ""))
		row_btn.text = VoiceWords.say("%s  ·  %d cp%s  ·  %s  ·  %s%s" % [
			String(g["label"]),
			int(g["price_cp"]),
			("  " + trend_s) if trend_s != "" else "",
			String(g["band_label"]),
			stock_s,
			cause_tag,
		])
		var rsb: StyleBox = _slate_row_style(is_sel)
		for st: String in ["normal", "hover", "focus", "pressed"]:
			row_btn.add_theme_stylebox_override(st, rsb if st == "normal" else _slate_row_style(true))
		row_btn.add_theme_color_override("font_color", b_col)
		row_btn.add_theme_color_override("font_hover_color", chalk_ink)
		row_btn.add_theme_color_override("font_focus_color", chalk_ink)
		row_btn.add_theme_color_override("font_pressed_color", chalk_ink)
		row_btn.custom_minimum_size = Vector2(120, 0)
		var bf: Font = page_theme().get_font("font", "Label") if page_theme() != null else null
		if bf != null:
			row_btn.add_theme_font_override("font", bf)
		row_btn.add_theme_font_size_override("font_size", Page.body_px(text_scale))
		row_btn.pressed.connect(select_good.bind(gid))
		_slate_list.add_child(row_btn)


## A slate row draws no box; the chosen row carries the kit's glow line.
func _slate_row_style(selected: bool) -> StyleBox:
	if selected:
		return Page.Art.slice("menu_gilt/line_glow", {content = Vector4(12, 6, 12, 6)})
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _render_office() -> void:
	_clear_box(_office_box)
	# On the iron page the merchant's dealings lie on a vellum leaf, in the leaf's own ink.
	_office_panel.theme = Page.tag_theme(page_material, page_culture_skin or active_skin_id == "dark", active_theme, text_scale)
	var ohdr := Label.new()
	ohdr.theme_type_variation = "SectionLabel"
	var trader_nm: String = String(_market_state.get("merchant_name", ScreenWords.w("screen.market.factor")))
	var fence_tag: String = ScreenWords.w("screen.market.who_asks_no_questions") if bool(_market_state.get("is_fence", false)) else ""
	ohdr.text = "%s · %s%s" % [tr_key("screen.market.sec_office"), trader_nm, fence_tag]
	_office_box.add_child(ohdr)

	if bool(_market_state.get("closed", false)):
		var cl := Label.new()
		cl.theme_type_variation = "SubtitleLabel"
		cl.text = tr_key("screen.market.closed")
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cl.custom_minimum_size = Vector2(80, 0)
		_office_box.add_child(cl)
		return

	if _mode == MODE_BUY:
		var g: Dictionary = get_selected_good()
		if g.is_empty():
			var el := Label.new()
			el.theme_type_variation = "SubtitleLabel"
			el.text = tr_key("empty.market_board")
			el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			el.custom_minimum_size = Vector2(80, 0)
			_office_box.add_child(Page.empty_state(el))
			return
		var glbl := Label.new()
		glbl.theme_type_variation = "HeadingLabel"
		glbl.text = String(g["label"])
		_office_box.add_child(glbl)

		var ginfo := Label.new()
		ginfo.text = ScreenWords.w("screen.market.today_a_fair_price_is_in_the", {"price_cp": int(g["price_cp"]), "base_cp": int(g["base_cp"]), "band_label": String(g["band_label"]), "stock": int(g["stock"]), "money": Page.money()})
		if String(g.get("trend_text", "")) != "":
			ginfo.text += "\n" + String(g["trend_text"])
		ginfo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ginfo.custom_minimum_size = Vector2(80, 0)
		_office_box.add_child(ginfo)

		var cause_s: String = String(g.get("cause", "")).strip_edges()
		if cause_s != "":
			var clbl := Label.new()
			clbl.theme_type_variation = "SubtitleLabel"
			clbl.text = ScreenWords.w("screen.market.word_is") + cause_s
			clbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			clbl.custom_minimum_size = Vector2(80, 0)
			_office_box.add_child(clbl)

		var step_row := HBoxContainer.new()
		step_row.add_theme_constant_override("separation", 6)
		_office_box.add_child(step_row)

		var b_dec := Button.new()
		b_dec.text = "-"
		b_dec.pressed.connect(func() -> void: adjust_qty(-1))
		b_dec.custom_minimum_size = Vector2(44, 0)
		step_row.add_child(b_dec)

		var q_lbl := Label.new()
		q_lbl.text = ScreenWords.w("screen.market.for", {"qty": _qty, "price_cp": _total_cp(MODE_BUY, _selected_good_id, _qty, int(g["price_cp"])), "money": Page.money()})
		q_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		step_row.add_child(q_lbl)

		var b_inc := Button.new()
		b_inc.text = "+"
		b_inc.pressed.connect(func() -> void: adjust_qty(1))
		b_inc.custom_minimum_size = Vector2(44, 0)
		step_row.add_child(b_inc)
		b_dec.focus_neighbor_right = b_dec.get_path_to(b_inc)      # across the words between them, at any text size
		b_inc.focus_neighbor_left = b_inc.get_path_to(b_dec)

		var buy_btn := Button.new()
		buy_btn.name = "ConfirmBuyButton"
		buy_btn.theme_type_variation = "PrimaryButton"
		buy_btn.text = VoiceWords.say("%s (%d cp)" % [tr_key("screen.market.btn_buy"), _total_cp(MODE_BUY, _selected_good_id, _qty, int(g["price_cp"]))])
		buy_btn.disabled = int(g["stock"]) <= 0
		buy_btn.pressed.connect(func() -> void: buy_good())
		_office_box.add_child(buy_btn)
	else:
		if _sell_entries.is_empty():
			var el := Label.new()
			el.theme_type_variation = "SubtitleLabel"
			el.text = tr_key("empty.market_sell")
			el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			el.custom_minimum_size = Vector2(80, 0)
			_office_box.add_child(Page.empty_state(el))
			return
		for e: Dictionary in _sell_entries:
			var ekey: String = String(e["key"])
			var is_sel: bool = (ekey == _selected_sell_key)
			var stolen_s: String = " (stolen)" if bool(e.get("stolen", false)) else ""
			var cnt_s: String = (" ×%d" % int(e["count"])) if int(e["count"]) > 1 else ""
			var sb := Button.new()
			Page.list_row(sb, page_theme(), text_scale, is_sel)
			sb.text = VoiceWords.say("%s%s · %d cp%s" % [String(e["label"]), cnt_s, int(e["sell_price_cp"]), stolen_s])
			sb.pressed.connect(select_sell_entry.bind(ekey))
			_office_box.add_child(sb)

		var sell_btn := Button.new()
		sell_btn.name = "ConfirmSellButton"
		sell_btn.theme_type_variation = "PrimaryButton"
		sell_btn.text = tr_key("screen.market.btn_sell")
		sell_btn.pressed.connect(func() -> void: sell_entry())
		_office_box.add_child(sell_btn)
