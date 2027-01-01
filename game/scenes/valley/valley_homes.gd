class_name ValleyHomes
extends RefCounted
## B2 property (cloud X): houses in the walked town that a player buys at the door, lives in, furnishes, keeps and
## lets. The rules and words are data (data/progression/valley_homes.json); the deed, the stash, the hearth and the
## upkeep are PropertyDeeds' (ProgressionWorld.property_deeds, saved in its PROG chunk). This class keeps what the
## deed roll has no field for, per player slot: furnishing sets, the lodger, the weekly reckoning's counters and a
## repossession notice. The walked-world side (door prompt, cards, bed, the placed furnishings) is ValleyHomesLife.
##
##   Houses   each data row names a real cottage of the valley's site plan; `ensure_houses(world)` registers it with
##            PropertyDeeds from that site (its footprint in the valley's voxel grid as the lot, the hub settlement,
##            price, upkeep, standing asked). Idempotent; after a load the PROG chunk already holds them.
##   Buying   `buy(slot, bid)` through ProgressionWorld.buy_property (the model reads the settlement standing and the
##            deeds purse, which ValleyPurse keeps equal to the one purse). Refusals come back with a reason.
##   Weekly   `reckon(slot, day)` on the Chronicle's day (the living clock): for each completed week since the slot's
##            first house (at most max_catchup_weeks at once), each lodger pays rent (fixed rule: base + per furnishing
##            set), then PropertyDeeds.run_upkeep_cycle charges the homes that are not repossessed. A house that cannot
##            pay is in arrears (a toast); after repossess_weeks weeks with upkeep owed it is repossessed: the door is locked to
##            its owner, the lodger leaves, no more upkeep is charged (the debt is bounded) and the chest is kept.
##            Paying the arrears at the door gives it back.
##   Wills    a data row with a `holder` is a companion's own house. While they live (with you, sent away or walked
##            out) nobody buys it. `on_companion_fallen` (ValleyWarBand._member_fell, only on a real death) settles it
##            once: loyal, the will names the slot they followed and `claim` takes it at the door for the town's tenth;
##            else the town sells it. All of it is PropertyDeeds' own will and probate, saved with the deed roll.
## Per player slot; no singletons; no RNG (every rule is a fixed sum).

const SUB_NAME := "valley_homes"
const SCHEMA_VERSION := 1
const DATA_PATH := "progression/valley_homes.json"
const MONEY_KEY := "money_cp"
const GOOD_PREFIX := "good:"
const TICKS_PER_DAY := 1440
const DAYS_PER_WEEK := 7
const _SitePlanT := preload("res://world/grammar/valley_site_plan.gd")

static var _cfg: Dictionary = {}

var session: Object = null
## site id -> {site, bid, label, door: Vector3, out: Vector3, side: Vector3, lot: Array}, filled by ensure_houses.
var houses: Dictionary = {}
var _order: Array[String] = []
var _country_of := 0                    # the region design whose empty houses are among `houses` (ValleyHomesCountry)
var _doors_ms := 0
var _priced_day := {}                   # country site -> the day its price was last looked at
## slot -> {day0: int, weeks_done: int, homes: {bid(int): {sets, lodger, weeks_late, seized, pieces, store}}}
## pieces: [{k (room.pieces id), x, y, z (cm from the doorway's sill: along the wall, up, inward), t (quarter turns)}];
## store: {k: n}, bought and not standing.
var _slots: Dictionary = {}
## The reckoning's lines per slot since the last read (the walked side toasts them): slot -> Array[String].
var _news: Dictionary = {}
var _later: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"houses": [], "words": {}}
	return _cfg


static func word(key: String, args: Dictionary = {}) -> String:
	var a := args.duplicate()
	a["money"] = VoiceWords.unit(2)   # the theme's money word (docs/cloud/x/VOICE.md); sums say {n|money}
	return VoiceWords.fill(String((cfg().get("words", {}) as Dictionary).get(key, key)), a)


static func num(path: String, fallback: int) -> int:
	var cur: Variant = cfg()
	for part: String in path.split("."):
		if not (cur is Dictionary) or not (cur as Dictionary).has(part):
			return fallback
		cur = (cur as Dictionary)[part]
	return int(cur) if (cur is int or cur is float) else fallback


# ------------------------------------------------------------------ registry

static func register(p_session: Object) -> ValleyHomes:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is ValleyHomes:
		(cur as ValleyHomes).session = p_session
		return cur as ValleyHomes
	var h := ValleyHomes.new()
	h.session = p_session
	gs.register_subsystem(SUB_NAME, h)
	return h


static func of(p_session: Object) -> ValleyHomes:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is ValleyHomes:
		return cur as ValleyHomes
	return register(p_session)


# ------------------------------------------------------------------ session helpers

func deeds_book() -> PropertyDeeds:
	var prog: Variant = session.get(&"progression") if session != null else null
	if not (prog is ProgressionWorld):
		return null
	var book := (prog as ProgressionWorld).property_deeds
	var m9: Variant = session.get(&"m9_world")
	var led: ItemLedger = (m9 as Object).get(&"item_ledger") as ItemLedger if m9 is Object else null
	if book != null and led != null and book.item_ledger != led:
		book.bind_ledger(led)   # the chests are the ledger's containers (normally bound by ValleyPurse.bind)
	return book


func _progression() -> ProgressionWorld:
	var prog: Variant = session.get(&"progression") if session != null else null
	return prog as ProgressionWorld if prog is ProgressionWorld else null


func _surfaces() -> ValleySurfaces:
	var s: Variant = session.get(&"surfaces") if session != null else null
	return s as ValleySurfaces if s is ValleySurfaces else null


func _reconcile(slot: int) -> void:
	var purse: Variant = session.get(&"purse")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)


## The slot's one purse (after every mirror's change is carried into it); -1 for an unknown slot.
func purse_of(slot: int) -> int:
	var surf := _surfaces()
	if surf == null or not surf.has_player(slot):
		return -1
	_reconcile(slot)
	return surf.coin_of(slot)


## Moves `delta` in or out of the slot's purse; refuses a debit it cannot pay.
func purse_move(slot: int, delta: int) -> bool:
	var have := purse_of(slot)
	if have < 0 or have + delta < 0:
		return false
	_surfaces().credit_coin(slot, delta)
	_reconcile(slot)
	return true


func now_tick() -> int:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	return int((ch as Object).call(&"get_tick")) if ch is Object and (ch as Object).has_method(&"get_tick") else 0


func today() -> int:
	return now_tick() / TICKS_PER_DAY


func hub_settlement_id() -> int:
	var vm: Variant = session.get(&"valley_map")
	if vm is Object and (vm as Object).has_method(&"hub_settlement_id"):
		var sid := int((vm as Object).call(&"hub_settlement_id"))
		if sid > 0:
			return sid
	return maxi(1, int(session.get(&"active_settlement_id")))


func standing_of(slot: int, bid := 0) -> int:
	var prog := _progression()
	if prog == null or prog.faction_ledger == null:
		return 0
	return int(prog.faction_ledger.get_settlement_rep(slot, int(house_by_bid(bid).get("sid", hub_settlement_id()))).get("standing", 0))


# ------------------------------------------------------------------ houses

## Reads the data rows against the valley's site plan and registers each house with PropertyDeeds (once).
## `world` is the ValleyWorld (its landscape's site plan, voxel size S and offset). `at`: where the player is; the empty houses
## of a country town come onto the deed roll when he is near. Returns the number known.
func ensure_houses(world: Object, at := Vector3.INF) -> int:
	var book := deeds_book()
	if book == null:
		return 0
	if houses.is_empty() and world != null:
		_read_sites(world)
	_country(world, at)
	var base := num("building_id_base", 8000000000)
	for site: String in _order:
		var h: Dictionary = houses[site]
		var bid := int(h["bid"])
		if book.properties.has(bid) or (h.has("sid") and not bool(h.get("near", false))):
			continue
		var row: Dictionary = h["row"]
		var holder := _holder_of(String(row.get("holder", "")))
		var res := book.register_property({
			"building_id": bid, "settlement_id": int(h.get("sid", hub_settlement_id())), "settlement_name": town_name(bid),
			"label": String(h["label"]), "building_type": "cottage", "lot": h["lot"], "storeys": 1,
			"plan_seed": bid - base, "culture": String((h.get("rec", {}) as Dictionary).get("culture", "hearthfolk")), "condition": "new", "deed_value": int(row.get("price", 200)),
			"upkeep_cp": int(row.get("upkeep", 10)), "min_standing": int(row.get("min_standing", 0)),
			"available_for_sale": holder.is_empty(), "storage_chest_id": "home_%s" % site,
			"npc_owner_id": int(holder.get("person_id", 0)), "npc_owner_name": String(holder.get("name", "")),
		})
		if bool(res.get("ok", false)) and not holder.is_empty():
			_settle_old_death(h)
	return houses.size()


## The empty houses of the country's towns, beside the home valley's (ValleyHomesCountry): read once a design, their doorways
## as the houses grow, and what an unsold one costs today in the town he is near.
func _country(world: Object, at: Vector3) -> void:
	var design := ValleyHomesCountry.design_of(world)
	if design == null:
		return
	if _country_of != design.get_instance_id():
		_country_of = design.get_instance_id()
		var rows := ValleyHomesCountry.read(world)
		for site: String in rows:
			if not houses.has(site):
				_order.append(site)
			houses[site] = rows[site]
	if Time.get_ticks_msec() - _doors_ms > ValleyHomesCountry.DOORS_MS:
		_doors_ms = Time.get_ticks_msec()
		ValleyHomesCountry.doors_again(houses, world)
	if at == Vector3.INF:
		return
	for site2: String in _order:
		var h: Dictionary = houses[site2]
		if not h.has("sid"):
			continue
		h["near"] = at.distance_to(h["centre"]) <= ValleyHomesCountry.NEAR_M
		if bool(h["near"]) and int(_priced_day.get(site2, -1)) != today():
			_priced_day[site2] = today()
			_ask_today(h)


## A town in trouble sells its empty houses cheaper, a town at peace at its own price; a house somebody owns keeps the
## price it was bought at.
func _ask_today(h: Dictionary) -> void:
	var crises: Variant = TownSizes.live_crises(session.get(&"chronicle") as Object, int(h["sid"]))
	var price := ValleyHomesCountry.price_of(h, crises if crises is Array else [])
	var row: Dictionary = h["row"]
	row["price"] = price
	row["upkeep"] = ValleyHomesCountry.upkeep_for(price)
	var book := deeds_book()
	if book.properties.has(int(h["bid"])) and owner_of(int(h["bid"])) < 0:
		var p: Dictionary = book.properties[int(h["bid"])]
		p["deed_value"] = price
		p["upkeep_cp"] = int(row["upkeep"])


## The town house `bid` stands in, by name.
func town_name(bid: int) -> String:
	var h := house_by_bid(bid)
	if h.has("town"):
		return String(h["town"])
	return String(session.call(&"settlement_name")) if session.has_method(&"settlement_name") else ""


## The companion catalogue's row of a house's holder ({}: no holder).
func _holder_of(cid: String) -> Dictionary:
	var prog := _progression()
	return prog.companion_party.catalog.get(cid, {}) if cid != "" and prog != null and prog.companion_party != null else {}


## A save from before the house had its row: its holder may have fallen in it already.
func _settle_old_death(h: Dictionary) -> void:
	var cp := _progression().companion_party
	var cid := String((h["row"] as Dictionary)["holder"])
	for slot: int in cp.active_slots():
		var d: Dictionary = cp.get_departed(slot).get(cid, {})
		if String(d.get("status", "")) == "dead":
			on_companion_fallen(slot, cid, int(d.get("fallen_tick", now_tick())))


## The estate of `slot`'s companion `cid`, who is dead: a loyal one's will names the slot; else the town sells the house.
## Settled once (the holder is no longer alive on the deed roll). {settled: "" | "will" | "sale"}.
func on_companion_fallen(slot: int, cid: String, tick: int) -> Dictionary:
	var book := deeds_book()
	var prog := _progression()
	if book == null or prog.companion_party == null:
		return {"settled": ""}
	var gone: Dictionary = prog.companion_party.get_departed(slot).get(cid, {})
	if String(gone.get("status", "")) != "dead":
		return {"settled": ""}
	for site: String in _order:
		var h: Dictionary = houses[site]
		var bid := int(h["bid"])
		var row: Dictionary = h["row"]
		if String(row.get("holder", "")) != cid or not book.properties.has(bid) or standing_at_door(slot, bid) != "held":
			continue
		var args := {"holder": holder_name(bid), "label": String(h["label"]), "where": String(row.get("where", ""))}
		if leaves_a_will(gone):
			var pid := int((book.properties[bid] as Dictionary)["npc_owner_id"])
			book.set_will(pid, slot, "companion")
			book.record_notable_death(pid, maxi(0, tick))
			_say_later(slot, bid, "will", word("told_will", args))
			_write(slot, String(args["label"]), word("told_will", args))
			return {"settled": "will", "bid": bid}
		book.escheat_to_town(bid, tick)
		_say_later(slot, bid, "sale", word("told_sale", args))
		_write(slot, String(args["label"]), word("told_sale", args))
		return {"settled": "sale", "bid": bid}
	return {"settled": ""}


## In the slot's own journal (the news of a death waits for the next arrival in the town, and he may be standing in it).
func _write(slot: int, title: String, body: String) -> void:
	var sf: Variant = session.get(&"surfaces") if session != null else null
	if sf is ValleySurfaces and (sf as ValleySurfaces).has_player(slot):
		(sf as ValleySurfaces).submit(slot, &"add_journal", {"kind": &"home", "title": title, "body": body})
		(sf as ValleySurfaces).flush()


## Only a companion who was loyal when they fell. `departed` is their row in CompanionParty.get_departed.
func leaves_a_will(departed: Dictionary) -> bool:
	return int(departed.get("final_approval", 0)) >= CompanionParty.LOYAL_THRESHOLD


static func fallen(p_session: Object, slot: int, cid: String, tick: int) -> void:
	var h := of(p_session)
	if h != null:
		h.on_companion_fallen(slot, cid, tick)


## What a house's door is to `slot`: "mine", "owned" (another player's), "will" (left to them), "will_other", "held" (its
## holder lives), "sale" or "shut".
func standing_at_door(slot: int, bid: int) -> String:
	var book := deeds_book()
	if book == null or not book.properties.has(bid):
		return "shut"
	var p: Dictionary = book.properties[bid]
	if int(p["owner_slot"]) >= 0:
		return "mine" if int(p["owner_slot"]) == slot else "owned"
	if bool(p["probate_open"]):
		return "will" if int(p["will_heir_slot"]) == slot else "will_other"
	if bool(p["available_for_sale"]):
		return "sale"
	return "held" if bool(p["npc_alive"]) and int(p["npc_owner_id"]) > 0 else "shut"


## The house `cid` holds and lives in ({}: none).
func home_of_holder(cid: String) -> Dictionary:
	for site: String in _order:
		var h: Dictionary = houses[site]
		if cid != "" and String((h["row"] as Dictionary).get("holder", "")) == cid and standing_at_door(-1, int(h["bid"])) == "held":
			return h
	return {}


## The night hours of the town's homes, for one who has a house here and waits to be asked.
static func sleeps_at_home(lv: Node, cid: String) -> bool:
	var s: Variant = lv.get(&"session")
	return s is Object and HomeVisits.is_night(TownLife.hour_of(lv)) and not of(s as Object).home_of_holder(cid).is_empty()


func holder_name(bid: int) -> String:
	return String(deed(bid).get("npc_owner_name", ""))


## What the town takes of a house left to somebody.
func inheritance_tax_of(bid: int) -> int:
	return int(round(float(deed(bid).get("deed_value", 0)) * _tax_rate()))


static func _tax_rate() -> float:
	return float(num("inheritance_tax_percent", 10)) / 100.0


func _read_sites(world: Object) -> void:
	var ls: Variant = world.get(&"landscape")
	var plan: Variant = (ls as Object).get(&"site_plan") if ls is Object else null
	if plan == null:
		return
	var vs := ValleyWorld.S
	var off: Vector3 = world.get(&"off") if world.get(&"off") is Vector3 else Vector3.ZERO
	var door_local: Vector2 = ValleyLandscapeBuilder.SITE_DOORS.get("cottage", Vector2(0.0, 3.2))
	var base := num("building_id_base", 8000000000)
	var rows: Array = cfg().get("houses", [])
	for i in rows.size():
		var row: Dictionary = rows[i]
		var site := String(row.get("site", ""))
		for st: Dictionary in (plan as Object).get(&"sites"):
			if String(st.get("id", "")) != site:
				continue
			var pos: Vector2 = st["pos"]
			var rot := int(st["rot"])
			var half: Vector2 = st.get("half", Vector2(3.1, 3.1))
			var dw := pos + _SitePlanT.turn(rot, door_local)
			var od := _SitePlanT.turn(rot, Vector2(0.0, 1.0))
			var gy := float((ls as Object).call(&"ground_y_at", dw.x, dw.y))
			var lot := [roundi((pos.x - half.x) / vs - off.x), roundi((pos.y - half.y) / vs - off.z),
				roundi((pos.x + half.x) / vs - off.x), roundi((pos.y + half.y) / vs - off.z)]
			houses[site] = {"site": site, "bid": base + i + 1, "label": String(row.get("label", site)), "row": row,
				"centre": Vector3(pos.x, gy, pos.y), "door": Vector3(dw.x, gy, dw.y), "out": Vector3(od.x, 0.0, od.y),
				"side": Vector3(-od.y, 0.0, od.x), "lot": lot}
			_order.append(site)
			break


func site_ids() -> Array[String]:
	return _order.duplicate()


func house(site: String) -> Dictionary:
	return houses.get(site, {})


func house_by_bid(bid: int) -> Dictionary:
	for site: String in _order:
		if int((houses[site] as Dictionary)["bid"]) == bid:
			return houses[site]
	return {}


func owner_of(bid: int) -> int:
	var book := deeds_book()
	if book == null or not book.properties.has(bid):
		return -1
	return int((book.properties[bid] as Dictionary)["owner_slot"])


func deed(bid: int) -> Dictionary:
	var book := deeds_book()
	return book.get_property(bid) if book != null else {}


func min_standing_of(bid: int) -> int:
	var book := deeds_book()
	if book == null or not book.properties.has(bid):
		return 0
	return int((book.properties[bid] as Dictionary)["min_standing"])


func upkeep_of(bid: int) -> int:
	var book := deeds_book()
	if book == null or not book.properties.has(bid):
		return 0
	# cloud SK: the owner's stewardship.upkeep_mult (town: a house you own).
	return int(round(float((book.properties[bid] as Dictionary)["upkeep_cp"]) * book.property_upkeep_mult * upkeep_mult_for(LoreSk.book(session), owner_of(bid))))


# ------------------------------------------------------------------ cloud SK: the owner's stewardship

## cloud SK: the owner's stewardship.upkeep_mult (town scope): what the weekly upkeep is charged at.
static func upkeep_mult_for(b: SkillBook, slot: int) -> float:
	return LoreSk.fx(b, slot, "stewardship.upkeep_mult", 1.0, "town")


## cloud SK: furnishing sets a house of `slot` may hold (furnish.max_sets + stewardship.max_sets_add, town scope).
static func max_sets_for(b: SkillBook, slot: int) -> int:
	return num("furnish.max_sets", 2) + int(round(LoreSk.fx(b, slot, "stewardship.max_sets_add", 0.0, "town")))


## cloud SK: the price of a furnishing set for `slot` (stewardship.furnish_price_mult, self).
static func furnish_price_for(b: SkillBook, slot: int) -> int:
	return maxi(1, int(round(float(num("furnish.price", 30)) * LoreSk.fx(b, slot, "stewardship.furnish_price_mult", 1.0))))


## cloud SK: weeks of owed upkeep before a house is repossessed (repossess_weeks + stewardship.grace_weeks_add, town).
static func grace_weeks_for(b: SkillBook, slot: int) -> int:
	return num("repossess_weeks", 3) + int(round(LoreSk.fx(b, slot, "stewardship.grace_weeks_add", 0.0, "town")))


## cloud SK: a lodger's weekly rent: base + per set (up to the sets the house may hold) + stewardship.rent_add (town).
static func rent_for(b: SkillBook, slot: int, sets: int) -> int:
	return num("lodger.base_rent", 10) + num("lodger.rent_per_set", 6) * clampi(sets, 0, max_sets_for(b, slot)) \
		+ int(round(LoreSk.fx(b, slot, "stewardship.rent_add", 0.0, "town")))


# ------------------------------------------------------------------ per slot state

func _st(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {"day0": -1, "weeks_done": 0, "homes": {}}
	return _slots[slot]


func home_state(slot: int, bid: int) -> Dictionary:
	var homes: Dictionary = _st(slot)["homes"]
	if not homes.has(bid):
		homes[bid] = {"sets": 0, "lodger": "", "weeks_late": 0, "seized": false, "pieces": [], "store": {}}
	return homes[bid]


func sets_of(slot: int, bid: int) -> int:
	return int(home_state(slot, bid)["sets"]) if owner_of(bid) == slot else 0


func is_seized(slot: int, bid: int) -> bool:
	return owner_of(bid) == slot and bool(home_state(slot, bid)["seized"])


## True when the door opens to `slot`: its owner, not under a repossession notice. Everyone else is refused.
func door_open_for(slot: int, bid: int) -> bool:
	return owner_of(bid) == slot and not bool(home_state(slot, bid)["seized"])


func rent_of(slot: int, bid: int) -> int:
	return rent_for(LoreSk.book(session), slot, sets_of(slot, bid))   # cloud SK: stewardship (rent_for)


func lodger_name(bid: int) -> String:
	var names: Array = (cfg().get("lodger", {}) as Dictionary).get("names", ["A lodger"])
	return String(names[posmod(bid, names.size())]) if not names.is_empty() else "A lodger"


## What a death leaves, told when the death itself has been read: the walked side waits before it says these. Not saved:
## the journal has the line at once. [{bid, door (what its door is to the slot, while the line holds), text}]
func take_later(slot: int) -> Array:
	var out: Array = _later.get(slot, [])
	_later.erase(slot)
	return out


func _say_later(slot: int, bid: int, door: String, text: String) -> void:
	if not _later.has(slot):
		_later[slot] = []
	(_later[slot] as Array).append({"bid": bid, "door": door, "text": text})


func take_news(slot: int) -> Array:
	var out: Array = _news.get(slot, [])
	_news.erase(slot)
	return out


func _say(slot: int, text: String) -> void:
	if not _news.has(slot):
		_news[slot] = []
	(_news[slot] as Array).append(text)


# ------------------------------------------------------------------ verbs

## An empty house of a country town that burnt and that no player owns: nobody sells a ruin. His own stays his.
func is_ruin_for_nobody(bid: int) -> bool:
	return String((house_by_bid(bid).get("building", {}) as Dictionary).get("role", "")) == "ruin" and owner_of(bid) < 0


## Why the town would not sell house `bid` to `slot` now, in its own words ("" when it would): what buy() would answer.
func buy_refusal(slot: int, bid: int) -> String:
	var book := deeds_book()
	if book == null or house_by_bid(bid).is_empty() or is_ruin_for_nobody(bid):
		return word("why_not_for_sale")
	_reconcile(slot)
	var no := book.purchase_refusal(slot, bid, standing_of(slot, bid))
	return "" if no.is_empty() else _refusal_words(slot, bid, no)


func _refusal_words(slot: int, bid: int, res: Dictionary) -> String:
	var err := String(res.get("error", ""))
	var args := {"price": int(res.get("required_cp", deed(bid).get("deed_value", 0))), "have": int(res.get("available_cp", purse_of(slot))),
		"need": int(res.get("required_standing", 0)), "standing": int(res.get("current_standing", standing_of(slot, bid))), "error": err}
	var key := "why_" + err
	return word(key, args) if (cfg().get("words", {}) as Dictionary).has(key) else word("why_other", args)


## Buys house `bid` for `slot`. {ok, text, error}.
func buy(slot: int, bid: int) -> Dictionary:
	var prog := _progression()
	var book := deeds_book()
	var h := house_by_bid(bid)
	if prog == null or book == null or h.is_empty() or is_ruin_for_nobody(bid):
		return {"ok": false, "error": "no_house", "text": word("why_not_for_sale")}
	_reconcile(slot)
	var res := prog.buy_property(slot, bid)
	if not bool(res.get("ok", false)):
		return {"ok": false, "error": String(res.get("error", "")), "text": _refusal_words(slot, bid, res)}
	_reconcile(slot)
	_move_in(slot, bid)
	book.set_hearth_home(slot, bid)
	TownMemory.note(session, slot, int(h.get("sid", 0)), TownMemory.ALL, "house", String(h["label"]))
	return {"ok": true, "text": word("bought", {"label": String(h["label"])}), "receipt": res.get("receipt", {})}


## Cloud X (OWN_LIFE.md): the house was his before the journey began (ValleyOwnLife). Nothing is paid and nothing is told.
func give(slot: int, bid: int) -> bool:
	var book := deeds_book()
	if book == null or house_by_bid(bid).is_empty() or is_ruin_for_nobody(bid) or not book.hold_from_before(slot, bid):
		return false
	_move_in(slot, bid)
	return true


## A house that is newly the slot's: its bare state, and the first of its weeks if it is their first house.
func _move_in(slot: int, bid: int) -> void:
	_start_weeks(slot)
	var hs := home_state(slot, bid)
	hs["sets"] = 0
	hs["lodger"] = ""
	hs["weeks_late"] = 0
	hs["seized"] = false
	hs["pieces"] = []
	hs["store"] = {}


func _start_weeks(slot: int) -> void:
	var st := _st(slot)
	if int(st["day0"]) < 0:
		st["day0"] = today()
		st["weeks_done"] = 0


## Takes the house a will leaves to `slot`, for the town's tenth. The hearth stays where it is (a first house becomes it;
## sleeping there makes it the hearth, as in any house). {ok, text, error}.
## Why the owner may not do `act` ("claim" | "furnish" | "let" | "evict" | "pay") at the house now, in the house's own words; ""
## when they may. The one rule for each deed below and for its button (S12).
func refusal(slot: int, bid: int, act: String) -> String:
	var book := deeds_book()
	if book == null or house_by_bid(bid).is_empty():
		return word("claim_refused" if act == "claim" else "locked")
	_reconcile(slot)
	match act:
		"claim":
			var no := book.inheritance_refusal(slot, bid, _tax_rate())
			if no.is_empty():
				return ""
			return word("claim_poor", {"tax": int(no["tax_cp"]), "have": int(no["available_cp"])}) \
				if String(no["error"]) == "insufficient_coin_for_inheritance_tax" else word("claim_refused")
		"pay":
			if owner_of(bid) != slot:
				return word("locked")
			var owed := int(deed(bid).get("tax_arrears_cp", 0))
			return "" if purse_of(slot) >= owed else word("cannot_pay", {"owed": owed, "have": maxi(0, purse_of(slot))})
		"evict":
			var hl := home_state(slot, bid)
			var back := rent_ahead_of(slot, bid, int(hl.get("ahead", 0)))      # cloud SK act: what he paid ahead goes with him
			return "" if purse_of(slot) >= back else SkActs.words(session, "act.stewardship.ahead.owed", {"lodger": String(hl["lodger"]), "n": back})
	if not door_open_for(slot, bid):
		return word("locked")
	var hs := home_state(slot, bid)
	if act == "furnish":
		var skb := LoreSk.book(session)   # cloud SK: stewardship's sets and price
		if int(hs["sets"]) >= max_sets_for(skb, slot):
			return word("furnish_full")
		var price := furnish_price_for(skb, slot)
		return "" if purse_of(slot) >= price else word("why_insufficient_coin", {"price": price, "have": maxi(0, purse_of(slot))})
	if String(hs["lodger"]) != "":
		return word("lodger_in", {"lodger": String(hs["lodger"]), "rent": rent_of(slot, bid)})
	return "" if fit_to_let(slot, bid) else word("let_needs_furnish")


func claim(slot: int, bid: int) -> Dictionary:
	var book := deeds_book()
	var h := house_by_bid(bid)
	if book == null or h.is_empty():
		return {"ok": false, "error": "no_house", "text": word("claim_refused")}
	_reconcile(slot)
	var why := refusal(slot, bid, "claim")
	var res := book.claim_inheritance(slot, bid, _tax_rate(), false, now_tick())
	if not bool(res.get("ok", false)):
		return {"ok": false, "error": String(res.get("error", "")), "text": why}
	_reconcile(slot)
	_move_in(slot, bid)
	return {"ok": true, "text": word("claimed", {"holder": holder_name(bid), "label": String(h["label"])}), "receipt": res.get("receipt", {})}


func set_hearth(slot: int, bid: int) -> Dictionary:
	var book := deeds_book()
	return book.set_hearth_home(slot, bid) if book != null else {"ok": false}


## Buys one furnishing set (bounded by furnish.max_sets). {ok, text}.
func furnish(slot: int, bid: int) -> Dictionary:
	var no := refusal(slot, bid, "furnish")
	if no != "" or not purse_move(slot, -furnish_price_for(LoreSk.book(session), slot)):
		return {"ok": false, "text": no}
	var hs := home_state(slot, bid)
	hs["sets"] = int(hs["sets"]) + 1
	return {"ok": true, "text": word("furnished"), "sets": int(hs["sets"])}


## Lets the spare room to a lodger (needs lodger.min_sets furnishing sets; one lodger a house). {ok, text}.
func let_room(slot: int, bid: int) -> Dictionary:
	var no := refusal(slot, bid, "let")
	if no != "":
		return {"ok": false, "text": no}
	var hs := home_state(slot, bid)
	hs["lodger"] = lodger_name(bid)
	return {"ok": true, "text": word("lodger_in", {"lodger": String(hs["lodger"]), "rent": rent_of(slot, bid)})}


## A lodger looks for a furnished house: its front dressed, or enough pieces standing in it.
func fit_to_let(slot: int, bid: int) -> bool:
	return sets_of(slot, bid) >= num("lodger.min_sets", 1) or pieces_of(slot, bid).size() >= num("lodger.min_pieces", 3)


# ------------------------------------------------------------------ the pieces inside

## One kind of furniture ({} for an unknown one): {price, model, word, the}.
static func piece_def(kind: String) -> Dictionary:
	return ((cfg().get("room", {}) as Dictionary).get("pieces", {}) as Dictionary).get(kind, {})


static func piece_kinds() -> Array:
	return ((cfg().get("room", {}) as Dictionary).get("pieces", {}) as Dictionary).keys()


static func room_num(key: String, fallback: float) -> float:
	return float((cfg().get("room", {}) as Dictionary).get(key, fallback))


func pieces_of(slot: int, bid: int) -> Array:
	return home_state(slot, bid)["pieces"] if owner_of(bid) == slot else []


func store_of(slot: int, bid: int) -> Dictionary:
	return home_state(slot, bid)["store"] if owner_of(bid) == slot else {}


## Everything of his in the house, standing or put by (what room.max_pieces bounds).
func pieces_owned(slot: int, bid: int) -> int:
	var n := pieces_of(slot, bid).size()
	for k: Variant in store_of(slot, bid).values():
		n += int(k)
	return n


## Buys one piece: it lies in the store until it is set down. {ok, text}.
func buy_piece(slot: int, bid: int, kind: String) -> Dictionary:
	var d := piece_def(kind)
	if d.is_empty() or not door_open_for(slot, bid):
		return {"ok": false, "text": word("locked")}
	if pieces_owned(slot, bid) >= int(room_num("max_pieces", 12)):
		return {"ok": false, "text": word("room_full")}
	var have := purse_of(slot)
	if not purse_move(slot, -int(d["price"])):
		return {"ok": false, "text": word("room_poor", {"price": int(d["price"]), "have": maxi(0, have)})}
	var st := store_of(slot, bid)
	st[kind] = int(st.get(kind, 0)) + 1
	return {"ok": true, "text": word("room_bought", {"a": String(d["word"])})}


## Sets a stored piece down at `at` (cm from the sill) with `turn` quarter turns. The caller has seen that it fits.
func put_piece(slot: int, bid: int, kind: String, at: Vector3i, turn: int) -> Dictionary:
	var st := store_of(slot, bid)
	if int(st.get(kind, 0)) <= 0 or not door_open_for(slot, bid):
		return {"ok": false, "text": word("locked")}
	st[kind] = int(st[kind]) - 1
	if int(st[kind]) <= 0:
		st.erase(kind)
	pieces_of(slot, bid).append({"k": kind, "x": at.x, "y": at.y, "z": at.z, "t": posmod(turn, 4)})
	return {"ok": true, "text": word("piece_set", {"the": String(piece_def(kind)["the"])})}


## Takes piece `i` up into the store. {ok, kind, text}.
func take_piece(slot: int, bid: int, i: int) -> Dictionary:
	var ps := pieces_of(slot, bid)
	if i < 0 or i >= ps.size():
		return {"ok": false, "kind": "", "text": ""}
	var kind := String((ps[i] as Dictionary)["k"])
	ps.remove_at(i)
	var st := store_of(slot, bid)
	st[kind] = int(st.get(kind, 0)) + 1
	return {"ok": true, "kind": kind, "text": word("piece_stored", {"the": String(piece_def(kind).get("the", kind))})}


## cloud SK act (stewardship.act_ahead): AHEAD_WEEKS of the lodger's rent now, for a quarter off; nothing comes in until
## they are lived out, and he is paid back what is left if he is turned out first. Saved (`ahead`: weeks still paid for).
const AHEAD_WEEKS := 4

func rent_ahead_of(slot: int, bid: int, weeks: int) -> int:
	return roundi(float(rent_of(slot, bid) * weeks) * 0.75)


func may_ask_ahead(slot: int, bid: int) -> bool:
	var hs := home_state(slot, bid)
	return SkActs.has_act(session, slot, "stewardship.act_ahead") and String(hs["lodger"]) != "" and int(hs.get("ahead", 0)) == 0 and door_open_for(slot, bid)


func ask_ahead(slot: int, bid: int) -> Dictionary:
	if not may_ask_ahead(slot, bid):
		return {"ok": false, "text": ""}
	var hs := home_state(slot, bid)
	var n := rent_ahead_of(slot, bid, AHEAD_WEEKS)
	if not purse_move(slot, n):
		return {"ok": false, "text": ""}
	hs["ahead"] = AHEAD_WEEKS
	return {"ok": true, "paid": n, "text": SkActs.words(session, "act.stewardship.ahead.done", {"lodger": String(hs["lodger"]), "n": n})}


func evict(slot: int, bid: int) -> Dictionary:
	var hs := home_state(slot, bid)
	var who := String(hs["lodger"])
	if who == "":
		return {"ok": false, "text": ""}
	var no := refusal(slot, bid, "evict")
	if no != "":
		return {"ok": false, "text": no}
	purse_move(slot, -rent_ahead_of(slot, bid, int(hs.get("ahead", 0))))
	hs["ahead"] = 0
	hs["lodger"] = ""
	return {"ok": true, "text": word("lodger_out", {"lodger": who})}


## Lane N: what the town gives him for the house today: resale_pct of its price, less what he owes on it.
func resale_of(slot: int, bid: int) -> int:
	return maxi(0, int(deed(bid).get("deed_value", 0)) * num("resale_pct", 60) / 100 - int(deed(bid).get("tax_arrears_cp", 0))) if owner_of(bid) == slot else 0


## Lane N: his own house sold back to the town; "" or the reason it is not taken. An estate's house goes with the estate.
func sell_refusal(slot: int, bid: int) -> String:
	if owner_of(bid) != slot:
		return word("locked")
	if ValleyManor.of(session) != null and ValleyManor.of(session).estate_of_house(slot, bid) != 0:
		return word("sell_estate")
	if String(home_state(slot, bid)["lodger"]) != "":
		return word("sell_lodger")
	return "" if stash_of(slot, bid).is_empty() and deeds_book().stash_items(bid).is_empty() else word("sell_chest")


func sell(slot: int, bid: int) -> Dictionary:
	var no := sell_refusal(slot, bid)
	if no != "":
		return {"ok": false, "text": no}
	var sum := resale_of(slot, bid)
	_give_back(slot, bid)
	purse_move(slot, sum)
	return {"ok": true, "sum": sum, "text": word("sold", {"label": String(house_by_bid(bid)["label"]), "sum": sum})}


func _give_back(slot: int, bid: int) -> void:
	_reconcile(slot)
	deeds_book().release(slot, bid, int((house_by_bid(bid).get("row", {}) as Dictionary).get("upkeep", 10)))
	(_st(slot)["homes"] as Dictionary).erase(bid)
	_reconcile(slot)


## Lane N: an empty house for sale in settlement `sid` (0: the home town), to go with an estate; the cheapest first, {} for none.
func empty_house(sid: int) -> Dictionary:
	var best := {}
	for site: String in _order:
		var h: Dictionary = houses[site]
		var bid := int(h["bid"])
		if int(h.get("sid", 0)) != sid or is_ruin_for_nobody(bid) or deeds_book() == null or not deeds_book().properties.has(bid) or standing_at_door(-1, bid) != "sale":
			continue
		if best.is_empty() or int(deed(bid)["deed_value"]) < int(deed(int(best["bid"]))["deed_value"]):
			best = h
	return best


## Lane N: the house `bid` comes to `slot` with an estate, without a price or weeks of its own.
func give_with_estate(slot: int, bid: int) -> bool:
	if not bool(deeds_book().grant(slot, bid, 0).get("ok", false)):
		return false
	_move_in(slot, bid)
	return true


## Lane N: it goes with the estate again. What lay in its chest is carried out to him.
func take_back(slot: int, bid: int) -> void:
	if owner_of(bid) != slot:
		return
	for k: Variant in stash_of(slot, bid).keys():
		stash_move(slot, bid, String(k), int(stash_of(slot, bid).get(k, 0)), false)
	for it: ItemModel in deeds_book().stash_items(bid):
		stash_item(slot, bid, it.item_id, false)
	_give_back(slot, bid)


## Pays the house's upkeep arrears (PropertyDeeds.settle_arrears) and lifts a repossession notice. {ok, text}.
func pay_arrears(slot: int, bid: int) -> Dictionary:
	var book := deeds_book()
	var no := refusal(slot, bid, "pay")
	if no != "":
		return {"ok": false, "text": no}
	var owed := int(deed(bid).get("tax_arrears_cp", 0))
	var r := book.settle_arrears(slot, bid)
	if not bool(r.get("ok", false)):
		return {"ok": false, "text": word("locked")}
	_reconcile(slot)
	var hs := home_state(slot, bid)
	var was := bool(hs["seized"])
	hs["seized"] = false
	hs["weeks_late"] = 0
	return {"ok": true, "text": word("paid_arrears_back" if was else "paid_arrears", {"owed": owed}), "paid": owed}


## The chest: money (MONEY_KEY) or one market good (GOOD_PREFIX + id) in (`put` true) or out. {ok, text}.
## The chest is the owner's ItemLedger container (PropertyDeeds.stash_deposit / stash_withdraw with the ledger bound):
## the money or goods move between the pack and the chest, and the one purse follows the ledger (ValleyPurse).
func stash_move(slot: int, bid: int, key: String, qty: int, put: bool) -> Dictionary:
	var book := deeds_book()
	if book == null or owner_of(bid) != slot or qty <= 0:
		return {"ok": false, "text": word("locked")}
	var what := ""
	var id := ""
	if key == MONEY_KEY:
		what = VoiceWords.money(qty)
		id = PropertyDeeds.STASH_COIN_ID
	elif key.begins_with(GOOD_PREFIX):
		id = key.trim_prefix(GOOD_PREFIX)
		what = id.replace("_", " ")
	else:
		return {"ok": false, "text": word("empty_chest")}
	_reconcile(slot)
	var r := book.stash_deposit(slot, bid, id, qty) if put else book.stash_withdraw(slot, bid, id, qty)
	_reconcile(slot)
	if not bool(r.get("ok", false)):
		if put and key == MONEY_KEY:
			return {"ok": false, "text": word("why_insufficient_coin", {"price": qty, "have": maxi(0, purse_of(slot))})}
		return {"ok": false, "text": word("empty_chest")}
	return {"ok": true, "text": word("stored" if put else "taken", {"what": what})}


## One of the owner's single items into (`put`) or out of the chest. {ok, text}.
func stash_item(slot: int, bid: int, item_id: int, put: bool) -> Dictionary:
	var book := deeds_book()
	if book == null or owner_of(bid) != slot or book.item_ledger == null:
		return {"ok": false, "text": word("locked")}
	var it := book.item_ledger.get_item(slot, item_id)
	var r := book.stash_put_item(slot, bid, item_id) if put else book.stash_take_item(slot, bid, item_id)
	if it == null or not bool(r.get("ok", false)):
		return {"ok": false, "text": word("chest_refused")}
	return {"ok": true, "text": word("stored" if put else "taken", {"what": it.display_name})}


## The chest's contents in the card's keys (MONEY_KEY, GOOD_PREFIX + good id); {} for a house the slot does not own.
func stash_of(slot: int, bid: int) -> Dictionary:
	if owner_of(bid) != slot:
		return {}
	var book := deeds_book()
	var raw: Dictionary = book.stash_view(bid) if book != null else {}
	var out := {}
	for k: Variant in raw:
		var id := String(k)
		var key := MONEY_KEY if id == PropertyDeeds.STASH_COIN_ID else (id if id.begins_with(GOOD_PREFIX) else GOOD_PREFIX + id)
		out[key] = int(out.get(key, 0)) + int(raw[k])
	return out


## The slot's houses in the walked town (bids, in data order).
func homes_of(slot: int) -> Array[int]:
	var out: Array[int] = []
	for site: String in _order:
		var bid := int((houses[site] as Dictionary)["bid"])
		if owner_of(bid) == slot:
			out.append(bid)
	return out


# ------------------------------------------------------------------ the week

## Runs every week completed since the slot's first house up to `day` (Chronicle day). Returns the weeks run.
func reckon(slot: int, day: int) -> int:
	if int((_slots.get(slot, {}) as Dictionary).get("day0", -1)) < 0:
		if homes_of(slot).is_empty():
			return 0
		_start_weeks(slot)     # a house that came by another way (an heir's succession takes an open will by itself)
	var st: Dictionary = _slots[slot]
	var due := (day - int(st["day0"])) / DAYS_PER_WEEK
	var todo := due - int(st["weeks_done"])
	if todo <= 0:
		return 0
	var cap := num("max_catchup_weeks", 4)
	if todo > cap:
		st["weeks_done"] = due - cap      # weeks beyond the cap are not charged (bounded catch-up)
		todo = cap
	for _w in todo:
		_week(slot)
		st["weeks_done"] = int(st["weeks_done"]) + 1
	return todo


func _week(slot: int) -> void:
	var book := deeds_book()
	if book == null or not book.has_slot(slot):
		return
	var charge: Array = []
	var before := {}                       # what came in and what was owed, for the page of what he owns (ValleyHoldings)
	for bid: int in homes_of(slot):
		before[bid] = [0, int(deed(bid).get("tax_arrears_cp", 0)), upkeep_of(bid)]
		var hs := home_state(slot, bid)
		var label := String(house_by_bid(bid).get("label", ""))
		if bool(hs["seized"]):
			continue
		if String(hs["lodger"]) != "" and int(hs.get("ahead", 0)) > 0:
			hs["ahead"] = int(hs["ahead"]) - 1      # cloud SK act: he has paid for this week already
		elif String(hs["lodger"]) != "":
			var rent := rent_of(slot, bid)
			purse_move(slot, rent)
			before[bid][0] = rent
			_say(slot, word("week_rent", {"lodger": String(hs["lodger"]), "rent": rent, "label": label}))
		charge.append(bid)
	if charge.is_empty():
		return
	_reconcile(slot)
	# cloud SK: the owner's stewardship.upkeep_mult scales this week's charge (PropertyDeeds reads its own multiplier).
	var skb := LoreSk.book(session)
	var mult0 := book.property_upkeep_mult
	book.property_upkeep_mult = mult0 * upkeep_mult_for(skb, slot)
	var res := book.run_upkeep_cycle(slot, 1, charge)
	book.property_upkeep_mult = mult0
	_reconcile(slot)
	var late: Array = res.get("delinquent_buildings", [])
	var limit := grace_weeks_for(skb, slot)   # cloud SK: stewardship.grace_weeks_add
	for bid2: int in charge:
		var hs2 := home_state(slot, bid2)
		var label2 := String(house_by_bid(bid2).get("label", ""))
		var owed := int(deed(bid2).get("tax_arrears_cp", 0))
		hs2["last"] = {"day": int(_st(slot)["day0"]) + (int(_st(slot)["weeks_done"]) + 1) * DAYS_PER_WEEK, "rent": int(before[bid2][0]), "paid": maxi(0, int(before[bid2][1]) + int(before[bid2][2]) - owed)}
		if not late.has(bid2) and upkeep_of(bid2) > 0:      # (an estate's house has no weeks of its own)
			_say(slot, word("week_paid", {"label": label2, "cost": upkeep_of(bid2)}))
		if owed <= 0:
			hs2["weeks_late"] = 0
			continue
		# Weeks with upkeep still owed count towards the notice, paid this week or not (the debt is what counts).
		hs2["weeks_late"] = int(hs2["weeks_late"]) + 1
		if int(hs2["weeks_late"]) >= limit:
			hs2["seized"] = true
			_say(slot, word("week_seized", {"label": label2, "owed": owed}))
			if String(hs2["lodger"]) != "":
				_say(slot, word("lodger_left_seized", {"lodger": String(hs2["lodger"]), "label": label2}))
				hs2["lodger"] = ""
				hs2["ahead"] = 0
		else:
			_say(slot, word("week_arrears", {"label": label2, "owed": owed, "weeks": limit}))


# ------------------------------------------------------------------ GameSession subsystem (PLYR, slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(slot: int) -> void:
	_slots.erase(slot)
	_news.erase(slot)
	_later.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0 or not _slots.has(slot):
		return {}
	var st: Dictionary = _slots[slot]
	var homes: Dictionary = {}
	var ks: Array = (st["homes"] as Dictionary).keys()
	ks.sort()
	for k: Variant in ks:
		var hs: Dictionary = (st["homes"] as Dictionary)[k]
		homes[str(int(k))] = {"sets": int(hs["sets"]), "lodger": String(hs["lodger"]), "weeks_late": int(hs["weeks_late"]), "seized": bool(hs["seized"]),
			"pieces": (hs["pieces"] as Array).duplicate(true), "store": (hs["store"] as Dictionary).duplicate()}
		if int(hs.get("ahead", 0)) > 0:
			homes[str(int(k))]["ahead"] = int(hs["ahead"])       # cloud SK act: only when there is any (old saves unchanged)
		if hs.has("last"):
			homes[str(int(k))]["last"] = (hs["last"] as Dictionary).duplicate()       # lane N: the last week settled, once there was one
	return {"schema_version": SCHEMA_VERSION, "day0": int(st["day0"]), "weeks_done": int(st["weeks_done"]), "homes": homes}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "PLYR.valley_homes needs a slot"}
	var s := int(slot)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].valley_homes is not a Dictionary" % s}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("homes") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].valley_homes: bad schema" % s}
	var homes: Dictionary = {}
	var max_sets := num("furnish.max_sets", 2)
	for k: Variant in (dd["homes"] as Dictionary).keys():
		var hv: Variant = (dd["homes"] as Dictionary)[k]
		if not (hv is Dictionary) or not String(k).is_valid_int():
			return {"ok": false, "error": "PLYR[%d].valley_homes: bad home" % s}
		var hd: Dictionary = hv
		homes[String(k).to_int()] = {"sets": clampi(int(hd.get("sets", 0)), 0, max_sets), "lodger": String(hd.get("lodger", "")),
			"weeks_late": maxi(0, int(hd.get("weeks_late", 0))), "seized": bool(hd.get("seized", false)), "ahead": clampi(int(hd.get("ahead", 0)), 0, AHEAD_WEEKS),
			"pieces": [], "store": {}}
		if hd.get("last") is Dictionary:
			var lw: Dictionary = hd["last"]
			homes[String(k).to_int()]["last"] = {"day": int(lw.get("day", 0)), "rent": maxi(0, int(lw.get("rent", 0))), "paid": maxi(0, int(lw.get("paid", 0)))}
		_read_pieces(homes[String(k).to_int()], hd)
	_slots[s] = {"day0": int(dd.get("day0", -1)), "weeks_done": maxi(0, int(dd.get("weeks_done", 0))), "homes": homes}
	return {"ok": true, "error": ""}


## The furniture of a saved home (absent in older saves: a bare room). A kind no longer in the data is let go; never more
## than the house may hold.
static func _read_pieces(into: Dictionary, hd: Dictionary) -> void:
	var left := int(room_num("max_pieces", 12))
	var ps: Variant = hd.get("pieces")
	for p_v: Variant in (ps as Array) if ps is Array else []:
		var p: Dictionary = p_v if p_v is Dictionary else {}
		if left > 0 and not piece_def(String(p.get("k", ""))).is_empty():
			(into["pieces"] as Array).append({"k": String(p["k"]), "x": clampi(int(p.get("x", 0)), -2000, 2000), "y": clampi(int(p.get("y", 0)), -200, 1000),
				"z": clampi(int(p.get("z", 0)), -200, 2000), "t": posmod(int(p.get("t", 0)), 4)})
			left -= 1
	var st: Variant = hd.get("store")
	for k: Variant in (st as Dictionary) if st is Dictionary else {}:
		var n := mini(left, int((st as Dictionary)[k]))
		if n > 0 and not piece_def(String(k)).is_empty():
			(into["store"] as Dictionary)[String(k)] = n
			left -= n


func state_hash() -> String:
	var out: Dictionary = {}
	var ks: Array = _slots.keys()
	ks.sort()
	for k: Variant in ks:
		out[str(int(k))] = to_dict(int(k))
	return RealmRng.hash_variant(out)
