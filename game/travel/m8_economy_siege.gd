class_name M8EconomySiege
extends RefCounted
## M8 Scale & Travel — Banking (Counting House), Siege & Wall Integrity, Market Days & Embargoes.
##
## Integrated with:
##   - Canonical `RealmRng` (`STREAM_ECO_TRADE`) — ZERO raw RNG.
##   - `SaveGame` `ECON` mixed-scope chunk (`docs/SAVES.md`):
##       section 255 = fortifications, market schedules, embargoes, counters
##       sections 0..N-1 = per-slot bank accounts, loans, bounties, debt situations, letters of credit
##   - Attached per-slot `NoticeFeed` (siege onset, wall breach, famine/boom price shifts, embargoes, loan default).

const SCHEMA_VERSION := 1

const WALL_SECTIONS := ["north_wall", "east_wall", "south_wall", "west_wall", "gatehouse"]

const SIEGE_ENGINES := {
	"trebuchet": {"label": "Counterweight Trebuchet", "curtain_dmg": 34.0, "gate_dmg": 24.0, "unrest_delta": 0.03},
	"battering_ram": {"label": "Ironclad Battering Ram", "curtain_dmg": 14.0, "gate_dmg": 38.0, "unrest_delta": 0.02},
	"fire_pots": {"label": "Greek-Pitch Fire Pots", "curtain_dmg": 18.0, "gate_dmg": 20.0, "unrest_delta": 0.06},
}

const DEPOSIT_DAILY_RATE := 0.0020
const LOAN_DAILY_RATE := 0.0045
const LOC_FEE_RATE := 0.03
const REPAIR_COIN_PER_HP := 2

const VALID_GOODS_SETS: Array[String] = ["basic8", "extended"]
const BASIC8_GOODS_CATALOG: Array[String] = [
	"grain", "meat_fish", "timber", "stone", "iron", "tools_weapons", "cloth", "luxury",
]
const EXTENDED_SPECIALTY_GOODS: Array[String] = [
	"spices", "glassware", "dyes", "parchment", "timber_cured", "fine_leather",
]
const GOODS_BASE_PRICES := {
	"grain": 1.0,
	"meat_fish": 1.5,
	"timber": 1.2,
	"stone": 2.0,
	"iron": 4.0,
	"tools_weapons": 8.0,
	"cloth": 3.0,
	"luxury": 20.0,
	"spices": 14.0,
	"glassware": 11.0,
	"dyes": 9.5,
	"parchment": 6.5,
	"timber_cured": 4.5,
	"fine_leather": 7.5,
}

var world: WorldSilhouettes
var world_seed: int = 1
var sim_day: int = 1

# Live runtime config knobs (100% backward compatible at defaults!)
var knob_settlement_walls_threshold: float = 0.5
var knob_economy_goods_set: String = "basic8"

# Per-slot Banking ledgers (strictly isolated by int player_slot)
var bank_slots: Dictionary = {}        # int player_slot -> Dictionary
var letters_of_credit: Dictionary = {} # int loc_id -> Dictionary
var next_loan_id: int = 40001
var next_loc_id: int = 50001
var next_notice_seq: int = 1

# Per-settlement world state (keyed by int64 settlement_id)
var fortifications: Dictionary = {}    # int settlement_id -> Dictionary
var market_schedules: Dictionary = {}  # int settlement_id -> Dictionary
var embargoes: Dictionary = {}         # int settlement_id -> Dictionary
var price_shifts: Dictionary = {}      # int settlement_id -> {grain_mult, luxury_mult, famine}

var notice_feed: NoticeFeed = null
var travel_ref: TravelSim = null


func _init(world_ref: WorldSilhouettes, seed_val: int = 1) -> void:
	world = world_ref
	world_seed = seed_val
	sync_from_world()


func save_chunk_tag() -> String:
	return "ECON"


func attach_notice_feed(feed: NoticeFeed, p_travel: TravelSim = null) -> void:
	notice_feed = feed
	if p_travel != null:
		travel_ref = p_travel


## Tolerant runtime config ingestion for M8EconomySiege (`settlement.walls_threshold`, `economy.goods_set`).
func apply_knobs(overrides: Dictionary) -> Dictionary:
	if not overrides.is_empty():
		if overrides.has("settlement.walls_threshold"):
			var raw_wt: Variant = overrides["settlement.walls_threshold"]
			if _is_finite_number(raw_wt):
				knob_settlement_walls_threshold = clampf(float(raw_wt), 0.0, 1.0)
		if overrides.has("economy.goods_set"):
			var raw_gs := String(overrides["economy.goods_set"]).strip_edges().to_lower()
			if raw_gs in VALID_GOODS_SETS:
				knob_economy_goods_set = raw_gs
	return {
		"ok": true,
		"settlement.walls_threshold": knob_settlement_walls_threshold,
		"economy.goods_set": knob_economy_goods_set,
	}


## Returns whether `threat_level` (normalized `[0.0, 1.0]`) meets `settlement.walls_threshold`
## to authorize constructing curtain walls and gatehouses.
func should_authorize_walls(threat_level: float) -> bool:
	if not is_finite(threat_level):
		return false
	return clampf(threat_level, 0.0, 1.0) >= knob_settlement_walls_threshold


## Evaluates (and optionally commits) a wall-building fortification charter for `settlement_id`
## governed by `settlement.walls_threshold`.
func evaluate_fortification_charter(settlement_id: int, threat_level: float, commit: bool = false) -> Dictionary:
	if not fortifications.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	if not is_finite(threat_level):
		return {"ok": false, "error": "invalid threat_level"}
	var clamped_threat := clampf(threat_level, 0.0, 1.0)
	var fort: Dictionary = fortifications[settlement_id]
	var already_walled := bool(fort.get("has_walls", false))
	var authorized := already_walled or should_authorize_walls(clamped_threat)
	var committed := false
	if commit and authorized and not already_walled:
		var secs: Dictionary = {}
		for sec_id: String in WALL_SECTIONS:
			secs[sec_id] = {
				"id": sec_id,
				"kind": "gate" if sec_id == "gatehouse" else "curtain",
				"hp": 100.0,
				"max_hp": 100.0,
				"breached": false,
			}
		fort["has_walls"] = true
		fort["sections"] = secs
		fort["garrison_defense_mult"] = 1.0
		fort["charter_authorized"] = true
		if world != null and world.settlements.has(settlement_id):
			world.settlements[settlement_id]["has_walls"] = true
		committed = true
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"threat_level": snappedf(clamped_threat, 0.001),
		"walls_threshold": snappedf(knob_settlement_walls_threshold, 0.001),
		"already_walled": already_walled,
		"authorized": authorized,
		"committed": committed,
		"has_walls": bool(fort.get("has_walls", false)),
	}


## Returns the active trade-goods catalogue governed by `economy.goods_set` (`basic8` vs `extended`).
func active_goods_catalog() -> Array[String]:
	var out: Array[String] = BASIC8_GOODS_CATALOG.duplicate()
	if knob_economy_goods_set == "extended":
		for g: String in EXTENDED_SPECIALTY_GOODS:
			out.append(g)
	return out


func is_good_available(good_id: String) -> bool:
	return good_id.strip_edges().to_lower() in active_goods_catalog()


## Returns a deterministic market quote for `good_id` at `settlement_id`, honoring `economy.goods_set`.
func quote_good_price(settlement_id: int, good_id: String, day: int = -1) -> Dictionary:
	var gid := good_id.strip_edges().to_lower()
	if not is_good_available(gid):
		return {
			"ok": false,
			"error": "good_not_in_active_goods_set:%s" % gid,
			"good_id": gid,
			"goods_set": knob_economy_goods_set,
		}
	var snap := compute_market_snapshot(settlement_id, day)
	if not bool(snap.get("ok", false)):
		return snap
	var base_p := float(GOODS_BASE_PRICES.get(gid, 4.0))
	if gid == "grain":
		base_p = float(snap["effective_grain_price"])
	elif gid == "luxury":
		base_p = float(snap["luxury_price"])
	else:
		var g_hash := RealmRng.hash_string(gid)
		var reg_bps := RealmRng.draw_int_range(world_seed, settlement_id, RealmRng.STREAM_ECO_TRADE, g_hash & 0xFFFF, 1, 8800, 11400)
		var mod := float(reg_bps) / 10000.0
		if bool(snap["is_market_day"]):
			mod *= 0.92
		elif bool(snap["suspended_by_siege"]):
			mod *= 1.32
		elif bool(snap["embargoed"]):
			mod *= 1.22
		base_p = snappedf(base_p * mod, 0.01)
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"good_id": gid,
		"goods_set": knob_economy_goods_set,
		"specialty": gid in EXTENDED_SPECIALTY_GOODS,
		"price": base_p,
		"is_market_day": bool(snap["is_market_day"]),
	}


func sync_from_world() -> void:
	fortifications.clear()
	market_schedules.clear()
	embargoes.clear()
	price_shifts.clear()
	if world == null:
		return
	for sid: int in WorldSilhouettes.sorted_int_keys(world.settlements):
		var s: Dictionary = world.settlements[sid]
		var has_walls := bool(s.get("has_walls", false))
		var sections: Dictionary = {}
		if has_walls:
			for sec_id: String in WALL_SECTIONS:
				sections[sec_id] = {
					"id": sec_id,
					"kind": "gate" if sec_id == "gatehouse" else "curtain",
					"hp": 100.0,
					"max_hp": 100.0,
					"breached": false,
				}
		fortifications[sid] = {
			"settlement_id": sid,
			"has_walls": has_walls,
			"under_siege": bool(s.get("besieged", false)),
			"attacker_faction": 0,
			"active_engine": "",
			"wall_breached": false,
			"assault_path_open": false,
			"garrison_defense_mult": 1.0 if has_walls else 0.65,
			"sections": sections,
			"total_repairs_coin": 0,
		}
		var offset := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_TRADE, 7, 0, 0, 6)
		market_schedules[sid] = {
			"settlement_id": sid,
			"period_days": 7,
			"offset_day": offset,
			"base_caravans": 2 if int(s["tier"]) >= 2 else 1,
		}


## Reapplies saved fortification siege/breach state onto a freshly regenerated WorldSilhouettes.
func apply_fortifications_to_world() -> void:
	if world == null:
		return
	for sid: int in WorldSilhouettes.sorted_int_keys(fortifications):
		if not world.settlements.has(sid):
			continue
		var fort: Dictionary = fortifications[sid]
		world.settlements[sid]["besieged"] = bool(fort.get("under_siege", false))
		if bool(fort.get("wall_breached", false)):
			world.update_settlement_wall_silhouette(sid, true)


func _ensure_bank_slot(player_slot: int) -> Dictionary:
	if not bank_slots.has(player_slot):
		bank_slots[player_slot] = {
			"player_slot": player_slot,
			"deposits_by_branch": {},
			"loans": [],
			"bounty_by_faction": {},
			"debt_situations": [],
			"interest_earned_total": 0.0,
		}
	return bank_slots[player_slot] as Dictionary


func get_slot_bank_state(player_slot: int) -> Dictionary:
	if not bank_slots.has(player_slot):
		return {
			"player_slot": player_slot,
			"deposits_by_branch": {},
			"loans": [],
			"bounty_by_faction": {},
			"debt_situations": [],
			"interest_earned_total": 0.0,
			"total_deposits": 0.0,
			"total_bounty": 0,
		}
	var bs: Dictionary = (bank_slots[player_slot] as Dictionary).duplicate(true)
	var tot_dep := 0.0
	for v in (bs["deposits_by_branch"] as Dictionary).values():
		tot_dep += float(v)
	bs["total_deposits"] = snappedf(tot_dep, 0.01)
	bs["total_bounty"] = get_slot_total_bounty(player_slot)
	return bs


func get_slot_total_bounty(player_slot: int) -> int:
	if not bank_slots.has(player_slot):
		return 0
	var tot := 0
	for v in ((bank_slots[player_slot] as Dictionary)["bounty_by_faction"] as Dictionary).values():
		tot += int(v)
	return tot


func _validate_counting_house(settlement_id: int) -> Dictionary:
	if world == null or not world.is_valid_settlement(settlement_id):
		return {"ok": false, "error": "invalid settlement_id: %d" % settlement_id}
	var s: Dictionary = world.settlements[settlement_id]
	if not bool(s.get("has_counting_house", false)):
		return {"ok": false, "error": "settlement %s has no Counting House branch" % String(s["name"])}
	return {"ok": true, "settlement": s}


func _settlement_name(settlement_id: int) -> String:
	if world != null and world.settlements.has(settlement_id):
		return String(world.settlements[settlement_id].get("name", "Settlement %d" % settlement_id))
	return "Settlement %d" % settlement_id


func _target_notice_slots(target_slot: int) -> Array[int]:
	var out: Array[int] = []
	if notice_feed == null:
		return out
	if target_slot >= 0:
		if NoticeFeed.is_valid_slot(target_slot) and notice_feed.has_slot(target_slot):
			out.append(target_slot)
		return out
	return notice_feed.slot_ids()


func _make_notice_ctx(slot: int, settlement_id: int, importance: float, text: String, player_caused: bool = false) -> Dictionary:
	var eid := (13 << 56) | next_notice_seq
	next_notice_seq += 1
	var p_sid := travel_ref.get_slot_settlement_id(slot) if travel_ref != null else 0
	var at_tick := travel_ref.sim_tick if travel_ref != null else (sim_day * 1440)
	return {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": p_sid,
		"in_settlement": p_sid != 0 and p_sid == settlement_id,
		"tick": at_tick,
		"now_ms": (at_tick + next_notice_seq * 4) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	}


# ==============================================================================
# 1. COUNTING HOUSE BANKING (DEPOSITS, INTEREST, LOANS, LETTERS OF CREDIT)
# ==============================================================================

func bank_deposit(player_slot: int, settlement_id: int, amount_coin: int, travel_sim: TravelSim = null) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "player_slot must be >= 0"}
	if amount_coin <= 0:
		return {"ok": false, "error": "deposit amount must be > 0"}
	var chk := _validate_counting_house(settlement_id)
	if not bool(chk["ok"]):
		return chk
	if travel_sim != null:
		if not travel_sim.slots.has(player_slot) or not bool((travel_sim.slots[player_slot] as Dictionary)["active"]):
			return {"ok": false, "error": "player_slot %d is inactive" % player_slot}
		var purse := int((travel_sim.slots[player_slot] as Dictionary)["coin"])
		if purse < amount_coin:
			return {"ok": false, "error": "insufficient purse coin (%d < %d)" % [purse, amount_coin]}
		(travel_sim.slots[player_slot] as Dictionary)["coin"] = purse - amount_coin

	var bs := _ensure_bank_slot(player_slot)
	var deps: Dictionary = bs["deposits_by_branch"]
	var new_bal := snappedf(float(deps.get(settlement_id, 0.0)) + float(amount_coin), 0.01)
	deps[settlement_id] = new_bal
	return {"ok": true, "player_slot": player_slot, "branch_id": settlement_id, "balance": new_bal}


func bank_withdraw(player_slot: int, settlement_id: int, amount_coin: int, travel_sim: TravelSim = null) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "player_slot must be >= 0"}
	if amount_coin <= 0:
		return {"ok": false, "error": "withdrawal amount must be > 0"}
	var chk := _validate_counting_house(settlement_id)
	if not bool(chk["ok"]):
		return chk
	var bs := _ensure_bank_slot(player_slot)
	var deps: Dictionary = bs["deposits_by_branch"]
	var cur_bal := float(deps.get(settlement_id, 0.0))
	if cur_bal + 0.0001 < float(amount_coin):
		return {"ok": false, "error": "overdraft rejected: balance %.2f < %d" % [cur_bal, amount_coin]}

	var new_bal := snappedf(maxf(0.0, cur_bal - float(amount_coin)), 0.01)
	deps[settlement_id] = new_bal
	if travel_sim != null and travel_sim.slots.has(player_slot):
		(travel_sim.slots[player_slot] as Dictionary)["coin"] = int((travel_sim.slots[player_slot] as Dictionary)["coin"]) + amount_coin
	return {"ok": true, "player_slot": player_slot, "branch_id": settlement_id, "withdrawn": amount_coin, "balance": new_bal}


func bank_issue_letter_of_credit(
	player_slot: int, origin_branch_id: int, face_value: int, travel_sim: TravelSim = null, from_deposit: bool = true
) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "player_slot must be >= 0"}
	if face_value <= 0:
		return {"ok": false, "error": "letter of credit face_value must be > 0"}
	var chk := _validate_counting_house(origin_branch_id)
	if not bool(chk["ok"]):
		return chk

	var bs := _ensure_bank_slot(player_slot)
	if from_deposit:
		var deps: Dictionary = bs["deposits_by_branch"]
		var cur_bal := float(deps.get(origin_branch_id, 0.0))
		if cur_bal + 0.0001 < float(face_value):
			return {"ok": false, "error": "insufficient deposit at origin branch (%.2f < %d)" % [cur_bal, face_value]}
		deps[origin_branch_id] = snappedf(maxf(0.0, cur_bal - float(face_value)), 0.01)
	elif travel_sim != null:
		if not travel_sim.slots.has(player_slot):
			return {"ok": false, "error": "unknown player_slot %d" % player_slot}
		var purse := int((travel_sim.slots[player_slot] as Dictionary)["coin"])
		if purse < face_value:
			return {"ok": false, "error": "insufficient purse coin (%d < %d)" % [purse, face_value]}
		(travel_sim.slots[player_slot] as Dictionary)["coin"] = purse - face_value

	var fee := maxi(1, int(round(float(face_value) * LOC_FEE_RATE)))
	var net := maxi(0, face_value - fee)
	var lid := next_loc_id
	next_loc_id += 1
	var loc := {
		"id": lid,
		"owner_slot": player_slot,
		"issuer_branch_id": origin_branch_id,
		"face_value": face_value,
		"fee_coin": fee,
		"net_payout": net,
		"issued_day": sim_day,
		"redeemed": false,
		"redeemed_branch_id": 0,
	}
	letters_of_credit[lid] = loc
	return {"ok": true, "loc_id": lid, "letter": loc.duplicate(true)}


func bank_redeem_letter_of_credit(
	player_slot: int, dest_branch_id: int, loc_id: int, travel_sim: TravelSim = null
) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "player_slot must be >= 0"}
	var chk := _validate_counting_house(dest_branch_id)
	if not bool(chk["ok"]):
		return chk
	if not letters_of_credit.has(loc_id):
		return {"ok": false, "error": "unknown letter_of_credit id: %d" % loc_id}
	var loc: Dictionary = letters_of_credit[loc_id]
	if int(loc["owner_slot"]) != player_slot:
		return {"ok": false, "error": "letter %d belongs to another player slot" % loc_id}
	if bool(loc["redeemed"]):
		return {"ok": false, "error": "letter %d has already been redeemed" % loc_id}

	var net := int(loc["net_payout"])
	loc["redeemed"] = true
	loc["redeemed_branch_id"] = dest_branch_id
	if travel_sim != null and travel_sim.slots.has(player_slot):
		(travel_sim.slots[player_slot] as Dictionary)["coin"] = int((travel_sim.slots[player_slot] as Dictionary)["coin"]) + net
	return {
		"ok": true,
		"loc_id": loc_id,
		"issuer_branch_id": int(loc["issuer_branch_id"]),
		"redeemed_branch_id": dest_branch_id,
		"face_value": int(loc["face_value"]),
		"fee_coin": int(loc["fee_coin"]),
		"net_payout": net,
		"cross_city": int(loc["issuer_branch_id"]) != dest_branch_id,
	}


func bank_take_loan(
	player_slot: int, branch_id: int, principal: int, term_days: int, collateral_value: int, travel_sim: TravelSim = null
) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "player_slot must be >= 0"}
	if principal <= 0 or principal > 50000:
		return {"ok": false, "error": "loan principal must be in [1, 50000]"}
	if term_days < 3 or term_days > 180:
		return {"ok": false, "error": "loan term_days must be in [3, 180]"}
	if collateral_value < 0:
		return {"ok": false, "error": "collateral_value must be >= 0"}
	var chk := _validate_counting_house(branch_id)
	if not bool(chk["ok"]):
		return chk
	var bs := _ensure_bank_slot(player_slot)
	var lid := next_loan_id
	next_loan_id += 1
	var s: Dictionary = chk["settlement"]
	var loan := {
		"loan_id": lid,
		"branch_id": branch_id,
		"faction_id": int(s.get("owner", 0)),
		"principal": principal,
		"balance": float(principal),
		"daily_rate": LOAN_DAILY_RATE,
		"collateral_value": collateral_value,
		"issued_day": sim_day,
		"due_day": sim_day + term_days,
		"status": "active",
		"bounty_posted": 0,
	}
	(bs["loans"] as Array).append(loan)
	if travel_sim != null and travel_sim.slots.has(player_slot):
		(travel_sim.slots[player_slot] as Dictionary)["coin"] = int((travel_sim.slots[player_slot] as Dictionary)["coin"]) + principal
	return {"ok": true, "loan_id": lid, "loan": loan.duplicate(true)}


func bank_repay_loan(player_slot: int, loan_id: int, amount_coin: int, travel_sim: TravelSim = null) -> Dictionary:
	if player_slot < 0 or amount_coin <= 0:
		return {"ok": false, "error": "invalid player_slot or repayment amount"}
	if not bank_slots.has(player_slot):
		return {"ok": false, "error": "no bank ledger for slot %d" % player_slot}
	var bs: Dictionary = bank_slots[player_slot]
	for loan_v in (bs["loans"] as Array):
		var loan: Dictionary = loan_v
		if int(loan["loan_id"]) != loan_id:
			continue
		if String(loan["status"]) != "active":
			return {"ok": false, "error": "loan %d is not active (%s)" % [loan_id, String(loan["status"])]}
		var pay := mini(amount_coin, int(ceil(float(loan["balance"]))))
		if travel_sim != null and travel_sim.slots.has(player_slot):
			var purse := int((travel_sim.slots[player_slot] as Dictionary)["coin"])
			if purse < pay:
				return {"ok": false, "error": "insufficient coin to repay (%d < %d)" % [purse, pay]}
			(travel_sim.slots[player_slot] as Dictionary)["coin"] = purse - pay
		loan["balance"] = snappedf(maxf(0.0, float(loan["balance"]) - float(pay)), 0.01)
		if float(loan["balance"]) <= 0.01:
			loan["balance"] = 0.0
			loan["status"] = "repaid"
		return {"ok": true, "loan_id": loan_id, "paid": pay, "remaining": float(loan["balance"]), "status": String(loan["status"])}
	return {"ok": false, "error": "loan_id %d not found for slot %d" % [loan_id, player_slot]}


func advance_bank_days(days: int) -> Dictionary:
	if days < 1 or days > 365:
		return {"ok": false, "error": "days must be in [1, 365]"}
	var defaults_triggered := 0
	var total_interest := 0.0
	for _d in days:
		sim_day += 1
		for slot_id: int in WorldSilhouettes.sorted_int_keys(bank_slots):
			var bs: Dictionary = bank_slots[slot_id]
			var deps: Dictionary = bs["deposits_by_branch"]
			for bid: int in WorldSilhouettes.sorted_int_keys(deps):
				var bal := float(deps[bid])
				if bal > 0.0:
					var gain := snappedf(bal * DEPOSIT_DAILY_RATE, 0.01)
					deps[bid] = snappedf(bal + gain, 0.01)
					bs["interest_earned_total"] = snappedf(float(bs["interest_earned_total"]) + gain, 0.01)
					total_interest += gain
			for loan_v in (bs["loans"] as Array):
				var loan: Dictionary = loan_v
				if String(loan["status"]) != "active":
					continue
				loan["balance"] = snappedf(float(loan["balance"]) * (1.0 + float(loan["daily_rate"])), 0.01)
				if sim_day > int(loan["due_day"]):
					loan["status"] = "defaulted"
					var uncovered := maxi(25, int(ceil(float(loan["balance"]) - float(loan["collateral_value"]))) + 35)
					loan["bounty_posted"] = uncovered
					var fid := int(loan["faction_id"])
					var bmap: Dictionary = bs["bounty_by_faction"]
					bmap[fid] = int(bmap.get(fid, 0)) + uncovered
					(bs["debt_situations"] as Array).append({
						"kind": "debt",
						"loan_id": int(loan["loan_id"]),
						"branch_id": int(loan["branch_id"]),
						"faction_id": fid,
						"bounty_coin": uncovered,
						"defaulted_day": sim_day,
					})
					defaults_triggered += 1
					if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and notice_feed.has_slot(slot_id):
						var branch_id := int(loan["branch_id"])
						var msg := "Your loan at %s is past its day: %d owed. The counting house sends somebody." % [_settlement_name(branch_id), uncovered]
						notice_feed.push_situation(slot_id, "debt", "crisis", _make_notice_ctx(slot_id, branch_id, 0.80, msg, true))
						notice_feed.push_event(slot_id, "BountyPosted", _make_notice_ctx(slot_id, branch_id, 0.82, msg, true))
	return {
		"ok": true,
		"sim_day": sim_day,
		"defaults_triggered": defaults_triggered,
		"deposit_interest_accrued": snappedf(total_interest, 0.01),
	}


# ==============================================================================
# 2. SIEGE & WALL INTEGRITY (5 SECTIONS, BREACHING, GARRISON DEFENSE, REPAIRS)
# ==============================================================================

func get_besieged_settlement_map() -> Dictionary:
	var out: Dictionary = {}
	for sid: int in fortifications.keys():
		if bool((fortifications[sid] as Dictionary)["under_siege"]):
			out[sid] = true
	return out


func get_breached_settlement_map() -> Dictionary:
	var out: Dictionary = {}
	for sid: int in fortifications.keys():
		if bool((fortifications[sid] as Dictionary)["wall_breached"]):
			out[sid] = true
	return out


func get_siege_status(settlement_id: int) -> Dictionary:
	if not fortifications.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	var fort: Dictionary = fortifications[settlement_id]
	var secs: Dictionary = fort["sections"]
	var sum_hp := 0.0
	var breached_secs: Array[String] = []
	for sec_id: String in WALL_SECTIONS:
		if secs.has(sec_id):
			var sd: Dictionary = secs[sec_id]
			sum_hp += float(sd["hp"])
			if bool(sd["breached"]):
				breached_secs.append(sec_id)
	var overall_hp := snappedf(sum_hp / float(WALL_SECTIONS.size()), 0.1) if bool(fort["has_walls"]) else 0.0
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"has_walls": bool(fort["has_walls"]),
		"under_siege": bool(fort["under_siege"]),
		"attacker_faction": int(fort["attacker_faction"]),
		"active_engine": String(fort["active_engine"]),
		"wall_breached": bool(fort["wall_breached"]),
		"assault_path_open": bool(fort["assault_path_open"]),
		"garrison_defense_mult": float(fort["garrison_defense_mult"]),
		"overall_hp_pct": overall_hp,
		"breached_sections": breached_secs,
		"sections": secs.duplicate(true),
	}


func start_siege(settlement_id: int, attacker_faction: int, engine_kind: String = "trebuchet", target_slot: int = -1) -> Dictionary:
	if not fortifications.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	if not SIEGE_ENGINES.has(engine_kind):
		return {"ok": false, "error": "unknown siege engine: %s" % engine_kind}
	var fort: Dictionary = fortifications[settlement_id]
	if not bool(fort["has_walls"]):
		return {"ok": false, "error": "cannot lay wall siege to non-walled hamlet %d" % settlement_id}
	var was_besieged := bool(fort["under_siege"])
	fort["under_siege"] = true
	fort["attacker_faction"] = attacker_faction
	fort["active_engine"] = engine_kind
	if world != null and world.settlements.has(settlement_id):
		world.settlements[settlement_id]["besieged"] = true
	if not was_besieged and notice_feed != null:
		var msg := "%s is besieged (%s deployed)." % [_settlement_name(settlement_id), String((SIEGE_ENGINES[engine_kind] as Dictionary)["label"])]
		for sl: int in _target_notice_slots(target_slot):
			notice_feed.push_situation(sl, "siege", "boil", _make_notice_ctx(sl, settlement_id, 0.90, msg, false))
	return {"ok": true, "settlement_id": settlement_id, "engine": engine_kind}


func bombard_wall(settlement_id: int, section_id: String, engine_kind: String, volleys: int = 1, target_slot: int = -1) -> Dictionary:
	if not fortifications.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	if not (section_id in WALL_SECTIONS):
		return {"ok": false, "error": "invalid wall section: %s" % section_id}
	if not SIEGE_ENGINES.has(engine_kind):
		return {"ok": false, "error": "unknown siege engine: %s" % engine_kind}
	if volleys < 1 or volleys > 50:
		return {"ok": false, "error": "volleys must be in [1, 50]"}
	var fort: Dictionary = fortifications[settlement_id]
	if not bool(fort["has_walls"]):
		return {"ok": false, "error": "settlement %d has no fortifications to breach" % settlement_id}

	var was_breached := bool(fort["wall_breached"])
	fort["under_siege"] = true
	fort["active_engine"] = engine_kind
	var sec: Dictionary = (fort["sections"] as Dictionary)[section_id]
	var eng: Dictionary = SIEGE_ENGINES[engine_kind]
	var base_dmg := float(eng["gate_dmg"]) if String(sec["kind"]) == "gate" else float(eng["curtain_dmg"])
	var total_dmg := snappedf(base_dmg * float(volleys), 0.1)
	var hp_before := float(sec["hp"])
	sec["hp"] = snappedf(maxf(0.0, hp_before - total_dmg), 0.1)
	if float(sec["hp"]) <= 0.0:
		sec["breached"] = true

	_recompute_fort_defense(settlement_id)
	fort["unrest_delta"] = snappedf(float(fort.get("unrest_delta", 0.0)) + float(eng["unrest_delta"]) * float(volleys), 0.001)
	if world != null and world.settlements.has(settlement_id):
		world.settlements[settlement_id]["besieged"] = true
		world.update_settlement_wall_silhouette(settlement_id, bool(fort["wall_breached"]))

	if (not was_breached) and bool(fort["wall_breached"]) and notice_feed != null:
		var msg := "The walls of %s are breached at the %s!" % [_settlement_name(settlement_id), section_id.replace("_", " ")]
		for sl: int in _target_notice_slots(target_slot):
			notice_feed.push_situation(sl, "siege", "crisis", _make_notice_ctx(sl, settlement_id, 0.96, msg, false))

	return {
		"ok": true,
		"settlement_id": settlement_id,
		"section_id": section_id,
		"engine": engine_kind,
		"volleys": volleys,
		"hp_before": hp_before,
		"hp_after": float(sec["hp"]),
		"section_breached": bool(sec["breached"]),
		"wall_breached": bool(fort["wall_breached"]),
		"assault_path_open": bool(fort["assault_path_open"]),
		"garrison_defense_mult": float(fort["garrison_defense_mult"]),
	}


func lift_siege(settlement_id: int) -> Dictionary:
	if not fortifications.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	var fort: Dictionary = fortifications[settlement_id]
	fort["under_siege"] = false
	fort["active_engine"] = ""
	if world != null and world.settlements.has(settlement_id):
		world.settlements[settlement_id]["besieged"] = false
	return {"ok": true, "settlement_id": settlement_id}


func repair_wall(
	player_slot: int, settlement_id: int, section_id: String, coin_budget: int, travel_sim: TravelSim = null
) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "player_slot must be >= 0"}
	if coin_budget <= 0:
		return {"ok": false, "error": "repair coin_budget must be > 0"}
	if not fortifications.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	if not (section_id in WALL_SECTIONS):
		return {"ok": false, "error": "invalid wall section: %s" % section_id}
	var fort: Dictionary = fortifications[settlement_id]
	if not bool(fort["has_walls"]):
		return {"ok": false, "error": "settlement %d has no walls to repair" % settlement_id}
	if bool(fort["under_siege"]):
		return {"ok": false, "error": "cannot perform masonry repairs while under active siege"}
	var sec: Dictionary = (fort["sections"] as Dictionary)[section_id]
	var missing_hp := float(sec["max_hp"]) - float(sec["hp"])
	if missing_hp <= 0.01:
		return {"ok": false, "error": "wall section %s is already intact (100%% HP)" % section_id}

	var max_cost := int(ceil(missing_hp * float(REPAIR_COIN_PER_HP)))
	var spend := mini(coin_budget, max_cost)
	if travel_sim != null:
		if not travel_sim.slots.has(player_slot):
			return {"ok": false, "error": "unknown player_slot %d" % player_slot}
		var purse := int((travel_sim.slots[player_slot] as Dictionary)["coin"])
		if purse < spend:
			return {"ok": false, "error": "insufficient coin for wall repair (%d < %d)" % [purse, spend]}
		(travel_sim.slots[player_slot] as Dictionary)["coin"] = purse - spend

	var restored := snappedf(minf(missing_hp, float(spend) / float(REPAIR_COIN_PER_HP)), 0.1)
	sec["hp"] = snappedf(minf(float(sec["max_hp"]), float(sec["hp"]) + restored), 0.1)
	if float(sec["hp"]) >= 50.0:
		sec["breached"] = false
	fort["total_repairs_coin"] = int(fort["total_repairs_coin"]) + spend

	_recompute_fort_defense(settlement_id)
	if world != null and world.settlements.has(settlement_id):
		world.update_settlement_wall_silhouette(settlement_id, bool(fort["wall_breached"]))

	return {
		"ok": true,
		"settlement_id": settlement_id,
		"section_id": section_id,
		"coin_spent": spend,
		"hp_restored": restored,
		"hp_after": float(sec["hp"]),
		"section_breached": bool(sec["breached"]),
		"wall_breached": bool(fort["wall_breached"]),
		"garrison_defense_mult": float(fort["garrison_defense_mult"]),
	}


func _recompute_fort_defense(settlement_id: int) -> void:
	var fort: Dictionary = fortifications[settlement_id]
	var secs: Dictionary = fort["sections"]
	var breaches := 0
	var avg_hp := 0.0
	for sec_id: String in WALL_SECTIONS:
		if secs.has(sec_id):
			var sd: Dictionary = secs[sec_id]
			avg_hp += float(sd["hp"])
			if bool(sd["breached"]):
				breaches += 1
	avg_hp /= float(WALL_SECTIONS.size())
	fort["wall_breached"] = breaches > 0
	fort["assault_path_open"] = breaches > 0
	if breaches == 0:
		fort["garrison_defense_mult"] = snappedf(0.80 + 0.20 * (avg_hp / 100.0), 0.01)
	elif breaches == 1:
		fort["garrison_defense_mult"] = 0.55
	else:
		fort["garrison_defense_mult"] = 0.40


# ==============================================================================
# 3. MARKET DAYS, EMBARGOES & FAMINE/BOOM PRICE SHIFTS
# ==============================================================================

func set_embargo(settlement_id: int, active: bool, reason: String = "trade_embargo", target_slot: int = -1) -> Dictionary:
	if not market_schedules.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	if active:
		embargoes[settlement_id] = {"settlement_id": settlement_id, "active": true, "reason": reason, "since_day": sim_day}
	else:
		embargoes.erase(settlement_id)
	if notice_feed != null:
		var ev_kind := "PolicyEnacted" if active else "PolicyRepealed"
		var msg := "Trade embargo %s at %s (%s)." % ["enacted" if active else "lifted", _settlement_name(settlement_id), reason]
		for sl: int in _target_notice_slots(target_slot):
			notice_feed.push_event(sl, ev_kind, _make_notice_ctx(sl, settlement_id, 0.72, msg, false))
	return {"ok": true, "settlement_id": settlement_id, "embargo_active": active}


func record_price_shift(
	settlement_id: int,
	good_id: String,
	price_ratio: float,
	is_famine: bool = false,
	target_slot: int = -1
) -> Dictionary:
	if world == null or not world.is_valid_settlement(settlement_id):
		return {"ok": false, "error": "invalid settlement_id: %d" % settlement_id}
	if not is_finite(price_ratio) or price_ratio <= 0.05 or price_ratio > 20.0:
		return {"ok": false, "error": "price_ratio must be finite in (0.05, 20.0]"}
	var ps: Dictionary = price_shifts.get(settlement_id, {"grain_mult": 1.0, "luxury_mult": 1.0, "famine": false})
	if good_id == "grain":
		ps["grain_mult"] = snappedf(clampf(float(ps["grain_mult"]) * price_ratio, 0.1, 20.0), 0.01)
	elif good_id == "luxury":
		ps["luxury_mult"] = snappedf(clampf(float(ps["luxury_mult"]) * price_ratio, 0.1, 20.0), 0.01)
	if is_famine:
		ps["famine"] = true
	price_shifts[settlement_id] = ps
	var pct := int(round((price_ratio - 1.0) * 100.0))
	var label := "famine surge" if is_famine else ("boom shift" if pct < 0 else "price shock")
	var msg := "%s %s: %s shifted %+d%% on the market board." % [_settlement_name(settlement_id), label, good_id, pct]
	if notice_feed != null:
		for sl: int in _target_notice_slots(target_slot):
			notice_feed.push_event(sl, "PriceShock", _make_notice_ctx(sl, settlement_id, 0.78, msg, false))
			if is_famine:
				notice_feed.push_event(sl, "Famine", _make_notice_ctx(sl, settlement_id, 0.92, "Famine in %s: %s prices surged %+d%%." % [_settlement_name(settlement_id), good_id, pct], false))
	return {"ok": true, "settlement_id": settlement_id, "good_id": good_id, "price_ratio": snappedf(price_ratio, 0.01), "famine": is_famine}


func next_market_day(settlement_id: int, from_day: int = -1) -> int:
	if not market_schedules.has(settlement_id):
		return -1
	var ms: Dictionary = market_schedules[settlement_id]
	var period := int(ms["period_days"])
	var offset := int(ms["offset_day"])
	var d := sim_day if from_day < 0 else from_day
	for k in period:
		if ((d + k + offset) % period) == 0:
			return d + k
	return d


func is_market_day(settlement_id: int, day: int = -1) -> bool:
	if not market_schedules.has(settlement_id):
		return false
	if fortifications.has(settlement_id) and bool((fortifications[settlement_id] as Dictionary)["under_siege"]):
		return false
	var ms: Dictionary = market_schedules[settlement_id]
	var d := sim_day if day < 0 else day
	return ((d + int(ms["offset_day"])) % int(ms["period_days"])) == 0


func get_active_market_day_map(day: int = -1) -> Dictionary:
	var out: Dictionary = {}
	for sid: int in market_schedules.keys():
		if is_market_day(sid, day):
			out[sid] = true
	return out


func compute_market_snapshot(settlement_id: int, day: int = -1) -> Dictionary:
	if world == null or not world.is_valid_settlement(settlement_id) or not market_schedules.has(settlement_id):
		return {"ok": false, "error": "invalid settlement_id: %d" % settlement_id}
	var s: Dictionary = world.settlements[settlement_id]
	var ms: Dictionary = market_schedules[settlement_id]
	var d := sim_day if day < 0 else day
	var besieged := fortifications.has(settlement_id) and bool((fortifications[settlement_id] as Dictionary)["under_siege"])
	var embargoed := embargoes.has(settlement_id) and bool((embargoes[settlement_id] as Dictionary).get("active", false))
	var active_md := (not besieged) and (((d + int(ms["offset_day"])) % int(ms["period_days"])) == 0)
	var ps_cur: Dictionary = price_shifts.get(settlement_id, {"grain_mult": 1.0, "luxury_mult": 1.0, "famine": false})
	var base_grain := float(s.get("grain_price", 1.0)) * float(ps_cur.get("grain_mult", 1.0))
	var base_lux := float(s.get("luxury_price", 20.0)) * float(ps_cur.get("luxury_mult", 1.0))

	var stock_mult := 1.68 if active_md else (0.55 if besieged else (0.75 if embargoed else 1.0))
	var liq_mult := 1.85 if active_md else (0.45 if besieged else (0.70 if embargoed else 1.0))
	var spread_pct := 9.5 if active_md else (28.0 if besieged else (24.0 if embargoed else 18.0))
	var discount_pct := 12.0 if active_md else 0.0
	var caravans := (int(ms["base_caravans"]) + 3) if active_md else (0 if (besieged or embargoed) else int(ms["base_caravans"]))
	var luxury_avail := active_md or (int(s["tier"]) >= 2 and not besieged and not embargoed)
	var eff_grain := snappedf(base_grain * (1.0 - discount_pct / 100.0) * (1.35 if besieged else (1.20 if embargoed else 1.0)), 0.01)

	var snap_out := {
		"ok": true,
		"settlement_id": settlement_id,
		"settlement_name": String(s["name"]),
		"day": d,
		"is_market_day": active_md,
		"suspended_by_siege": besieged,
		"embargoed": embargoed,
		"next_market_day": next_market_day(settlement_id, d),
		"stock_mult": stock_mult,
		"liquidity_mult": liq_mult,
		"spread_pct": spread_pct,
		"discount_pct": discount_pct,
		"caravan_count": caravans,
		"luxury_available": luxury_avail,
		"effective_grain_price": eff_grain,
		"luxury_price": snappedf(base_lux * (0.90 if active_md else 1.0), 0.01),
	}
	if knob_economy_goods_set == "extended":
		var spec_quotes: Dictionary = {}
		for sg: String in EXTENDED_SPECIALTY_GOODS:
			var g_hash := RealmRng.hash_string(sg)
			var reg_bps := RealmRng.draw_int_range(world_seed, settlement_id, RealmRng.STREAM_ECO_TRADE, g_hash & 0xFFFF, 1, 8800, 11400)
			var mod := float(reg_bps) / 10000.0
			if active_md:
				mod *= 0.92
			elif besieged:
				mod *= 1.32
			elif embargoed:
				mod *= 1.22
			spec_quotes[sg] = snappedf(float(GOODS_BASE_PRICES[sg]) * mod, 0.01)
		snap_out["goods_set"] = knob_economy_goods_set
		snap_out["available_goods"] = active_goods_catalog()
		snap_out["specialty_prices"] = spec_quotes
	return snap_out


# ==============================================================================
# SAVEGAME `ECON` MIXED-SCOPE CHUNK (section 255 shared + per-slot 0..N-1)
# ==============================================================================

static func _as_int(v: Variant) -> Dictionary:
	if v is bool:
		return {"ok": false, "value": 0}
	if v is int:
		return {"ok": true, "value": int(v)}
	if v is Dictionary and (v as Dictionary).size() == 1 and (v as Dictionary).has(RealmRng.I64_TAG):
		return RealmRng.from_hex64((v as Dictionary)[RealmRng.I64_TAG], false)
	return {"ok": false, "value": 0}


static func _is_finite_number(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		return is_finite(float(v))
	return false


static func _parse_id_key(ks: String) -> Dictionary:
	var hx := RealmRng.from_hex64(ks, false)
	if bool(hx["ok"]):
		return {"ok": true, "value": int(hx["value"])}
	if ks.is_valid_int():
		return {"ok": true, "value": ks.to_int()}
	return {"ok": false, "value": 0}


static func _canonical_bank_slot(bs: Dictionary) -> Dictionary:
	var copy: Dictionary = bs.duplicate(true)
	var dep_hex: Dictionary = {}
	for bid: int in WorldSilhouettes.sorted_int_keys(copy.get("deposits_by_branch", {}) as Dictionary):
		dep_hex[RealmRng.to_hex64(bid)] = snappedf(float((copy["deposits_by_branch"] as Dictionary)[bid]), 0.01)
	var bty_hex: Dictionary = {}
	for fid: int in WorldSilhouettes.sorted_int_keys(copy.get("bounty_by_faction", {}) as Dictionary):
		bty_hex[RealmRng.to_hex64(fid)] = int((copy["bounty_by_faction"] as Dictionary)[fid])
	copy["deposits_by_branch"] = dep_hex
	copy["bounty_by_faction"] = bty_hex
	return copy


static func _decode_bank_slot(expected_slot: int, raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "ECON bank_slot must be Dictionary"}
	var dec := WorldSilhouettes.normalize_loaded_value(raw)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "corrupt ECON bank_slot payload"}
	var bs_d: Dictionary = (dec["value"] as Dictionary).duplicate(true)
	var p_sl := _as_int(bs_d.get("player_slot", expected_slot))
	if not bool(p_sl["ok"]) or int(p_sl["value"]) != expected_slot:
		return {"ok": false, "error": "ECON bank_slot id mismatch"}
	var raw_deps: Variant = bs_d.get("deposits_by_branch", {})
	var raw_bty: Variant = bs_d.get("bounty_by_faction", {})
	if not (raw_deps is Dictionary) or not (raw_bty is Dictionary):
		return {"ok": false, "error": "ECON deposits_by_branch/bounty_by_faction must be Dictionary"}
	var dec_deps: Dictionary = {}
	for bhk_v in (raw_deps as Dictionary).keys():
		var bpk := _parse_id_key(String(bhk_v))
		var bv: Variant = (raw_deps as Dictionary)[bhk_v]
		if not bool(bpk["ok"]) or not _is_finite_number(bv) or float(bv) < 0.0:
			return {"ok": false, "error": "invalid or negative deposit balance in ECON snapshot"}
		dec_deps[int(bpk["value"])] = snappedf(float(bv), 0.01)
	var dec_bty: Dictionary = {}
	for fhk_v in (raw_bty as Dictionary).keys():
		var fpk := _parse_id_key(String(fhk_v))
		var fpv := _as_int((raw_bty as Dictionary)[fhk_v])
		if not bool(fpk["ok"]) or not bool(fpv["ok"]) or int(fpv["value"]) < 0:
			return {"ok": false, "error": "invalid or negative bounty in ECON snapshot"}
		dec_bty[int(fpk["value"])] = int(fpv["value"])
	bs_d["player_slot"] = expected_slot
	bs_d["deposits_by_branch"] = dec_deps
	bs_d["bounty_by_faction"] = dec_bty
	return {"ok": true, "value": bs_d}


static func _decode_loc_map(raw_locs: Variant, required_owner: int = -1) -> Dictionary:
	if not (raw_locs is Dictionary):
		return {"ok": false, "error": "ECON letters_of_credit must be Dictionary"}
	var out: Dictionary = {}
	for hk_v in (raw_locs as Dictionary).keys():
		var pk := _parse_id_key(String(hk_v))
		var lv: Variant = (raw_locs as Dictionary)[hk_v]
		if not bool(pk["ok"]) or not (lv is Dictionary):
			return {"ok": false, "error": "corrupt letter_of_credit row in ECON"}
		var dec_l := WorldSilhouettes.normalize_loaded_value(lv)
		if not bool(dec_l["ok"]) or not (dec_l["value"] is Dictionary):
			return {"ok": false, "error": "corrupt letter_of_credit payload in ECON"}
		var loc_d: Dictionary = (dec_l["value"] as Dictionary).duplicate(true)
		var p_own := _as_int(loc_d.get("owner_slot", -1))
		var p_fv := _as_int(loc_d.get("face_value", 0))
		if not bool(p_own["ok"]) or int(p_own["value"]) < 0 or not bool(p_fv["ok"]) or int(p_fv["value"]) <= 0:
			return {"ok": false, "error": "invalid letter_of_credit owner or face_value in ECON"}
		if required_owner >= 0 and int(p_own["value"]) != required_owner:
			return {"ok": false, "error": "letter_of_credit owner_slot mismatch in ECON slot %d" % required_owner}
		out[int(pk["value"])] = loc_d
	return {"ok": true, "value": out}


## Section 255 (`SaveGame.SHARED_SECTION`): siege fortifications, market schedules, embargoes, counters.
func save_shared_dict() -> Dictionary:
	var fort_out: Dictionary = {}
	for sid: int in WorldSilhouettes.sorted_int_keys(fortifications):
		fort_out[RealmRng.to_hex64(sid)] = (fortifications[sid] as Dictionary).duplicate(true)
	var ms_out: Dictionary = {}
	for sid: int in WorldSilhouettes.sorted_int_keys(market_schedules):
		ms_out[RealmRng.to_hex64(sid)] = (market_schedules[sid] as Dictionary).duplicate(true)
	var emb_out: Dictionary = {}
	for sid: int in WorldSilhouettes.sorted_int_keys(embargoes):
		emb_out[RealmRng.to_hex64(sid)] = (embargoes[sid] as Dictionary).duplicate(true)
	var ps_out: Dictionary = {}
	for sid: int in WorldSilhouettes.sorted_int_keys(price_shifts):
		ps_out[RealmRng.to_hex64(sid)] = (price_shifts[sid] as Dictionary).duplicate(true)
	var shared_out := {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"sim_day": sim_day,
		"next_loan_id": next_loan_id,
		"next_loc_id": next_loc_id,
		"next_notice_seq": next_notice_seq,
		"fortifications": fort_out,
		"market_schedules": ms_out,
		"embargoes": emb_out,
		"price_shifts": ps_out,
	}
	if not is_equal_approx(knob_settlement_walls_threshold, 0.5):
		shared_out["knob_settlement_walls_threshold"] = snappedf(knob_settlement_walls_threshold, 0.001)
	if knob_economy_goods_set != "basic8":
		shared_out["knob_economy_goods_set"] = knob_economy_goods_set
	return shared_out


func load_shared_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "ECON shared section must be Dictionary"}
	var d: Dictionary = raw
	if d.has("schema_version"):
		var sv := _as_int(d["schema_version"])
		if not bool(sv["ok"]) or int(sv["value"]) != SCHEMA_VERSION:
			return {"ok": false, "error": "unsupported ECON schema_version"}
	for req: String in ["world_seed", "sim_day", "next_loan_id", "next_loc_id", "fortifications", "market_schedules"]:
		if not d.has(req):
			return {"ok": false, "error": "ECON shared section missing key: %s" % req}

	var p_seed := _as_int(d["world_seed"])
	var p_day := _as_int(d["sim_day"])
	var p_nl := _as_int(d["next_loan_id"])
	var p_nloc := _as_int(d["next_loc_id"])
	var p_ns := _as_int(d.get("next_notice_seq", 1))
	if not bool(p_seed["ok"]) or not bool(p_day["ok"]) or not bool(p_nl["ok"]) or not bool(p_nloc["ok"]) or not bool(p_ns["ok"]):
		return {"ok": false, "error": "corrupt header ints in ECON shared section"}
	if int(p_day["value"]) < 0 or int(p_nl["value"]) < 1 or int(p_nloc["value"]) < 1 or int(p_ns["value"]) < 1:
		return {"ok": false, "error": "invalid counters in ECON shared section"}
	if not (d["fortifications"] is Dictionary) or not (d["market_schedules"] is Dictionary):
		return {"ok": false, "error": "ECON fortifications/market_schedules must be Dictionary"}

	var new_forts: Dictionary = {}
	for hk_v in (d["fortifications"] as Dictionary).keys():
		var pk := _parse_id_key(String(hk_v))
		var fv: Variant = (d["fortifications"] as Dictionary)[hk_v]
		if not bool(pk["ok"]) or not (fv is Dictionary):
			return {"ok": false, "error": "corrupt fortification row in ECON"}
		var dec_f := WorldSilhouettes.normalize_loaded_value(fv)
		if not bool(dec_f["ok"]) or not (dec_f["value"] is Dictionary):
			return {"ok": false, "error": "corrupt fortification payload in ECON"}
		new_forts[int(pk["value"])] = (dec_f["value"] as Dictionary).duplicate(true)

	var new_ms: Dictionary = {}
	for hk_v in (d["market_schedules"] as Dictionary).keys():
		var pk := _parse_id_key(String(hk_v))
		var mv: Variant = (d["market_schedules"] as Dictionary)[hk_v]
		if not bool(pk["ok"]) or not (mv is Dictionary):
			return {"ok": false, "error": "corrupt market_schedule row in ECON"}
		var dec_m := WorldSilhouettes.normalize_loaded_value(mv)
		if not bool(dec_m["ok"]) or not (dec_m["value"] is Dictionary):
			return {"ok": false, "error": "corrupt market_schedule payload in ECON"}
		new_ms[int(pk["value"])] = (dec_m["value"] as Dictionary).duplicate(true)

	var new_emb: Dictionary = {}
	if d.has("embargoes"):
		if not (d["embargoes"] is Dictionary):
			return {"ok": false, "error": "ECON embargoes must be Dictionary"}
		for hk_v in (d["embargoes"] as Dictionary).keys():
			var pk := _parse_id_key(String(hk_v))
			var ev: Variant = (d["embargoes"] as Dictionary)[hk_v]
			if not bool(pk["ok"]) or not (ev is Dictionary):
				return {"ok": false, "error": "corrupt embargo row in ECON"}
			var dec_e := WorldSilhouettes.normalize_loaded_value(ev)
			if not bool(dec_e["ok"]) or not (dec_e["value"] is Dictionary):
				return {"ok": false, "error": "corrupt embargo payload in ECON"}
			new_emb[int(pk["value"])] = (dec_e["value"] as Dictionary).duplicate(true)

	var new_ps: Dictionary = {}
	if d.has("price_shifts"):
		if not (d["price_shifts"] is Dictionary):
			return {"ok": false, "error": "ECON price_shifts must be Dictionary"}
		for hk_v in (d["price_shifts"] as Dictionary).keys():
			var pk := _parse_id_key(String(hk_v))
			var pv: Variant = (d["price_shifts"] as Dictionary)[hk_v]
			if not bool(pk["ok"]) or not (pv is Dictionary):
				return {"ok": false, "error": "corrupt price_shift row in ECON"}
			var dec_p := WorldSilhouettes.normalize_loaded_value(pv)
			if not bool(dec_p["ok"]) or not (dec_p["value"] is Dictionary):
				return {"ok": false, "error": "corrupt price_shift payload in ECON"}
			new_ps[int(pk["value"])] = (dec_p["value"] as Dictionary).duplicate(true)

	var next_wt := 0.5
	if d.has("knob_settlement_walls_threshold"):
		if not _is_finite_number(d["knob_settlement_walls_threshold"]):
			return {"ok": false, "error": "invalid knob_settlement_walls_threshold in ECON"}
		next_wt = clampf(float(d["knob_settlement_walls_threshold"]), 0.0, 1.0)
	var next_gs := "basic8"
	if d.has("knob_economy_goods_set"):
		var raw_gs := String(d["knob_economy_goods_set"]).strip_edges().to_lower()
		if not (raw_gs in VALID_GOODS_SETS):
			return {"ok": false, "error": "invalid knob_economy_goods_set in ECON"}
		next_gs = raw_gs

	world_seed = int(p_seed["value"])
	sim_day = int(p_day["value"])
	next_loan_id = int(p_nl["value"])
	next_loc_id = int(p_nloc["value"])
	next_notice_seq = int(p_ns["value"])
	knob_settlement_walls_threshold = next_wt
	knob_economy_goods_set = next_gs
	fortifications = new_forts
	market_schedules = new_ms
	embargoes = new_emb
	price_shifts = new_ps
	bank_slots.clear()
	letters_of_credit.clear()
	apply_fortifications_to_world()
	return {"ok": true, "error": ""}


## Per-slot section `0..N-1`: bank accounts, loans, bounties, debt situations, and this slot's letters of credit.
func to_slot_save_dict(player_slot: int) -> Dictionary:
	var has_bs := bank_slots.has(player_slot)
	var mine_locs: Dictionary = {}
	for lid: int in WorldSilhouettes.sorted_int_keys(letters_of_credit):
		var loc: Dictionary = letters_of_credit[lid]
		if int(loc["owner_slot"]) == player_slot:
			mine_locs[RealmRng.to_hex64(lid)] = loc.duplicate(true)
	return {
		"schema_version": SCHEMA_VERSION,
		"slot": player_slot,
		"has_bank_slot": has_bs,
		"bank_slot": _canonical_bank_slot(bank_slots[player_slot] as Dictionary) if has_bs else {},
		"letters_of_credit": mine_locs,
	}


func from_slot_save_dict(player_slot: int, raw: Variant) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "negative ECON slot %d" % player_slot}
	if not (raw is Dictionary):
		return {"ok": false, "error": "ECON slot section must be Dictionary"}
	var d: Dictionary = raw
	if d.has("schema_version"):
		var sv := _as_int(d["schema_version"])
		if not bool(sv["ok"]) or int(sv["value"]) != SCHEMA_VERSION:
			return {"ok": false, "error": "unsupported ECON slot schema_version"}

	var loc_res := _decode_loc_map(d.get("letters_of_credit", {}), player_slot)
	if not bool(loc_res["ok"]):
		return loc_res
	var decoded_locs: Dictionary = loc_res["value"]

	var has_bs := bool(d.get("has_bank_slot", false))
	var decoded_bs: Dictionary = {}
	if has_bs:
		var bs_res := _decode_bank_slot(player_slot, d.get("bank_slot", null))
		if not bool(bs_res["ok"]):
			return bs_res
		decoded_bs = bs_res["value"]

	# Commit atomically for this slot
	if has_bs:
		bank_slots[player_slot] = decoded_bs
	else:
		bank_slots.erase(player_slot)
	# Remove any old LOCs owned by this slot before merging restored LOCs
	for lid: int in WorldSilhouettes.sorted_int_keys(letters_of_credit):
		if int((letters_of_credit[lid] as Dictionary)["owner_slot"]) == player_slot:
			letters_of_credit.erase(lid)
	for lid: int in WorldSilhouettes.sorted_int_keys(decoded_locs):
		letters_of_credit[lid] = decoded_locs[lid]
	return {"ok": true, "error": ""}


func to_econ_sections() -> Array:
	var secs: Array = [SaveGame.slot_section(SaveGame.SHARED_SECTION, save_shared_dict())]
	var seen_slots: Dictionary = {}
	for sl: int in bank_slots.keys():
		seen_slots[int(sl)] = true
	for lid in letters_of_credit.keys():
		seen_slots[int((letters_of_credit[lid] as Dictionary)["owner_slot"])] = true
	for sl: int in WorldSilhouettes.sorted_int_keys(seen_slots):
		if sl >= 0 and sl < SaveGame.SHARED_SECTION:
			secs.append(SaveGame.slot_section(sl, to_slot_save_dict(sl)))
	return secs


func load_econ_chunk(chunk: Dictionary) -> Dictionary:
	var dsecs: Variant = chunk.get("decoded_sections", {})
	if not (dsecs is Dictionary):
		return {"ok": false, "error": "ECON chunk missing decoded_sections"}
	var dm: Dictionary = dsecs
	var shared_k := str(SaveGame.SHARED_SECTION)
	if not dm.has(shared_k):
		return {"ok": false, "error": "ECON chunk missing shared section 255"}
	var backup := to_save_dict()
	var rsh := load_shared_dict(dm[shared_k])
	if not bool(rsh["ok"]):
		from_save_dict(backup)
		return rsh
	for sk in dm.keys():
		var sks := String(sk)
		if sks == shared_k or not sks.is_valid_int():
			continue
		var rsl := from_slot_save_dict(sks.to_int(), dm[sk])
		if not bool(rsl["ok"]):
			from_save_dict(backup)
			return rsl
	return {"ok": true, "error": ""}


## Full lossless $i64 snapshot (shared + all slots, including full 64-bit slots > 2^53).
func to_save_dict() -> Dictionary:
	var out := save_shared_dict()
	var bs_out: Dictionary = {}
	for slot_id: int in WorldSilhouettes.sorted_int_keys(bank_slots):
		bs_out[RealmRng.to_hex64(slot_id)] = _canonical_bank_slot(bank_slots[slot_id] as Dictionary)
	var loc_out: Dictionary = {}
	for lid: int in WorldSilhouettes.sorted_int_keys(letters_of_credit):
		loc_out[RealmRng.to_hex64(lid)] = (letters_of_credit[lid] as Dictionary).duplicate(true)
	out["bank_slots"] = bs_out
	out["letters_of_credit"] = loc_out
	return out


func from_save_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "ECON snapshot must be Dictionary"}
	var d: Dictionary = raw
	if not d.has("bank_slots") or not (d["bank_slots"] is Dictionary) or not d.has("letters_of_credit"):
		return {"ok": false, "error": "ECON snapshot missing bank_slots or letters_of_credit"}

	var staged_bs: Dictionary = {}
	for hk_v in (d["bank_slots"] as Dictionary).keys():
		var pk := _parse_id_key(String(hk_v))
		if not bool(pk["ok"]) or int(pk["value"]) < 0:
			return {"ok": false, "error": "invalid or negative player_slot in ECON bank_slots"}
		var sl := int(pk["value"])
		var bres := _decode_bank_slot(sl, (d["bank_slots"] as Dictionary)[hk_v])
		if not bool(bres["ok"]):
			return bres
		staged_bs[sl] = bres["value"]

	var loc_res := _decode_loc_map(d["letters_of_credit"], -1)
	if not bool(loc_res["ok"]):
		return loc_res

	var backup := to_save_dict()
	var rsh := load_shared_dict(d)
	if not bool(rsh["ok"]):
		from_save_dict(backup)
		return rsh
	bank_slots = staged_bs
	letters_of_credit = loc_res["value"]
	return {"ok": true, "error": ""}


func to_dict(slot: int = -1) -> Dictionary:
	if slot >= 0:
		return to_slot_save_dict(slot)
	return to_save_dict()


func from_dict(arg0: Variant, arg1: Variant = null) -> Dictionary:
	if arg0 is int and not (arg0 is bool) and arg1 != null:
		return from_slot_save_dict(int(arg0), arg1)
	return from_save_dict(arg0)


func slot_hash(player_slot: int) -> String:
	return RealmRng.hash_variant(to_slot_save_dict(player_slot))


func state_hash() -> String:
	return RealmRng.hash_variant(to_save_dict())
