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
	var zzt := Time.get_ticks_usec()
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"houses": [], "words": {}}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd cfg:57")
	return _cfg


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var a := args.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd word:62")
	a["money"] = VoiceWords.unit(2)   # the theme's money word (docs/cloud/x/VOICE.md); sums say {n|money}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd word:63")
	return VoiceWords.fill(String((cfg().get("words", {}) as Dictionary).get(key, key)), a)


static func num(path: String, fallback: int) -> int:
	var zzt := Time.get_ticks_usec()
	var cur: Variant = cfg()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd num:68")
	for part: String in path.split("."):
		if not (cur is Dictionary) or not (cur as Dictionary).has(part):
			return fallback
		cur = (cur as Dictionary)[part]
	zzt = LoadTrace.zz(zzt, "valley_homes.gd num:72")
	return int(cur) if (cur is int or cur is float) else fallback


# ------------------------------------------------------------------ registry

static func register(p_session: Object) -> ValleyHomes:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd register:79")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd register:81")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd register:82")
	if cur is ValleyHomes:
		(cur as ValleyHomes).session = p_session
		return cur as ValleyHomes
	zzt = LoadTrace.zz(zzt, "valley_homes.gd register:85")
	var h := ValleyHomes.new()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd register:86")
	h.session = p_session
	zzt = LoadTrace.zz(zzt, "valley_homes.gd register:87")
	gs.register_subsystem(SUB_NAME, h)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd register:88")
	return h


static func of(p_session: Object) -> ValleyHomes:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd of:93")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd of:95")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd of:96")
	if cur is ValleyHomes:
		return cur as ValleyHomes
	zzt = LoadTrace.zz(zzt, "valley_homes.gd of:98")
	return register(p_session)


# ------------------------------------------------------------------ session helpers

func deeds_book() -> PropertyDeeds:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = session.get(&"progression") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd deeds_book:105")
	if not (prog is ProgressionWorld):
		return null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd deeds_book:107")
	var book := (prog as ProgressionWorld).property_deeds
	zzt = LoadTrace.zz(zzt, "valley_homes.gd deeds_book:108")
	var m9: Variant = session.get(&"m9_world")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd deeds_book:109")
	var led: ItemLedger = (m9 as Object).get(&"item_ledger") as ItemLedger if m9 is Object else null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd deeds_book:110")
	if book != null and led != null and book.item_ledger != led:
		book.bind_ledger(led)   # the chests are the ledger's containers (normally bound by ValleyPurse.bind)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd deeds_book:112")
	return book


func _progression() -> ProgressionWorld:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = session.get(&"progression") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _progression:117")
	return prog as ProgressionWorld if prog is ProgressionWorld else null


func _surfaces() -> ValleySurfaces:
	var zzt := Time.get_ticks_usec()
	var s: Variant = session.get(&"surfaces") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _surfaces:122")
	return s as ValleySurfaces if s is ValleySurfaces else null


func _reconcile(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var purse: Variant = session.get(&"purse")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _reconcile:127")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)


## The slot's one purse (after every mirror's change is carried into it); -1 for an unknown slot.
func purse_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var surf := _surfaces()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd purse_of:134")
	if surf == null or not surf.has_player(slot):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_homes.gd purse_of:136")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd purse_of:137")
	return surf.coin_of(slot)


## Moves `delta` in or out of the slot's purse; refuses a debit it cannot pay.
func purse_move(slot: int, delta: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var have := purse_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd purse_move:143")
	if have < 0 or have + delta < 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_homes.gd purse_move:145")
	_surfaces().credit_coin(slot, delta)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd purse_move:146")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd purse_move:147")
	return true


func now_tick() -> int:
	var zzt := Time.get_ticks_usec()
	var ch: Variant = session.get(&"chronicle") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd now_tick:152")
	return int((ch as Object).call(&"get_tick")) if ch is Object and (ch as Object).has_method(&"get_tick") else 0


func today() -> int:
	var zzt := Time.get_ticks_usec()
	return now_tick() / TICKS_PER_DAY


func hub_settlement_id() -> int:
	var zzt := Time.get_ticks_usec()
	var vm: Variant = session.get(&"valley_map")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd hub_settlement_id:161")
	if vm is Object and (vm as Object).has_method(&"hub_settlement_id"):
		var sid := int((vm as Object).call(&"hub_settlement_id"))
		if sid > 0:
			return sid
	zzt = LoadTrace.zz(zzt, "valley_homes.gd hub_settlement_id:165")
	return maxi(1, int(session.get(&"active_settlement_id")))


func standing_of(slot: int, bid := 0) -> int:
	var zzt := Time.get_ticks_usec()
	var prog := _progression()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd standing_of:170")
	if prog == null or prog.faction_ledger == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_homes.gd standing_of:172")
	return int(prog.faction_ledger.get_settlement_rep(slot, int(house_by_bid(bid).get("sid", hub_settlement_id()))).get("standing", 0))


# ------------------------------------------------------------------ houses

## Reads the data rows against the valley's site plan and registers each house with PropertyDeeds (once).
## `world` is the ValleyWorld (its landscape's site plan, voxel size S and offset). `at`: where the player is; the empty houses
## of a country town come onto the deed roll when he is near. Returns the number known.
func ensure_houses(world: Object, at := Vector3.INF) -> int:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ensure_houses:182")
	if book == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ensure_houses:184")
	if houses.is_empty() and world != null:
		_read_sites(world)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ensure_houses:186")
	_country(world, at)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ensure_houses:187")
	var base := num("building_id_base", 8000000000)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ensure_houses:188")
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
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ensure_houses:205")
	return houses.size()


## The empty houses of the country's towns, beside the home valley's (ValleyHomesCountry): read once a design, their doorways
## as the houses grow, and what an unsold one costs today in the town he is near.
func _country(world: Object, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var design := ValleyHomesCountry.design_of(world)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _country:212")
	if design == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _country:214")
	if _country_of != design.get_instance_id():
		_country_of = design.get_instance_id()
		var rows := ValleyHomesCountry.read(world)
		for site: String in rows:
			if not houses.has(site):
				_order.append(site)
			houses[site] = rows[site]
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _country:221")
	if Time.get_ticks_msec() - _doors_ms > ValleyHomesCountry.DOORS_MS:
		_doors_ms = Time.get_ticks_msec()
		ValleyHomesCountry.doors_again(houses, world)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _country:224")
	if at == Vector3.INF:
		return
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _country:226")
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
	var zzt := Time.get_ticks_usec()
	var crises: Variant = TownSizes.live_crises(session.get(&"chronicle") as Object, int(h["sid"]))
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _ask_today:240")
	var price := ValleyHomesCountry.price_of(h, crises if crises is Array else [])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _ask_today:241")
	var row: Dictionary = h["row"]
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _ask_today:242")
	row["price"] = price
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _ask_today:243")
	row["upkeep"] = ValleyHomesCountry.upkeep_for(price)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _ask_today:244")
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _ask_today:245")
	if book.properties.has(int(h["bid"])) and owner_of(int(h["bid"])) < 0:
		var p: Dictionary = book.properties[int(h["bid"])]
		p["deed_value"] = price
		p["upkeep_cp"] = int(row["upkeep"])


## The town house `bid` stands in, by name.
func town_name(bid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var h := house_by_bid(bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd town_name:254")
	if h.has("town"):
		return String(h["town"])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd town_name:256")
	return String(session.call(&"settlement_name")) if session.has_method(&"settlement_name") else ""


## The companion catalogue's row of a house's holder ({}: no holder).
func _holder_of(cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prog := _progression()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _holder_of:262")
	return prog.companion_party.catalog.get(cid, {}) if cid != "" and prog != null and prog.companion_party != null else {}


## A save from before the house had its row: its holder may have fallen in it already.
func _settle_old_death(h: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var cp := _progression().companion_party
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _settle_old_death:268")
	var cid := String((h["row"] as Dictionary)["holder"])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _settle_old_death:269")
	for slot: int in cp.active_slots():
		var d: Dictionary = cp.get_departed(slot).get(cid, {})
		if String(d.get("status", "")) == "dead":
			on_companion_fallen(slot, cid, int(d.get("fallen_tick", now_tick())))


## The estate of `slot`'s companion `cid`, who is dead: a loyal one's will names the slot; else the town sells the house.
## Settled once (the holder is no longer alive on the deed roll). {settled: "" | "will" | "sale"}.
func on_companion_fallen(slot: int, cid: String, tick: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd on_companion_fallen:279")
	var prog := _progression()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd on_companion_fallen:280")
	if book == null or prog.companion_party == null:
		return {"settled": ""}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd on_companion_fallen:282")
	var gone: Dictionary = prog.companion_party.get_departed(slot).get(cid, {})
	zzt = LoadTrace.zz(zzt, "valley_homes.gd on_companion_fallen:283")
	if String(gone.get("status", "")) != "dead":
		return {"settled": ""}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd on_companion_fallen:285")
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
	zzt = LoadTrace.zz(zzt, "valley_homes.gd on_companion_fallen:303")
	return {"settled": ""}


## In the slot's own journal (the news of a death waits for the next arrival in the town, and he may be standing in it).
func _write(slot: int, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	var sf: Variant = session.get(&"surfaces") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _write:309")
	if sf is ValleySurfaces and (sf as ValleySurfaces).has_player(slot):
		(sf as ValleySurfaces).submit(slot, &"add_journal", {"kind": &"home", "title": title, "body": body})
		(sf as ValleySurfaces).flush()


## Only a companion who was loyal when they fell. `departed` is their row in CompanionParty.get_departed.
func leaves_a_will(departed: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(departed.get("final_approval", 0)) >= CompanionParty.LOYAL_THRESHOLD


static func fallen(p_session: Object, slot: int, cid: String, tick: int) -> void:
	var zzt := Time.get_ticks_usec()
	var h := of(p_session)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd fallen:321")
	if h != null:
		h.on_companion_fallen(slot, cid, tick)


## What a house's door is to `slot`: "mine", "owned" (another player's), "will" (left to them), "will_other", "held" (its
## holder lives), "sale" or "shut".
func standing_at_door(slot: int, bid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd standing_at_door:329")
	if book == null or not book.properties.has(bid):
		return "shut"
	zzt = LoadTrace.zz(zzt, "valley_homes.gd standing_at_door:331")
	var p: Dictionary = book.properties[bid]
	zzt = LoadTrace.zz(zzt, "valley_homes.gd standing_at_door:332")
	if int(p["owner_slot"]) >= 0:
		return "mine" if int(p["owner_slot"]) == slot else "owned"
	zzt = LoadTrace.zz(zzt, "valley_homes.gd standing_at_door:334")
	if bool(p["probate_open"]):
		return "will" if int(p["will_heir_slot"]) == slot else "will_other"
	zzt = LoadTrace.zz(zzt, "valley_homes.gd standing_at_door:336")
	if bool(p["available_for_sale"]):
		return "sale"
	zzt = LoadTrace.zz(zzt, "valley_homes.gd standing_at_door:338")
	return "held" if bool(p["npc_alive"]) and int(p["npc_owner_id"]) > 0 else "shut"


## The house `cid` holds and lives in ({}: none).
func home_of_holder(cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for site: String in _order:
		var h: Dictionary = houses[site]
		if cid != "" and String((h["row"] as Dictionary).get("holder", "")) == cid and standing_at_door(-1, int(h["bid"])) == "held":
			return h
	zzt = LoadTrace.zz(zzt, "valley_homes.gd home_of_holder:347")
	return {}


## The night hours of the town's homes, for one who has a house here and waits to be asked.
static func sleeps_at_home(lv: Node, cid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd sleeps_at_home:353")
	return s is Object and HomeVisits.is_night(TownLife.hour_of(lv)) and not of(s as Object).home_of_holder(cid).is_empty()


func holder_name(bid: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String(deed(bid).get("npc_owner_name", ""))


## What the town takes of a house left to somebody.
func inheritance_tax_of(bid: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(round(float(deed(bid).get("deed_value", 0)) * _tax_rate()))


static func _tax_rate() -> float:
	var zzt := Time.get_ticks_usec()
	return float(num("inheritance_tax_percent", 10)) / 100.0


func _read_sites(world: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var ls: Variant = world.get(&"landscape")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_sites:371")
	var plan: Variant = (ls as Object).get(&"site_plan") if ls is Object else null
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_sites:372")
	if plan == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_sites:374")
	var vs := ValleyWorld.S
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_sites:375")
	var off: Vector3 = world.get(&"off") if world.get(&"off") is Vector3 else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_sites:376")
	var door_local: Vector2 = ValleyLandscapeBuilder.SITE_DOORS.get("cottage", Vector2(0.0, 3.2))
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_sites:377")
	var base := num("building_id_base", 8000000000)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_sites:378")
	var rows: Array = cfg().get("houses", [])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_sites:379")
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
	var zzt := Time.get_ticks_usec()
	return _order.duplicate()


func house(site: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return houses.get(site, {})


func house_by_bid(bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for site: String in _order:
		if int((houses[site] as Dictionary)["bid"]) == bid:
			return houses[site]
	zzt = LoadTrace.zz(zzt, "valley_homes.gd house_by_bid:412")
	return {}


func owner_of(bid: int) -> int:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd owner_of:417")
	if book == null or not book.properties.has(bid):
		return -1
	zzt = LoadTrace.zz(zzt, "valley_homes.gd owner_of:419")
	return int((book.properties[bid] as Dictionary)["owner_slot"])


func deed(bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd deed:424")
	return book.get_property(bid) if book != null else {}


func min_standing_of(bid: int) -> int:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd min_standing_of:429")
	if book == null or not book.properties.has(bid):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_homes.gd min_standing_of:431")
	return int((book.properties[bid] as Dictionary)["min_standing"])


func upkeep_of(bid: int) -> int:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd upkeep_of:436")
	if book == null or not book.properties.has(bid):
		return 0
	# cloud SK: the owner's stewardship.upkeep_mult (town: a house you own).
	zzt = LoadTrace.zz(zzt, "valley_homes.gd upkeep_of:439")
	return int(round(float((book.properties[bid] as Dictionary)["upkeep_cp"]) * book.property_upkeep_mult * upkeep_mult_for(LoreSk.book(session), owner_of(bid))))


# ------------------------------------------------------------------ cloud SK: the owner's stewardship

## cloud SK: the owner's stewardship.upkeep_mult (town scope): what the weekly upkeep is charged at.
static func upkeep_mult_for(b: SkillBook, slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	return LoreSk.fx(b, slot, "stewardship.upkeep_mult", 1.0, "town")


## cloud SK: furnishing sets a house of `slot` may hold (furnish.max_sets + stewardship.max_sets_add, town scope).
static func max_sets_for(b: SkillBook, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return num("furnish.max_sets", 2) + int(round(LoreSk.fx(b, slot, "stewardship.max_sets_add", 0.0, "town")))


## cloud SK: the price of a furnishing set for `slot` (stewardship.furnish_price_mult, self).
static func furnish_price_for(b: SkillBook, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, int(round(float(num("furnish.price", 30)) * LoreSk.fx(b, slot, "stewardship.furnish_price_mult", 1.0))))


## cloud SK: weeks of owed upkeep before a house is repossessed (repossess_weeks + stewardship.grace_weeks_add, town).
static func grace_weeks_for(b: SkillBook, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return num("repossess_weeks", 3) + int(round(LoreSk.fx(b, slot, "stewardship.grace_weeks_add", 0.0, "town")))


## cloud SK: a lodger's weekly rent: base + per set (up to the sets the house may hold) + stewardship.rent_add (town).
static func rent_for(b: SkillBook, slot: int, sets: int) -> int:
	var zzt := Time.get_ticks_usec()
	return num("lodger.base_rent", 10) + num("lodger.rent_per_set", 6) * clampi(sets, 0, max_sets_for(b, slot)) \
		+ int(round(LoreSk.fx(b, slot, "stewardship.rent_add", 0.0, "town")))


# ------------------------------------------------------------------ per slot state

func _st(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		_slots[slot] = {"day0": -1, "weeks_done": 0, "homes": {}}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _st:475")
	return _slots[slot]


func home_state(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var homes: Dictionary = _st(slot)["homes"]
	zzt = LoadTrace.zz(zzt, "valley_homes.gd home_state:480")
	if not homes.has(bid):
		homes[bid] = {"sets": 0, "lodger": "", "weeks_late": 0, "seized": false, "pieces": [], "store": {}}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd home_state:482")
	return homes[bid]


func sets_of(slot: int, bid: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(home_state(slot, bid)["sets"]) if owner_of(bid) == slot else 0


func is_seized(slot: int, bid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return owner_of(bid) == slot and bool(home_state(slot, bid)["seized"])


## True when the door opens to `slot`: its owner, not under a repossession notice. Everyone else is refused.
func door_open_for(slot: int, bid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return owner_of(bid) == slot and not bool(home_state(slot, bid)["seized"])


func rent_of(slot: int, bid: int) -> int:
	var zzt := Time.get_ticks_usec()
	return rent_for(LoreSk.book(session), slot, sets_of(slot, bid))   # cloud SK: stewardship (rent_for)


func lodger_name(bid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var names: Array = (cfg().get("lodger", {}) as Dictionary).get("names", ["A lodger"])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd lodger_name:504")
	return String(names[posmod(bid, names.size())]) if not names.is_empty() else "A lodger"


## What a death leaves, told when the death itself has been read: the walked side waits before it says these. Not saved:
## the journal has the line at once. [{bid, door (what its door is to the slot, while the line holds), text}]
func take_later(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = _later.get(slot, [])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd take_later:511")
	_later.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd take_later:512")
	return out


func _say_later(slot: int, bid: int, door: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not _later.has(slot):
		_later[slot] = []
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _say_later:518")
	(_later[slot] as Array).append({"bid": bid, "door": door, "text": text})


func take_news(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = _news.get(slot, [])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd take_news:523")
	_news.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd take_news:524")
	return out


func _say(slot: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not _news.has(slot):
		_news[slot] = []
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _say:530")
	(_news[slot] as Array).append(text)


# ------------------------------------------------------------------ verbs

## An empty house of a country town that burnt and that no player owns: nobody sells a ruin. His own stays his.
func is_ruin_for_nobody(bid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return String((house_by_bid(bid).get("building", {}) as Dictionary).get("role", "")) == "ruin" and owner_of(bid) < 0


## Why the town would not sell house `bid` to `slot` now, in its own words ("" when it would): what buy() would answer.
func buy_refusal(slot: int, bid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_refusal:543")
	if book == null or house_by_bid(bid).is_empty() or is_ruin_for_nobody(bid):
		return word("why_not_for_sale")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_refusal:545")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_refusal:546")
	var no := book.purchase_refusal(slot, bid, standing_of(slot, bid))
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_refusal:547")
	return "" if no.is_empty() else _refusal_words(slot, bid, no)


func _refusal_words(slot: int, bid: int, res: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var err := String(res.get("error", ""))
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _refusal_words:552")
	var args := {"price": int(res.get("required_cp", deed(bid).get("deed_value", 0))), "have": int(res.get("available_cp", purse_of(slot))),
		"need": int(res.get("required_standing", 0)), "standing": int(res.get("current_standing", standing_of(slot, bid))), "error": err}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _refusal_words:554")
	var key := "why_" + err
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _refusal_words:555")
	return word(key, args) if (cfg().get("words", {}) as Dictionary).has(key) else word("why_other", args)


## Buys house `bid` for `slot`. {ok, text, error}.
func buy(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prog := _progression()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:561")
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:562")
	var h := house_by_bid(bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:563")
	if prog == null or book == null or h.is_empty() or is_ruin_for_nobody(bid):
		return {"ok": false, "error": "no_house", "text": word("why_not_for_sale")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:565")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:566")
	var res := prog.buy_property(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:567")
	if not bool(res.get("ok", false)):
		return {"ok": false, "error": String(res.get("error", "")), "text": _refusal_words(slot, bid, res)}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:569")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:570")
	_move_in(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:571")
	book.set_hearth_home(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:572")
	TownMemory.note(session, slot, int(h.get("sid", 0)), TownMemory.ALL, "house", String(h["label"]))
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy:573")
	return {"ok": true, "text": word("bought", {"label": String(h["label"])}), "receipt": res.get("receipt", {})}


## A house that is newly the slot's: its bare state, and the first of its weeks if it is their first house.
func _move_in(slot: int, bid: int) -> void:
	var zzt := Time.get_ticks_usec()
	_start_weeks(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _move_in:579")
	var hs := home_state(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _move_in:580")
	hs["sets"] = 0
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _move_in:581")
	hs["lodger"] = ""
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _move_in:582")
	hs["weeks_late"] = 0
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _move_in:583")
	hs["seized"] = false
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _move_in:584")
	hs["pieces"] = []
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _move_in:585")
	hs["store"] = {}


func _start_weeks(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _start_weeks:590")
	if int(st["day0"]) < 0:
		st["day0"] = today()
		st["weeks_done"] = 0


## Takes the house a will leaves to `slot`, for the town's tenth. The hearth stays where it is (a first house becomes it;
## sleeping there makes it the hearth, as in any house). {ok, text, error}.
## Why the owner may not do `act` ("claim" | "furnish" | "let" | "evict" | "pay") at the house now, in the house's own words; ""
## when they may. The one rule for each deed below and for its button (S12).
func refusal(slot: int, bid: int, act: String) -> String:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd refusal:601")
	if book == null or house_by_bid(bid).is_empty():
		return word("claim_refused" if act == "claim" else "locked")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd refusal:603")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd refusal:604")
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
	zzt = LoadTrace.zz(zzt, "valley_homes.gd refusal:620")
	if not door_open_for(slot, bid):
		return word("locked")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd refusal:622")
	var hs := home_state(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd refusal:623")
	if act == "furnish":
		var skb := LoreSk.book(session)   # cloud SK: stewardship's sets and price
		if int(hs["sets"]) >= max_sets_for(skb, slot):
			return word("furnish_full")
		var price := furnish_price_for(skb, slot)
		return "" if purse_of(slot) >= price else word("why_insufficient_coin", {"price": price, "have": maxi(0, purse_of(slot))})
	zzt = LoadTrace.zz(zzt, "valley_homes.gd refusal:629")
	if String(hs["lodger"]) != "":
		return word("lodger_in", {"lodger": String(hs["lodger"]), "rent": rent_of(slot, bid)})
	zzt = LoadTrace.zz(zzt, "valley_homes.gd refusal:631")
	return "" if fit_to_let(slot, bid) else word("let_needs_furnish")


func claim(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd claim:636")
	var h := house_by_bid(bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd claim:637")
	if book == null or h.is_empty():
		return {"ok": false, "error": "no_house", "text": word("claim_refused")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd claim:639")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd claim:640")
	var why := refusal(slot, bid, "claim")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd claim:641")
	var res := book.claim_inheritance(slot, bid, _tax_rate(), false, now_tick())
	zzt = LoadTrace.zz(zzt, "valley_homes.gd claim:642")
	if not bool(res.get("ok", false)):
		return {"ok": false, "error": String(res.get("error", "")), "text": why}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd claim:644")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd claim:645")
	_move_in(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd claim:646")
	return {"ok": true, "text": word("claimed", {"holder": holder_name(bid), "label": String(h["label"])}), "receipt": res.get("receipt", {})}


func set_hearth(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd set_hearth:651")
	return book.set_hearth_home(slot, bid) if book != null else {"ok": false}


## Buys one furnishing set (bounded by furnish.max_sets). {ok, text}.
func furnish(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var no := refusal(slot, bid, "furnish")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd furnish:657")
	if no != "" or not purse_move(slot, -furnish_price_for(LoreSk.book(session), slot)):
		return {"ok": false, "text": no}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd furnish:659")
	var hs := home_state(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd furnish:660")
	hs["sets"] = int(hs["sets"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_homes.gd furnish:661")
	return {"ok": true, "text": word("furnished"), "sets": int(hs["sets"])}


## Lets the spare room to a lodger (needs lodger.min_sets furnishing sets; one lodger a house). {ok, text}.
func let_room(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var no := refusal(slot, bid, "let")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd let_room:667")
	if no != "":
		return {"ok": false, "text": no}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd let_room:669")
	var hs := home_state(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd let_room:670")
	hs["lodger"] = lodger_name(bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd let_room:671")
	return {"ok": true, "text": word("lodger_in", {"lodger": String(hs["lodger"]), "rent": rent_of(slot, bid)})}


## A lodger looks for a furnished house: its front dressed, or enough pieces standing in it.
func fit_to_let(slot: int, bid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return sets_of(slot, bid) >= num("lodger.min_sets", 1) or pieces_of(slot, bid).size() >= num("lodger.min_pieces", 3)


# ------------------------------------------------------------------ the pieces inside

## One kind of furniture ({} for an unknown one): {price, model, word, the}.
static func piece_def(kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ((cfg().get("room", {}) as Dictionary).get("pieces", {}) as Dictionary).get(kind, {})


static func piece_kinds() -> Array:
	var zzt := Time.get_ticks_usec()
	return ((cfg().get("room", {}) as Dictionary).get("pieces", {}) as Dictionary).keys()


static func room_num(key: String, fallback: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float((cfg().get("room", {}) as Dictionary).get(key, fallback))


func pieces_of(slot: int, bid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return home_state(slot, bid)["pieces"] if owner_of(bid) == slot else []


func store_of(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return home_state(slot, bid)["store"] if owner_of(bid) == slot else {}


## Everything of his in the house, standing or put by (what room.max_pieces bounds).
func pieces_owned(slot: int, bid: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := pieces_of(slot, bid).size()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pieces_owned:705")
	for k: Variant in store_of(slot, bid).values():
		n += int(k)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pieces_owned:707")
	return n


## Buys one piece: it lies in the store until it is set down. {ok, text}.
func buy_piece(slot: int, bid: int, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := piece_def(kind)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_piece:713")
	if d.is_empty() or not door_open_for(slot, bid):
		return {"ok": false, "text": word("locked")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_piece:715")
	if pieces_owned(slot, bid) >= int(room_num("max_pieces", 12)):
		return {"ok": false, "text": word("room_full")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_piece:717")
	var have := purse_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_piece:718")
	if not purse_move(slot, -int(d["price"])):
		return {"ok": false, "text": word("room_poor", {"price": int(d["price"]), "have": maxi(0, have)})}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_piece:720")
	var st := store_of(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_piece:721")
	st[kind] = int(st.get(kind, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_homes.gd buy_piece:722")
	return {"ok": true, "text": word("room_bought", {"a": String(d["word"])})}


## Sets a stored piece down at `at` (cm from the sill) with `turn` quarter turns. The caller has seen that it fits.
func put_piece(slot: int, bid: int, kind: String, at: Vector3i, turn: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := store_of(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd put_piece:728")
	if int(st.get(kind, 0)) <= 0 or not door_open_for(slot, bid):
		return {"ok": false, "text": word("locked")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd put_piece:730")
	st[kind] = int(st[kind]) - 1
	zzt = LoadTrace.zz(zzt, "valley_homes.gd put_piece:731")
	if int(st[kind]) <= 0:
		st.erase(kind)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd put_piece:733")
	pieces_of(slot, bid).append({"k": kind, "x": at.x, "y": at.y, "z": at.z, "t": posmod(turn, 4)})
	zzt = LoadTrace.zz(zzt, "valley_homes.gd put_piece:734")
	return {"ok": true, "text": word("piece_set", {"the": String(piece_def(kind)["the"])})}


## Takes piece `i` up into the store. {ok, kind, text}.
func take_piece(slot: int, bid: int, i: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ps := pieces_of(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd take_piece:740")
	if i < 0 or i >= ps.size():
		return {"ok": false, "kind": "", "text": ""}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd take_piece:742")
	var kind := String((ps[i] as Dictionary)["k"])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd take_piece:743")
	ps.remove_at(i)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd take_piece:744")
	var st := store_of(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd take_piece:745")
	st[kind] = int(st.get(kind, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_homes.gd take_piece:746")
	return {"ok": true, "kind": kind, "text": word("piece_stored", {"the": String(piece_def(kind).get("the", kind))})}


## cloud SK act (stewardship.act_ahead): AHEAD_WEEKS of the lodger's rent now, for a quarter off; nothing comes in until
## they are lived out, and he is paid back what is left if he is turned out first. Saved (`ahead`: weeks still paid for).
const AHEAD_WEEKS := 4

func rent_ahead_of(slot: int, bid: int, weeks: int) -> int:
	var zzt := Time.get_ticks_usec()
	return roundi(float(rent_of(slot, bid) * weeks) * 0.75)


func may_ask_ahead(slot: int, bid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var hs := home_state(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd may_ask_ahead:759")
	return SkActs.has_act(session, slot, "stewardship.act_ahead") and String(hs["lodger"]) != "" and int(hs.get("ahead", 0)) == 0 and door_open_for(slot, bid)


func ask_ahead(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not may_ask_ahead(slot, bid):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ask_ahead:765")
	var hs := home_state(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ask_ahead:766")
	var n := rent_ahead_of(slot, bid, AHEAD_WEEKS)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ask_ahead:767")
	if not purse_move(slot, n):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ask_ahead:769")
	hs["ahead"] = AHEAD_WEEKS
	zzt = LoadTrace.zz(zzt, "valley_homes.gd ask_ahead:770")
	return {"ok": true, "paid": n, "text": SkActs.words(session, "act.stewardship.ahead.done", {"lodger": String(hs["lodger"]), "n": n})}


func evict(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hs := home_state(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd evict:775")
	var who := String(hs["lodger"])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd evict:776")
	if who == "":
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd evict:778")
	var no := refusal(slot, bid, "evict")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd evict:779")
	if no != "":
		return {"ok": false, "text": no}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd evict:781")
	purse_move(slot, -rent_ahead_of(slot, bid, int(hs.get("ahead", 0))))
	zzt = LoadTrace.zz(zzt, "valley_homes.gd evict:782")
	hs["ahead"] = 0
	zzt = LoadTrace.zz(zzt, "valley_homes.gd evict:783")
	hs["lodger"] = ""
	zzt = LoadTrace.zz(zzt, "valley_homes.gd evict:784")
	return {"ok": true, "text": word("lodger_out", {"lodger": who})}


## Pays the house's upkeep arrears (PropertyDeeds.settle_arrears) and lifts a repossession notice. {ok, text}.
func pay_arrears(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:790")
	var no := refusal(slot, bid, "pay")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:791")
	if no != "":
		return {"ok": false, "text": no}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:793")
	var owed := int(deed(bid).get("tax_arrears_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:794")
	var r := book.settle_arrears(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:795")
	if not bool(r.get("ok", false)):
		return {"ok": false, "text": word("locked")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:797")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:798")
	var hs := home_state(slot, bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:799")
	var was := bool(hs["seized"])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:800")
	hs["seized"] = false
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:801")
	hs["weeks_late"] = 0
	zzt = LoadTrace.zz(zzt, "valley_homes.gd pay_arrears:802")
	return {"ok": true, "text": word("paid_arrears_back" if was else "paid_arrears", {"owed": owed}), "paid": owed}


## The chest: money (MONEY_KEY) or one market good (GOOD_PREFIX + id) in (`put` true) or out. {ok, text}.
## The chest is the owner's ItemLedger container (PropertyDeeds.stash_deposit / stash_withdraw with the ledger bound):
## the money or goods move between the pack and the chest, and the one purse follows the ledger (ValleyPurse).
func stash_move(slot: int, bid: int, key: String, qty: int, put: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_move:810")
	if book == null or owner_of(bid) != slot or qty <= 0:
		return {"ok": false, "text": word("locked")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_move:812")
	var what := ""
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_move:813")
	var id := ""
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_move:814")
	if key == MONEY_KEY:
		what = VoiceWords.money(qty)
		id = PropertyDeeds.STASH_COIN_ID
	elif key.begins_with(GOOD_PREFIX):
		id = key.trim_prefix(GOOD_PREFIX)
		what = id.replace("_", " ")
	else:
		return {"ok": false, "text": word("empty_chest")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_move:822")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_move:823")
	var r := book.stash_deposit(slot, bid, id, qty) if put else book.stash_withdraw(slot, bid, id, qty)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_move:824")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_move:825")
	if not bool(r.get("ok", false)):
		if put and key == MONEY_KEY:
			return {"ok": false, "text": word("why_insufficient_coin", {"price": qty, "have": maxi(0, purse_of(slot))})}
		return {"ok": false, "text": word("empty_chest")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_move:829")
	return {"ok": true, "text": word("stored" if put else "taken", {"what": what})}


## One of the owner's single items into (`put`) or out of the chest. {ok, text}.
func stash_item(slot: int, bid: int, item_id: int, put: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_item:835")
	if book == null or owner_of(bid) != slot or book.item_ledger == null:
		return {"ok": false, "text": word("locked")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_item:837")
	var it := book.item_ledger.get_item(slot, item_id)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_item:838")
	var r := book.stash_put_item(slot, bid, item_id) if put else book.stash_take_item(slot, bid, item_id)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_item:839")
	if it == null or not bool(r.get("ok", false)):
		return {"ok": false, "text": word("chest_refused")}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_item:841")
	return {"ok": true, "text": word("stored" if put else "taken", {"what": it.display_name})}


## The chest's contents in the card's keys (MONEY_KEY, GOOD_PREFIX + good id); {} for a house the slot does not own.
func stash_of(slot: int, bid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if owner_of(bid) != slot:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_of:848")
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_of:849")
	var raw: Dictionary = book.stash_view(bid) if book != null else {}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_of:850")
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_of:851")
	for k: Variant in raw:
		var id := String(k)
		var key := MONEY_KEY if id == PropertyDeeds.STASH_COIN_ID else (id if id.begins_with(GOOD_PREFIX) else GOOD_PREFIX + id)
		out[key] = int(out.get(key, 0)) + int(raw[k])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd stash_of:855")
	return out


## The slot's houses in the walked town (bids, in data order).
func homes_of(slot: int) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_homes.gd homes_of:861")
	for site: String in _order:
		var bid := int((houses[site] as Dictionary)["bid"])
		if owner_of(bid) == slot:
			out.append(bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd homes_of:865")
	return out


# ------------------------------------------------------------------ the week

## Runs every week completed since the slot's first house up to `day` (Chronicle day). Returns the weeks run.
func reckon(slot: int, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	if int((_slots.get(slot, {}) as Dictionary).get("day0", -1)) < 0:
		if homes_of(slot).is_empty():
			return 0
		_start_weeks(slot)     # a house that came by another way (an heir's succession takes an open will by itself)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd reckon:876")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "valley_homes.gd reckon:877")
	var due := (day - int(st["day0"])) / DAYS_PER_WEEK
	zzt = LoadTrace.zz(zzt, "valley_homes.gd reckon:878")
	var todo := due - int(st["weeks_done"])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd reckon:879")
	if todo <= 0:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_homes.gd reckon:881")
	var cap := num("max_catchup_weeks", 4)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd reckon:882")
	if todo > cap:
		st["weeks_done"] = due - cap      # weeks beyond the cap are not charged (bounded catch-up)
		todo = cap
	zzt = LoadTrace.zz(zzt, "valley_homes.gd reckon:885")
	for _w in todo:
		_week(slot)
		st["weeks_done"] = int(st["weeks_done"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_homes.gd reckon:888")
	return todo


func _week(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var book := deeds_book()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:893")
	if book == null or not book.has_slot(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:895")
	var charge: Array = []
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:896")
	for bid: int in homes_of(slot):
		var hs := home_state(slot, bid)
		var label := String(house_by_bid(bid).get("label", ""))
		if bool(hs["seized"]):
			continue
		if String(hs["lodger"]) != "" and int(hs.get("ahead", 0)) > 0:
			hs["ahead"] = int(hs["ahead"]) - 1      # cloud SK act: he has paid for this week already
		elif String(hs["lodger"]) != "":
			var rent := rent_of(slot, bid)
			purse_move(slot, rent)
			_say(slot, word("week_rent", {"lodger": String(hs["lodger"]), "rent": rent, "label": label}))
		charge.append(bid)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:908")
	if charge.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:910")
	_reconcile(slot)
	# cloud SK: the owner's stewardship.upkeep_mult scales this week's charge (PropertyDeeds reads its own multiplier).
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:912")
	var skb := LoreSk.book(session)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:913")
	var mult0 := book.property_upkeep_mult
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:914")
	book.property_upkeep_mult = mult0 * upkeep_mult_for(skb, slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:915")
	var res := book.run_upkeep_cycle(slot, 1, charge)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:916")
	book.property_upkeep_mult = mult0
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:917")
	_reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:918")
	var late: Array = res.get("delinquent_buildings", [])
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:919")
	var limit := grace_weeks_for(skb, slot)   # cloud SK: stewardship.grace_weeks_add
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _week:920")
	for bid2: int in charge:
		var hs2 := home_state(slot, bid2)
		var label2 := String(house_by_bid(bid2).get("label", ""))
		var owed := int(deed(bid2).get("tax_arrears_cp", 0))
		if not late.has(bid2):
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
	var zzt := Time.get_ticks_usec()
	return "PLYR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slots.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd on_leave_slot:958")
	_news.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd on_leave_slot:959")
	_later.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0 or not _slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd to_dict:965")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "valley_homes.gd to_dict:966")
	var homes: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd to_dict:967")
	var ks: Array = (st["homes"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd to_dict:968")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd to_dict:969")
	for k: Variant in ks:
		var hs: Dictionary = (st["homes"] as Dictionary)[k]
		homes[str(int(k))] = {"sets": int(hs["sets"]), "lodger": String(hs["lodger"]), "weeks_late": int(hs["weeks_late"]), "seized": bool(hs["seized"]),
			"pieces": (hs["pieces"] as Array).duplicate(true), "store": (hs["store"] as Dictionary).duplicate()}
		if int(hs.get("ahead", 0)) > 0:
			homes[str(int(k))]["ahead"] = int(hs["ahead"])       # cloud SK act: only when there is any (old saves unchanged)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd to_dict:975")
	return {"schema_version": SCHEMA_VERSION, "day0": int(st["day0"]), "weeks_done": int(st["weeks_done"]), "homes": homes}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (slot is int):
		return {"ok": false, "error": "PLYR.valley_homes needs a slot"}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd from_dict:981")
	var s := int(slot)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd from_dict:982")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].valley_homes is not a Dictionary" % s}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd from_dict:984")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "valley_homes.gd from_dict:985")
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd from_dict:988")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("homes") is Dictionary):
		return {"ok": false, "error": "PLYR[%d].valley_homes: bad schema" % s}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd from_dict:990")
	var homes: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd from_dict:991")
	var max_sets := num("furnish.max_sets", 2)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd from_dict:992")
	for k: Variant in (dd["homes"] as Dictionary).keys():
		var hv: Variant = (dd["homes"] as Dictionary)[k]
		if not (hv is Dictionary) or not String(k).is_valid_int():
			return {"ok": false, "error": "PLYR[%d].valley_homes: bad home" % s}
		var hd: Dictionary = hv
		homes[String(k).to_int()] = {"sets": clampi(int(hd.get("sets", 0)), 0, max_sets), "lodger": String(hd.get("lodger", "")),
			"weeks_late": maxi(0, int(hd.get("weeks_late", 0))), "seized": bool(hd.get("seized", false)), "ahead": clampi(int(hd.get("ahead", 0)), 0, AHEAD_WEEKS),
			"pieces": [], "store": {}}
		_read_pieces(homes[String(k).to_int()], hd)
	zzt = LoadTrace.zz(zzt, "valley_homes.gd from_dict:1001")
	_slots[s] = {"day0": int(dd.get("day0", -1)), "weeks_done": maxi(0, int(dd.get("weeks_done", 0))), "homes": homes}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd from_dict:1002")
	return {"ok": true, "error": ""}


## The furniture of a saved home (absent in older saves: a bare room). A kind no longer in the data is let go; never more
## than the house may hold.
static func _read_pieces(into: Dictionary, hd: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var left := int(room_num("max_pieces", 12))
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_pieces:1009")
	var ps: Variant = hd.get("pieces")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_pieces:1010")
	for p_v: Variant in (ps as Array) if ps is Array else []:
		var p: Dictionary = p_v if p_v is Dictionary else {}
		if left > 0 and not piece_def(String(p.get("k", ""))).is_empty():
			(into["pieces"] as Array).append({"k": String(p["k"]), "x": clampi(int(p.get("x", 0)), -2000, 2000), "y": clampi(int(p.get("y", 0)), -200, 1000),
				"z": clampi(int(p.get("z", 0)), -200, 2000), "t": posmod(int(p.get("t", 0)), 4)})
			left -= 1
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_pieces:1016")
	var st: Variant = hd.get("store")
	zzt = LoadTrace.zz(zzt, "valley_homes.gd _read_pieces:1017")
	for k: Variant in (st as Dictionary) if st is Dictionary else {}:
		var n := mini(left, int((st as Dictionary)[k]))
		if n > 0 and not piece_def(String(k)).is_empty():
			(into["store"] as Dictionary)[String(k)] = n
			left -= n


func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_homes.gd state_hash:1026")
	var ks: Array = _slots.keys()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd state_hash:1027")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "valley_homes.gd state_hash:1028")
	for k: Variant in ks:
		out[str(int(k))] = to_dict(int(k))
	zzt = LoadTrace.zz(zzt, "valley_homes.gd state_hash:1030")
	return RealmRng.hash_variant(out)
