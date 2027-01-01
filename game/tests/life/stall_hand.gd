extends RefCounted
## The journeys' one hand at a stall. Since E opens the trade window at once (ValleyDeedsPresenter.stall_straight) this reads the open window
## as the rows the stall's card had, by the same ids, and presses what a player presses for them: a good's line and the deal's button, the
## buttons beside the title, and for a theft the question's second button too. Nothing here acts past the window.

const StallTrade := preload("res://items/stall_trade.gd")


static func window(v: LivingValley) -> ExchangeWindow:
	if v == null or not (v.get("valley_gear") is ValleyGear) or not v.valley_gear.is_exchange_open():
		return null
	var w: ExchangeWindow = v.valley_gear._exchange
	return w if w.get(&"shop") is StallTrade else null


static func is_open(v: LivingValley) -> bool:
	return window(v) != null


static func shut(v: LivingValley) -> void:
	var w := window(v)
	if w != null:
		w.close()


static func _id_of(it: ItemModel, mine: bool, home: bool) -> String:
	var base := String(it.base_id)
	if base.begins_with("paper."):
		return base.trim_prefix("paper.")
	if not base.begins_with("good."):
		return ""                         # his other wares and the player's things: the window's own rows, read there
	var g := base.trim_prefix("good.")
	return "sell:" + g if mine else ("buy_grain" if g == "grain" and home else "buy:" + g)


## The window as a card's words: {title, body, choices: [{id, text, enabled, hint}], facts}.
static func spec(v: LivingValley) -> Dictionary:
	var w := window(v)
	if w == null:
		return {}
	var shop := w.get(&"shop") as StallTrade
	var home := shop.market_id == &""
	var purse := int(v.session.surfaces.coin_of(v.local_slot))
	var rows: Array = []
	for mine: bool in [false, true]:
		for p: Dictionary in w.get(&"_my_rows") if mine else w.get(&"_their_rows"):
			var it: ItemModel = p["items"][0]
			var id := _id_of(it, mine, home)
			if id == "":
				continue
			var give: Array[int] = []
			var take: Array[ItemModel] = []
			if mine:
				give.append(it.item_id)
			else:
				take.append(it)
			var o := shop.offer(give, take)
			var n := (p["items"] as Array).size()
			var why := String(o["error"])
			var hint := why if why != "" else ("%d copper a measure; %d left today." % [int(p["price"]), n] if id == "buy_grain" else ("You carry %d." % n if mine else "%d left on the stall. Your purse holds %d cp." % [n, purse]))
			var words := String((p["row"] as Object).get(&"words"))
			rows.append({"id": id, "text": "%s %s for %d cp" % ["Sell" if mine else "Buy", words, int(p["price"])], "enabled": bool(o["ok"]), "hint": hint})
	var said := String(shop.heading()["says"])
	for e: Dictionary in shop.also():
		if String(e["id"]) == "rest":
			rows.append_array(e.get("rows", []))
		else:
			rows.append({"id": String(e["id"]), "text": String(e["text"]), "enabled": true, "hint": ""})
	rows.append({"id": "wares", "text": "", "enabled": true, "hint": ""})      # they lie on the same counter
	if not rows.any(func(r: Dictionary) -> bool: return String(r["id"]) == "haggle"):      # settled for today: no button, and he says so on top
		rows.append({"id": "haggle", "text": "", "enabled": false, "hint": said})
	return {"title": String(shop.heading()["title"]), "body": said, "choices": rows, "facts": []}


## The words of the row `id` ({} when there is none).
static func row(v: LivingValley, id: String) -> Dictionary:
	for c: Dictionary in spec(v).get("choices", []):
		if String(c["id"]) == id:
			return c
	return {}


static func ids(v: LivingValley) -> PackedStringArray:
	return PackedStringArray((spec(v).get("choices", []) as Array).map(func(c: Dictionary) -> String: return String(c["id"])))


static func _card_press(v: LivingValley, id: String) -> bool:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return false
	var b := card.call(&"choice_button", id) as Button
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


## False when there is no such thing, or it is shut.
static func press(v: LivingValley, id: String) -> bool:
	var w := window(v)
	if w != null and id == "wares":
		return true
	if w != null and id == "leave":
		w.close()
		return true
	var row: Array = (spec(v).get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return String(c["id"]) == id)
	if w == null or row.is_empty() or not bool((row[0] as Dictionary).get("enabled", true)):
		return false
	var also := w.find_child("Also_" + id.validate_node_name(), true, false) as Button
	if also != null:
		also.pressed.emit()
		return _card_press(v, "steal") if id == "steal" else true
	var home := (w.get(&"shop") as StallTrade).market_id == &""
	for mine: bool in [false, true]:
		for p: Dictionary in w.get(&"_my_rows") if mine else w.get(&"_their_rows"):
			var it: ItemModel = p["items"][0]
			if _id_of(it, mine, home) != id:
				continue
			w.call(&"frame", String(it.base_id), mine)
			var act := w.find_child("ActButton", true, false) as Button
			if act == null or act.disabled:
				return false
			act.pressed.emit()
			return true
	var rest := w.find_child("Also_rest", true, false) as Button
	if rest == null:
		return false
	rest.pressed.emit()
	return _card_press(v, id)
