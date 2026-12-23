class_name LootBody
extends RefCounted
## Items lane: something with things in it that a player may go through: a fallen fighter, a chest, a home chest. What a
## body holds is what that fighter fought with and wore (ItemSources.foe_plan) and the coin and spoil of his pack
## (LootRoller's camp_loot). Nothing changes hands until it is taken; what is left stays.

const HOARD := "camp_loot"

var title := ""
var subtitle := ""
var items: Array[ItemModel] = []
var coin_cp := 0
var goods: Array = []                     # LootRoller commodity rows
var session: ValleySession
var in_chest := false                       # it lies in a chest, not on somebody
var away_id := ""                         # a chest that keeps what is in it: the ledger container behind it
var found := false                        # ... and it is not the player's own, but one that was opened somewhere


## The body of a fallen encounter fighter. `drop`: ValleyCombatEncounters' loot record.
static func of_drop(p_session: ValleySession, drop: Dictionary) -> LootBody:
	var b := LootBody.new()
	b.session = p_session
	b.title = String(drop.get("name", "The fallen outlaw"))
	b.subtitle = "What he carried"
	var led := p_session.m9_world.item_ledger
	var who := RealmRng.hash_string(String(drop.get("source_id", drop.get("id", "bandit")))) & 0x7FFFFFFFFFFF
	var foe := int(drop.get("foe_no", who))
	var ctx := GearMaker.context(p_session, foe, "poor")
	ctx["place"] = "the watchtower camp"
	b.items = ItemSources.make_all(ItemSources.foe_plan(String(drop.get("archetype", "arming_sword")), String(drop.get("material_tier", "iron")),
		String(drop.get("shield_kind", "")), foe, p_session.world_seed, "bandit", int(drop.get("shots", -1))), led.data, ctx)
	if bool(drop.get("disarmed", false)) and not b.items.is_empty() and GearCatalog.kind(b.items[0]) == &"weapon":
		b.items.remove_at(0)                # cloud SK acts: what he fought with (first in the plan) was taken from him
	for it: ItemModel in b.items:
		it.owner_of_record = 0              # an outlaw's goods: nobody will ask after them
	var year := int(ctx["year"])
	var hoard := LootRoller.roll_hoard(led.data, HOARD, p_session.world_seed, who & 0x7FFFFFFF, String(ctx["biome"]), "the watchtower camp", year, int(ctx["tick"]), {
		"looter_id": 0, "looter_name": "you", "found_place": "an outlaw's pack"})
	if bool(hoard.get("ok", false)):
		b.coin_cp = int(hoard["coin_cp"]) + 4 + (foe % 23)       # few outlaws are quite penniless
		b.goods = hoard["commodities"]
		var spare := 0                       # one spare weapon in a pack is a find; five are a cart
		for it: ItemModel in hoard["items"]:
			var real := ItemSources.real_thing(it, led.data, HOARD, ctx)
			spare += 1 if GearCatalog.kind(real) == &"weapon" else 0
			if GearCatalog.kind(real) != &"weapon" or spare <= 1:
				b.items.append(real)
	return b


## A chest found in a dungeon: `key` names it (site and room), `tier` is how deep it lay.
static func dungeon_chest(p_session: ValleySession, key: String, tier: int) -> LootBody:
	var b := LootBody.new()
	b.session = p_session
	b.title = "An old chest"
	b.in_chest = true
	b.subtitle = "Nobody has lifted the lid in a long while"
	var who := RealmRng.hash_string(key) & 0x7FFFFFFFFFFF
	var c := ItemSources.chest_plan(tier, who, p_session.world_seed)
	var ctx := GearMaker.context(p_session, who, String(c["wealth"]))
	ctx["place"] = "another age"
	ctx["year"] = maxi(2, int(ctx["year"]) - 40 - who % 160)
	b.items = ItemSources.make_all(c["plan"], p_session.m9_world.item_ledger.data, ctx)
	for it: ItemModel in b.items:
		it.owner_of_record = 0
	b.coin_cp = int(c["coin_cp"])
	return b


## The chest at the end of the Hollowbone Barrow: the hero's own blade, by its name, and what they laid with it.
static func barrow_chest(p_session: ValleySession, t: Dictionary) -> LootBody:
	var b := LootBody.new()
	b.session = p_session
	b.title = String((t["chest"] as Dictionary)["title"])
	b.in_chest = true
	b.subtitle = String((t["chest"] as Dictionary)["subtitle"])
	var data := p_session.m9_world.item_ledger.data
	var ctx := GearMaker.context(p_session, 0x0F0D, "noble")
	var row: Dictionary = t["blade"]
	ctx["place"] = String(row["place"])
	ctx["year"] = maxi(2, int(ctx["year"]) - 140)
	var blade := GearMaker.make(data, String(row["base"]), ctx, {"tier": String(row["tier"]), "name": String(row["name"])})
	blade.owner_of_record = 0
	blade.record_event("found", int(ctx["tick"]), int(ctx["year"]), 0, "", String(row["place"]), String(row["story"]))
	b.items = [blade]
	for i in (t["things"] as Array).size():
		ctx["salt"] = 1 + i
		b.items.append(GearMaker.make(data, String((t["things"] as Array)[i]), ctx))
	b.coin_cp = int(t["coin_cp"])
	return b


## The player's own chest at a place: what he puts in stays there, in his ledger, and weighs nothing on the road.
static func home_chest(p_session: ValleySession, slot: int, place: int) -> LootBody:
	var b := LootBody.new()
	b.session = p_session
	b.away_id = "chest.%s" % RealmRng.to_hex64(place)
	b.title = "Your chest"
	b.subtitle = p_session.settlement_name(place)
	p_session.m9_world.item_ledger.ensure_away(slot, b.away_id, {"settlement": RealmRng.to_hex64(place)})
	b.refresh(slot)
	return b


## A chest found somewhere, as `slot` left it: `id` names it for good. The first time it is `fill`ed (a Callable that gives
## the LootBody with its things); after that it holds what he left or put there. Coin and spoil he takes with the lid.
static func found_chest(p_session: ValleySession, slot: int, id: String, fill: Callable) -> LootBody:
	var led := p_session.m9_world.item_ledger
	var was: bool = (led.slot_state(slot).get("containers", {}) as Dictionary).has(id)
	var b: LootBody = fill.call()
	b.found = true
	b.in_chest = true
	if was:
		b.coin_cp = 0
		b.goods = []
	led.ensure_away(slot, id, {})
	if not was:
		var g := PlayerGear.of(p_session, slot)
		for it: ItemModel in b.items:
			var r := led.add_item(slot, it)
			if bool(r.get("ok", false)):
				g.put_away(int(r["item_id"]), id)
	b.away_id = id
	b.refresh(slot)
	return b


func refresh(slot: int) -> void:
	if away_id != "":
		items = session.m9_world.item_ledger.list_away(slot, away_id)


func empty() -> bool:
	return items.is_empty() and coin_cp <= 0 and goods.is_empty()


func take(it: ItemModel, slot: int) -> Dictionary:
	if not items.has(it):
		return {"ok": false, "error": "It is gone."}
	var g := PlayerGear.of(session, slot)
	if away_id != "":
		var r := g.take_up(it.item_id)
		refresh(slot)
		return r
	items.erase(it)
	return g.take_new(it)


func take_purse(slot: int) -> int:
	var led := session.m9_world.item_ledger
	var st := led.slot_state(slot)
	var got := coin_cp
	var comms: Dictionary = st["commodities"]
	for c: Dictionary in goods:
		var key := "%s|fresh|common" % String(c.get("id", ""))
		if comms.get(key) is Dictionary:
			(comms[key] as Dictionary)["count"] = int(comms[key]["count"]) + int(c.get("count", 1))
		else:
			comms[key] = {"id": String(c.get("id", "")), "count": int(c.get("count", 1)), "freshness_state": "fresh", "quality_band": "common", "unit_kg": 0.25}
	st["coin"] = int(st.get("coin", 0)) + coin_cp
	coin_cp = 0
	goods = []
	led.revision += 1
	if session.purse != null:
		session.purse.reconcile(slot)
	return got


## Everything. {ok, count, coin_cp, item_ids, names}
func take_all(slot: int) -> Dictionary:
	var ids: Array[int] = []
	var names: Array[String] = []
	var spoil := goods.size()
	for it: ItemModel in items.duplicate():
		var r := take(it, slot)
		if bool(r.get("ok", false)):
			ids.append(int(r.get("item_id", it.item_id)))
			names.append(it.display_name)
	return {"ok": true, "count": ids.size(), "coin_cp": take_purse(slot) if away_id == "" or found else 0, "item_ids": ids, "names": names, "spoil": spoil}


## Puts one of the player's things in (a chest, never a body).
func put(iid: int, slot: int) -> Dictionary:
	if away_id == "":
		return {"ok": false, "error": "Nothing is left on the dead."}
	var r := PlayerGear.of(session, slot).put_away(iid, away_id)
	refresh(slot)
	return r
