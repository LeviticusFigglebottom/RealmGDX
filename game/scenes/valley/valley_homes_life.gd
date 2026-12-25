class_name ValleyHomesLife
extends RefCounted
## B2 property (cloud X): the walked-town side of ValleyHomes, a ValleyLife provider ("property").
##   - The door of each house in data/progression/valley_homes.json is on the interact key: "For sale" with its price
##     to anyone while it is the town's; "Your home" to its owner; "locked" to everyone else; a repossession notice to
##     an owner in arrears too long. A companion's own house says who lives there; one left to you by a will opens the
##     will's card, which takes it for the town's tenth (ValleyHomes.claim).
##   - The sale card (price, standing asked, upkeep, your purse) buys through ValleyHomes.buy (PropertyDeeds); a
##     refusal is said with its reason.
##   - The home card: sleep until first light (free, sets the hearth home, moves the living clock like the tavern's
##     bed), the chest (money and market goods in and out, PropertyDeeds' stash), furnish (a bought set placed as
##     props by the door, at most furnish.max_sets), let the spare room, pay the upkeep owed.
##   - on_valley_tick runs the weekly reckoning on the Chronicle's day and toasts its lines, and keeps the placed
##     furnishings in step with the state (rebuilt after a load or a world rebuild).
## Per player slot: everything reads lv.local_slot. No RNG.

const CARD_NODE := "ValleyHomesCard"
const DECOR_NODE := "ValleyHomesDecor"
const DOOR_REACH_M := 2.4
const NEAR_M := 8.0

var last_text := ""                     # the last thing said (toast), for tests and tools
var last_result: Dictionary = {}
var _lv: Node = null
var _card: InteractionCardPresenter = null
var _card_bid := 0
const CHEST_ROWS := 7                    # goods and item rows on one page of the chest's card
var _chest_page := 0
var _card_kind := ""                    # sale | will | home | chest | seized
var _decor_sig := ""
var _tick_acc := 0.0


func _homes(lv: Node) -> ValleyHomes:
	var _qt := ValleyLife.QB()
	var _qr: ValleyHomes = _homes_q62(lv)
	ValleyLife.QE("valley_homes_life._homes", _qt)
	return _qr


func _homes_q62(lv: Node) -> ValleyHomes:
	var s: Variant = lv.get(&"session") if lv != null else null
	if s == null:
		return null
	var h := ValleyHomes.of(s as Object)
	if h != null:
		h.ensure_houses(lv.get(&"world") as Object)
	return h


func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q62(lv)
	ValleyLife.QE("valley_homes_life._slot", _qt)
	return _qr


func _slot_q62(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


func _say(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q62(lv, text)
	ValleyLife.QE("valley_homes_life._say", _qt)


func _say_q62(lv: Node, text: String) -> void:
	if text == "":
		return
	last_text = text
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q62(lv, pos, _fwd)
	ValleyLife.QE("valley_homes_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q62(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	var h := _homes(lv)
	if h == null or AwayTown.is_away(lv):   # cloud Y: his house and the houses for sale are the home town's
		return out
	for site: String in h.site_ids():
		var hs := h.house(site)
		var at: Vector3 = door_point(hs)
		if Vector2(pos.x - at.x, pos.z - at.z).length() > NEAR_M:
			continue
		out.append({"id": "home:" + site, "site": site, "bid": int(hs["bid"]), "pos": Vector3(at.x, pos.y, at.z),
			"reach": DOOR_REACH_M, "fixed": true})
	return out


## The spot just outside the house's door where the interact key reaches it.
static func door_point(hs: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = door_point_q62(hs)
	ValleyLife.QE("valley_homes_life.door_point", _qt)
	return _qr


static func door_point_q62(hs: Dictionary) -> Vector3:
	return (hs["door"] as Vector3) + (hs["out"] as Vector3) * 0.6


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q62(lv, t)
	ValleyLife.QE("valley_homes_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q62(lv: Node, t: Dictionary) -> String:
	var h := _homes(lv)
	if h == null:
		return ""
	var bid := int(t.get("bid", 0))
	var hs := h.house_by_bid(bid)
	var label := String(hs.get("label", ""))
	var slot := _slot(lv)
	match h.standing_at_door(slot, bid):
		"sale":
			return ValleyHomes.word("prompt_sale", {"label": label, "price": int(h.deed(bid).get("deed_value", 0))})
		"held":
			return ValleyHomes.word("prompt_held", {"label": label, "holder": h.holder_name(bid)})
		"will":
			return ValleyHomes.word("prompt_will", {"label": label, "holder": h.holder_name(bid)})
		"owned", "will_other", "shut":
			return ValleyHomes.word("prompt_locked", {"label": label})
	if h.is_seized(slot, bid):
		return ValleyHomes.word("prompt_seized", {"label": label})
	return ValleyHomes.word("prompt_home", {"label": label})


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q62(lv, t)
	ValleyLife.QE("valley_homes_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q62(lv: Node, t: Dictionary) -> bool:
	var h := _homes(lv)
	if h == null:
		return false
	_lv = lv
	var bid := int(t.get("bid", 0))
	if h.house_by_bid(bid).is_empty():
		return false
	var slot := _slot(lv)
	var door := h.standing_at_door(slot, bid)
	match door:
		"sale":
			open_sale(lv, bid)
		"will":
			open_will(lv, bid)
		"mine":
			if h.is_seized(slot, bid):
				open_seized(lv, bid)
			else:
				open_home(lv, bid)
		_:
			last_result = {"ok": false, "error": "locked"}
			_say(lv, ValleyHomes.word(door if door in ["held", "will_other"] else "locked", {"holder": h.holder_name(bid)}))
			WorldSound.tell(lv, "door:locked", Vector3.INF)   # cloud AU
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q62(lv, dt)
	ValleyLife.QE("valley_homes_life.on_valley_tick", _qt)


func on_valley_tick_q62(lv: Node, dt: float) -> void:
	_tick_acc += dt
	if _tick_acc < 0.25:
		return
	_tick_acc = 0.0
	var h := _homes(lv)
	if h == null:
		return
	var slot := _slot(lv)
	h.reckon(slot, h.today())
	for line: Variant in h.take_news(slot):
		_say(lv, String(line))
	sync_decor(lv)


# ------------------------------------------------------------------ cards

func _ensure_card(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_ensure_card_q62(lv)
	ValleyLife.QE("valley_homes_life._ensure_card", _qt)


func _ensure_card_q62(lv: Node) -> void:
	var orch: Variant = lv.get(&"hud_orchestrator")
	if _card == null or not is_instance_valid(_card):
		_card = lv.get_node_or_null(CARD_NODE) as InteractionCardPresenter
		if _card == null:
			_card = InteractionCardPresenter.new()
			_card.name = CARD_NODE
			lv.add_child(_card)
		if not _card.choice_selected.is_connected(_on_choice):
			_card.choice_selected.connect(_on_choice)
	_card.bind(orch as Object if orch != null and is_instance_valid(orch) else null, _slot(lv))


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q62()
	ValleyLife.QE("valley_homes_life.close_card", _qt)


func close_card_q62() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_card_kind = ""


func _money(n: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _money_q62(n)
	ValleyLife.QE("valley_homes_life._money", _qt)
	return _qr


func _money_q62(n: int) -> String:
	return VoiceWords.money(n)


func open_sale(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_sale_q62(lv, bid)
	ValleyLife.QE("valley_homes_life.open_sale", _qt)
	return _qr


func open_sale_q62(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var d := h.deed(bid)
	var label := String(h.house_by_bid(bid).get("label", ""))
	var price := int(d.get("deed_value", 0))
	var facts: Array = [
		{"k": ValleyHomes.word("fact_price"), "v": _money(price)},
		{"k": ValleyHomes.word("fact_upkeep"), "v": _money(h.upkeep_of(bid))},
		{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(slot)))},
	]
	var need := h.min_standing_of(bid)
	if need > 0:
		# The town's standing, not the realm's the hall's book keeps: named as such (ValleyRankVerbs.standing_words).
		facts.append({"k": ValleyHomes.word("fact_standing", {"place": String(lv.get(&"session").call(&"settlement_name"))}),
			"v": ValleyHomes.word("fact_standing_v", {"need": need, "have": h.standing_of(slot)})})
	var no := h.buy_refusal(slot, bid)      # a sale the town would refuse is a shut button with the town's reason on it
	_card_kind = "sale"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("sale_title", {"label": label}), "subtitle": String(lv.get(&"session").call(&"settlement_name")),
		"body": ValleyHomes.word("sale_body"), "facts": facts, "show_hints": true, "realm_material": "manuscript",
		"choices": [
			{"id": "home_buy", "text": ValleyHomes.word("buy"), "enabled": no == "",
				"hint": no if no != "" else ValleyHomes.word("buy_hint", {"price": price, "upkeep": h.upkeep_of(bid)})},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""},
		]})


## The will on the door of a house left to the slot: what it costs to take, and what it costs to keep.
func open_will(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_will_q62(lv, bid)
	ValleyLife.QE("valley_homes_life.open_will", _qt)
	return _qr


func open_will_q62(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var tax := h.inheritance_tax_of(bid)
	_card_kind = "will"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("will_title", {"label": String(h.house_by_bid(bid).get("label", ""))}),
		"subtitle": String(lv.get(&"session").call(&"settlement_name")),
		"body": ValleyHomes.word("will_body", {"holder": h.holder_name(bid)}), "facts": [
			{"k": ValleyHomes.word("fact_tenth"), "v": _money(tax)},
			{"k": ValleyHomes.word("fact_upkeep"), "v": _money(h.upkeep_of(bid))},
			{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(_slot(lv))))},
		], "show_hints": true, "realm_material": "manuscript", "choices": [
			{"id": "home_claim", "text": ValleyHomes.word("claim"), "enabled": true,
				"hint": ValleyHomes.word("claim_hint", {"tax": tax, "upkeep": h.upkeep_of(bid)})},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""},
		]})


func open_home(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_home_q62(lv, bid)
	ValleyLife.QE("valley_homes_life.open_home", _qt)
	return _qr


func open_home_q62(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var hs := h.home_state(slot, bid)
	var label := String(h.house_by_bid(bid).get("label", ""))
	var sets := int(hs["sets"])
	var max_sets := ValleyHomes.max_sets_for(LoreSk.book(h.session), slot)   # cloud SK: stewardship's sets
	var owed := int(h.deed(bid).get("tax_arrears_cp", 0))
	var lodger := String(hs["lodger"])
	var facts: Array = [
		{"k": ValleyHomes.word("fact_upkeep"), "v": _money(h.upkeep_of(bid))},
		{"k": ValleyHomes.word("fact_comfort"), "v": "%d / %d" % [sets, max_sets]},
		{"k": ValleyHomes.word("fact_stash"), "v": _stash_line(h.stash_of(slot, bid))},
	]
	if lodger != "":
		facts.append({"k": ValleyHomes.word("fact_lodger"), "v": "%s, %s" % [lodger, _money(h.rent_of(slot, bid))]})
	if owed > 0:
		facts.append({"k": ValleyHomes.word("fact_arrears"), "v": _money(owed)})
	var fprice := ValleyHomes.furnish_price_for(LoreSk.book(h.session), slot)   # cloud SK: stewardship's price
	var choices: Array = [
		{"id": "home_rest", "text": ValleyHomes.word("rest"), "enabled": true, "hint": ValleyHomes.word("rest_hint")},
		{"id": "home_chest", "text": ValleyHomes.word("chest"), "enabled": true, "hint": ValleyHomes.word("chest_hint")},
		{"id": "home_furnish", "text": ValleyHomes.word("furnish", {"price": fprice}) if sets < max_sets else ValleyHomes.word("furnish_full"),
			"enabled": sets < max_sets, "hint": ValleyHomes.word("furnish_hint")},
	]
	if lodger == "":
		choices.append({"id": "home_let", "text": ValleyHomes.word("let", {"rent": h.rent_of(slot, bid)}), "enabled": true,
			"hint": ValleyHomes.word("let_hint") if sets >= ValleyHomes.num("lodger.min_sets", 1) else ValleyHomes.word("let_needs_furnish")})
	else:
		if h.may_ask_ahead(slot, bid):      # cloud SK act: stewardship.act_ahead
			choices.append({"id": "home_ahead", "text": SkActs.words(h.session, "act.stewardship.ahead", {"n": h.rent_ahead_of(slot, bid, ValleyHomes.AHEAD_WEEKS)}),
				"enabled": true, "hint": SkActs.words(h.session, "act.stewardship.ahead.hint", {"weeks": ValleyHomes.AHEAD_WEEKS})})
		choices.append({"id": "home_evict", "text": ValleyHomes.word("evict", {"lodger": lodger}), "enabled": true, "hint": ""})
	if owed > 0:
		choices.append({"id": "home_pay", "text": ValleyHomes.word("pay_arrears", {"owed": owed}), "enabled": true, "hint": ""})
	choices.append({"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""})
	_card_kind = "home"
	_card_bid = bid
	_ensure_card(lv)
	var body := ValleyHomes.word("home_body_lodger", {"lodger": lodger}) if lodger != "" else ValleyHomes.word("home_body")
	var greet := ValleyWeave.town_door_greeting(lv, slot, String(h.house_by_bid(bid).get("site", "")))   # the family who live here
	if greet != "":
		body = greet + " " + body
	return _card.present({"title": ValleyHomes.word("home_title", {"label": label}), "subtitle": String(lv.get(&"session").call(&"settlement_name")),
		"body": body, "facts": facts, "choices": choices, "show_hints": true, "realm_material": "manuscript"})


func open_seized(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_seized_q62(lv, bid)
	ValleyLife.QE("valley_homes_life.open_seized", _qt)
	return _qr


func open_seized_q62(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var label := String(h.house_by_bid(bid).get("label", ""))
	var owed := int(h.deed(bid).get("tax_arrears_cp", 0))
	_card_kind = "seized"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("seized_title", {"label": label}), "subtitle": String(lv.get(&"session").call(&"settlement_name")),
		"body": ValleyHomes.word("seized_body", {"owed": owed}),
		"facts": [{"k": ValleyHomes.word("fact_arrears"), "v": _money(owed)}, {"k": ValleyHomes.word("fact_stash"), "v": _stash_line(h.stash_of(slot, bid))}],
		"choices": [
			{"id": "home_pay", "text": ValleyHomes.word("pay_arrears", {"owed": owed}), "enabled": true, "hint": ""},
			{"id": "home_chest", "text": ValleyHomes.word("chest"), "enabled": true, "hint": ValleyHomes.word("chest_hint")},
			{"id": "home_leave", "text": ValleyHomes.word("leave"), "enabled": true, "hint": ""},
		], "show_hints": true, "realm_material": "manuscript"})


func open_chest(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_chest_q62(lv, bid)
	ValleyLife.QE("valley_homes_life.open_chest", _qt)
	return _qr


func open_chest_q62(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	var label := String(h.house_by_bid(bid).get("label", ""))
	var stash := h.stash_of(slot, bid)
	var step := ValleyHomes.num("stash_step", 10)
	var held := int(stash.get(ValleyHomes.MONEY_KEY, 0))
	var choices: Array = [
		{"id": "chest_put_money", "text": ValleyHomes.word("put_money", {"n": step}), "enabled": h.purse_of(slot) >= step, "hint": ""},
		{"id": "chest_take_money", "text": ValleyHomes.word("take_money", {"n": mini(step, held) if held > 0 else step}), "enabled": held > 0, "hint": ""},
	]
	# Everything the slot owns goes in and out by the same rows (cloud W ledger): market goods, herbs, barter goods,
	# stolen wares (their mark goes with them) and single items; a page at a time.
	var rows := chest_rows(lv, bid)
	var pages := maxi(1, int(ceil(float(rows.size()) / float(CHEST_ROWS))))
	_chest_page = posmod(_chest_page, pages)
	choices.append_array(rows.slice(_chest_page * CHEST_ROWS, (_chest_page + 1) * CHEST_ROWS))
	if pages > 1:
		choices.append({"id": "chest_more", "text": ValleyHomes.word("chest_more", {"page": _chest_page + 1, "pages": pages}), "enabled": true, "hint": ""})
	choices.append({"id": "chest_back", "text": ValleyHomes.word("back"), "enabled": true, "hint": ""})
	_card_kind = "chest"
	_card_bid = bid
	_ensure_card(lv)
	return _card.present({"title": ValleyHomes.word("chest_title", {"label": label}), "subtitle": String(lv.get(&"session").call(&"settlement_name")),
		"body": ValleyHomes.word("chest_body"), "facts": [{"k": ValleyHomes.word("fact_stash"), "v": _stash_line(stash)},
			{"k": ValleyHomes.word("fact_purse"), "v": _money(maxi(0, h.purse_of(slot)))}],
		"choices": choices, "show_hints": true, "realm_material": "manuscript"})


## The chest card's rows for goods and items: what lies in the chest and what is carried, one row each way.
func chest_rows(lv: Node, bid: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = chest_rows_q62(lv, bid)
	ValleyLife.QE("valley_homes_life.chest_rows", _qt)
	return _qr


func chest_rows_q62(lv: Node, bid: int) -> Array:
	var out: Array = []
	var h := _homes(lv)
	var slot := _slot(lv)
	var stash := h.stash_of(slot, bid)
	var surf: ValleySurfaces = lv.get(&"session").get(&"surfaces") as ValleySurfaces
	var carried := {}
	var ids: Array[String] = []
	for g: StringName in ValleyPurse.GOODS:
		ids.append(String(g))
		carried[String(g)] = surf.goods_of(slot, g) if surf != null else 0
	var book := h.deeds_book()
	var led: ItemLedger = book.item_ledger if book != null else null
	var others := {}
	if led != null and led.is_slot_active(slot):
		for r: Dictionary in led.goods_rows(slot):
			if not String(r["id"]) in ids:
				carried[String(r["id"])] = int(carried.get(String(r["id"]), 0)) + int(r["count"])
				others[String(r["id"])] = true
	for k: Variant in stash:
		var gid := String(k).trim_prefix(ValleyHomes.GOOD_PREFIX)
		if String(k) != ValleyHomes.MONEY_KEY and not gid in ids:
			others[gid] = true
	var more: Array = others.keys()
	more.sort()
	for m: Variant in more:
		ids.append(String(m))
	for g2: String in ids:
		if int(carried.get(g2, 0)) > 0:
			out.append({"id": "chest_put:" + g2, "text": ValleyHomes.word("put_good", {"good": good_word(g2)}), "enabled": true, "hint": ""})
		if int(stash.get(ValleyHomes.GOOD_PREFIX + g2, 0)) > 0:
			out.append({"id": "chest_take:" + g2, "text": ValleyHomes.word("take_good", {"good": good_word(g2)}), "enabled": true, "hint": ""})
	if led == null or not led.is_slot_active(slot):
		return out
	for it: ItemModel in book.stash_items(bid):
		out.append({"id": "chest_take_item:%d" % it.item_id, "text": ValleyHomes.word("take_item", {"item": it.display_name}), "enabled": true, "hint": ""})
	var worn: Array = (led.slot_state(slot).get("equipment", {}) as Dictionary).values()
	for it2: ItemModel in led.list_items(slot):
		if not led.is_away(slot, it2.item_id) and not it2.item_id in worn:
			out.append({"id": "chest_put_item:%d" % it2.item_id, "text": ValleyHomes.word("put_item", {"item": it2.display_name}), "enabled": true, "hint": ""})
	return out


## A good's word on the chest's rows ("meat fish" stays as the card had it; the rest by their own names).
static func good_word(id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = good_word_q62(id)
	ValleyLife.QE("valley_homes_life.good_word", _qt)
	return _qr


static func good_word_q62(id: String) -> String:
	return id.trim_prefix("flora_").replace("_", " ")


func _stash_line(stash: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _stash_line_q62(stash)
	ValleyLife.QE("valley_homes_life._stash_line", _qt)
	return _qr


func _stash_line_q62(stash: Dictionary) -> String:
	if stash.is_empty():
		return "-"
	var parts: Array = []
	var ks: Array = stash.keys()
	ks.sort()
	for k: Variant in ks:
		var key := String(k)
		if key == ValleyHomes.MONEY_KEY:
			parts.append(_money(int(stash[k])))
		else:
			parts.append("%d %s" % [int(stash[k]), key.trim_prefix(ValleyHomes.GOOD_PREFIX).replace("_", " ")])
	return ", ".join(parts)


func _on_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q62(id)
	ValleyLife.QE("valley_homes_life._on_choice", _qt)


func _on_choice_q62(id: String) -> void:
	var lv := _lv
	if lv == null or not is_instance_valid(lv):
		return
	var h := _homes(lv)
	var slot := _slot(lv)
	var bid := _card_bid
	var r: Dictionary = {}
	match id:
		"home_leave":
			close_card()
			return
		"home_buy":
			r = h.buy(slot, bid)
			close_card()
		"home_claim":
			r = h.claim(slot, bid)
			close_card()
		"home_rest":
			close_card()
			r = rest(lv, bid)
		"home_chest":
			_chest_page = 0
			open_chest(lv, bid)
			return
		"chest_back":
			if h.door_open_for(slot, bid):
				open_home(lv, bid)
			else:
				open_seized(lv, bid)
			return
		"home_furnish":
			r = h.furnish(slot, bid)
			sync_decor(lv)
			open_home(lv, bid)
		"home_let":
			r = h.let_room(slot, bid)
			open_home(lv, bid)
		"home_ahead":
			r = h.ask_ahead(slot, bid)
			open_home(lv, bid)
		"home_evict":
			r = h.evict(slot, bid)
			open_home(lv, bid)
		"home_pay":
			r = h.pay_arrears(slot, bid)
			if h.door_open_for(slot, bid):
				open_home(lv, bid)
			else:
				close_card()
		"chest_put_money", "chest_take_money":
			var step := ValleyHomes.num("stash_step", 10)
			var qty := step
			if id == "chest_take_money":
				qty = mini(step, int(h.stash_of(slot, bid).get(ValleyHomes.MONEY_KEY, 0)))
			r = h.stash_move(slot, bid, ValleyHomes.MONEY_KEY, qty, id == "chest_put_money")
			open_chest(lv, bid)
		"chest_more":
			_chest_page += 1
			open_chest(lv, bid)
			return
		_:
			if id.begins_with("chest_put_item:") or id.begins_with("chest_take_item:"):
				r = h.stash_item(slot, bid, int(id.get_slice(":", 1)), id.begins_with("chest_put_item:"))
				open_chest(lv, bid)
			elif id.begins_with("chest_put:") or id.begins_with("chest_take:"):
				var put := id.begins_with("chest_put:")
				var good := id.trim_prefix("chest_put:") if put else id.trim_prefix("chest_take:")
				r = h.stash_move(slot, bid, ValleyHomes.GOOD_PREFIX + good, 1, put)
				open_chest(lv, bid)
			else:
				return
	last_result = r
	_say(lv, String(r.get("text", "")))


# ------------------------------------------------------------------ the bed

## Sleeps in the slot's own bed until the next first light (at least an hour away; at most a day): free, heals, warm
## and dry, and the house becomes the hearth home. The living clock moves as the tavern bed moves it.
func rest(lv: Node, bid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rest_q62(lv, bid)
	ValleyLife.QE("valley_homes_life.rest", _qt)
	return _qr


func rest_q62(lv: Node, bid: int) -> Dictionary:
	var h := _homes(lv)
	var slot := _slot(lv)
	if h == null or not h.door_open_for(slot, bid):
		return {"ok": false, "text": ValleyHomes.word("locked")}
	if not ValleyOrientation.may_sleep(lv):  # lane N time (QA audit 1 item 8): beds are for the night, one sleep a night
		return {"ok": false, "text": ValleyHomes.word("not_night")}
	var fighting := ValleyRest.fight_refusal(lv, slot)       # lane N: one rule for every bed
	if fighting != "":
		return {"ok": false, "text": fighting}
	var s: Object = lv.get(&"session")
	var t0 := int((s.get(&"chronicle") as Object).call(&"get_tick"))
	# Cloud Z: one way to sleep. A night in an owned house takes the same path as the Flagon's room and lane N's
	# homestead bed (ValleySurfaces.rest_at_home, then ValleyOrientation.after_rest runs the clock to first light, then
	# ValleyNeeds.after_sleep rests the needs). Before, the house moved the clock by its own code and the needs never
	# heard of the night (test_z_long_play / docs/cloud/STATUS_Z.md).
	var surf0: ValleySurfaces = s.get(&"surfaces") as ValleySurfaces
	var before := int(surf0.player_state(slot).get("rest_count", 0)) if surf0 != null and surf0.has_player(slot) else 0
	var rr: Dictionary = surf0.rest_at_home(slot, &"house", 8) if surf0 != null else {"ok": false}
	if not bool(rr.get("ok", false)):
		return {"ok": false, "text": ValleyHomes.word("locked")}
	var out := {"ok": true, "text": "", "from_tick": t0}
	var moved := ValleyOrientation.after_rest(lv, before, _woken.bind(lv, bid, before, out))
	out["passing"] = bool(moved.get("passing", false))
	return out


## The wake in one's own house. `out` is `rest`'s answer: its words stand in it when the night passed in that call, else
## they are said here.
func _woken(lv: Node, bid: int, before: int, out: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_woken_q62(lv, bid, before, out)
	ValleyLife.QE("valley_homes_life._woken", _qt)


func _woken_q62(lv: Node, bid: int, before: int, out: Dictionary) -> void:
	var h := _homes(lv)
	var slot := _slot(lv)
	var s: Object = lv.get(&"session")
	ValleyNeeds.of(lv).after_sleep(slot, before)
	var t1 := int((s.get(&"chronicle") as Object).call(&"get_tick"))
	var surf: ValleySurfaces = s.get(&"surfaces") as ValleySurfaces
	if surf != null and surf.has_player(slot):
		surf.set_hp(slot, int(surf.player_state(slot).get("max_hp", 100)))
		if surf.get(&"needs") is Object:
			(surf.get(&"needs") as Object).call(&"warm_and_dry", slot)
	h.set_hearth(slot, bid)
	h.reckon(slot, h.today())
	for line: Variant in h.take_news(slot):
		_say(lv, String(line))
	var comfy := h.sets_of(slot, bid) > 0
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"refresh"):
		(hud as Object).call(&"refresh", s, lv.get(&"world"), lv.call(&"current_camera_label"), bool(lv.get(&"_in_dungeon")))
	out.merge({"text": ValleyHomes.word("rested_comfort" if comfy else "rested"), "to_tick": t1, "advanced_min": t1 - int(out["from_tick"])}, true)
	if bool(out.get("passing", false)):
		_say(lv, String(out["text"]))


# ------------------------------------------------------------------ the placed furnishings

## Keeps one prop group per furnished house by its door (set 1: a bench and a planter; set 2: a lamp post and a
## barrel): the town's own voxel furniture (AiVoxelModels), no collision.
func sync_decor(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	sync_decor_q62(lv)
	ValleyLife.QE("valley_homes_life.sync_decor", _qt)


func sync_decor_q62(lv: Node) -> void:
	var h := _homes(lv)
	if h == null:
		return
	var sig_parts: Array = []
	for site: String in h.site_ids():
		var bid := int(h.house(site)["bid"])
		var owner := h.owner_of(bid)
		sig_parts.append("%s=%d" % [site, h.sets_of(owner, bid) if owner >= 0 else 0])
	var sig := ",".join(sig_parts)
	var root := lv.get_node_or_null(DECOR_NODE) as Node3D
	if root != null and sig == _decor_sig:
		return
	_decor_sig = sig
	if root == null:
		root = Node3D.new()
		root.name = DECOR_NODE
		lv.add_child(root)
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	var world: Object = lv.get(&"world") as Object
	for site: String in h.site_ids():
		var hs := h.house(site)
		var bid := int(hs["bid"])
		var owner := h.owner_of(bid)
		var sets := h.sets_of(owner, bid) if owner >= 0 else 0
		if sets <= 0:
			continue
		var g := Node3D.new()
		g.name = "Decor_" + site
		root.add_child(g)
		_build_set(g, world, hs, sets)


## How many furnishing pieces stand by the door of `site` (tests and the photo list read it).
func decor_count(lv: Node, site: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = decor_count_q62(lv, site)
	ValleyLife.QE("valley_homes_life.decor_count", _qt)
	return _qr


func decor_count_q62(lv: Node, site: String) -> int:
	var root := lv.get_node_or_null(DECOR_NODE)
	var g := root.get_node_or_null("Decor_" + site) if root != null else null
	return g.get_child_count() if g != null else 0


func _furnish(parent: Node3D, world: Object, at: Vector3, model: String, yaw: float) -> void:
	var _qt := ValleyLife.QB()
	_furnish_q62(parent, world, at, model, yaw)
	ValleyLife.QE("valley_homes_life._furnish", _qt)


func _furnish_q62(parent: Node3D, world: Object, at: Vector3, model: String, yaw: float) -> void:
	var mi := AiVoxelModels.make(model, true)
	if not is_instance_valid(mi):
		return
	mi.position = StandIns.low_ground(world, at)
	mi.rotation.y = yaw
	parent.add_child(mi)


func _build_set(g: Node3D, world: Object, hs: Dictionary, sets: int) -> void:
	var _qt := ValleyLife.QB()
	_build_set_q62(g, world, hs, sets)
	ValleyLife.QE("valley_homes_life._build_set", _qt)


func _build_set_q62(g: Node3D, world: Object, hs: Dictionary, sets: int) -> void:
	var door: Vector3 = hs["door"]
	var out: Vector3 = hs["out"]
	var side: Vector3 = hs["side"]
	var yaw := atan2(out.x, out.z)
	# Against the front wall, either side of the door, and clear of the way in.
	_furnish(g, world, door + out * 0.30 + side * 1.75, "bench", yaw)
	_furnish(g, world, door + out * 0.28 - side * 1.25, "planter", yaw)
	_furnish(g, world, door + out * 0.28 - side * 2.55, "planter", yaw)
	if sets < 2:
		return
	_furnish(g, world, door + out * 0.55 + side * 2.75, "patrol_lantern_pole", yaw)
	_furnish(g, world, door + out * 0.42 + side * 0.95, "barrel", yaw)
