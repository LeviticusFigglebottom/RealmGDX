class_name ItemTrade
extends RefCounted
## Items lane: buying and selling things at a keeper's boards. Prices are GearCatalog.price_cp times the place's own price
## for worked metal (the Chronicle's market index); coin moves in the one purse (ValleySurfaces, then every mirror). What
## was sold off a board this week stays sold, and what the player sold stands there to be bought back: both live in the
## journey record, so they are saved with it.

const SHOP_ASKS := 1.2
const SHOP_PAYS := 0.55
const FENCE_PAYS := 0.35
const KEEP_BOUGHT := 10

var session: ValleySession
var slot := 0
var keeper := "smith"
var place := 0
var stock: Array[ItemModel] = []          # what stands on the boards now
var _tags := {}                           # item instance -> {"n": plan index} | {"back": index}
var _key := ""


static func open(p_session: ValleySession, p_slot: int, p_keeper: String, p_place := 0) -> ItemTrade:
	var t := ItemTrade.new()
	t.session = p_session
	t.slot = p_slot
	t.keeper = p_keeper
	t.place = p_place if p_place != 0 else p_session.active_settlement_id
	t._lay_out()
	return t


func _week() -> int:
	return p_day() / ItemSources.DAYS


func p_day() -> int:
	return int(session.chronicle.call(&"get_tick")) / 1440 if session.chronicle != null else 0


func population() -> int:
	for s: Variant in session.chronicle.call(&"get_settlements"):
		if s is Dictionary and int((s as Dictionary).get("id", 0)) == place:
			return int((s as Dictionary).get("population", 100))
	return 100


## Worked metal's price here against its common price (1 = fair).
func index() -> float:
	for g: Dictionary in (session.price_board(place).get("goods", []) as Array):
		if String(g["theme_id"]) == ("tools_weapons" if keeper == "smith" else "cloth"):
			return clampf(float(g["index_ratio"]), 0.6, 2.0)
	return 1.0


## A relic is worth its silver and its name: what cloth fetches this week does not move it.
func _index_for(it: ItemModel, he_buys := false) -> float:
	if GearCatalog.kind(it) == &"curio":
		return 1.0
	return index() * (ValleyWeSeasons.paid_for(session, it, SHOP_ASKS, SHOP_PAYS) if he_buys else ValleyWeSeasons.worth_of(session, it))      # cloud WE: a cloak in winter


func _record() -> Dictionary:
	var shops: Dictionary = session.journey.get("shops", {}) if session.journey.get("shops") is Dictionary else {}
	session.journey["shops"] = shops
	for k: Variant in shops.keys():                # last week's boards are gone
		if int((shops[k] as Dictionary).get("week", -1)) != _week():
			shops.erase(k)
	if not shops.get(_key) is Dictionary:
		shops[_key] = {"week": _week(), "sold": [], "bought": []}
	return shops[_key]


func _lay_out() -> void:
	_key = "%s|%s" % [RealmRng.to_hex64(place), keeper]
	stock.clear()
	_tags.clear()
	var ctx := GearMaker.context(session, place & 0x7FFFFFFF, {"hamlet": "middling", "town": "middling", "city": "rich"}[ItemSources.size_of(population())], _week())
	ctx["place"] = session.recorded_name(place)
	ctx["person"] = place & 0x7FFFFFFF
	var plan := ItemSources.shop_plan(keeper, place & 0x7FFFFFFF, _week(), session.world_seed, population(), String(ctx["biome"]), String(ctx["culture"]))
	if keeper == "market" and not HungryNight.kinds_for(HungryNight.JK.overrides_of(session)).is_empty():
		for l: Array in [["torch", 3], ["lantern", 1]]:      # where the night is hungry no market is without them; a torch drowns in rain (cloud PR)
			if not plan.any(func(e: Dictionary) -> bool: return String(e["base"]) == String(l[0])):
				for i in int(l[1]):
					plan.append({"base": String(l[0]), "opts": {}, "salt": 900})
	var rec := _record()
	var gone := {}
	for n: Variant in rec["sold"]:
		gone[int(n)] = true
	for i in plan.size():
		if gone.has(i):
			continue
		var made := ItemSources.make_all([plan[i]], ledger().data, ctx)
		if not made.is_empty():
			stock.append(made[0])
			_tags[made[0]] = {"n": i}
	for i in (rec["bought"] as Array).size():
		var r := ItemModel.from_dict(rec["bought"][i])
		if bool(r["ok"]):
			stock.append(r["item"])
			_tags[r["item"]] = {"back": i}


func ledger() -> ItemLedger:
	return session.m9_world.item_ledger


func ask(it: ItemModel) -> int:
	return maxi(1, ceili(float(GearCatalog.price_cp(it)) * SHOP_ASKS * _index_for(it)))


func pays(it: ItemModel) -> int:
	return maxi(1, floori(float(GearCatalog.price_cp(it)) * SHOP_PAYS * _index_for(it, true)))


## "" when this keeper would take it, else why not, in his words.
func refuses(it: ItemModel) -> String:
	if it.craft_spec.has(ValleyGear.LOAN_KEY):
		return "That is %s's. Give it back to him." % String(it.craft_spec[ValleyGear.LOAN_KEY])
	if it.is_stolen():
		return "That has another's mark on it. Take it away."
	var k := GearCatalog.kind(it)
	if keeper == "smith" and not k in [&"weapon", &"shield", &"armour"]:
		return "I deal in iron. Try the market."
	if k == &"curio" and GearCatalog.thing_row(it.base_id).is_empty():
		return "I would not know what to give you for it."
	return ""


func buy(it: ItemModel) -> Dictionary:
	if not _tags.has(it):
		return {"ok": false, "error": "It is no longer for sale."}
	var cost := ask(it)
	if session.purse.reconcile(slot) < cost:
		return {"ok": false, "error": "You have not the coin for it.", "why": "coin"}
	session.surfaces.credit_coin(slot, -cost)
	session.purse.adopt(slot)
	var tag: Dictionary = _tags[it]
	var rec := _record()
	var me := int(ledger().slot_state(slot).get("person_id", 0))
	it.owner_of_record = me
	it.holder_id = me
	it.record_event("traded", ledger().current_tick, ledger().current_year, me, "you", session.recorded_name(place), "Bought for %s" % VoiceWords.money(cost))
	var r := PlayerGear.of(session, slot).take_new(it)
	if tag.has("n"):
		(rec["sold"] as Array).append(int(tag["n"]))
	else:
		(rec["bought"] as Array).remove_at(int(tag["back"]))
	_lay_out()
	return {"ok": true, "paid_cp": cost, "item_id": int(r.get("item_id", 0)), "in_hand": bool(r.get("in_hand", false))}


func sell(iid: int) -> Dictionary:
	var it := ledger().get_item(slot, iid)
	if it == null or ledger().is_away(slot, iid):
		return {"ok": false, "error": "You do not have it on you."}
	var no := refuses(it)
	if no != "":
		return {"ok": false, "error": no}
	var got := pays(it)
	session.purse.reconcile(slot)
	ledger().remove_item(slot, iid)
	session.surfaces.credit_coin(slot, got)
	session.purse.adopt(slot)
	var rec := _record()
	it.owner_of_record = 0
	it.holder_id = 0
	(rec["bought"] as Array).append(it.to_save_dict())
	while (rec["bought"] as Array).size() > KEEP_BOUGHT:
		(rec["bought"] as Array).remove_at(0)
	_lay_out()
	return {"ok": true, "got_cp": got}
