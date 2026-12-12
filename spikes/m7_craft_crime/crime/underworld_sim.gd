class_name UnderworldSim
extends RefCounted
## Crime Organisations & The Fence System for M7 Track 2 (`M7_CRAFT_CRIME`, GAPS G-55 / G-57).
## Strictly MULTIPLAYER_READY: every slot's guild standing, rank, contracts, coin purse,
## owned items, laundering queue, and transaction ledger is keyed by `player_slot: int`.
##
## Features:
## - Local underworld syndicates (`thieves_guild` & `smugglers_ring`) with crackdown heat meter (0.0..1.0)
##   and hard lockdown cap (`heat >= lockdown_cap` forces the Fence dark).
## - Legitimate Shopkeepers STRICTLY REJECT hot/stolen goods (`item.stolen == true`).
## - The Fence buys hot/stolen goods at deterministic payout scaled by guild standing, town heat,
##   and item provenance/notoriety (rejecting lockdown heat or unowned items).
## - The Fence offers Laundering / Reforging Stamp Removal (fee + cooldown ticks): clears `stolen = false`
##   so legal shopkeepers accept the item, while preserving hidden provenance history inside `provenance_hidden`.

const RANK_TITLES := ["Outsider", "Footpad", "Cutpurse", "Shadowbroker", "Guildmaster"]
const LEGAL_MERCHANT_RATE := 0.85

var world_seed: int = 20261212
var current_tick: int = 0
var _tx_seq: int = 0
var _contract_seq: int = 0

var syndicates_by_id: Dictionary = {}        # String -> Dictionary
var standing_by_slot: Dictionary = {}        # int -> Dictionary (syndicate_id -> int 0..100)
var coin_by_slot: Dictionary = {}            # int -> int
var items_by_slot: Dictionary = {}           # int -> Dictionary (item_id_str -> item_dict)
var launder_jobs_by_slot: Dictionary = {}    # int -> Dictionary (item_id_str -> job_dict)
var contracts_by_slot: Dictionary = {}       # int -> Array[Dictionary]
var ledger_by_slot: Dictionary = {}          # int -> Array[Dictionary]
var fence_vault: Array[Dictionary] = []      # fenced goods held by syndicates


func _init(p_seed: int = 20261212) -> void:
	world_seed = p_seed
	_seed_default_syndicates()


func _seed_default_syndicates() -> void:
	syndicates_by_id = {
		"thieves_guild": {
			id = "thieves_guild",
			name = "Nightmarket Cutpurses",
			town_id = "harrow_ford",
			heat = 0.20,
			lockdown_cap = 0.85,
			base_fence_rate = 0.48,
			launder_fee_rate = 0.24,
			launder_cooldown_ticks = 60,
		},
		"smugglers_ring": {
			id = "smugglers_ring",
			name = "Rivergate Smugglers",
			town_id = "wilgsluis",
			heat = 0.15,
			lockdown_cap = 0.85,
			base_fence_rate = 0.52,
			launder_fee_rate = 0.22,
			launder_cooldown_ticks = 45,
		},
	}


func ensure_slot(slot: int, initial_coin: int = 200) -> bool:
	if slot < 0 or initial_coin < 0 or initial_coin > CcRng.MAX_SAFE_JSON_INT:
		return false
	if not standing_by_slot.has(slot):
		standing_by_slot[slot] = {"thieves_guild": 0, "smugglers_ring": 0}
	if not coin_by_slot.has(slot):
		coin_by_slot[slot] = initial_coin
	if not items_by_slot.has(slot):
		items_by_slot[slot] = {}
	if not launder_jobs_by_slot.has(slot):
		launder_jobs_by_slot[slot] = {}
	if not contracts_by_slot.has(slot):
		contracts_by_slot[slot] = []
	if not ledger_by_slot.has(slot):
		ledger_by_slot[slot] = []
	return true


static func rank_of_standing(standing: int) -> int:
	if standing >= 80:
		return 4
	if standing >= 55:
		return 3
	if standing >= 30:
		return 2
	if standing >= 10:
		return 1
	return 0


func get_standing(slot: int, syndicate_id: String) -> int:
	var sm: Dictionary = standing_by_slot.get(slot, {})
	return int(sm.get(syndicate_id, 0))


func set_standing(slot: int, syndicate_id: String, value: int) -> Dictionary:
	if slot < 0 or not syndicates_by_id.has(syndicate_id) or value < 0 or value > 100:
		return {ok = false, error = "invalid_standing_params"}
	ensure_slot(slot)
	(standing_by_slot[slot] as Dictionary)[syndicate_id] = value
	return {ok = true, error = "", standing = value, rank = rank_of_standing(value), rank_title = RANK_TITLES[rank_of_standing(value)]}


func get_syndicate(syndicate_id: String) -> Dictionary:
	if not syndicates_by_id.has(syndicate_id):
		return {}
	return (syndicates_by_id[syndicate_id] as Dictionary).duplicate(true)


func set_syndicate_heat(syndicate_id: String, heat: float) -> Dictionary:
	if not syndicates_by_id.has(syndicate_id):
		return {ok = false, error = "unknown_syndicate:%s" % syndicate_id}
	if not is_finite(heat) or heat < 0.0 or heat > 1.0:
		return {ok = false, error = "invalid_heat_value"}
	var syn: Dictionary = syndicates_by_id[syndicate_id]
	syn.heat = SimpleCraftSim._round_n(heat, 4)
	return {ok = true, error = "", heat = float(syn.heat), locked_down = float(syn.heat) >= float(syn.lockdown_cap)}


func advance_ticks(delta_ticks: int) -> Dictionary:
	if delta_ticks < 0:
		return {ok = false, error = "negative_delta_ticks"}
	if delta_ticks > CcRng.INT64_MAX - current_tick:
		return {ok = false, error = "tick_overflow"}
	current_tick += delta_ticks
	return {ok = true, error = "", current_tick = current_tick}


func register_item(slot: int, item_spec: Dictionary) -> Dictionary:
	if slot < 0 or not (item_spec is Dictionary) or item_spec.is_empty():
		return {ok = false, error = "invalid_item_spec"}
	if CcRng.has_non_finite(item_spec):
		return {ok = false, error = "non_finite_item_spec"}

	var id_p := CcRng.as_string(item_spec.get("item_id", ""))
	var nm_p := CcRng.as_string(item_spec.get("name", ""))
	var bv_p := CcRng.as_int(item_spec.get("base_value_cp", 0))
	var st_p := CcRng.as_bool(item_spec.get("stolen", false))
	var nt_p := CcRng.as_float(item_spec.get("notoriety", 0.35 if bool(st_p.value) else 0.0))
	var sf_p := CcRng.as_string(item_spec.get("stolen_from", "Unknown" if bool(st_p.value) else ""))
	var tk_p := CcRng.as_int(item_spec.get("stolen_tick", current_tick if bool(st_p.value) else 0))
	if not (bool(id_p.ok) and bool(nm_p.ok) and bool(bv_p.ok) and bool(st_p.ok) and bool(nt_p.ok) and bool(sf_p.ok) and bool(tk_p.ok)):
		return {ok = false, error = "invalid_item_field_types"}
	var iid := String(id_p.value)
	if iid.strip_edges() == "" or int(bv_p.value) <= 0 or int(bv_p.value) > CcRng.MAX_SAFE_JSON_INT or float(nt_p.value) < 0.0 or float(nt_p.value) > 1.0 or int(tk_p.value) < 0:
		return {ok = false, error = "item_values_out_of_range"}

	var h_v: Variant = item_spec.get("history", [])
	if not (h_v is Array):
		return {ok = false, error = "invalid_item_history"}
	var hist: Array = []
	for hv: Variant in (h_v as Array):
		var hp := CcRng.as_string(hv)
		if not bool(hp.ok):
			return {ok = false, error = "invalid_item_history_entry"}
		hist.append(String(hp.value))

	var existing_inv: Dictionary = items_by_slot.get(slot, {})
	var existing_jobs: Dictionary = launder_jobs_by_slot.get(slot, {})
	if existing_inv.has(iid) or existing_jobs.has(iid):
		return {ok = false, error = "duplicate_item_id:%s" % iid}

	ensure_slot(slot)
	var inv: Dictionary = items_by_slot[slot]
	var rec := {
		item_id = iid,
		name = String(nm_p.value) if String(nm_p.value).strip_edges() != "" else iid,
		base_value_cp = int(bv_p.value),
		stolen = bool(st_p.value),
		stolen_from = String(sf_p.value),
		stolen_tick = int(tk_p.value),
		notoriety = SimpleCraftSim._round_n(float(nt_p.value), 4),
		laundered = false,
		provenance_hidden = {},
		history = hist,
	}
	inv[iid] = rec
	return {ok = true, error = "", item = rec.duplicate(true)}


func get_item(slot: int, item_id: String) -> Dictionary:
	var inv: Dictionary = items_by_slot.get(slot, {})
	if not inv.has(item_id):
		return {}
	return (inv[item_id] as Dictionary).duplicate(true)


func get_slot_coin(slot: int) -> int:
	return int(coin_by_slot.get(slot, 0))


## Quotes the Fence buyback price & laundering fee deterministically without mutating state.
func quote_fence(slot: int, syndicate_id: String, item_id: String) -> Dictionary:
	if slot < 0 or not syndicates_by_id.has(syndicate_id):
		return {ok = false, error = "invalid_quote_params"}
	var inv: Dictionary = items_by_slot.get(slot, {})
	if not inv.has(item_id):
		return {ok = false, error = "item_not_owned"}
	var syn: Dictionary = syndicates_by_id[syndicate_id]
	var it: Dictionary = inv[item_id]
	var standing := get_standing(slot, syndicate_id)
	var heat := float(syn.heat)
	var notoriety := float(it.notoriety)
	var base_val := float(int(it.base_value_cp))

	var standing_mult := 0.85 + (float(standing) / 100.0) * 0.45
	var heat_mult := 1.0 - heat * 0.42
	var notor_mult := 1.0 - notoriety * 0.25
	var buy_cp := maxi(1, int(round(base_val * float(syn.base_fence_rate) * standing_mult * heat_mult * notor_mult)))
	var launder_fee_cp := maxi(5, int(round(base_val * float(syn.launder_fee_rate) * (1.0 - float(standing) * 0.0025) * (1.0 + heat * 0.40))))
	return {
		ok = true,
		error = "",
		buy_payout_cp = buy_cp,
		launder_fee_cp = launder_fee_cp,
		launder_cooldown_ticks = int(syn.launder_cooldown_ticks),
		standing = standing,
		heat = heat,
		locked_down = heat >= float(syn.lockdown_cap),
	}


## Legitimate Shopkeeper sale: STRICTLY rejects `item.stolen == true`, accepts clean or laundered goods.
func sell_to_legal_merchant(slot: int, item_id: String, merchant_id: String = "merchant_general", tick: int = -1) -> Dictionary:
	if slot < 0 or item_id.strip_edges() == "" or merchant_id.strip_edges() == "":
		return {ok = false, error = "invalid_sale_params"}
	if tick < -1:
		return {ok = false, error = "negative_tick"}
	var inv: Dictionary = items_by_slot.get(slot, {})
	if not inv.has(item_id):
		return {ok = false, error = "item_not_owned"}
	var t := current_tick if tick == -1 else tick
	if t < 0:
		return {ok = false, error = "negative_tick"}

	var it: Dictionary = inv[item_id]
	if bool(it.stolen):
		_tx_seq += 1
		var rej := {
			tx_id = _tx_seq,
			tick = t,
			kind = "legal_merchant_rejected",
			merchant_id = merchant_id,
			item_id = item_id,
			item_name = String(it.name),
			payout_cp = 0,
			reason = "stolen_goods_rejected",
		}
		(ledger_by_slot[slot] as Array).append(rej)
		return {ok = false, error = "stolen_goods_rejected", merchant_id = merchant_id, item_id = item_id}

	var payout := maxi(1, int(round(float(int(it.base_value_cp)) * LEGAL_MERCHANT_RATE)))
	var cur_coin := int(coin_by_slot.get(slot, 0))
	if payout > CcRng.MAX_SAFE_JSON_INT - cur_coin:
		return {ok = false, error = "coin_overflow"}
	coin_by_slot[slot] = cur_coin + payout
	inv.erase(item_id)
	_tx_seq += 1
	var tx := {
		tx_id = _tx_seq,
		tick = t,
		kind = "legal_merchant_sale",
		merchant_id = merchant_id,
		item_id = item_id,
		item_name = String(it.name),
		was_laundered = bool(it.laundered),
		payout_cp = payout,
	}
	(ledger_by_slot[slot] as Array).append(tx)
	return {ok = true, error = "", payout_cp = payout, coin_cp = int(coin_by_slot[slot]), tx = tx}


## The Fence buys hot/stolen goods (scaled by standing, heat, notoriety).
## Negative controls: refuses if town heat >= lockdown_cap or item not owned!
func sell_to_fence(slot: int, syndicate_id: String, item_id: String, tick: int = -1) -> Dictionary:
	if slot < 0 or not syndicates_by_id.has(syndicate_id) or item_id.strip_edges() == "":
		return {ok = false, error = "invalid_fence_sale_params"}
	if tick < -1:
		return {ok = false, error = "negative_tick"}
	var t := current_tick if tick == -1 else tick
	if t < 0:
		return {ok = false, error = "negative_tick"}
	var syn: Dictionary = syndicates_by_id[syndicate_id]
	if float(syn.heat) >= float(syn.lockdown_cap):
		return {ok = false, error = "fence_lockdown_high_heat", heat = float(syn.heat), lockdown_cap = float(syn.lockdown_cap)}
	var inv: Dictionary = items_by_slot.get(slot, {})
	if not inv.has(item_id):
		return {ok = false, error = "item_not_owned"}

	var q := quote_fence(slot, syndicate_id, item_id)
	if not bool(q.ok):
		return q
	var payout := int(q.buy_payout_cp)
	var cur_coin := int(coin_by_slot.get(slot, 0))
	if payout > CcRng.MAX_SAFE_JSON_INT - cur_coin:
		return {ok = false, error = "coin_overflow"}
	var it: Dictionary = (inv[item_id] as Dictionary).duplicate(true)
	(it.history as Array).append("fenced:%s@t%d" % [syndicate_id, t])
	inv.erase(item_id)
	fence_vault.append(it)

	coin_by_slot[slot] = cur_coin + payout
	var new_standing := mini(100, get_standing(slot, syndicate_id) + 4)
	(standing_by_slot[slot] as Dictionary)[syndicate_id] = new_standing
	syn.heat = SimpleCraftSim._round_n(clampf(float(syn.heat) + 0.04, 0.0, 1.0), 4)

	_tx_seq += 1
	var tx := {
		tx_id = _tx_seq,
		tick = t,
		kind = "fence_sale",
		syndicate_id = syndicate_id,
		item_id = item_id,
		item_name = String(it.name),
		payout_cp = payout,
		standing_after = new_standing,
		heat_after = float(syn.heat),
	}
	(ledger_by_slot[slot] as Array).append(tx)
	return {
		ok = true,
		error = "",
		payout_cp = payout,
		coin_cp = int(coin_by_slot[slot]),
		standing = new_standing,
		rank = rank_of_standing(new_standing),
		heat = float(syn.heat),
		tx = tx,
	}


## Starts Laundering / Reforging Stamp Removal at The Fence (fee + cooldown ticks).
func start_launder_item(slot: int, syndicate_id: String, item_id: String, tick: int = -1) -> Dictionary:
	if slot < 0 or not syndicates_by_id.has(syndicate_id) or item_id.strip_edges() == "":
		return {ok = false, error = "invalid_launder_params"}
	if tick < -1:
		return {ok = false, error = "negative_tick"}
	var t := current_tick if tick == -1 else tick
	if t < 0:
		return {ok = false, error = "negative_tick"}
	var syn: Dictionary = syndicates_by_id[syndicate_id]
	if float(syn.heat) >= float(syn.lockdown_cap):
		return {ok = false, error = "fence_lockdown_high_heat"}
	var inv: Dictionary = items_by_slot.get(slot, {})
	if not inv.has(item_id):
		return {ok = false, error = "item_not_owned"}
	var it: Dictionary = inv[item_id]
	if not bool(it.stolen):
		return {ok = false, error = "item_not_stolen"}
	var jobs: Dictionary = launder_jobs_by_slot.get(slot, {})
	if jobs.has(item_id):
		return {ok = false, error = "already_laundering"}

	var cooldown := int(syn.launder_cooldown_ticks)
	if cooldown > CcRng.MAX_SAFE_JSON_INT - t:
		return {ok = false, error = "tick_overflow"}

	var q := quote_fence(slot, syndicate_id, item_id)
	var fee := int(q.launder_fee_cp)
	var coin := int(coin_by_slot.get(slot, 0))
	if coin < fee:
		return {ok = false, error = "insufficient_coin_for_launder", fee_cp = fee, coin_cp = coin}

	coin_by_slot[slot] = coin - fee
	var ready_tick := t + cooldown
	var held_item := it.duplicate(true)
	inv.erase(item_id)
	var job := {
		item_id = item_id,
		syndicate_id = syndicate_id,
		started_tick = t,
		ready_tick = ready_tick,
		fee_cp = fee,
		item = held_item,
	}
	jobs[item_id] = job
	launder_jobs_by_slot[slot] = jobs
	return {ok = true, error = "", fee_cp = fee, ready_tick = ready_tick, coin_cp = int(coin_by_slot[slot])}


## Collects a laundered item after cooldown: clears `stolen = false` while preserving hidden provenance!
func collect_laundered_item(slot: int, syndicate_id: String, item_id: String, tick: int = -1) -> Dictionary:
	if slot < 0 or not syndicates_by_id.has(syndicate_id) or item_id.strip_edges() == "":
		return {ok = false, error = "invalid_collect_params"}
	if tick < -1:
		return {ok = false, error = "negative_tick"}
	var t := current_tick if tick == -1 else tick
	if t < 0:
		return {ok = false, error = "negative_tick"}
	var jobs: Dictionary = launder_jobs_by_slot.get(slot, {})
	if not jobs.has(item_id):
		return {ok = false, error = "no_launder_job_for_item"}
	var job: Dictionary = jobs[item_id]
	if String(job.syndicate_id) != syndicate_id:
		return {ok = false, error = "wrong_syndicate_for_job"}
	if t < int(job.ready_tick):
		return {ok = false, error = "launder_in_progress", remaining_ticks = int(job.ready_tick) - t}

	var it: Dictionary = (job.item as Dictionary).duplicate(true)
	it["provenance_hidden"] = {
		original_stolen_from = String(it.stolen_from),
		original_stolen_tick = int(it.stolen_tick),
		original_notoriety = float(it.notoriety),
		laundered_by = syndicate_id,
		laundered_tick = t,
		stamp_removed = true,
	}
	it["stolen"] = false
	it["laundered"] = true
	it["notoriety"] = 0.0
	(it.history as Array).append("stamp_removed_laundered:%s@t%d" % [syndicate_id, t])

	(items_by_slot[slot] as Dictionary)[item_id] = it
	jobs.erase(item_id)

	var new_standing := mini(100, get_standing(slot, syndicate_id) + 3)
	(standing_by_slot[slot] as Dictionary)[syndicate_id] = new_standing

	_tx_seq += 1
	var tx := {
		tx_id = _tx_seq,
		tick = t,
		kind = "fence_launder_complete",
		syndicate_id = syndicate_id,
		item_id = item_id,
		item_name = String(it.name),
		fee_cp = int(job.fee_cp),
	}
	(ledger_by_slot[slot] as Array).append(tx)
	return {ok = true, error = "", item = it.duplicate(true), standing = new_standing}


## Syndicate underworld contracts (raises guild standing & pays out coin).
func accept_contract(slot: int, syndicate_id: String, title: String, reward_cp: int, standing_gain: int = 12) -> Dictionary:
	if slot < 0 or not syndicates_by_id.has(syndicate_id) or title.strip_edges() == "" or reward_cp <= 0 or reward_cp > CcRng.MAX_SAFE_JSON_INT or standing_gain <= 0 or standing_gain > 100:
		return {ok = false, error = "invalid_contract_params"}
	ensure_slot(slot)
	_contract_seq += 1
	var c := {
		contract_id = _contract_seq,
		syndicate_id = syndicate_id,
		title = title,
		reward_cp = reward_cp,
		standing_gain = standing_gain,
		status = "active",
	}
	(contracts_by_slot[slot] as Array).append(c)
	return {ok = true, error = "", contract = c.duplicate(true)}


func complete_contract(slot: int, contract_id: int) -> Dictionary:
	if slot < 0 or not contracts_by_slot.has(slot):
		return {ok = false, error = "unknown_slot_contracts"}
	var list: Array = contracts_by_slot[slot]
	for c_v: Variant in list:
		var c: Dictionary = c_v
		if int(c.contract_id) == contract_id:
			if String(c.status) != "active":
				return {ok = false, error = "contract_already_completed"}
			var reward := int(c.reward_cp)
			var cur_coin := int(coin_by_slot.get(slot, 0))
			if reward > CcRng.MAX_SAFE_JSON_INT - cur_coin:
				return {ok = false, error = "coin_overflow"}
			c.status = "completed"
			var sid := String(c.syndicate_id)
			coin_by_slot[slot] = cur_coin + reward
			var st := mini(100, get_standing(slot, sid) + int(c.standing_gain))
			(standing_by_slot[slot] as Dictionary)[sid] = st
			var syn: Dictionary = syndicates_by_id[sid]
			syn.heat = SimpleCraftSim._round_n(clampf(float(syn.heat) + 0.05, 0.0, 1.0), 4)
			return {
				ok = true,
				error = "",
				contract = c.duplicate(true),
				standing = st,
				rank = rank_of_standing(st),
				coin_cp = int(coin_by_slot[slot]),
			}
	return {ok = false, error = "unknown_contract_id:%d" % contract_id}


# ==============================================================================
# SERIALISATION & HASHING
# ==============================================================================

func slot_hash(slot: int) -> int:
	return CcRng.hash_variant({
		standing = standing_by_slot.get(slot, {}),
		coin = int(coin_by_slot.get(slot, 0)),
		items = items_by_slot.get(slot, {}),
		launder_jobs = launder_jobs_by_slot.get(slot, {}),
		contracts = contracts_by_slot.get(slot, []),
		ledger = ledger_by_slot.get(slot, []),
	})


func _str_map(m: Dictionary) -> Dictionary:
	var out := {}
	var ks := m.keys()
	ks.sort()
	for k: Variant in ks:
		var v: Variant = m[k]
		if v is Dictionary:
			out[str(k)] = (v as Dictionary).duplicate(true)
		elif v is Array:
			out[str(k)] = (v as Array).duplicate(true)
		else:
			out[str(k)] = v
	return out


func to_dict() -> Dictionary:
	return {
		world_seed_hex = CcRng.to_hex64(world_seed),
		current_tick_hex = CcRng.to_hex64(current_tick),
		tx_seq = _tx_seq,
		contract_seq = _contract_seq,
		syndicates_by_id = syndicates_by_id.duplicate(true),
		standing_by_slot = _str_map(standing_by_slot),
		coin_by_slot = _str_map(coin_by_slot),
		items_by_slot = _str_map(items_by_slot),
		launder_jobs_by_slot = _str_map(launder_jobs_by_slot),
		contracts_by_slot = _str_map(contracts_by_slot),
		ledger_by_slot = _str_map(ledger_by_slot),
		fence_vault = fence_vault.duplicate(true),
	}


func state_hash() -> int:
	return CcRng.hash_variant(to_dict())


static func _validate_syndicate_dict(expected_id: String, sd: Dictionary) -> bool:
	var id_p := CcRng.as_string(sd.get("id", ""))
	var nm_p := CcRng.as_string(sd.get("name", ""))
	var tw_p := CcRng.as_string(sd.get("town_id", ""))
	var ht_p := CcRng.as_float(sd.get("heat", -1.0))
	var lc_p := CcRng.as_float(sd.get("lockdown_cap", -1.0))
	var bf_p := CcRng.as_float(sd.get("base_fence_rate", -1.0))
	var lf_p := CcRng.as_float(sd.get("launder_fee_rate", -1.0))
	var cd_p := CcRng.as_int(sd.get("launder_cooldown_ticks", -1))
	if not (bool(id_p.ok) and bool(nm_p.ok) and bool(tw_p.ok) and bool(ht_p.ok)
			and bool(lc_p.ok) and bool(bf_p.ok) and bool(lf_p.ok) and bool(cd_p.ok)):
		return false
	if String(id_p.value) != expected_id or String(nm_p.value).strip_edges() == "" or String(tw_p.value).strip_edges() == "":
		return false
	if float(ht_p.value) < 0.0 or float(ht_p.value) > 1.0 or float(lc_p.value) <= 0.0 or float(lc_p.value) > 1.0:
		return false
	if float(bf_p.value) <= 0.0 or float(bf_p.value) > 1.0 or float(lf_p.value) <= 0.0 or float(lf_p.value) > 1.0 or int(cd_p.value) < 0:
		return false
	return true


static func _validate_item_dict(expected_id: String, it: Dictionary) -> bool:
	var id_p := CcRng.as_string(it.get("item_id", ""))
	var nm_p := CcRng.as_string(it.get("name", ""))
	var bv_p := CcRng.as_int(it.get("base_value_cp", 0))
	var st_p := CcRng.as_bool(it.get("stolen", null))
	var ln_p := CcRng.as_bool(it.get("laundered", null))
	var nt_p := CcRng.as_float(it.get("notoriety", -1.0))
	var sf_p := CcRng.as_string(it.get("stolen_from", null))
	var tk_p := CcRng.as_int(it.get("stolen_tick", -1))
	if not (bool(id_p.ok) and bool(nm_p.ok) and bool(bv_p.ok) and bool(st_p.ok)
			and bool(ln_p.ok) and bool(nt_p.ok) and bool(sf_p.ok) and bool(tk_p.ok)):
		return false
	if expected_id != "" and String(id_p.value) != expected_id:
		return false
	if String(id_p.value).strip_edges() == "" or String(nm_p.value).strip_edges() == "":
		return false
	if int(bv_p.value) <= 0 or float(nt_p.value) < 0.0 or float(nt_p.value) > 1.0 or int(tk_p.value) < 0:
		return false
	if not (it.get("provenance_hidden", null) is Dictionary) or not (it.get("history", null) is Array):
		return false
	return true


static func from_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {ok = false, error = "underworld_not_dict", sim = null}
	var src: Dictionary = d
	if CcRng.has_non_finite(src):
		return {ok = false, error = "non_finite_underworld_state", sim = null}
	var seed_r := CcRng.from_hex64(src.get("world_seed_hex", ""))
	if not bool(seed_r.ok):
		return {ok = false, error = "invalid_underworld_seed", sim = null}
	var tk_r := CcRng.from_hex64(src.get("current_tick_hex", ""))
	var tx_p := CcRng.as_int(src.get("tx_seq", 0))
	var cs_p := CcRng.as_int(src.get("contract_seq", 0))
	if not (bool(tk_r.ok) and bool(tx_p.ok) and bool(cs_p.ok)) or int(tk_r.value) < 0 or int(tx_p.value) < 0 or int(cs_p.value) < 0:
		return {ok = false, error = "invalid_underworld_counters", sim = null}

	var sim := UnderworldSim.new(int(seed_r.value))
	sim.current_tick = int(tk_r.value)
	sim._tx_seq = int(tx_p.value)
	sim._contract_seq = int(cs_p.value)

	var syn_v: Variant = src.get("syndicates_by_id", {})
	if not (syn_v is Dictionary) or (syn_v as Dictionary).is_empty():
		return {ok = false, error = "invalid_syndicates", sim = null}
	sim.syndicates_by_id.clear()
	for sk: Variant in (syn_v as Dictionary).keys():
		var sk_s := String(sk)
		var sv: Variant = (syn_v as Dictionary)[sk]
		if not (sv is Dictionary) or not _validate_syndicate_dict(sk_s, sv as Dictionary):
			return {ok = false, error = "invalid_syndicate_entry", sim = null}
		sim.syndicates_by_id[sk_s] = (sv as Dictionary).duplicate(true)

	var cm_v: Variant = src.get("coin_by_slot", {})
	if not (cm_v is Dictionary):
		return {ok = false, error = "invalid_coin_by_slot", sim = null}
	for k: Variant in (cm_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_coin", sim = null}
		var cp := CcRng.as_int((cm_v as Dictionary)[k])
		if not bool(cp.ok) or int(cp.value) < 0:
			return {ok = false, error = "negative_coin_value", sim = null}
		sim.coin_by_slot[String(k).to_int()] = int(cp.value)

	var st_v: Variant = src.get("standing_by_slot", {})
	if not (st_v is Dictionary):
		return {ok = false, error = "invalid_standing_by_slot", sim = null}
	for k: Variant in (st_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_standing_by_slot", sim = null}
		var sm: Variant = (st_v as Dictionary)[k]
		if not (sm is Dictionary):
			return {ok = false, error = "invalid_dict_standing_by_slot", sim = null}
		var clean_sm := {}
		for sid: Variant in (sm as Dictionary).keys():
			var sids := String(sid)
			if not sim.syndicates_by_id.has(sids):
				return {ok = false, error = "unknown_standing_syndicate", sim = null}
			var sp := CcRng.as_int((sm as Dictionary)[sid])
			if not bool(sp.ok) or int(sp.value) < 0 or int(sp.value) > 100:
				return {ok = false, error = "invalid_standing_value", sim = null}
			clean_sm[sids] = int(sp.value)
		sim.standing_by_slot[String(k).to_int()] = clean_sm

	var it_v: Variant = src.get("items_by_slot", {})
	if not (it_v is Dictionary):
		return {ok = false, error = "invalid_items_by_slot", sim = null}
	for k: Variant in (it_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_items_by_slot", sim = null}
		var im: Variant = (it_v as Dictionary)[k]
		if not (im is Dictionary):
			return {ok = false, error = "invalid_dict_items_by_slot", sim = null}
		var clean_im := {}
		for ik: Variant in (im as Dictionary).keys():
			var iks := String(ik)
			var iv: Variant = (im as Dictionary)[ik]
			if not (iv is Dictionary) or not _validate_item_dict(iks, iv as Dictionary):
				return {ok = false, error = "invalid_item_entry", sim = null}
			clean_im[iks] = (iv as Dictionary).duplicate(true)
		sim.items_by_slot[String(k).to_int()] = clean_im

	var lj_v: Variant = src.get("launder_jobs_by_slot", {})
	if not (lj_v is Dictionary):
		return {ok = false, error = "invalid_launder_jobs_by_slot", sim = null}
	for k: Variant in (lj_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_launder_jobs_by_slot", sim = null}
		var jm: Variant = (lj_v as Dictionary)[k]
		if not (jm is Dictionary):
			return {ok = false, error = "invalid_dict_launder_jobs_by_slot", sim = null}
		var clean_jm := {}
		for jk: Variant in (jm as Dictionary).keys():
			var jks := String(jk)
			var jv: Variant = (jm as Dictionary)[jk]
			if not (jv is Dictionary):
				return {ok = false, error = "invalid_launder_job_entry", sim = null}
			var jd: Dictionary = jv
			var jid_p := CcRng.as_string(jd.get("item_id", ""))
			var jsy_p := CcRng.as_string(jd.get("syndicate_id", ""))
			var jst_p := CcRng.as_int(jd.get("started_tick", -1))
			var jrd_p := CcRng.as_int(jd.get("ready_tick", -1))
			var jfe_p := CcRng.as_int(jd.get("fee_cp", -1))
			var jit_v: Variant = jd.get("item", null)
			if not (bool(jid_p.ok) and bool(jsy_p.ok) and bool(jst_p.ok) and bool(jrd_p.ok) and bool(jfe_p.ok) and (jit_v is Dictionary)):
				return {ok = false, error = "invalid_launder_job_fields", sim = null}
			if String(jid_p.value) != jks or not sim.syndicates_by_id.has(String(jsy_p.value)) or int(jst_p.value) < 0 or int(jrd_p.value) < int(jst_p.value) or int(jfe_p.value) < 0:
				return {ok = false, error = "invalid_launder_job_values", sim = null}
			if not _validate_item_dict(jks, jit_v as Dictionary):
				return {ok = false, error = "invalid_launder_job_item", sim = null}
			clean_jm[jks] = jd.duplicate(true)
		sim.launder_jobs_by_slot[String(k).to_int()] = clean_jm

	var ct_v: Variant = src.get("contracts_by_slot", {})
	if not (ct_v is Dictionary):
		return {ok = false, error = "invalid_contracts_by_slot", sim = null}
	for k: Variant in (ct_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_contracts_by_slot", sim = null}
		var av: Variant = (ct_v as Dictionary)[k]
		if not (av is Array):
			return {ok = false, error = "invalid_array_contracts_by_slot", sim = null}
		for cv: Variant in (av as Array):
			if not (cv is Dictionary):
				return {ok = false, error = "invalid_contract_entry", sim = null}
			var cd: Dictionary = cv
			var cid_p := CcRng.as_int(cd.get("contract_id", 0))
			var csy_p := CcRng.as_string(cd.get("syndicate_id", ""))
			var ctl_p := CcRng.as_string(cd.get("title", ""))
			var crw_p := CcRng.as_int(cd.get("reward_cp", 0))
			var csg_p := CcRng.as_int(cd.get("standing_gain", 0))
			var cst_p := CcRng.as_string(cd.get("status", ""))
			if not (bool(cid_p.ok) and bool(csy_p.ok) and bool(ctl_p.ok) and bool(crw_p.ok) and bool(csg_p.ok) and bool(cst_p.ok)):
				return {ok = false, error = "invalid_contract_fields", sim = null}
			if int(cid_p.value) < 1 or not sim.syndicates_by_id.has(String(csy_p.value)) or String(ctl_p.value).strip_edges() == "" or int(crw_p.value) <= 0 or int(csg_p.value) <= 0 or int(csg_p.value) > 100 or not (String(cst_p.value) in ["active", "completed"]):
				return {ok = false, error = "invalid_contract_values", sim = null}
		sim.contracts_by_slot[String(k).to_int()] = (av as Array).duplicate(true)

	var ld_v: Variant = src.get("ledger_by_slot", {})
	if not (ld_v is Dictionary):
		return {ok = false, error = "invalid_ledger_by_slot", sim = null}
	for k: Variant in (ld_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_ledger_by_slot", sim = null}
		var av: Variant = (ld_v as Dictionary)[k]
		if not (av is Array):
			return {ok = false, error = "invalid_array_ledger_by_slot", sim = null}
		for lv: Variant in (av as Array):
			if not (lv is Dictionary):
				return {ok = false, error = "invalid_ledger_entry", sim = null}
		sim.ledger_by_slot[String(k).to_int()] = (av as Array).duplicate(true)

	# Verify slot map completeness so post-load mutations can never hit missing companion maps
	for sl_k: Variant in sim.items_by_slot.keys():
		if not (sim.ledger_by_slot.has(sl_k) and sim.standing_by_slot.has(sl_k) and sim.coin_by_slot.has(sl_k)):
			return {ok = false, error = "incomplete_slot_maps", sim = null}
	for sl_k: Variant in sim.launder_jobs_by_slot.keys():
		if not (sim.items_by_slot.has(sl_k) and sim.ledger_by_slot.has(sl_k) and sim.standing_by_slot.has(sl_k)):
			return {ok = false, error = "incomplete_slot_maps", sim = null}

	var fv: Variant = src.get("fence_vault", [])
	if not (fv is Array):
		return {ok = false, error = "invalid_fence_vault", sim = null}
	sim.fence_vault.clear()
	for fit_v: Variant in (fv as Array):
		if not (fit_v is Dictionary) or not _validate_item_dict("", fit_v as Dictionary):
			return {ok = false, error = "invalid_fence_vault_entry", sim = null}
		sim.fence_vault.append((fit_v as Dictionary).duplicate(true))

	return {ok = true, error = "", sim = sim}
