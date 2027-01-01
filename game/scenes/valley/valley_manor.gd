class_name ValleyManor
extends RefCounted
## P5 "your place in the world at personal scale" (GAME_PLAN 4.9 Property): a ManorEstateSim estate the player owns
## in the live valley, tied to the valley's Chronicle settlement, living on the Chronicle's days.
##   Acquire  at the Royal Assize & Exchequer waystone (its card), through the property path: the estate is
##            registered with ProgressionWorld.property_deeds and bought with PropertyDeeds.purchase_property, so the
##            one purse (ValleyPurse) pays and the deed stands on the P page (label carrying the live numbers).
##            A lord's manor asks the rank verb `hold_manor` (Sworn) of the realm that holds the town.
##   Daily    (LivingClock.day_rolled) a raid roll on the counter RNG (RealmRng STREAM_MON_RAID, key = estate,
##            Chronicle day): the risk and the raiders' strength come from hostile hosts near the town
##            (Chronicle get_parties), its unrest and a siege, times player.manor_raid_rate. The watchman
##            (ManorEstateSim.resolve_night_raid) or the realm's levy (rank verb call_levy, Warden) defends.
##   Weekly   ManorEstateSim.tick_weekly with the valley's weather, rent valued at the Chronicle price board (grain
##            index), tenant produce sold at the valley market's grain price (player.manor_produce_scale), tax from
##            the realm (the realm's own rate when Chronicle exposes get_realm_policy, else the settlement's rate +
##            player.manor_war_tax per war); staff wages paid from the player's purse when it can (else the
##            estate's treasury). One steward's balance sheet per week through the NoticeFeed.
##   Saves    a GameSession subsystem ("manor", ECON chunk, mixed): section 255 the sim's counters and settlement
##            roll, each slot's section its own estates, retainers and the wrapper's numbers (per-slot isolation).
## Strictly per player slot; no singletons; no randf/randi (RealmRng counter draws only); nouns from data.

const SUB_NAME := "manor"
const SCHEMA_VERSION := 1
const DATA_PATH := "progression/manor_live.json"
const CHOICE_PREFIX := "manor_"
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const TICKS_PER_DAY := 1440
const DAYS_PER_WEEK := 7
const MAX_DAYS_PER_ROLL := 14            # a long sleep rolls at most two weeks of raids (bounded cost)
const BP := 10000

static var _cfg: Dictionary = {}

var session: Object = null               # ValleySession (duck-typed)
var sim: ManorEstateSim = null
var meta: Dictionary = {}                # estate_id -> {building_id, days, levy_until_day, levy_defence, base_tax_bp, last: {...}, risk_bp, raids_rolled}
var last_day_usec := 0
var max_day_usec := 0
var _pending: Dictionary = {}            # staged snapshot while a load lands
var _tick_override := -1                 # the tick a sliced day began at, while its steps run


static func live_cfg() -> Dictionary:
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"tiers": [], "raid": {}, "words": {}}
	return _cfg


static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((live_cfg().get("words", {}) as Dictionary).get(key, key)), args)


# ------------------------------------------------------------------ registry

static func register(p_session: Object) -> ValleyManor:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is ValleyManor:
		(cur as ValleyManor).session = p_session
		return cur as ValleyManor
	var m := ValleyManor.new()
	m.session = p_session
	gs.register_subsystem(SUB_NAME, m)
	return m


static func of(p_session: Object) -> ValleyManor:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is ValleyManor:
		return cur as ValleyManor
	return register(p_session)


# ------------------------------------------------------------------ session helpers

func _chronicle() -> Object:
	return session.get(&"chronicle") as Object if session != null else null


func now_tick() -> int:
	if _tick_override >= 0:
		return _tick_override               # a sliced day runs at the tick it began (day_step)
	var ch := _chronicle()
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0


func today() -> int:
	return now_tick() / TICKS_PER_DAY


func _rank() -> ValleyRankVerbs:
	return ValleyRankVerbs.of(session)


func place_of(slot: int) -> int:
	return _rank().place_of(slot)


func _surfaces() -> ValleySurfaces:
	var s: Variant = session.get(&"surfaces")
	return s as ValleySurfaces if s is ValleySurfaces else null


func _deeds_book() -> PropertyDeeds:
	var prog: Variant = session.get(&"progression")
	return (prog as ProgressionWorld).property_deeds if prog is ProgressionWorld else null


func _reconcile(slot: int) -> void:
	var purse: Variant = session.get(&"purse")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)
	var deeds: Variant = session.get(&"deeds")
	if deeds is Object and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)


## The slot's purse (the authority), after carrying every mirror's change into it.
func purse_of(slot: int) -> int:
	var surf := _surfaces()
	if surf == null or not surf.has_player(slot):
		return -1
	var purse: Variant = session.get(&"purse")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)
	return surf.coin_of(slot)


## Moves `delta` copper in or out of the slot's purse (refuses a debit it cannot pay). True when done.
func purse_move(slot: int, delta: int) -> bool:
	var have := purse_of(slot)
	if have < 0 or have + delta < 0:
		return false
	_surfaces().credit_coin(slot, delta)
	_reconcile(slot)
	return true


func ensure_sim() -> ManorEstateSim:
	if sim == null:
		var ch := _chronicle()
		var year := int(ch.call(&"get_year")) if ch != null and ch.has_method(&"get_year") else 100
		sim = ManorEstateSim.new(int(session.get(&"world_seed")), maxi(1440, now_tick()), maxi(1, year))
		if ch != null:
			sim.bind_chronicle(ch)
	var nf: Variant = session.get(&"notice_feed")
	if nf is NoticeFeed and sim.notice_feed != nf:
		sim.notice_feed = nf as NoticeFeed
	return sim


func _sim_index_of(sid: int) -> int:
	for i in sim.settlements.size():
		if int((sim.settlements[i] as Dictionary).get("chronicle_settlement_id", 0)) == sid:
			return i
	return -1


func _ensure_sim_slot(slot: int) -> void:
	if not sim.is_slot_active(slot):
		var gs: GameSession = session.get(&"game_session") as GameSession
		var pid := int(gs.slots.person_of(slot)) if gs != null and gs.slots.is_active(slot) else 1000 + slot
		sim.join_slot(slot, pid, PlayerWords.name_for(slot), 0, String(session.call(&"settlement_culture", place_of(slot))) if session.has_method(&"settlement_culture") else "hearthfolk")


## The estates the slot owns (sorted ids).
func estates_of(slot: int) -> Array[int]:
	var out: Array[int] = []
	if sim == null:
		return out
	for eid: int in sim.list_estate_ids():
		var e: Dictionary = sim.estates[eid]
		if int(e.get("owner_slot", -1)) == slot and not bool(e.get("sold", false)):
			out.append(eid)
	return out


## The slot's estate in the place it stands (0 when none).
func estate_here(slot: int) -> int:
	var sid := place_of(slot)
	for eid: int in estates_of(slot):
		if int((sim.estates[eid] as Dictionary).get("chronicle_settlement_id", 0)) == sid:
			return eid
	return 0


func _tier_row(tier_id: String) -> Dictionary:
	for t: Variant in (live_cfg().get("tiers", []) as Array):
		if String((t as Dictionary).get("tier", "")) == tier_id:
			return t as Dictionary
	return {}


# ------------------------------------------------------------------ acquire, staff, treasury, levy

## Why the clerk would refuse the card's choice `c` ("buy_<tier>", "hire_<role>", "collect", "levy") to `slot` now:
## {ok false, error, reason_text}; {} when he would not. The one rule for the deed and for its button (S12).
func refusal(slot: int, c: String) -> Dictionary:
	ensure_sim()
	var eid := estate_here(slot)
	if c.begins_with("buy_"):
		var row := _tier_row(c.substr(4))
		if row.is_empty() or not ManorEstateSim.ESTATE_TIERS.has(c.substr(4)):
			return {"ok": false, "error": "unknown_tier", "reason_text": ScreenWords.w("valley.manor.there_is_no_such_holding")}
		if eid != 0:
			return {"ok": false, "error": "already_hold", "reason_text": word("already", {"estate": String((sim.estates[eid] as Dictionary)["name"])})}
		var verb := String(row.get("rank_verb", ""))
		if verb != "":
			var g := _rank().gate(slot, verb)
			if not bool(g.get("ok", false)):
				return {"ok": false, "error": String(g.get("reason", "rank")), "reason_text": String(g.get("reason_text", "")), "gate": g}
		if _place_index(place_of(slot)) < 0:
			return {"ok": false, "error": "no_place", "reason_text": word("no_place")}
		var short := _short_of(slot, int((ManorEstateSim.ESTATE_TIERS[c.substr(4)] as Dictionary)["deed_price_cp"]))
		if not short.is_empty():
			return short
		var book := _deeds_book()
		if book == null or not book.has_slot(slot):
			return {"ok": false, "error": "no_property_book", "reason_text": ScreenWords.w("valley.manor.the_exchequer_cannot_find_your")}
		return {}
	if c == "levy":
		var lg := _rank().gate(slot, "call_levy")
		if not bool(lg.get("ok", false)):
			return {"ok": false, "error": String(lg.get("reason", "rank")), "reason_text": String(lg.get("reason_text", "")), "gate": lg}
	if eid == 0:
		return {"ok": false, "error": "no_estate", "reason_text": word("no_estate")}
	if c.begins_with("hire_"):
		if not ManorEstateSim.RETAINER_ROLES.has(c.substr(5)):
			return {"ok": false, "error": "unknown_role", "reason_text": ScreenWords.w("valley.manor.there_is_no_such_post")}
		return _short_of(slot, int((ManorEstateSim.RETAINER_ROLES[c.substr(5)] as Dictionary)["hire_fee_cp"]))
	if c == "sell" and not (sim.estates[eid]["mounted_heirlooms"] as Dictionary).is_empty():
		return {"ok": false, "error": "heirlooms", "reason_text": word("sell_heirlooms")}
	if c == "debt":
		return _short_of(slot, debt_of(eid)) if debt_of(eid) > 0 else {"ok": false, "error": "no_debt", "reason_text": ""}
	if c == "collect" and int((sim.estates[eid] as Dictionary)["treasury_cp"]) <= 0:
		return {"ok": false, "error": "empty", "reason_text": ScreenWords.w("valley.manor.the_treasury_is_empty")}
	return {}


func _short_of(slot: int, price: int) -> Dictionary:
	var have := purse_of(slot)
	return {} if have >= price else {"ok": false, "error": "insufficient_coin", "reason_text": word("no_coin", {"price": price, "have": maxi(0, have)})}


## The sim's row of settlement `sid`, asked of the Chronicle once more when it is not there yet; -1 for none.
func _place_index(sid: int) -> int:
	var idx := _sim_index_of(sid)
	if idx < 0:
		sim.bind_chronicle(_chronicle())
		idx = _sim_index_of(sid)
	return idx


## Buys the deed to an estate of `tier_id` in the slot's place through the property path. {ok, estate_id, ...} or
## {ok: false, error, reason_text}.
func acquire(slot: int, tier_id: String) -> Dictionary:
	var no := refusal(slot, "buy_" + tier_id)
	if not no.is_empty():
		return no
	var row := _tier_row(tier_id)
	var sid := place_of(slot)
	var idx := _place_index(sid)
	var price := int((ManorEstateSim.ESTATE_TIERS[tier_id] as Dictionary)["deed_price_cp"])
	var book := _deeds_book()
	_ensure_sim_slot(slot)
	(sim.slots[slot] as Dictionary)["coin_cp"] = price          # the sim's own purse carries exactly the price
	sim.current_tick = maxi(sim.current_tick, now_tick())
	var res := sim.purchase_deed(slot, tier_id, idx, "")
	if not bool(res.get("ok", false)):
		(sim.slots[slot] as Dictionary)["coin_cp"] = 0
		return {"ok": false, "error": String(res.get("error", "refused")), "reason_text": String(res.get("error", ScreenWords.w("valley.manor.the_clerk_refuses")))}
	var eid := int(res["estate_id"])
	var est: Dictionary = sim.estates[eid]
	# The property path: the estate as a dwelling on the deeds roll, bought with the deeds purse (ValleyPurse mirror).
	var lot_c: Dictionary = live_cfg().get("lot", {})
	var seq := sim.next_estate_seq
	var x0 := int(lot_c.get("origin_x", 40000000)) + seq * int(lot_c.get("stride", 256))
	var z0 := int(lot_c.get("origin_z", 40000000))
	var sz := int(lot_c.get("size", 128))
	var bid := int(live_cfg().get("building_id_base", 9000000000)) + seq
	var reg := book.register_property({
		"building_id": bid, "settlement_id": sid, "settlement_name": String(est["settlement_name"]),
		"label": String(est["name"]), "building_type": String(row.get("dwelling", "cottage")),
		"culture": String(est.get("culture_id", "hearthfolk")), "lot": [x0, z0, x0 + sz, z0 + sz],
		"storeys": int(row.get("storeys", 1)), "plan_seed": eid & 0x7FFFFFFF, "condition": "new", "deed_value": price,
		"upkeep_cp": int(est["base_upkeep_cp"]) * 4, "min_standing": 0, "available_for_sale": true,
		"storage_chest_id": "estate_%s" % RealmRng.to_hex64(eid), "npc_owner_id": 0,
	})
	_reconcile(slot)
	var bought := book.purchase_property(slot, bid, 0, now_tick()) if bool(reg.get("ok", false)) else reg
	if not bool(bought.get("ok", false)):
		sim.estates.erase(eid)
		((sim.slots[slot] as Dictionary)["owned_estate_ids"] as Array).erase(eid)
		if bool(reg.get("ok", false)):
			book.properties.erase(bid)
		return {"ok": false, "error": "deed_refused", "reason_text": String(bought.get("error", ScreenWords.w("valley.manor.the_deed_was_refused")))}
	_reconcile(slot)
	meta[eid] = {"building_id": bid, "days": 0, "levy_until_day": -1, "levy_defence": 0,
		"base_tax_bp": int(est["tax_rate_bp"]), "risk_bp": 0, "strength": 0, "raids_rolled": 0, "weeks": 0, "last": {}}
	_seat(slot, eid)
	_refresh_live_numbers(eid)
	_sync_page(eid)
	return {"ok": true, "estate_id": eid, "building_id": bid, "price_cp": price, "estate": est.duplicate(true),
		"purse": purse_of(slot)}


# ------------------------------------------------------------------ the estate's house, its end (lane N, docs/cloud/n/reach/wishes.md)

## Planted faults for the tests: "paper" (an estate without a house, as it was), "never_lost" (debts have no end).
static var planted := ""


func _homes() -> ValleyHomes:
	return ValleyHomes.of(session)


## The house that goes with the estate: an empty one of its town, his from the day of the deed. None stands empty: the estate is
## land and rents alone, and the house is looked for again whenever its books are opened.
func _seat(slot: int, eid: int) -> void:
	var h := _homes()
	if h == null or not meta.has(eid) or planted == "paper" or (int(meta[eid].get("seat", 0)) != 0 and h.owner_of(int(meta[eid]["seat"])) == slot):
		return
	var sid := int((sim.estates[eid] as Dictionary)["chronicle_settlement_id"])
	var row := h.empty_house(0 if sid == h.hub_settlement_id() else sid)
	if not row.is_empty() and h.give_with_estate(slot, int(row["bid"])):
		meta[eid]["seat"] = int(row["bid"])


## The house of estate `eid` ({}: it has none).
func seat_of(eid: int) -> Dictionary:
	var bid := int((meta.get(eid, {}) as Dictionary).get("seat", 0))
	return _homes().house_by_bid(bid) if bid != 0 and _homes() != null else {}


## The estate house `bid` goes with, 0 for none.
func estate_of_house(slot: int, bid: int) -> int:
	for eid: int in estates_of(slot):
		if int((meta.get(eid, {}) as Dictionary).get("seat", 0)) == bid:
			return eid
	return 0


func debt_of(eid: int) -> int:
	return maxi(0, -int((sim.estates[eid] as Dictionary)["treasury_cp"]))


## What the clerk pays for the deed today, the treasury in it or its debt out of it.
func worth_of(eid: int) -> int:
	var est: Dictionary = sim.estates[eid]
	var whole := (int(est["roof_integrity_bp"]) + int(est["masonry_integrity_bp"])) / 2
	return maxi(0, int((ManorEstateSim.ESTATE_TIERS[String(est["tier_id"])] as Dictionary)["deed_price_cp"]) * int(live_cfg().get("sale_bp", 5500)) / BP * whole / BP + int(est["treasury_cp"]))


func sell(slot: int) -> Dictionary:
	var no := refusal(slot, "sell")
	if not no.is_empty():
		return no
	var eid := estate_here(slot)
	var sum := worth_of(eid)
	var called := String((sim.estates[eid] as Dictionary)["name"])
	_end(slot, eid)
	purse_move(slot, sum)
	return {"ok": true, "sum": sum, "estate_name": called}


## Coin of his own against the estate's debt.
func pay_debt(slot: int) -> Dictionary:
	var no := refusal(slot, "debt")
	if not no.is_empty():
		return no
	var eid := estate_here(slot)
	var owed := debt_of(eid)
	purse_move(slot, -owed)
	(sim.estates[eid] as Dictionary)["treasury_cp"] = 0
	meta[eid]["short"] = 0
	_sync_page(eid)
	return {"ok": true, "paid": owed}


## The deed leaves his hands: the household is let go, the reeve comes no more, the house goes with the land.
func _end(slot: int, eid: int) -> void:
	var est: Dictionary = sim.estates[eid]
	for rid: Variant in (est["retainer_ids"] as Array).duplicate():
		if bool(sim.get_retainer(int(rid)).get("active", false)):
			sim.dismiss_retainer(slot, eid, int(rid))
	var m: Dictionary = meta[eid]
	if int(m.get("seat", 0)) != 0 and _homes() != null:
		_homes().take_back(slot, int(m["seat"]))
	m.erase("dues")
	m["seat"] = 0
	est["mounted_heirlooms"] = {}
	est["treasury_cp"] = 0
	sim.sell_deed(slot, eid)
	(sim.slots[slot] as Dictionary)["coin_cp"] = 0             # the price goes into the one purse (sell)
	_reconcile(slot)
	_deeds_book().release(slot, int(m["building_id"]), 0)
	_deeds_book().properties.erase(int(m["building_id"]))
	_reconcile(slot)


## After a week's reckoning: books in the red are counted, told, and after lose.weeks of them the exchequer takes the deed.
func _count_debt(eid: int) -> void:
	var m: Dictionary = meta[eid]
	var owner := int((sim.estates[eid] as Dictionary)["owner_slot"])
	var most := int((live_cfg().get("lose", {}) as Dictionary).get("weeks", 4))
	m["short"] = int(m.get("short", 0)) + 1 if debt_of(eid) > 0 else 0
	if int(m["short"]) == 0 or planted == "never_lost":
		return
	var said := {"estate": String((sim.estates[eid] as Dictionary)["name"]), "owed": debt_of(eid), "weeks": most - int(m["short"])}
	if int(m["short"]) < most:
		_notice(owner, "event.Judgement", word("debt_warned", said), 0.85)
		return
	_end(owner, eid)
	_notice(owner, "event.Judgement", word("debt_lost", said), 0.95)


## Hires a retainer (steward, cook, watchman, groom) for the slot's estate here; the fee from the purse.
func hire(slot: int, role: String) -> Dictionary:
	var no := refusal(slot, "hire_" + role)
	if not no.is_empty():
		return no
	var eid := estate_here(slot)
	var fee := int((ManorEstateSim.RETAINER_ROLES[role] as Dictionary)["hire_fee_cp"])
	(sim.slots[slot] as Dictionary)["coin_cp"] = fee
	sim.current_tick = maxi(sim.current_tick, now_tick())
	var res := sim.hire_retainer(slot, eid, role)
	(sim.slots[slot] as Dictionary)["coin_cp"] = 0
	if not bool(res.get("ok", false)):
		return {"ok": false, "error": String(res.get("error", "refused")), "reason_text": String(res.get("error", ScreenWords.w("valley.manor.no_one_will_take_the_post"))).replace("_", " ")}
	purse_move(slot, -fee)
	_sync_page(eid)
	return res


## Moves the estate's treasury into the slot's purse.
func collect(slot: int) -> Dictionary:
	var no := refusal(slot, "collect")
	if not no.is_empty():
		return no
	var eid := estate_here(slot)
	var est: Dictionary = sim.estates[eid]
	var amt := int(est["treasury_cp"])
	est["treasury_cp"] = 0
	purse_move(slot, amt)
	_sync_page(eid)
	return {"ok": true, "collected_cp": amt, "purse": purse_of(slot)}


## Spec G063: what a caravan on the road between `from_sid` and `to_sid` owes the slot as lord of land at either end:
## {eid, sum}, {} when he holds none there or the traders carry nothing worth asking for (they remember the last ones).
func road_due(slot: int, from_sid: int, to_sid: int, guards: int) -> Dictionary:
	var c: Dictionary = live_cfg().get("road_due", {})
	for eid: int in estates_of(slot):
		if not int((sim.estates[eid] as Dictionary).get("chronicle_settlement_id", 0)) in [from_sid, to_sid]:
			continue
		var sum := mini(int(c["cp"]) + int(c["cp_per_guard"]) * maxi(0, guards), int(c["most"])) >> mini(_road_dues(eid).size(), 8)
		if sum >= int(c["least"]):
			return {"eid": eid, "sum": sum}
	return {}


## The days on which a road due was taken for this land, those that still count.
func _road_dues(eid: int) -> Array:
	var since := today() - int((live_cfg().get("road_due", {}) as Dictionary)["days"])
	return ((meta.get(eid, {}) as Dictionary).get("road_dues", []) as Array).map(func(d: Variant) -> int: return int(d)).filter(func(d: int) -> bool: return d > since)


## Takes it: into the chest of the land it is owed to, as the rents are.
func take_road_due(due: Dictionary) -> void:
	var eid := int(due["eid"])
	var days := _road_dues(eid)
	days.append(today())
	(meta[eid] as Dictionary)["road_dues"] = days
	(sim.estates[eid] as Dictionary)["treasury_cp"] = int((sim.estates[eid] as Dictionary)["treasury_cp"]) + int(due["sum"])
	_sync_page(eid)


## Rank verb call_levy (Warden): the realm's levy garrisons the slot's estate here for player.levy_days days.
func call_levy(slot: int) -> Dictionary:
	var no := refusal(slot, "levy")
	if not no.is_empty():
		return no
	var g := _rank().gate(slot, "call_levy")
	var eid := estate_here(slot)
	var days := int(RankPrivileges.knob(session, "player.levy_days", 7))
	var m: Dictionary = meta[eid]
	m["levy_until_day"] = today() + days
	m["levy_defence"] = int(RankPrivileges.verb("call_levy").get("levy_defence", 70))
	var text := word("levy_on", {"realm": _rank().realm_name(String(g["faction"])), "estate": String((sim.estates[eid] as Dictionary)["name"]),
		"until": int(m["levy_until_day"]), "defence": int(m["levy_defence"])})
	_notice(slot, "event.OfficeGranted", text, 0.7)
	_sync_page(eid)
	return {"ok": true, "until_day": int(m["levy_until_day"]), "defence": int(m["levy_defence"]), "text": text}


# ------------------------------------------------------------------ the Chronicle's numbers

func _settlement_row(sid: int) -> Dictionary:
	var ch := _chronicle()
	if ch == null:
		return {}
	for s_v: Variant in ch.call(&"get_settlements"):
		if int((s_v as Dictionary).get("id", 0)) == sid:
			return s_v as Dictionary
	return {}


func _realm_row(rid: int) -> Dictionary:
	var ch := _chronicle()
	if ch == null or rid == 0:
		return {}
	for r_v: Variant in ch.call(&"get_realms"):
		if int((r_v as Dictionary).get("id", 0)) == rid:
			return r_v as Dictionary
	return {}


## Today's raid risk (bp per day) and raiders' strength at estate `eid`, from the Chronicle.
func raid_outlook(eid: int) -> Dictionary:
	var est: Dictionary = sim.estates[eid]
	var sid := int(est["chronicle_settlement_id"])
	var srow := _settlement_row(sid)
	var rc: Dictionary = live_cfg().get("raid", {})
	var owner := int(srow.get("owner", 0))
	var sx := int(srow.get("x", 0))
	var sz := int(srow.get("z", 0))
	var radius := int(live_cfg().get("hostile_radius_vox", 2400))
	var hostile := 0
	var troops := 0
	var ch := _chronicle()
	if ch != null:
		for p_v: Variant in ch.call(&"get_parties"):
			var p: Dictionary = p_v
			if String(p.get("kind", "")) == "caravan" or int(p.get("owner", 0)) == owner:
				continue
			var dx := int(p.get("x", 0)) - sx
			var dz := int(p.get("z", 0)) - sz
			if dx * dx + dz * dz <= radius * radius:
				hostile += 1
				troops += int(p.get("troops", 0))
	var unrest_bp := int(round(clampf(float(srow.get("unrest", 0.0)), 0.0, 1.0) * float(BP)))
	var besieged := bool(srow.get("besieged", false))
	var risk := int(rc.get("base_daily_bp", 60)) + hostile * int(rc.get("per_hostile_party_bp", 300)) \
		+ troops * int(rc.get("per_100_troops_bp", 40)) / 100 + unrest_bp * int(rc.get("unrest_bp", 1200)) / BP \
		+ (int(rc.get("besieged_bp", 2500)) if besieged else 0)
	var scale := float(RankPrivileges.knob(session, "player.manor_raid_rate", 1.0))
	risk = clampi(int(round(float(risk) * maxf(0.0, scale))), 0, int(rc.get("max_daily_bp", 5000)))
	var strength := clampi(int(rc.get("strength_base", 45)) + troops * int(rc.get("strength_per_100_troops", 6)) / 100
		+ unrest_bp * int(rc.get("strength_unrest", 40)) / BP, 1, int(rc.get("strength_max", 160)))
	return {"risk_bp": risk, "strength": strength, "hostile_parties": hostile, "hostile_troops": troops,
		"unrest_bp": unrest_bp, "besieged": besieged, "owner": owner}


## Re-reads the estate's grain index (price board), tax rate (realm) and realm from the Chronicle, and its raid outlook.
func _refresh_live_numbers(eid: int) -> void:
	_refresh_prices_tax(eid)
	_refresh_outlook(eid)


## The grain index, realm and tax part of _refresh_live_numbers.
func _refresh_prices_tax(eid: int) -> void:
	var est: Dictionary = sim.estates[eid]
	var m: Dictionary = meta[eid]
	var sid := int(est["chronicle_settlement_id"])
	if session.has_method(&"price_board"):
		var pb: Dictionary = session.call(&"price_board", sid)
		for r: Dictionary in pb.get("goods", []):
			if String(r.get("theme_id", "")) == String((live_cfg().get("produce", {}) as Dictionary).get("good", "grain")):
				est["grain_index_bp"] = clampi(int(round(float(r.get("index_ratio", 1.0)) * float(BP))), 2500, 40000)
	var srow := _settlement_row(sid)
	var rid := int(srow.get("owner", est.get("chronicle_realm_id", 0)))
	var realm := _realm_row(rid)
	if not realm.is_empty():
		est["chronicle_realm_id"] = rid
		est["realm_name"] = String(realm.get("name", est.get("realm_name", "")))
	var tax := int(m.get("base_tax_bp", est["tax_rate_bp"]))
	var ch := _chronicle()
	if ch != null and ch.has_method(&"get_realm_policy") and rid != 0:
		var pol: Variant = ch.call(&"get_realm_policy", rid)
		if pol is Dictionary and (pol as Dictionary).has("tax_rate"):
			tax = clampi(int(round(float((pol as Dictionary)["tax_rate"]) * float(BP))), 0, 5000)
	else:
		tax += int(realm.get("wars", 0)) * int(RankPrivileges.knob(session, "player.manor_war_tax", 150))
	est["tax_rate_bp"] = clampi(tax, 0, 5000)


## The raid outlook part of _refresh_live_numbers (risk and strength from the Chronicle's hosts and unrest).
func _refresh_outlook(eid: int) -> void:
	var m: Dictionary = meta[eid]
	var out := raid_outlook(eid)
	m["risk_bp"] = int(out["risk_bp"])
	m["strength"] = int(out["strength"])
	m["outlook"] = out


func _levy_active(eid: int) -> bool:
	return int((meta[eid] as Dictionary).get("levy_until_day", -1)) >= today()


## LivingClock.day_rolled: each estate rolls its raids for the days crossed and keeps its weekly reckoning.
## One-shot form of the resumable day (day_begin + day_step until done): the same result. `usec` is the work's time;
## the live valley slices it across frames instead (ValleySession.pump_p5_day).
func on_day(day_start: int = 0, days: int = 1) -> Dictionary:
	var job := day_begin(day_start, days)
	while not day_step(job):
		pass
	return job["result"]


## A resumable estate day: run day_step(job) until it returns true; job["result"] is then on_day's result. The day
## is the one it began on (the tick is held while its steps run). Per estate, in order: the price board, realm and
## tax; the raid outlook; the raids for the days crossed; each week's reckoning; the P page.
func day_begin(_day_start: int = 0, days: int = 1) -> Dictionary:
	var job := {"phase": "start", "days": days, "usec": 0, "max_step_usec": 0, "steps": 0, "result": {}}
	if sim == null or sim.estates.is_empty():
		job["phase"] = "done"
		job["result"] = {"ok": true, "estates": 0}
	return job


## One slice of a day_begin job. True when done (job["result"] set). Each slice's time is added to job["usec"].
func day_step(job: Dictionary) -> bool:
	if String(job["phase"]) == "done":
		return true
	var t0 := Time.get_ticks_usec()
	_tick_override = int(job.get("tick", -1))
	var done := _day_slice(job)
	_tick_override = -1
	var dt := Time.get_ticks_usec() - t0
	job["usec"] = int(job["usec"]) + dt
	job["max_step_usec"] = maxi(int(job["max_step_usec"]), dt)
	job["steps"] = int(job["steps"]) + 1
	if done:
		last_day_usec = int(job["usec"])
		max_day_usec = maxi(max_day_usec, last_day_usec)
		(job["result"] as Dictionary)["usec"] = last_day_usec
		(job["result"] as Dictionary)["max_step_usec"] = int(job["max_step_usec"])
		(job["result"] as Dictionary)["steps"] = int(job["steps"])
	return done


func _day_slice(job: Dictionary) -> bool:
	match String(job["phase"]):
		"start":
			ensure_sim()
			job["tick"] = now_tick()
			var d := clampi(int(job["days"]), 1, MAX_DAYS_PER_ROLL)
			job["d"] = d
			job["day0"] = (int(job["tick"]) / TICKS_PER_DAY) - d + 1
			job["eids"] = sim.list_estate_ids()
			job["i"] = -1
			job["out"] = []
			job["phase"] = "next"
		"next":
			var eids: Array = job["eids"]
			var i := int(job["i"]) + 1
			while i < eids.size():
				var est: Dictionary = sim.estates[int(eids[i])]
				if not bool(est.get("sold", false)) and meta.has(int(eids[i])):
					break
				i += 1
			job["i"] = i
			if i >= eids.size():
				job["result"] = {"ok": true, "estates": (job["out"] as Array).size(), "results": job["out"]}
				job["phase"] = "done"
				return true
			job["eid"] = int(eids[i])
			_refresh_prices_tax(int(job["eid"]))
			job["phase"] = "outlook"
		"outlook":
			_refresh_outlook(int(job["eid"]))
			job["phase"] = "raids"
		"raids":
			var eid := int(job["eid"])
			var m: Dictionary = meta[eid]
			var d2 := int(job["d"])
			var raids: Array = []
			for k in d2:
				var day := int(job["day0"]) + k
				var roll := RealmRng.draw_int_range(int(session.get(&"world_seed")), eid, RealmRng.STREAM_MON_RAID, day, 0, 0, BP - 1)
				m["raids_rolled"] = int(m["raids_rolled"]) + 1
				if roll < int(m["risk_bp"]):
					raids.append(_raid(eid, int(m["strength"]), day))
			m["days"] = int(m["days"]) + d2
			job["raids"] = raids
			job["weeks"] = []
			job["phase"] = "weeks"
		"weeks":
			var eid2 := int(job["eid"])
			var m2: Dictionary = meta[eid2]
			if int(m2["days"]) >= DAYS_PER_WEEK and not bool((sim.estates[eid2] as Dictionary).get("sold", false)):
				m2["days"] = int(m2["days"]) - DAYS_PER_WEEK
				(job["weeks"] as Array).append(_week(eid2))
			else:
				_sync_page(eid2)
				(job["out"] as Array).append({"estate_id": eid2, "raids": job["raids"], "weeks": job["weeks"]})
				job["phase"] = "next"
	return false


func _raid(eid: int, strength: int, day: int) -> Dictionary:
	var est: Dictionary = sim.estates[eid]
	var m: Dictionary = meta[eid]
	var owner := int(est["owner_slot"])
	sim.current_tick = maxi(sim.current_tick, day * TICKS_PER_DAY)
	if _levy_active(eid) and int(m.get("levy_defence", 0)) >= strength:
		est["raids_repelled"] = int(est["raids_repelled"]) + 1
		var text := word("levy_repelled", {"estate": String(est["name"]), "strength": strength})
		_notice(owner, "event.MonsterRaid", text, 0.8)
		return {"day": day, "strength": strength, "repelled": true, "by": "levy", "stolen_coin_cp": 0}
	var res := sim.resolve_night_raid(eid, strength)
	m["robbed"] = int(m.get("robbed", 0)) + int(res.get("stolen_coin_cp", 0))
	return {"day": day, "strength": strength, "repelled": bool(res.get("repelled", false)), "by": "watchman" if bool(res.get("repelled", false)) else "",
		"stolen_coin_cp": int(res.get("stolen_coin_cp", 0))}


func _week(eid: int) -> Dictionary:
	var est: Dictionary = sim.estates[eid]
	var m: Dictionary = meta[eid]
	var owner := int(est["owner_slot"])
	sim.current_tick = maxi(sim.current_tick, now_tick() - ManorEstateSim.TICKS_PER_WEEK)
	# The sim's own steward line is replaced by the fuller sheet below: notices off for the reckoning.
	var nf := sim.notice_feed
	sim.notice_feed = null
	var wx: Variant = session.get(&"weather_sim")
	var res := sim.tick_weekly(eid, wx as WeatherClimateSim if wx is WeatherClimateSim else null)
	sim.notice_feed = nf
	if not bool(res.get("ok", false)):
		return res
	var rep: Dictionary = res["report"]
	# Tenant produce sold at the valley market's price for the good.
	var pc: Dictionary = live_cfg().get("produce", {})
	var good := String(pc.get("good", "grain"))
	var units := int(round(float(int(est["tenant_holdings"]) * int(pc.get("units_per_holding", 3)))
		* float(RankPrivileges.knob(session, "player.manor_produce_scale", 1.0))))
	var price := 0
	var surf := _surfaces()
	if surf != null:
		price = surf.sell_price(StringName(good))
	var produce_cp := units * maxi(0, price)
	est["treasury_cp"] = int(est["treasury_cp"]) + produce_cp
	est["cumulative_net_cp"] = int(est["cumulative_net_cp"]) + produce_cp
	# Wages from the player's purse when it can pay (the sim took them from the treasury: hand them back).
	var wages := int(rep.get("wages_cp", 0))
	var wage_from := ScreenWords.w("valley.manor.none_due")
	var by_purse := wages > 0 and purse_move(owner, -wages)
	if wages > 0:
		if by_purse:
			est["treasury_cp"] = int(est["treasury_cp"]) + wages
			wage_from = ScreenWords.w("valley.manor.paid_from_your_purse")
		else:
			wage_from = ScreenWords.w("valley.manor.your_purse_was_short_paid_from")
	var net := int(rep.get("net_income_cp", 0)) + produce_cp + (wages if by_purse else 0)      # (never by the words shown: they are translated)
	m["weeks"] = int(m["weeks"]) + 1
	var stw := sim.get_active_retainer_by_role(eid, "steward")
	var who := word("sheet_steward", {"name": String(stw.get("name", ""))}) if not stw.is_empty() else word("sheet_nobody")
	var extra := ""
	for n: Variant in (rep.get("notices_emitted", []) as Array):
		if String(n) == "storm_damage":
			extra += ScreenWords.w("valley.manor.storm_damage_to_the_roof")
		elif String(n) == "neglect_warning":
			extra += ScreenWords.w("valley.manor.neglect_the_hall_is_cold_or_the")
	if _levy_active(eid):
		extra += ScreenWords.w("valley.manor.the_levy_stands_guard_until_day", {"levy_until_day": PlayerWords.day_words(int(m["levy_until_day"]))})
	var tax := int(rep.get("crown_tax_cp", 0)) + int(rep.get("church_tithe_cp", 0))
	var sheet := word("sheet", {"who": who, "estate": String(est["name"]), "week": int(m["weeks"]), "rent": int(rep.get("collected_rent_cp", 0)),
		"grain": int(est["grain_index_bp"]) / 100, "produce": produce_cp, "units": units, "good": good, "price": price,
		"upkeep": int(rep.get("upkeep_cp", 0)), "tax": tax, "tax_pct": "%d.%02d" % [int(est["tax_rate_bp"]) / 100, int(est["tax_rate_bp"]) % 100],
		"wages": wages, "wage_from": wage_from, "net": "%+d %s" % [net, VoiceWords.unit(net)], "treasury": int(est["treasury_cp"]),
		"risk": "%d.%02d" % [int(m["risk_bp"]) / 100, int(m["risk_bp"]) % 100], "extra": extra})
	var last := {"week": int(m["weeks"]), "rent_cp": int(rep.get("collected_rent_cp", 0)), "produce_cp": produce_cp, "produce_units": units,
		"produce_price_cp": price, "upkeep_cp": int(rep.get("upkeep_cp", 0)), "tax_cp": tax, "tax_rate_bp": int(est["tax_rate_bp"]),
		"grain_index_bp": int(est["grain_index_bp"]), "wages_cp": wages, "wage_from": wage_from, "net_cp": net,
		"treasury_cp": int(est["treasury_cp"]), "risk_bp": int(m["risk_bp"]), "sheet": sheet, "tick": now_tick(), "robbed_cp": int(m.get("robbed", 0))}
	m["robbed"] = 0
	m["last"] = last
	ValleyManorDues.begin(self, eid, int(rep.get("collected_rent_cp", 0)) + produce_cp)      # cloud W: it is brought to the lord
	last["treasury_cp"] = int(est["treasury_cp"])
	_notice(owner, "event.PolicyEnacted", sheet, 0.76)
	_count_debt(eid)
	return last


func _notice(slot: int, kind: String, text: String, importance: float) -> void:
	var nf: Variant = session.get(&"notice_feed")
	if not (nf is NoticeFeed) or not (nf as NoticeFeed).has_slot(slot):
		return
	(nf as NoticeFeed).push_event(slot, kind, {"settlement_id": place_of(slot), "tick": now_tick(), "importance": importance,
		"player_caused": false, "in_settlement": true, "text": text})


## The P page: the estate's deed carries its live numbers (label, monthly costs, condition).
func _sync_page(eid: int) -> void:
	var book := _deeds_book()
	if book == null or not meta.has(eid):
		return
	var bid := int((meta[eid] as Dictionary)["building_id"])
	if not book.properties.has(bid):
		return
	var est: Dictionary = sim.estates[eid]
	var m: Dictionary = meta[eid]
	var last: Dictionary = m.get("last", {})
	var p: Dictionary = book.properties[bid]
	p["label"] = word("label", {"estate": String(est["name"]), "treasury": int(est["treasury_cp"]),
		"net": ("%+d %s" % [int(last.get("net_cp", 0)), VoiceWords.unit(int(last.get("net_cp", 0)))]) if not last.is_empty() else "-",
		"risk": "%d.%02d" % [int(m.get("risk_bp", 0)) / 100, int(m.get("risk_bp", 0)) % 100]})
	if not last.is_empty():
		p["upkeep_cp"] = maxi(0, (int(last.get("upkeep_cp", 0)) + int(last.get("wages_cp", 0))) * 4)
	var roof := int(est.get("roof_integrity_bp", BP))
	p["condition"] = "sound" if roof >= 8000 else ("worn" if roof >= 5000 else "failing")


## What the exchequer card shows the slot: {facts, choices}.
func card(slot: int) -> Dictionary:
	ensure_sim()
	var facts: Array[Dictionary] = []
	var choices: Array[Dictionary] = []
	var sid := place_of(slot)
	var eid := estate_here(slot)
	var r := _rank().rep(slot)
	var fid := _rank().home_faction(slot)
	facts.append({"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": VoiceWords.money(maxi(0, purse_of(slot)))})
	if not r.is_empty():
		facts.append({"k": ScreenWords.w("valley.manor.your_rank"), "v": ScreenWords.w("valley.manor.of_standing", {"rank_index": RankPrivileges.rank_label(int(r.get("rank_index", 0))), "rank": _rank().realm_name(fid), "standing": int(r.get("standing", 0))})})
	if eid == 0:
		var place := String(session.call(&"settlement_name", sid)) if session.has_method(&"settlement_name") else "here"
		for t: Variant in (live_cfg().get("tiers", []) as Array):
			var tid := String((t as Dictionary)["tier"])
			var td: Dictionary = ManorEstateSim.ESTATE_TIERS[tid]
			var hint := word("offer_hint", {"holdings": String(td["tenant_label"]), "upkeep": int(td["base_upkeep_cp"]),
				"retainers": int(td["max_retainers"])})
			var verb := String((t as Dictionary).get("rank_verb", ""))
			if verb != "":
				hint += " (%s)" % RankPrivileges.rank_label(int(RankPrivileges.verb(verb).get("min_rank", 0)))
			choices.append(_row(slot, "buy_" + tid, word("offer", {"tier": String(td["name"]), "place": place, "price": int(td["deed_price_cp"])}), hint))
		return {"facts": facts, "choices": choices}
	_seat(slot, eid)
	var est: Dictionary = sim.estates[eid]
	var m: Dictionary = meta[eid]
	var last: Dictionary = m.get("last", {})
	facts.append({"k": word("k_house"), "v": word("v_house", {"house": String(seat_of(eid)["label"])}) if not seat_of(eid).is_empty() else word("v_no_house")})
	facts.append({"k": ScreenWords.w("valley.manor.estate"), "v": "%s (%s)" % [String(est["name"]), String((ManorEstateSim.ESTATE_TIERS[String(est["tier_id"])] as Dictionary)["name"])]})
	facts.append({"k": ScreenWords.w("valley.manor.treasury"), "v": ScreenWords.w("valley.manor.last_week", {"treasury_cp": VoiceWords.money(int(est["treasury_cp"])), "net_cp": (("%+d" % int(last.get("net_cp", 0))) + " " + VoiceWords.unit(int(last.get("net_cp", 0)))) if not last.is_empty() else "-"})})
	facts.append({"k": ScreenWords.w("valley.manor.tax_and_grain"), "v": ScreenWords.w("valley.manor.tax_grain_index", {"tax_rate_bp": int(int(est["tax_rate_bp"]) / 100), "tax_rate_bp2": "%02d" % [int(est["tax_rate_bp"]) % 100], "grain_index_bp": int(int(est["grain_index_bp"]) / 100)})})
	var out: Dictionary = m.get("outlook", {})
	facts.append({"k": ScreenWords.w("valley.manor.raid_risk"), "v": ScreenWords.w("valley.manor.a_day_raiders_near_unrest", {"risk_bp": int(int(m.get("risk_bp", 0)) / 100), "risk_bp2": "%02d" % [int(m.get("risk_bp", 0)) % 100], "strength": int(m.get("strength", 0)), "hostile_parties": VoiceWords.count(int(out.get("hostile_parties", 0)), ScreenWords.w("valley.manor.hostile_band")), "unrest_bp": int(int(out.get("unrest_bp", 0)) / 100)})})
	var staff: Array[String] = []
	for rid_v: Variant in (est["retainer_ids"] as Array):
		var rr := sim.get_retainer(int(rid_v))
		if bool(rr.get("active", false)):
			staff.append(ScreenWords.w("valley.manor.a_week", {"name": String(rr["name"]), "role": String(rr["role"]), "weekly_wage_cp": VoiceWords.money(int(rr["weekly_wage_cp"]))}))
	facts.append({"k": ScreenWords.w("valley.manor.household"), "v": ", ".join(staff) if not staff.is_empty() else ScreenWords.w("valley.manor.no_one")})
	if _levy_active(eid):
		facts.append({"k": ScreenWords.w("valley.manor.levy"), "v": ScreenWords.w("valley.manor.garrison_until_day_defence", {"levy_until_day": PlayerWords.day_words(int(m["levy_until_day"])), "levy_defence": int(m["levy_defence"])})})
	for role: String in ["steward", "watchman", "cook", "groom"]:
		if sim.has_active_retainer(eid, role) or (est["retainer_ids"] as Array).size() >= int(est["max_retainers"]):
			continue
		var rd: Dictionary = ManorEstateSim.RETAINER_ROLES[role]
		choices.append(_row(slot, "hire_" + role, word("hire", {"title": String(rd["title"]), "fee": int(rd["hire_fee_cp"]),
			"wage": int(rd["weekly_wage_cp"])}), String(rd["summary"])))
	choices.append(_row(slot, "collect", word("collect", {"treasury": int(est["treasury_cp"])}), ""))
	if debt_of(eid) > 0:
		choices.push_front(_row(slot, "debt", word("debt", {"owed": debt_of(eid)}), word("debt_hint")))
	choices.append(_row(slot, "sell", word("sell", {"sum": worth_of(eid)}), word("sell_hint")))
	var lv := RankPrivileges.verb("call_levy")
	choices.append(_row(slot, "levy", word("levy", {"estate": String(est["name"])}),
		word("levy_hint", {"days": int(RankPrivileges.knob(session, "player.levy_days", 7))}) + " (%s)" % RankPrivileges.rank_label(int(lv.get("min_rank", 3)))))
	return {"facts": facts, "choices": choices}


## A button of the card: shut, with the clerk's refusal under it, when he would refuse.
func _row(slot: int, c: String, text: String, hint: String) -> Dictionary:
	var no := refusal(slot, c)
	return {"id": CHOICE_PREFIX + c, "text": text, "hint": hint if no.is_empty() else String(no["reason_text"]), "enabled": no.is_empty()}


static func is_manor_choice(choice_id: String) -> bool:
	return choice_id.begins_with(CHOICE_PREFIX)


## Runs a card choice ("manor_buy_<tier>", "manor_hire_<role>", "manor_collect", "manor_debt", "manor_sell", "manor_levy"):
## {ok, title, text} for the card's notice.
func perform(choice_id: String, slot: int) -> Dictionary:
	var c := choice_id.substr(CHOICE_PREFIX.length())
	var res: Dictionary = {}
	var title := ""
	var text := ""
	if c.begins_with("buy_"):
		res = acquire(slot, c.substr(4))
		title = ScreenWords.w("valley.manor.deed_sealed") if bool(res.get("ok", false)) else ScreenWords.w("valley.manor.refused")
		text = (ScreenWords.w("valley.manor.is_yours_for", {"name": String((res.get("estate", {}) as Dictionary).get("name", "")), "price_cp": VoiceWords.money(int(res.get("price_cp", 0)))})) if bool(res.get("ok", false)) else String(res.get("reason_text", ""))
	elif c.begins_with("hire_"):
		res = hire(slot, c.substr(5))
		title = ScreenWords.w("valley.manor.hired") if bool(res.get("ok", false)) else ScreenWords.w("valley.manor.refused")
		text = (ScreenWords.w("valley.manor.takes_the_post", {"name": String((res.get("retainer", {}) as Dictionary).get("name", ""))})) if bool(res.get("ok", false)) else String(res.get("reason_text", ""))
	elif c == "collect":
		res = collect(slot)
		title = ScreenWords.w("valley.manor.treasury") if bool(res.get("ok", false)) else ScreenWords.w("valley.manor.refused")
		text = (ScreenWords.w("valley.manor.you_put_from_the_treasury_into", {"collected_cp": VoiceWords.money(int(res.get("collected_cp", 0)))})) if bool(res.get("ok", false)) else String(res.get("reason_text", ""))
	elif c == "sell" or c == "debt":
		res = sell(slot) if c == "sell" else pay_debt(slot)
		title = word("sell_title" if c == "sell" else "debt_title") if bool(res.get("ok", false)) else ScreenWords.w("valley.manor.refused")
		text = word("sold" if c == "sell" else "debt_paid", {"sum": int(res.get("sum", 0)), "paid": int(res.get("paid", 0)), "estate": String(res.get("estate_name", ""))}) if bool(res.get("ok", false)) else String(res.get("reason_text", ""))
	elif c == "levy":
		res = call_levy(slot)
		title = ScreenWords.w("valley.manor.the_levy") if bool(res.get("ok", false)) else ScreenWords.w("valley.manor.refused")
		text = String(res.get("text", "")) if bool(res.get("ok", false)) else String(res.get("reason_text", ""))
	else:
		return {"ok": false, "title": ScreenWords.w("valley.manor.refused"), "text": ScreenWords.w("valley.manor.the_clerk_does_not_understand")}
	res["title"] = title
	res["text"] = text
	return res


# ------------------------------------------------------------------ GameSession subsystem (ECON, mixed)

func save_chunk_tag() -> String:
	return "ECON"  # l10n: ok (a tag of the save file)


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(_slot: int) -> void:
	pass


func save_shared_dict() -> Dictionary:
	if sim == null:
		return {"schema_version": SCHEMA_VERSION, "sim": {}}
	var snap := sim.export_state_dict()
	for k: String in ["slots", "estates", "retainers"]:   # per slot (to_dict); the logs stay shared, in order
		snap.erase(k)
	return {"schema_version": SCHEMA_VERSION, "sim": snap}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "manor shared section: bad schema"}
	var sd: Variant = (d as Dictionary).get("sim", {})
	meta.clear()
	_pending.clear()
	if not (sd is Dictionary) or (sd as Dictionary).is_empty():
		sim = null
		return {"ok": true, "error": ""}
	_pending = (sd as Dictionary).duplicate(true)
	for k: String in ["slots", "estates", "retainers"]:
		_pending[k] = {}
	var y := int(_pending.get("current_year", 1))
	sim = ManorEstateSim.new(int(_pending.get("world_seed", 1)), int(_pending.get("current_tick", 1440)), maxi(1, y))
	var r := sim.import_state_dict(_pending)
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": "manor: %s" % String(r.get("error", ""))}
	return {"ok": true, "error": ""}


func to_dict(slot: int = -1) -> Dictionary:
	if sim == null or slot < 0 or not sim.slots.has(slot):
		return {}
	var ests: Dictionary = {}
	var rets: Dictionary = {}
	var mets: Dictionary = {}
	for eid: int in sim.list_estate_ids():
		var e: Dictionary = sim.estates[eid]
		if int(e.get("owner_slot", -1)) != slot:
			continue
		ests[RealmRng.to_hex64(eid)] = e.duplicate(true)
		for rid_v: Variant in (e["retainer_ids"] as Array):
			if sim.retainers.has(int(rid_v)):
				rets[RealmRng.to_hex64(int(rid_v))] = (sim.retainers[int(rid_v)] as Dictionary).duplicate(true)
		if meta.has(eid):
			mets[RealmRng.to_hex64(eid)] = (meta[eid] as Dictionary).duplicate(true)
	return {"schema_version": SCHEMA_VERSION, "slot": (sim.slots[slot] as Dictionary).duplicate(true), "estates": ests,
		"retainers": rets, "meta": mets}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "ECON.manor needs a slot"}
	var s := int(slot)
	if not (d is Dictionary):
		return {"ok": false, "error": "ECON[%d].manor is not a Dictionary" % s}
	var dd: Dictionary = d
	if dd.is_empty():
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("estates") is Dictionary) or not (dd.get("slot") is Dictionary):
		return {"ok": false, "error": "ECON[%d].manor: bad schema" % s}
	if _pending.is_empty():
		return {"ok": false, "error": "ECON[%d].manor: no shared section" % s}
	(_pending["slots"] as Dictionary)[str(s)] = (dd["slot"] as Dictionary).duplicate(true)
	for k: Variant in (dd["estates"] as Dictionary).keys():
		var e: Dictionary = (dd["estates"] as Dictionary)[k]
		if int(e.get("owner_slot", -1)) != s:
			return {"ok": false, "error": "ECON[%d].manor: estate of another slot" % s}
		(_pending["estates"] as Dictionary)[String(k)] = e.duplicate(true)
	for k: Variant in (dd.get("retainers", {}) as Dictionary).keys():
		(_pending["retainers"] as Dictionary)[String(k)] = ((dd["retainers"] as Dictionary)[k] as Dictionary).duplicate(true)
	var r := sim.import_state_dict(_pending)
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": "manor[%d]: %s" % [s, String(r.get("error", ""))]}
	for k: Variant in (dd.get("meta", {}) as Dictionary).keys():
		var hx := RealmRng.from_hex64(String(k), true)
		if bool(hx.get("ok", false)):
			meta[int(hx["value"])] = ((dd["meta"] as Dictionary)[k] as Dictionary).duplicate(true)
	return {"ok": true, "error": ""}


func state_hash() -> String:
	if sim == null:
		return ""
	var mo: Dictionary = {}
	for eid: Variant in meta.keys():
		mo[RealmRng.to_hex64(int(eid))] = meta[eid]
	return RealmRng.hash_variant({"sim": sim.export_state_dict(), "meta": mo})
