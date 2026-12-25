class_name M8EconomySiege
extends RefCounted
## M8 Track 1 — Banking (Counting House), Siege & Wall Integrity, and Market Days.
##
## 1. Counting House Banking (per-`player_slot`, ZERO singletons):
##    - Branch deposits with daily interest accrual.
##    - Loans with collateral, daily interest, repayment, and automatic default bounty + debt Situation!
##    - Weightless cross-city Promissory Letters of Credit (`deposit @ City A -> redeem @ City B` minus fee).
## 2. Siege & Wall Integrity:
##    - Per-settlement 5-section fortifications (`north_wall`, `east_wall`, `south_wall`, `west_wall`,
##      `gatehouse`), HP `0..100%`, trebuchet/ram/fire_pots siege damage, `wall_breached == true` lowering
##      garrison defense & opening assault path, and post-siege repair cost/progress.
##    - Synchronizes wall breach state back into `WorldSilhouettes` distant town skylines!
## 3. Market Days:
##    - Periodic scheduled Market Days per settlement boosting merchant stock & coin liquidity,
##      narrowing bid/ask spread, drawing regional caravans, and opening temporary luxury stalls.

const _Rng = preload("res://core/m8_rng.gd")

const WALL_SECTIONS := ["north_wall", "east_wall", "south_wall", "west_wall", "gatehouse"]

const SIEGE_ENGINES := {
	"trebuchet": {"label": "Counterweight Trebuchet", "curtain_dmg": 34.0, "gate_dmg": 24.0, "unrest_delta": 0.03},
	"battering_ram": {"label": "Ironclad Battering Ram", "curtain_dmg": 14.0, "gate_dmg": 38.0, "unrest_delta": 0.02},
	"fire_pots": {"label": "Greek-Pitch Fire Pots", "curtain_dmg": 18.0, "gate_dmg": 20.0, "unrest_delta": 0.06},
}

const DEPOSIT_DAILY_RATE := 0.0020   # 0.20%/day (~6%/month)
const LOAN_DAILY_RATE := 0.0045      # 0.45%/day
const LOC_FEE_RATE := 0.03           # 3% cross-city transfer fee
const REPAIR_COIN_PER_HP := 2        # 2g per 1% wall integrity restored

var world: WorldSilhouettes
var world_seed: int = 1
var sim_day: int = 1

# Per-slot Banking ledgers (strictly isolated by int player_slot!)
var bank_slots: Dictionary = {}       # int player_slot -> Dictionary
var letters_of_credit: Dictionary = {} # int loc_id -> Dictionary
var next_loan_id: int = 40001
var next_loc_id: int = 50001

# Per-settlement Fortifications & Market Day schedules (keyed by int64 settlement_id)
var fortifications: Dictionary = {}   # int settlement_id -> Dictionary
var market_schedules: Dictionary = {} # int settlement_id -> Dictionary


func _init(world_ref: WorldSilhouettes, seed_val: int = 1) -> void:
	world = world_ref
	world_seed = seed_val
	sync_from_world()


func sync_from_world() -> void:
	fortifications.clear()
	market_schedules.clear()
	if world == null:
		return
	for sid: int in _Rng.sorted_int_keys(world.settlements):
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
		var offset := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_ECO_TRADE, 7, 0, 0, 6)
		market_schedules[sid] = {
			"settlement_id": sid,
			"period_days": 7,
			"offset_day": offset,
			"base_caravans": 2 if int(s["tier"]) >= 2 else 1,
		}


func _ensure_bank_slot(player_slot: int) -> Dictionary:
	if not bank_slots.has(player_slot):
		bank_slots[player_slot] = {
			"player_slot": player_slot,
			"deposits_by_branch": {},  # int settlement_id -> float coin
			"loans": [],               # Array[Dictionary]
			"bounty_by_faction": {},   # int faction_id -> int coin
			"debt_situations": [],     # Array[Dictionary]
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
		for slot_id: int in _Rng.sorted_int_keys(bank_slots):
			var bs: Dictionary = bank_slots[slot_id]
			# 1. Accrue deposit interest
			var deps: Dictionary = bs["deposits_by_branch"]
			for bid: int in _Rng.sorted_int_keys(deps):
				var bal := float(deps[bid])
				if bal > 0.0:
					var gain := snappedf(bal * DEPOSIT_DAILY_RATE, 0.01)
					deps[bid] = snappedf(bal + gain, 0.01)
					bs["interest_earned_total"] = snappedf(float(bs["interest_earned_total"]) + gain, 0.01)
					total_interest += gain
			# 2. Accrue loan interest & trigger default bounty past due_day!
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


func start_siege(settlement_id: int, attacker_faction: int, engine_kind: String = "trebuchet") -> Dictionary:
	if not fortifications.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	if not SIEGE_ENGINES.has(engine_kind):
		return {"ok": false, "error": "unknown siege engine: %s" % engine_kind}
	var fort: Dictionary = fortifications[settlement_id]
	if not bool(fort["has_walls"]):
		return {"ok": false, "error": "cannot lay wall siege to non-walled hamlet %d" % settlement_id}
	fort["under_siege"] = true
	fort["attacker_faction"] = attacker_faction
	fort["active_engine"] = engine_kind
	if world != null and world.settlements.has(settlement_id):
		world.settlements[settlement_id]["besieged"] = true
	return {"ok": true, "settlement_id": settlement_id, "engine": engine_kind}


func bombard_wall(settlement_id: int, section_id: String, engine_kind: String, volleys: int = 1) -> Dictionary:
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
	if world != null:
		world.settlements[settlement_id]["besieged"] = true
		world.settlements[settlement_id]["unrest"] = snappedf(
			clampf(float(world.settlements[settlement_id]["unrest"]) + float(eng["unrest_delta"]) * float(volleys), 0.0, 1.0),
			0.001
		)
		world.update_settlement_wall_silhouette(settlement_id, bool(fort["wall_breached"]))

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
	if world != null:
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
# 3. MARKET DAYS (PERIODIC STOCK/LIQUIDITY SURGE, SPREAD DROP, LUXURIES)
# ==============================================================================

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
	var active_md := (not besieged) and (((d + int(ms["offset_day"])) % int(ms["period_days"])) == 0)
	var base_grain := float(s.get("grain_price", 1.0))
	var base_lux := float(s.get("luxury_price", 20.0))

	var stock_mult := 1.68 if active_md else (0.55 if besieged else 1.0)
	var liq_mult := 1.85 if active_md else (0.45 if besieged else 1.0)
	var spread_pct := 9.5 if active_md else (28.0 if besieged else 18.0)
	var discount_pct := 12.0 if active_md else 0.0
	var caravans := (int(ms["base_caravans"]) + 3) if active_md else (0 if besieged else int(ms["base_caravans"]))
	var luxury_avail := active_md or (int(s["tier"]) >= 2 and not besieged)
	var eff_grain := snappedf(base_grain * (1.0 - discount_pct / 100.0) * (1.35 if besieged else 1.0), 0.01)

	return {
		"ok": true,
		"settlement_id": settlement_id,
		"settlement_name": String(s["name"]),
		"day": d,
		"is_market_day": active_md,
		"suspended_by_siege": besieged,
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


func slot_hash(player_slot: int) -> String:
	var mine_locs: Dictionary = {}
	for lid: int in _Rng.sorted_int_keys(letters_of_credit):
		var loc: Dictionary = letters_of_credit[lid]
		if int(loc["owner_slot"]) == player_slot:
			mine_locs[lid] = loc
	return _Rng.to_hex64(_Rng.hash_variant({
		"bank_slot": bank_slots.get(player_slot, {}),
		"letters_of_credit": mine_locs,
	}))


func state_hash() -> String:
	return _Rng.to_hex64(_Rng.hash_variant({
		"world_seed": world_seed,
		"sim_day": sim_day,
		"next_loan_id": next_loan_id,
		"next_loc_id": next_loc_id,
		"bank_slots": bank_slots,
		"letters_of_credit": letters_of_credit,
		"fortifications": fortifications,
		"market_schedules": market_schedules,
	}))


func to_dict() -> Dictionary:
	var bs_out: Dictionary = {}
	for slot_id: int in _Rng.sorted_int_keys(bank_slots):
		var bs: Dictionary = (bank_slots[slot_id] as Dictionary).duplicate(true)
		var dep_hex: Dictionary = {}
		for bid: int in _Rng.sorted_int_keys(bs["deposits_by_branch"] as Dictionary):
			dep_hex[_Rng.to_hex64(bid)] = snappedf(float((bs["deposits_by_branch"] as Dictionary)[bid]), 0.01)
		var bty_hex: Dictionary = {}
		for fid: int in _Rng.sorted_int_keys(bs["bounty_by_faction"] as Dictionary):
			bty_hex[_Rng.to_hex64(fid)] = _Rng.encode_json_lossless(int((bs["bounty_by_faction"] as Dictionary)[fid]))
		bs["deposits_by_branch"] = {}
		bs["bounty_by_faction"] = {}
		var enc: Dictionary = _Rng.encode_json_lossless(bs)
		enc["deposits_by_branch"] = dep_hex
		enc["bounty_by_faction"] = bty_hex
		bs_out[_Rng.to_hex64(slot_id)] = enc

	var loc_out: Dictionary = {}
	for lid: int in _Rng.sorted_int_keys(letters_of_credit):
		loc_out[_Rng.to_hex64(lid)] = _Rng.encode_json_lossless(letters_of_credit[lid])
	var fort_out: Dictionary = {}
	for sid: int in _Rng.sorted_int_keys(fortifications):
		fort_out[_Rng.to_hex64(sid)] = _Rng.encode_json_lossless(fortifications[sid])
	var ms_out: Dictionary = {}
	for sid: int in _Rng.sorted_int_keys(market_schedules):
		ms_out[_Rng.to_hex64(sid)] = _Rng.encode_json_lossless(market_schedules[sid])

	return {
		"world_seed": _Rng.encode_json_lossless(world_seed),
		"sim_day": _Rng.encode_json_lossless(sim_day),
		"next_loan_id": _Rng.encode_json_lossless(next_loan_id),
		"next_loc_id": _Rng.encode_json_lossless(next_loc_id),
		"bank_slots": bs_out,
		"letters_of_credit": loc_out,
		"fortifications": fort_out,
		"market_schedules": ms_out,
	}


func from_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "civic snapshot must be Dictionary"}
	var d: Dictionary = raw
	for req: String in ["world_seed", "sim_day", "next_loan_id", "next_loc_id", "bank_slots", "letters_of_credit", "fortifications", "market_schedules"]:
		if not d.has(req):
			return {"ok": false, "error": "civic snapshot missing key: %s" % req}
	var dec_seed := _Rng.decode_json_lossless(d["world_seed"])
	var dec_day := _Rng.decode_json_lossless(d["sim_day"])
	var dec_nl := _Rng.decode_json_lossless(d["next_loan_id"])
	var dec_nloc := _Rng.decode_json_lossless(d["next_loc_id"])
	if not bool(dec_seed["ok"]) or not bool(dec_day["ok"]) or not bool(dec_nl["ok"]) or not bool(dec_nloc["ok"]):
		return {"ok": false, "error": "corrupt header ints in civic snapshot"}

	if not (d["bank_slots"] is Dictionary) or not (d["letters_of_credit"] is Dictionary) \
		or not (d["fortifications"] is Dictionary) or not (d["market_schedules"] is Dictionary):
		return {"ok": false, "error": "civic tables must be Dictionary"}

	var new_bs: Dictionary = {}
	for hk_v in (d["bank_slots"] as Dictionary).keys():
		var pk := _Rng.from_hex64(String(hk_v))
		if not bool(pk["ok"]) or int(pk["value"]) < 0:
			return {"ok": false, "error": "invalid or negative player_slot in bank_slots"}
		var slot_id := int(pk["value"])
		var raw_entry: Variant = (d["bank_slots"] as Dictionary)[hk_v]
		if not (raw_entry is Dictionary):
			return {"ok": false, "error": "bank_slot row must be Dictionary"}
		var copy_e: Dictionary = (raw_entry as Dictionary).duplicate(true)
		var raw_deps: Variant = copy_e.get("deposits_by_branch", {})
		var raw_bty: Variant = copy_e.get("bounty_by_faction", {})
		if not (raw_deps is Dictionary) or not (raw_bty is Dictionary):
			return {"ok": false, "error": "deposits/bounty must be Dictionary"}
		copy_e["deposits_by_branch"] = {}
		copy_e["bounty_by_faction"] = {}
		var dec_e := _Rng.decode_json_lossless(copy_e)
		if not bool(dec_e["ok"]) or not (dec_e["value"] is Dictionary):
			return {"ok": false, "error": "corrupt bank_slot row"}
		var bs_d: Dictionary = dec_e["value"]
		var dec_deps: Dictionary = {}
		for bhk_v in (raw_deps as Dictionary).keys():
			var bpk := _Rng.from_hex64(String(bhk_v))
			var bv: Variant = (raw_deps as Dictionary)[bhk_v]
			if not bool(bpk["ok"]) or not _Rng.is_finite_number(bv) or float(bv) < 0.0:
				return {"ok": false, "error": "invalid deposit balance in snapshot"}
			dec_deps[int(bpk["value"])] = snappedf(float(bv), 0.01)
		var dec_bty: Dictionary = {}
		for fhk_v in (raw_bty as Dictionary).keys():
			var fpk := _Rng.from_hex64(String(fhk_v))
			var fpv := _Rng.decode_json_lossless((raw_bty as Dictionary)[fhk_v])
			if not bool(fpk["ok"]) or not bool(fpv["ok"]) or int(fpv["value"]) < 0:
				return {"ok": false, "error": "invalid bounty in snapshot"}
			dec_bty[int(fpk["value"])] = int(fpv["value"])
		bs_d["deposits_by_branch"] = dec_deps
		bs_d["bounty_by_faction"] = dec_bty
		new_bs[slot_id] = bs_d

	var new_locs: Dictionary = {}
	for hk_v in (d["letters_of_credit"] as Dictionary).keys():
		var pk := _Rng.from_hex64(String(hk_v))
		var pv := _Rng.decode_json_lossless((d["letters_of_credit"] as Dictionary)[hk_v])
		if not bool(pk["ok"]) or not bool(pv["ok"]) or not (pv["value"] is Dictionary):
			return {"ok": false, "error": "corrupt letter_of_credit row"}
		var loc_d: Dictionary = pv["value"]
		if int(loc_d.get("owner_slot", -1)) < 0 or int(loc_d.get("face_value", 0)) <= 0:
			return {"ok": false, "error": "invalid letter_of_credit owner or face_value"}
		new_locs[int(pk["value"])] = loc_d

	var new_forts: Dictionary = {}
	for hk_v in (d["fortifications"] as Dictionary).keys():
		var pk := _Rng.from_hex64(String(hk_v))
		var pv := _Rng.decode_json_lossless((d["fortifications"] as Dictionary)[hk_v])
		if not bool(pk["ok"]) or not bool(pv["ok"]) or not (pv["value"] is Dictionary):
			return {"ok": false, "error": "corrupt fortification row"}
		new_forts[int(pk["value"])] = pv["value"]

	var new_ms: Dictionary = {}
	for hk_v in (d["market_schedules"] as Dictionary).keys():
		var pk := _Rng.from_hex64(String(hk_v))
		var pv := _Rng.decode_json_lossless((d["market_schedules"] as Dictionary)[hk_v])
		if not bool(pk["ok"]) or not bool(pv["ok"]) or not (pv["value"] is Dictionary):
			return {"ok": false, "error": "corrupt market_schedule row"}
		new_ms[int(pk["value"])] = pv["value"]

	# Atomic commit
	world_seed = int(dec_seed["value"])
	sim_day = int(dec_day["value"])
	next_loan_id = int(dec_nl["value"])
	next_loc_id = int(dec_nloc["value"])
	bank_slots = new_bs
	letters_of_credit = new_locs
	fortifications = new_forts
	market_schedules = new_ms
	return {"ok": true}
