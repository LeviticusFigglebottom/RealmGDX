class_name UnderworldSim
extends RefCounted
## Integrated Crime Organisations & The Fence System (`game/crime/`, GAPS G-55 / G-57).
## Strictly MULTIPLAYER_READY: every slot's guild standing, rank, contracts, coin purse,
## owned items, laundering queue, and transaction ledger is strictly keyed by `player_slot: int` (0..254).
## Uses canonical `RealmRng`, `NoticeFeed`, and lossless `$i64` JSON
## (ZERO forked RNG helpers; ZERO `*_hex` keys; ZERO `var_to_bytes`).

const SCHEMA_VERSION := 1
const RANK_TITLES := ["Outsider", "Footpad", "Cutpurse", "Shadowbroker", "Guildmaster"]
const LEGAL_MERCHANT_RATE := 0.85

var world_seed: int = 20261212
var current_tick: int = 0
var _tx_seq: int = 0
var _contract_seq: int = 0
var notice_feed: NoticeFeed = null

var syndicates_by_id: Dictionary = {}        # String -> Dictionary
var standing_by_slot: Dictionary = {}        # int -> Dictionary (syndicate_id -> int 0..100)
var coin_by_slot: Dictionary = {}            # int -> int
var items_by_slot: Dictionary = {}           # int -> Dictionary (item_id_str -> item_dict)
var launder_jobs_by_slot: Dictionary = {}    # int -> Dictionary (item_id_str -> job_dict)
var contracts_by_slot: Dictionary = {}       # int -> Array[Dictionary]
var ledger_by_slot: Dictionary = {}          # int -> Array[Dictionary]
var fence_vault: Array[Dictionary] = []      # fenced goods held by syndicates
## The one inventory (cloud W ledger, docs/cloud/z/OWNERS.md): where a game binds one, a slot's goods live in this
## ItemLedger (goods stacks with the `stolen` mark), not in items_by_slot, which then stays empty for that slot.
var item_ledger: ItemLedger = null


func _init(p_seed: int = 20261212) -> void:
	world_seed = p_seed
	_seed_default_syndicates()


func _seed_default_syndicates() -> void:
	syndicates_by_id = {
		"thieves_guild": {
			"id": "thieves_guild",
			"name": "Nightmarket Cutpurses",
			"town_id": "harrow_ford",
			"settlement_id": 1001,
			"chronicle_faction_id": 0,
			"heat": 0.20,
			"lockdown_cap": 0.85,
			"base_fence_rate": 0.48,
			"launder_fee_rate": 0.24,
			"launder_cooldown_ticks": 60,
		},
		"smugglers_ring": {
			"id": "smugglers_ring",
			"name": "Rivergate Smugglers",
			"town_id": "wilgsluis",
			"settlement_id": 1002,
			"chronicle_faction_id": 0,
			"heat": 0.15,
			"lockdown_cap": 0.85,
			"base_fence_rate": 0.52,
			"launder_fee_rate": 0.22,
			"launder_cooldown_ticks": 45,
		},
	}


func ensure_slot(slot: int, initial_coin: int = 200) -> bool:
	if not CcData.is_valid_slot(slot) or initial_coin < 0:
		return false
	if not standing_by_slot.has(slot):
		var st := {}
		for sid: Variant in syndicates_by_id.keys():
			st[String(sid)] = 0
		standing_by_slot[slot] = st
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


func unregister_slot(slot: int) -> void:
	standing_by_slot.erase(slot)
	coin_by_slot.erase(slot)
	items_by_slot.erase(slot)
	launder_jobs_by_slot.erase(slot)
	contracts_by_slot.erase(slot)
	ledger_by_slot.erase(slot)


func known_slots() -> Array[int]:
	var seen: Dictionary = {}
	for m: Dictionary in [standing_by_slot, coin_by_slot, items_by_slot, launder_jobs_by_slot, contracts_by_slot, ledger_by_slot]:
		for k: Variant in m.keys():
			seen[int(k)] = true
	var out: Array[int] = []
	for k: Variant in seen.keys():
		out.append(int(k))
	out.sort()
	return out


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


func _notify_rank_promotion(slot: int, syndicate_id: String, old_rank: int, new_rank: int, tick: int) -> void:
	if new_rank <= old_rank or notice_feed == null or not notice_feed.has_slot(slot):
		return
	var syn: Dictionary = syndicates_by_id.get(syndicate_id, {})
	var syn_name := String(syn.get("name", syndicate_id))
	var sid := int(syn.get("settlement_id", 1001))
	notice_feed.push_event(slot, "event.OfficeGranted", {
		"settlement_id": sid,
		"tick": tick,
		"event_id": new_rank,
		"importance": 0.74,
		"player_caused": true,
		"text": "Promoted to %s in %s." % [RANK_TITLES[new_rank], syn_name],
	})


func get_standing(slot: int, syndicate_id: String) -> int:
	var sm: Dictionary = standing_by_slot.get(slot, {})
	return int(sm.get(syndicate_id, 0))


func set_standing(slot: int, syndicate_id: String, value: int) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not syndicates_by_id.has(syndicate_id) or value < 0 or value > 100:
		return {"ok": false, "error": "invalid_standing_params"}
	ensure_slot(slot)
	var old_rank := rank_of_standing(get_standing(slot, syndicate_id))
	(standing_by_slot[slot] as Dictionary)[syndicate_id] = value
	var new_rank := rank_of_standing(value)
	_notify_rank_promotion(slot, syndicate_id, old_rank, new_rank, current_tick)
	return {"ok": true, "error": "", "standing": value, "rank": new_rank, "rank_title": RANK_TITLES[new_rank]}


func get_syndicate(syndicate_id: String) -> Dictionary:
	if not syndicates_by_id.has(syndicate_id):
		return {}
	return (syndicates_by_id[syndicate_id] as Dictionary).duplicate(true)


func set_syndicate_heat(syndicate_id: String, heat: float) -> Dictionary:
	if not syndicates_by_id.has(syndicate_id):
		return {"ok": false, "error": "unknown_syndicate:%s" % syndicate_id}
	if not is_finite(heat) or heat < 0.0 or heat > 1.0:
		return {"ok": false, "error": "invalid_heat_value"}
	var syn: Dictionary = syndicates_by_id[syndicate_id]
	syn["heat"] = CcData.round_n(heat, 4)
	return {"ok": true, "error": "", "heat": float(syn["heat"]), "locked_down": float(syn["heat"]) >= float(syn["lockdown_cap"])}


func advance_ticks(delta_ticks: int) -> Dictionary:
	if delta_ticks < 0:
		return {"ok": false, "error": "negative_delta_ticks"}
	var nxt := CcData.add_int_safe(current_tick, delta_ticks)
	if not bool(nxt["ok"]):
		return {"ok": false, "error": "tick_overflow"}
	current_tick = int(nxt["value"])
	return {"ok": true, "error": "", "current_tick": current_tick}


func register_item(slot: int, item_spec: Dictionary) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not (item_spec is Dictionary) or item_spec.is_empty():
		return {"ok": false, "error": "invalid_item_spec"}
	if CcData.has_non_finite(item_spec):
		return {"ok": false, "error": "non_finite_item_spec"}

	var id_p := CcData.as_string(item_spec.get("item_id", ""))
	var nm_p := CcData.as_string(item_spec.get("name", ""))
	var bv_p := CcData.as_int(item_spec.get("base_value_cp", 0))
	var st_p := CcData.as_bool(item_spec.get("stolen", false))
	var nt_p := CcData.as_float(item_spec.get("notoriety", 0.35 if bool(st_p["value"]) else 0.0))
	var sf_p := CcData.as_string(item_spec.get("stolen_from", "Unknown" if bool(st_p["value"]) else ""))
	var tk_p := CcData.as_int(item_spec.get("stolen_tick", current_tick if bool(st_p["value"]) else 0))
	if not (bool(id_p["ok"]) and bool(nm_p["ok"]) and bool(bv_p["ok"]) and bool(st_p["ok"]) and bool(nt_p["ok"]) and bool(sf_p["ok"]) and bool(tk_p["ok"])):
		return {"ok": false, "error": "invalid_item_field_types"}
	var iid := String(id_p["value"])
	if iid.strip_edges() == "" or int(bv_p["value"]) <= 0 or float(nt_p["value"]) < 0.0 or float(nt_p["value"]) > 1.0 or int(tk_p["value"]) < 0:
		return {"ok": false, "error": "item_values_out_of_range"}

	var h_v: Variant = item_spec.get("history", [])
	if not (h_v is Array):
		return {"ok": false, "error": "invalid_item_history"}
	var hist: Array = []
	for hv: Variant in (h_v as Array):
		var hp := CcData.as_string(hv)
		if not bool(hp["ok"]):
			return {"ok": false, "error": "invalid_item_history_entry"}
		hist.append(String(hp["value"]))

	var existing_inv: Dictionary = items_by_slot.get(slot, {})
	var existing_jobs: Dictionary = launder_jobs_by_slot.get(slot, {})
	if existing_inv.has(iid) or existing_jobs.has(iid):
		return {"ok": false, "error": "duplicate_item_id:%s" % iid}

	ensure_slot(slot)
	var inv: Dictionary = items_by_slot[slot]
	var rec := {
		"item_id": iid,
		"name": String(nm_p["value"]) if String(nm_p["value"]).strip_edges() != "" else iid,
		"base_value_cp": int(bv_p["value"]),
		"stolen": bool(st_p["value"]),
		"stolen_from": String(sf_p["value"]),
		"stolen_tick": int(tk_p["value"]),
		"notoriety": CcData.round_n(float(nt_p["value"]), 4),
		"laundered": false,
		"provenance_hidden": {},
		"history": hist,
	}
	inv[iid] = rec
	return {"ok": true, "error": "", "item": rec.duplicate(true)}


func get_item(slot: int, item_id: String) -> Dictionary:
	var inv: Dictionary = items_by_slot.get(slot, {})
	if not inv.has(item_id):
		return {}
	return (inv[item_id] as Dictionary).duplicate(true)


## How many stolen goods the slot carries: items this model keeps plus, when an ItemLedger is bound, its stolen stacks.
func hot_item_count(slot: int) -> int:
	var n := 0
	for it_v: Variant in (items_by_slot.get(slot, {}) as Dictionary).values():
		if it_v is Dictionary and bool((it_v as Dictionary).get("stolen", false)):
			n += 1
	if item_ledger != null and item_ledger.is_slot_active(slot):
		for r: Dictionary in item_ledger.goods_rows(slot):
			if bool(r.get("stolen", false)):
				n += int(r.get("count", 0))
	return n


func get_slot_coin(slot: int) -> int:
	return int(coin_by_slot.get(slot, 0))


## Quotes the Fence buyback price & laundering fee deterministically without mutating state.
func quote_fence(slot: int, syndicate_id: String, item_id: String) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not syndicates_by_id.has(syndicate_id):
		return {"ok": false, "error": "invalid_quote_params"}
	var inv: Dictionary = items_by_slot.get(slot, {})
	if not inv.has(item_id):
		return {"ok": false, "error": "item_not_owned"}
	var it: Dictionary = inv[item_id]
	return quote_fence_value(slot, syndicate_id, int(it["base_value_cp"]), float(it["notoriety"]))


## The Fence's price for one good of `base_value_cp` and `notoriety`, wherever the good is kept (this model's
## items_by_slot, or the one inventory, ItemLedger goods: cloud W). No state changes.
func quote_fence_value(slot: int, syndicate_id: String, base_value_cp: int, notoriety: float) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not syndicates_by_id.has(syndicate_id) or base_value_cp <= 0:
		return {"ok": false, "error": "invalid_quote_params"}
	var syn: Dictionary = syndicates_by_id[syndicate_id]
	var standing := get_standing(slot, syndicate_id)
	var heat := float(syn["heat"])
	var base_val := float(base_value_cp)

	var standing_mult := 0.85 + (float(standing) / 100.0) * 0.45
	var heat_mult := 1.0 - heat * 0.42
	var notor_mult := 1.0 - clampf(notoriety, 0.0, 1.0) * 0.25
	var buy_cp := maxi(1, int(round(base_val * float(syn["base_fence_rate"]) * standing_mult * heat_mult * notor_mult)))
	var launder_fee_cp := maxi(5, int(round(base_val * float(syn["launder_fee_rate"]) * (1.0 - float(standing) * 0.0025) * (1.0 + heat * 0.40))))
	return {
		"ok": true,
		"error": "",
		"buy_payout_cp": buy_cp,
		"launder_fee_cp": launder_fee_cp,
		"launder_cooldown_ticks": int(syn["launder_cooldown_ticks"]),
		"standing": standing,
		"heat": heat,
		"locked_down": heat >= float(syn["lockdown_cap"]),
	}


## Legitimate Shopkeeper sale: STRICTLY rejects `item.stolen == true`, accepts clean or laundered goods.
func sell_to_legal_merchant(slot: int, item_id: String, merchant_id: String = "merchant_general", tick: int = -1) -> Dictionary:
	if not CcData.is_valid_slot(slot) or item_id.strip_edges() == "" or merchant_id.strip_edges() == "":
		return {"ok": false, "error": "invalid_sale_params"}
	if tick < -1:
		return {"ok": false, "error": "negative_tick"}
	var inv: Dictionary = items_by_slot.get(slot, {})
	if not inv.has(item_id):
		return {"ok": false, "error": "item_not_owned"}
	var r := legal_merchant_goods(slot, inv[item_id] as Dictionary, merchant_id, tick)
	if bool(r.get("ok", false)):
		inv.erase(item_id)
	return r


## An honest merchant is offered one good, wherever it is kept (`goods`: item_id, name, base_value_cp, stolen,
## laundered). He reads the stolen mark and refuses (a `legal_merchant_rejected` row in the slot's ledger, nothing
## paid); else he pays LEGAL_MERCHANT_RATE of its value into the slot's coin. The caller gives up the good only on ok.
func legal_merchant_goods(slot: int, goods: Dictionary, merchant_id: String = "merchant_general", tick: int = -1) -> Dictionary:
	var item_id := String(goods.get("item_id", ""))
	if not CcData.is_valid_slot(slot) or item_id.strip_edges() == "" or merchant_id.strip_edges() == "":
		return {"ok": false, "error": "invalid_sale_params"}
	if tick < -1:
		return {"ok": false, "error": "negative_tick"}
	var t := current_tick if tick == -1 else tick
	if t < 0:
		return {"ok": false, "error": "negative_tick"}
	ensure_slot(slot)
	var name := String(goods.get("name", item_id))
	if bool(goods.get("stolen", false)):
		_tx_seq += 1
		var rej := {
			"tx_id": _tx_seq,
			"tick": t,
			"kind": "legal_merchant_rejected",
			"merchant_id": merchant_id,
			"item_id": item_id,
			"item_name": name,
			"payout_cp": 0,
			"reason": "stolen_goods_rejected",
		}
		(ledger_by_slot[slot] as Array).append(rej)
		return {"ok": false, "error": "stolen_goods_rejected", "merchant_id": merchant_id, "item_id": item_id}

	var payout := maxi(1, int(round(float(int(goods.get("base_value_cp", 1))) * LEGAL_MERCHANT_RATE)))
	var cur_coin := int(coin_by_slot.get(slot, 0))
	var sum_r := CcData.add_int_safe(cur_coin, payout)
	if not bool(sum_r["ok"]):
		return {"ok": false, "error": "coin_overflow"}
	coin_by_slot[slot] = int(sum_r["value"])
	_tx_seq += 1
	var tx := {
		"tx_id": _tx_seq,
		"tick": t,
		"kind": "legal_merchant_sale",
		"merchant_id": merchant_id,
		"item_id": item_id,
		"item_name": name,
		"was_laundered": bool(goods.get("laundered", false)),
		"payout_cp": payout,
	}
	(ledger_by_slot[slot] as Array).append(tx)
	return {"ok": true, "error": "", "payout_cp": payout, "coin_cp": int(coin_by_slot[slot]), "tx": tx}


## The Fence buys hot/stolen goods (scaled by standing, heat, notoriety).
func sell_to_fence(slot: int, syndicate_id: String, item_id: String, tick: int = -1) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not syndicates_by_id.has(syndicate_id) or item_id.strip_edges() == "":
		return {"ok": false, "error": "invalid_fence_sale_params"}
	if tick < -1:
		return {"ok": false, "error": "negative_tick"}
	var t := current_tick if tick == -1 else tick
	if t < 0:
		return {"ok": false, "error": "negative_tick"}
	var syn: Dictionary = syndicates_by_id[syndicate_id]
	if float(syn["heat"]) >= float(syn["lockdown_cap"]):
		return {"ok": false, "error": "fence_lockdown_high_heat", "heat": float(syn["heat"]), "lockdown_cap": float(syn["lockdown_cap"])}
	var inv: Dictionary = items_by_slot.get(slot, {})
	if not inv.has(item_id):
		return {"ok": false, "error": "item_not_owned"}
	var r := fence_goods(slot, syndicate_id, inv[item_id] as Dictionary, t)
	if bool(r.get("ok", false)):
		inv.erase(item_id)
	return r


## A whole item record (the shape items_by_slot and fence_vault keep) from a good's partial fields.
static func item_record(goods: Dictionary, tick: int = 0) -> Dictionary:
	var stolen := bool(goods.get("stolen", false))
	var iid := String(goods.get("item_id", ""))
	return {
		"item_id": iid,
		"name": String(goods.get("name", iid)) if String(goods.get("name", "")).strip_edges() != "" else iid,
		"base_value_cp": maxi(1, int(goods.get("base_value_cp", 1))),
		"stolen": stolen,
		"stolen_from": String(goods.get("stolen_from", "Unknown" if stolen else "")),
		"stolen_tick": maxi(0, int(goods.get("stolen_tick", tick if stolen else 0))),
		"notoriety": CcData.round_n(clampf(float(goods.get("notoriety", 0.0)), 0.0, 1.0), 4),
		"laundered": bool(goods.get("laundered", false)),
		"provenance_hidden": (goods["provenance_hidden"] as Dictionary).duplicate(true) if goods.get("provenance_hidden") is Dictionary else {},
		"history": (goods["history"] as Array).duplicate(true) if goods.get("history") is Array else [],
	}


## The Fence buys one good, wherever it is kept (`goods`: item_id, name, base_value_cp, notoriety, history): pays
## his quote into the slot's coin, keeps the good in his vault, raises the slot's standing and the syndicate's heat.
## Refused under lockdown. The caller gives up the good only on ok.
func fence_goods(slot: int, syndicate_id: String, goods: Dictionary, tick: int = -1) -> Dictionary:
	var item_id := String(goods.get("item_id", ""))
	if not CcData.is_valid_slot(slot) or not syndicates_by_id.has(syndicate_id) or item_id.strip_edges() == "":
		return {"ok": false, "error": "invalid_fence_sale_params"}
	if tick < -1:
		return {"ok": false, "error": "negative_tick"}
	var t := current_tick if tick == -1 else tick
	if t < 0:
		return {"ok": false, "error": "negative_tick"}
	var syn: Dictionary = syndicates_by_id[syndicate_id]
	if float(syn["heat"]) >= float(syn["lockdown_cap"]):
		return {"ok": false, "error": "fence_lockdown_high_heat", "heat": float(syn["heat"]), "lockdown_cap": float(syn["lockdown_cap"])}
	ensure_slot(slot)
	var q := quote_fence_value(slot, syndicate_id, int(goods.get("base_value_cp", 0)), float(goods.get("notoriety", 0.0)))
	if not bool(q["ok"]):
		return q
	var payout := int(q["buy_payout_cp"])
	var cur_coin := int(coin_by_slot.get(slot, 0))
	var sum_r := CcData.add_int_safe(cur_coin, payout)
	if not bool(sum_r["ok"]):
		return {"ok": false, "error": "coin_overflow"}
	var it := item_record(goods, t)
	(it["history"] as Array).append("fenced:%s@t%d" % [syndicate_id, t])
	fence_vault.append(it)

	coin_by_slot[slot] = int(sum_r["value"])
	var old_rank := rank_of_standing(get_standing(slot, syndicate_id))
	var new_standing := mini(100, get_standing(slot, syndicate_id) + 4)
	(standing_by_slot[slot] as Dictionary)[syndicate_id] = new_standing
	var new_rank := rank_of_standing(new_standing)
	syn["heat"] = CcData.round_n(clampf(float(syn["heat"]) + 0.04, 0.0, 1.0), 4)
	_notify_rank_promotion(slot, syndicate_id, old_rank, new_rank, t)

	_tx_seq += 1
	var tx := {
		"tx_id": _tx_seq,
		"tick": t,
		"kind": "fence_sale",
		"syndicate_id": syndicate_id,
		"item_id": item_id,
		"item_name": String(it.get("name", item_id)),
		"payout_cp": payout,
		"standing_after": new_standing,
		"heat_after": float(syn["heat"]),
	}
	(ledger_by_slot[slot] as Array).append(tx)
	return {
		"ok": true,
		"error": "",
		"payout_cp": payout,
		"coin_cp": int(coin_by_slot[slot]),
		"standing": new_standing,
		"rank": new_rank,
		"heat": float(syn["heat"]),
		"tx": tx,
	}


## Starts Laundering / Reforging Stamp Removal at The Fence (fee + cooldown ticks).
func start_launder_item(slot: int, syndicate_id: String, item_id: String, tick: int = -1) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not syndicates_by_id.has(syndicate_id) or item_id.strip_edges() == "":
		return {"ok": false, "error": "invalid_launder_params"}
	if tick < -1:
		return {"ok": false, "error": "negative_tick"}
	var t := current_tick if tick == -1 else tick
	if t < 0:
		return {"ok": false, "error": "negative_tick"}
	var syn: Dictionary = syndicates_by_id[syndicate_id]
	if float(syn["heat"]) >= float(syn["lockdown_cap"]):
		return {"ok": false, "error": "fence_lockdown_high_heat"}
	var inv: Dictionary = items_by_slot.get(slot, {})
	if not inv.has(item_id):
		return {"ok": false, "error": "item_not_owned"}
	var it: Dictionary = inv[item_id]
	if not bool(it["stolen"]):
		return {"ok": false, "error": "item_not_stolen"}
	var jobs: Dictionary = launder_jobs_by_slot.get(slot, {})
	if jobs.has(item_id):
		return {"ok": false, "error": "already_laundering"}

	var cooldown := int(syn["launder_cooldown_ticks"])
	var rtick := CcData.add_int_safe(t, cooldown)
	if not bool(rtick["ok"]):
		return {"ok": false, "error": "tick_overflow"}

	var q := quote_fence(slot, syndicate_id, item_id)
	var fee := int(q["launder_fee_cp"])
	var coin := int(coin_by_slot.get(slot, 0))
	if coin < fee:
		return {"ok": false, "error": "insufficient_coin_for_launder", "fee_cp": fee, "coin_cp": coin}

	coin_by_slot[slot] = coin - fee
	var ready_tick := int(rtick["value"])
	var held_item := it.duplicate(true)
	inv.erase(item_id)
	var job := {
		"item_id": item_id,
		"syndicate_id": syndicate_id,
		"started_tick": t,
		"ready_tick": ready_tick,
		"fee_cp": fee,
		"item": held_item,
	}
	jobs[item_id] = job
	launder_jobs_by_slot[slot] = jobs
	return {"ok": true, "error": "", "fee_cp": fee, "ready_tick": ready_tick, "coin_cp": int(coin_by_slot[slot])}


## Collects a laundered item after cooldown: clears `stolen = false` while preserving hidden provenance.
func collect_laundered_item(slot: int, syndicate_id: String, item_id: String, tick: int = -1) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not syndicates_by_id.has(syndicate_id) or item_id.strip_edges() == "":
		return {"ok": false, "error": "invalid_collect_params"}
	if tick < -1:
		return {"ok": false, "error": "negative_tick"}
	var t := current_tick if tick == -1 else tick
	if t < 0:
		return {"ok": false, "error": "negative_tick"}
	var jobs: Dictionary = launder_jobs_by_slot.get(slot, {})
	if not jobs.has(item_id):
		return {"ok": false, "error": "no_launder_job_for_item"}
	var job: Dictionary = jobs[item_id]
	if String(job["syndicate_id"]) != syndicate_id:
		return {"ok": false, "error": "wrong_syndicate_for_job"}
	if t < int(job["ready_tick"]):
		return {"ok": false, "error": "launder_in_progress", "remaining_ticks": int(job["ready_tick"]) - t}

	var it: Dictionary = (job["item"] as Dictionary).duplicate(true)
	it["provenance_hidden"] = {
		"original_stolen_from": String(it["stolen_from"]),
		"original_stolen_tick": int(it["stolen_tick"]),
		"original_notoriety": float(it["notoriety"]),
		"laundered_by": syndicate_id,
		"laundered_tick": t,
		"stamp_removed": true,
	}
	it["stolen"] = false
	it["laundered"] = true
	it["notoriety"] = 0.0
	(it["history"] as Array).append("stamp_removed_laundered:%s@t%d" % [syndicate_id, t])

	(items_by_slot[slot] as Dictionary)[item_id] = it
	jobs.erase(item_id)

	var old_rank := rank_of_standing(get_standing(slot, syndicate_id))
	var new_standing := mini(100, get_standing(slot, syndicate_id) + 3)
	(standing_by_slot[slot] as Dictionary)[syndicate_id] = new_standing
	_notify_rank_promotion(slot, syndicate_id, old_rank, rank_of_standing(new_standing), t)

	_tx_seq += 1
	var tx := {
		"tx_id": _tx_seq,
		"tick": t,
		"kind": "fence_launder_complete",
		"syndicate_id": syndicate_id,
		"item_id": item_id,
		"item_name": String(it["name"]),
		"fee_cp": int(job["fee_cp"]),
	}
	(ledger_by_slot[slot] as Array).append(tx)
	return {"ok": true, "error": "", "item": it.duplicate(true), "standing": new_standing}


## Syndicate underworld contracts (raises guild standing & pays out coin).
func accept_contract(slot: int, syndicate_id: String, title: String, reward_cp: int, standing_gain: int = 12) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not syndicates_by_id.has(syndicate_id) or title.strip_edges() == "" or reward_cp <= 0 or standing_gain <= 0 or standing_gain > 100:
		return {"ok": false, "error": "invalid_contract_params"}
	ensure_slot(slot)
	_contract_seq += 1
	var c := {
		"contract_id": _contract_seq,
		"syndicate_id": syndicate_id,
		"title": title,
		"reward_cp": reward_cp,
		"standing_gain": standing_gain,
		"status": "active",
	}
	(contracts_by_slot[slot] as Array).append(c)
	return {"ok": true, "error": "", "contract": c.duplicate(true)}


func complete_contract(slot: int, contract_id: int) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not contracts_by_slot.has(slot):
		return {"ok": false, "error": "unknown_slot_contracts"}
	var list: Array = contracts_by_slot[slot]
	for c_v: Variant in list:
		var c: Dictionary = c_v
		if int(c["contract_id"]) == contract_id:
			if String(c["status"]) != "active":
				return {"ok": false, "error": "contract_already_completed"}
			var reward := int(c["reward_cp"])
			var cur_coin := int(coin_by_slot.get(slot, 0))
			var sum_r := CcData.add_int_safe(cur_coin, reward)
			if not bool(sum_r["ok"]):
				return {"ok": false, "error": "coin_overflow"}
			c["status"] = "completed"
			var sid := String(c["syndicate_id"])
			coin_by_slot[slot] = int(sum_r["value"])
			var old_rank := rank_of_standing(get_standing(slot, sid))
			var st := mini(100, get_standing(slot, sid) + int(c["standing_gain"]))
			(standing_by_slot[slot] as Dictionary)[sid] = st
			var new_rank := rank_of_standing(st)
			var syn: Dictionary = syndicates_by_id[sid]
			syn["heat"] = CcData.round_n(clampf(float(syn["heat"]) + 0.05, 0.0, 1.0), 4)
			_notify_rank_promotion(slot, sid, old_rank, new_rank, current_tick)
			return {
				"ok": true,
				"error": "",
				"contract": c.duplicate(true),
				"standing": st,
				"rank": new_rank,
				"coin_cp": int(coin_by_slot[slot]),
			}
	return {"ok": false, "error": "unknown_contract_id:%d" % contract_id}


# ==============================================================================
# SERIALISATION (SHARED SECTION 255 + PER-SLOT SECTIONS) & SHA-256 HASHING
# ==============================================================================

func to_shared_save_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"tx_seq": _tx_seq,
		"contract_seq": _contract_seq,
		"syndicates_by_id": syndicates_by_id.duplicate(true),
		"fence_vault": fence_vault.duplicate(true),
	}


static func _validate_syndicate_dict(expected_id: String, sd: Dictionary) -> bool:
	var id_p := CcData.as_string(sd.get("id", ""))
	var nm_p := CcData.as_string(sd.get("name", ""))
	var tw_p := CcData.as_string(sd.get("town_id", ""))
	var sid_p := CcData.as_int(sd.get("settlement_id", 0))
	var cf_p := CcData.as_int(sd.get("chronicle_faction_id", 0))
	var ht_p := CcData.as_float(sd.get("heat", -1.0))
	var lc_p := CcData.as_float(sd.get("lockdown_cap", -1.0))
	var bf_p := CcData.as_float(sd.get("base_fence_rate", -1.0))
	var lf_p := CcData.as_float(sd.get("launder_fee_rate", -1.0))
	var cd_p := CcData.as_int(sd.get("launder_cooldown_ticks", -1))
	if not (bool(id_p["ok"]) and bool(nm_p["ok"]) and bool(tw_p["ok"]) and bool(sid_p["ok"]) and bool(cf_p["ok"])
			and bool(ht_p["ok"]) and bool(lc_p["ok"]) and bool(bf_p["ok"]) and bool(lf_p["ok"]) and bool(cd_p["ok"])):
		return false
	if String(id_p["value"]) != expected_id or String(nm_p["value"]).strip_edges() == "" or String(tw_p["value"]).strip_edges() == "":
		return false
	if int(sid_p["value"]) < 0 or int(cf_p["value"]) < 0:
		return false
	if float(ht_p["value"]) < 0.0 or float(ht_p["value"]) > 1.0 or float(lc_p["value"]) <= 0.0 or float(lc_p["value"]) > 1.0:
		return false
	if float(bf_p["value"]) <= 0.0 or float(bf_p["value"]) > 1.0 or float(lf_p["value"]) <= 0.0 or float(lf_p["value"]) > 1.0 or int(cd_p["value"]) < 0:
		return false
	return true


static func _validate_item_dict(expected_id: String, it: Dictionary) -> bool:
	var id_p := CcData.as_string(it.get("item_id", ""))
	var nm_p := CcData.as_string(it.get("name", ""))
	var bv_p := CcData.as_int(it.get("base_value_cp", 0))
	var st_p := CcData.as_bool(it.get("stolen", null))
	var ln_p := CcData.as_bool(it.get("laundered", null))
	var nt_p := CcData.as_float(it.get("notoriety", -1.0))
	var sf_p := CcData.as_string(it.get("stolen_from", null))
	var tk_p := CcData.as_int(it.get("stolen_tick", -1))
	if not (bool(id_p["ok"]) and bool(nm_p["ok"]) and bool(bv_p["ok"]) and bool(st_p["ok"])
			and bool(ln_p["ok"]) and bool(nt_p["ok"]) and bool(sf_p["ok"]) and bool(tk_p["ok"])):
		return false
	if expected_id != "" and String(id_p["value"]) != expected_id:
		return false
	if String(id_p["value"]).strip_edges() == "" or String(nm_p["value"]).strip_edges() == "":
		return false
	if int(bv_p["value"]) <= 0 or float(nt_p["value"]) < 0.0 or float(nt_p["value"]) > 1.0 or int(tk_p["value"]) < 0:
		return false
	if not (it.get("provenance_hidden", null) is Dictionary) or not (it.get("history", null) is Array):
		return false
	return true


func from_shared_save_dict(d: Variant, reset_slots: bool = true) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "underworld_shared_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_underworld_shared"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_underworld_schema_version"}
	var seed_p := CcData.as_int(src.get("world_seed", null))
	var tk_p := CcData.as_int(src.get("current_tick", -1))
	var tx_p := CcData.as_int(src.get("tx_seq", -1))
	var cs_p := CcData.as_int(src.get("contract_seq", -1))
	if not (bool(seed_p["ok"]) and bool(tk_p["ok"]) and bool(tx_p["ok"]) and bool(cs_p["ok"])) or int(tk_p["value"]) < 0 or int(tx_p["value"]) < 0 or int(cs_p["value"]) < 0:
		return {"ok": false, "error": "invalid_underworld_counters"}

	var syn_v: Variant = src.get("syndicates_by_id", null)
	if not (syn_v is Dictionary) or (syn_v as Dictionary).is_empty():
		return {"ok": false, "error": "invalid_syndicates"}
	var clean_syn: Dictionary = {}
	for sk: Variant in (syn_v as Dictionary).keys():
		var sk_s := String(sk)
		var sv: Variant = (syn_v as Dictionary)[sk]
		if not (sv is Dictionary) or not _validate_syndicate_dict(sk_s, sv as Dictionary):
			return {"ok": false, "error": "invalid_syndicate_entry"}
		clean_syn[sk_s] = (sv as Dictionary).duplicate(true)

	var fv: Variant = src.get("fence_vault", [])
	if not (fv is Array):
		return {"ok": false, "error": "invalid_fence_vault"}
	var clean_fv: Array[Dictionary] = []
	for fit_v: Variant in (fv as Array):
		if not (fit_v is Dictionary) or not _validate_item_dict("", fit_v as Dictionary):
			return {"ok": false, "error": "invalid_fence_vault_entry"}
		clean_fv.append((fit_v as Dictionary).duplicate(true))

	world_seed = int(seed_p["value"])
	current_tick = int(tk_p["value"])
	_tx_seq = int(tx_p["value"])
	_contract_seq = int(cs_p["value"])
	syndicates_by_id = clean_syn
	fence_vault = clean_fv
	if reset_slots:
		standing_by_slot.clear()
		coin_by_slot.clear()
		items_by_slot.clear()
		launder_jobs_by_slot.clear()
		contracts_by_slot.clear()
		ledger_by_slot.clear()
	return {"ok": true, "error": ""}


func to_slot_save_dict(slot: int) -> Dictionary:
	if not CcData.is_valid_slot(slot):
		return {}
	return {
		"schema_version": SCHEMA_VERSION,
		"standing": (standing_by_slot.get(slot, {}) as Dictionary).duplicate(true),
		"coin_cp": int(coin_by_slot.get(slot, 0)),
		"items": (items_by_slot.get(slot, {}) as Dictionary).duplicate(true),
		"launder_jobs": (launder_jobs_by_slot.get(slot, {}) as Dictionary).duplicate(true),
		"contracts": (contracts_by_slot.get(slot, []) as Array).duplicate(true),
		"ledger": (ledger_by_slot.get(slot, []) as Array).duplicate(true),
	}


func from_slot_save_dict(slot: int, d: Variant) -> Dictionary:
	if not CcData.is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot:%d" % slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "underworld_slot_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_underworld_slot"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_underworld_slot_schema_version"}

	var cp := CcData.as_int(src.get("coin_cp", -1))
	if not bool(cp["ok"]) or int(cp["value"]) < 0:
		return {"ok": false, "error": "negative_coin_value"}

	var st_v: Variant = src.get("standing", null)
	if not (st_v is Dictionary):
		return {"ok": false, "error": "invalid_standing_dict"}
	var clean_sm: Dictionary = {}
	for sid: Variant in (st_v as Dictionary).keys():
		var sids := String(sid)
		if not syndicates_by_id.has(sids):
			return {"ok": false, "error": "unknown_standing_syndicate"}
		var sp := CcData.as_int((st_v as Dictionary)[sid])
		if not bool(sp["ok"]) or int(sp["value"]) < 0 or int(sp["value"]) > 100:
			return {"ok": false, "error": "invalid_standing_value"}
		clean_sm[sids] = int(sp["value"])

	var it_v: Variant = src.get("items", null)
	if not (it_v is Dictionary):
		return {"ok": false, "error": "invalid_items_dict"}
	var clean_im: Dictionary = {}
	for ik: Variant in (it_v as Dictionary).keys():
		var iks := String(ik)
		var iv: Variant = (it_v as Dictionary)[ik]
		if not (iv is Dictionary) or not _validate_item_dict(iks, iv as Dictionary):
			return {"ok": false, "error": "invalid_item_entry"}
		clean_im[iks] = (iv as Dictionary).duplicate(true)

	var lj_v: Variant = src.get("launder_jobs", null)
	if not (lj_v is Dictionary):
		return {"ok": false, "error": "invalid_launder_jobs_dict"}
	var clean_jm: Dictionary = {}
	for jk: Variant in (lj_v as Dictionary).keys():
		var jks := String(jk)
		var jv: Variant = (lj_v as Dictionary)[jk]
		if not (jv is Dictionary):
			return {"ok": false, "error": "invalid_launder_job_entry"}
		var jd: Dictionary = jv
		var jid_p := CcData.as_string(jd.get("item_id", ""))
		var jsy_p := CcData.as_string(jd.get("syndicate_id", ""))
		var jst_p := CcData.as_int(jd.get("started_tick", -1))
		var jrd_p := CcData.as_int(jd.get("ready_tick", -1))
		var jfe_p := CcData.as_int(jd.get("fee_cp", -1))
		var jit_v: Variant = jd.get("item", null)
		if not (bool(jid_p["ok"]) and bool(jsy_p["ok"]) and bool(jst_p["ok"]) and bool(jrd_p["ok"]) and bool(jfe_p["ok"]) and (jit_v is Dictionary)):
			return {"ok": false, "error": "invalid_launder_job_fields"}
		if String(jid_p["value"]) != jks or not syndicates_by_id.has(String(jsy_p["value"])) or int(jst_p["value"]) < 0 or int(jrd_p["value"]) < int(jst_p["value"]) or int(jfe_p["value"]) < 0:
			return {"ok": false, "error": "invalid_launder_job_values"}
		if not _validate_item_dict(jks, jit_v as Dictionary):
			return {"ok": false, "error": "invalid_launder_job_item"}
		clean_jm[jks] = jd.duplicate(true)

	var ct_v: Variant = src.get("contracts", null)
	if not (ct_v is Array):
		return {"ok": false, "error": "invalid_contracts_array"}
	for cv: Variant in (ct_v as Array):
		if not (cv is Dictionary):
			return {"ok": false, "error": "invalid_contract_entry"}
		var cd: Dictionary = cv
		var cid_p := CcData.as_int(cd.get("contract_id", 0))
		var csy_p := CcData.as_string(cd.get("syndicate_id", ""))
		var ctl_p := CcData.as_string(cd.get("title", ""))
		var crw_p := CcData.as_int(cd.get("reward_cp", 0))
		var csg_p := CcData.as_int(cd.get("standing_gain", 0))
		var cst_p := CcData.as_string(cd.get("status", ""))
		if not (bool(cid_p["ok"]) and bool(csy_p["ok"]) and bool(ctl_p["ok"]) and bool(crw_p["ok"]) and bool(csg_p["ok"]) and bool(cst_p["ok"])):
			return {"ok": false, "error": "invalid_contract_fields"}
		if int(cid_p["value"]) < 1 or not syndicates_by_id.has(String(csy_p["value"])) or String(ctl_p["value"]).strip_edges() == "" or int(crw_p["value"]) <= 0 or int(csg_p["value"]) <= 0 or int(csg_p["value"]) > 100 or not (String(cst_p["value"]) in ["active", "completed"]):
			return {"ok": false, "error": "invalid_contract_values"}

	var ld_v: Variant = src.get("ledger", null)
	if not (ld_v is Array):
		return {"ok": false, "error": "invalid_ledger_array"}
	for lv: Variant in (ld_v as Array):
		if not (lv is Dictionary):
			return {"ok": false, "error": "invalid_ledger_entry"}

	standing_by_slot[slot] = clean_sm
	coin_by_slot[slot] = int(cp["value"])
	items_by_slot[slot] = clean_im
	launder_jobs_by_slot[slot] = clean_jm
	contracts_by_slot[slot] = (ct_v as Array).duplicate(true)
	ledger_by_slot[slot] = (ld_v as Array).duplicate(true)
	return {"ok": true, "error": ""}


func slot_hash(slot: int) -> String:
	if not CcData.is_valid_slot(slot):
		return ""
	return RealmRng.hash_variant(to_slot_save_dict(slot))


func to_save_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for s: int in known_slots():
		slots_out[str(s)] = to_slot_save_dict(s)
	return {
		"schema_version": SCHEMA_VERSION,
		"shared": to_shared_save_dict(),
		"slots": slots_out,
	}


func state_hash() -> String:
	return RealmRng.hash_variant(to_save_dict())


func from_save_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "underworld_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_underworld_state"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_underworld_schema_version"}
	var slots_v: Variant = src.get("slots", null)
	if not (slots_v is Dictionary):
		return {"ok": false, "error": "invalid_underworld_slots"}

	var staged := UnderworldSim.new(world_seed)
	var sr := staged.from_shared_save_dict(src.get("shared", null), true)
	if not bool(sr["ok"]):
		return sr
	var skeys: Array[int] = []
	for k: Variant in (slots_v as Dictionary).keys():
		if not CcData.is_canonical_slot_key(k):
			return {"ok": false, "error": "invalid_underworld_slot_key"}
		skeys.append(String(k).to_int())
	skeys.sort()
	for s: int in skeys:
		var lr := staged.from_slot_save_dict(s, (slots_v as Dictionary)[str(s)])
		if not bool(lr["ok"]):
			return lr

	world_seed = staged.world_seed
	current_tick = staged.current_tick
	_tx_seq = staged._tx_seq
	_contract_seq = staged._contract_seq
	syndicates_by_id = staged.syndicates_by_id
	fence_vault = staged.fence_vault
	standing_by_slot = staged.standing_by_slot
	coin_by_slot = staged.coin_by_slot
	items_by_slot = staged.items_by_slot
	launder_jobs_by_slot = staged.launder_jobs_by_slot
	contracts_by_slot = staged.contracts_by_slot
	ledger_by_slot = staged.ledger_by_slot
	return {"ok": true, "error": ""}


static func load_save_dict(d: Variant) -> Dictionary:
	var sim := UnderworldSim.new(0)
	var res := sim.from_save_dict(d)
	if not bool(res["ok"]):
		return {"ok": false, "error": String(res["error"]), "sim": null}
	return {"ok": true, "error": "", "sim": sim}
