class_name PoliticalActions
extends RefCounted
## M6 Track 2 — Multiplayer-Ready Player Political Intervention Layer (`MULTIPLAYER_READY.md`).
## Strictly keyed by `player_slot: int` (ZERO player singletons!):
##   - Every slot has an isolated political ledger: coin, influence, reputation, infamy,
##     notable favors, known secrets, election endorsements, backed ambitions, and policy lobbies.
##   - Supports lossless hex64 int64 JSON save/load snapshots with SHA-free canonical 64-bit
##     state checksum + atomic tamper/malformed-JSON/schema-corruption rejection.

const _Rng = preload("res://core/notables_rng.gd")
const _Sim = preload("res://notables/notables_v2_sim.gd")

const SNAPSHOT_FORMAT := "realm-m6-notables-v2-bundle"
const SNAPSHOT_VERSION := 1

var sim: _Sim
var player_slots: Dictionary = {}   # int slot -> Dictionary
var lobby_tallies: Dictionary = {}  # "realm_hex:policy_id" -> {"support": float, "oppose": float}


func _init(sim_ref: _Sim) -> void:
	sim = sim_ref


## Register a player slot (slot >= 0; supports full int64 slot IDs).
func join_slot(
	slot: int, display_name: String, realm_id: int, settlement_id: int,
	starting_coin: int = 150, starting_influence: float = 20.0
) -> Dictionary:
	if sim == null:
		return {"ok": false, "error": "sim reference is null"}
	if slot < 0:
		return {"ok": false, "error": "player_slot must be >= 0"}
	if player_slots.has(slot):
		return {"ok": false, "error": "player_slot already registered: %d" % slot}
	if not sim.realms.has(realm_id):
		return {"ok": false, "error": "unknown realm_id: %d" % realm_id}
	if not sim.settlements.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}
	if starting_coin < 0:
		return {"ok": false, "error": "starting_coin must be >= 0"}
	if not _Rng.is_finite_number(starting_influence) or starting_influence < 0.0 or starting_influence > 10000.0:
		return {"ok": false, "error": "starting_influence must be finite in [0.0, 10000.0]"}

	var clean_name := display_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Envoy Slot %d" % slot
	var actor_id := 800000 + (slot & 0x7fffffff)
	player_slots[slot] = {
		"player_slot": slot,
		"name": clean_name,
		"actor_id": actor_id,
		"realm_id": realm_id,
		"settlement_id": settlement_id,
		"active": true,
		"client_seq": 0,
		"coin": starting_coin,
		"influence": snappedf(starting_influence, 0.000001),
		"reputation": 0.0,
		"infamy": 0.0,
		"favors": {},
		"known_secrets": [],
		"endorsements": {},
		"backed_ambitions": [],
		"policy_lobbies": [],
		"plot_actions": [],
	}
	return {"ok": true, "slot": slot, "state": get_slot_state(slot)}


func leave_slot(slot: int) -> Dictionary:
	if not player_slots.has(slot):
		return {"ok": false, "error": "unknown player_slot: %d" % slot}
	var st: Dictionary = player_slots[slot]
	if not bool(st["active"]):
		return {"ok": false, "error": "player_slot already inactive"}
	st["active"] = false
	st["client_seq"] = int(st["client_seq"]) + 1
	return {"ok": true, "slot": slot}


func get_slot_state(slot: int) -> Dictionary:
	if not player_slots.has(slot):
		return {}
	return (player_slots[slot] as Dictionary).duplicate(true)


func slot_hash(slot: int) -> String:
	if not player_slots.has(slot):
		return _Rng.to_hex64(0)
	return _Rng.to_hex64(_Rng.hash_variant(player_slots[slot]))


func _require_active_slot(slot: int) -> Dictionary:
	if sim == null:
		return {"ok": false, "error": "sim reference is null"}
	if slot < 0 or not player_slots.has(slot):
		return {"ok": false, "error": "unknown or negative player_slot: %d" % slot}
	var st: Dictionary = player_slots[slot]
	if not bool(st["active"]):
		return {"ok": false, "error": "inactive/departed player_slot: %d" % slot}
	return {"ok": true, "slot_state": st}


# ==============================================================================
# PLAYER POLITICAL VERBS (STRICTLY PER-SLOT)
# ==============================================================================

## Endorse (and optionally bribe electors for) a candidate in Elective succession.
func endorse_candidate(slot: int, realm_id: int, candidate_id: int, bribe_coin: int = 0) -> Dictionary:
	var chk := _require_active_slot(slot)
	if not bool(chk["ok"]):
		return chk
	if bribe_coin < 0:
		return {"ok": false, "error": "bribe_coin must be >= 0"}
	var st: Dictionary = chk["slot_state"]
	if bribe_coin > int(st["coin"]):
		return {"ok": false, "error": "insufficient coin for bribe"}

	var reg := sim.register_player_endorsement(slot, realm_id, candidate_id, float(st["influence"]), bribe_coin)
	if not bool(reg["ok"]):
		return reg

	st["coin"] = int(st["coin"]) - bribe_coin
	st["client_seq"] = int(st["client_seq"]) + 1
	if bribe_coin > 0:
		st["infamy"] = snappedf(float(st["infamy"]) + 0.08, 0.000001)
	_add_favor(st, candidate_id, 15 + int(bribe_coin / 10))
	(st["endorsements"] as Dictionary)[_Rng.to_hex64(realm_id)] = {
		"realm_id": realm_id,
		"candidate_id": candidate_id,
		"influence_weight": float(st["influence"]),
		"bribe_coin": bribe_coin,
		"day": sim.sim_day,
	}
	return {"ok": true, "slot": slot, "realm_id": realm_id, "candidate_id": candidate_id, "bribe_coin": bribe_coin}


## Record plot secret strictly into THIS slot's private intelligence ledger.
func discover_plot_secret(slot: int, plot_id: int, source: String = "whisper_network") -> Dictionary:
	var chk := _require_active_slot(slot)
	if not bool(chk["ok"]):
		return chk
	if not sim.plots.has(plot_id):
		return {"ok": false, "error": "unknown plot_id: %d" % plot_id}
	var st: Dictionary = chk["slot_state"]
	var plot: Dictionary = sim.plots[plot_id]
	for existing_v in (st["known_secrets"] as Array):
		if int((existing_v as Dictionary).get("plot_id", 0)) == plot_id:
			return {"ok": true, "already_known": true, "slot": slot, "plot_id": plot_id}
	st["client_seq"] = int(st["client_seq"]) + 1
	(st["known_secrets"] as Array).append({
		"plot_id": plot_id,
		"kind": String(plot["kind"]),
		"leader_id": int(plot["leader_id"]),
		"target_id": int(plot["target_id"]),
		"source": source,
		"day": sim.sim_day,
	})
	return {"ok": true, "slot": slot, "plot_id": plot_id}


## Join an active conspiracy as a player co-conspirator.
func join_plot(slot: int, plot_id: int) -> Dictionary:
	var chk := _require_active_slot(slot)
	if not bool(chk["ok"]):
		return chk
	var st: Dictionary = chk["slot_state"]
	var res := sim.apply_plot_join(plot_id, slot)
	if not bool(res["ok"]):
		return res
	var plot: Dictionary = res["plot"]
	st["client_seq"] = int(st["client_seq"]) + 1
	st["infamy"] = snappedf(float(st["infamy"]) + 0.18, 0.000001)
	_add_favor(st, int(plot["leader_id"]), 25)
	discover_plot_secret(slot, plot_id, "co_conspirator")
	(st["plot_actions"] as Array).append({"action": "join", "plot_id": plot_id, "day": sim.sim_day})
	return {"ok": true, "slot": slot, "plot": plot}


## Expose an active conspiracy to the guard/ruler, dismantling it and jailing/marking conspirators wanted.
func expose_plot(slot: int, plot_id: int) -> Dictionary:
	var chk := _require_active_slot(slot)
	if not bool(chk["ok"]):
		return chk
	var st: Dictionary = chk["slot_state"]
	var res := sim.resolve_plot_exposed(plot_id, int(st["actor_id"]), slot)
	if not bool(res["ok"]):
		return res
	var plot: Dictionary = res["plot"]
	st["client_seq"] = int(st["client_seq"]) + 1
	st["reputation"] = snappedf(float(st["reputation"]) + 28.0, 0.000001)
	st["influence"] = snappedf(float(st["influence"]) + 8.0, 0.000001)
	var tgt_id := int(plot["target_id"])
	if tgt_id != 0 and sim.notables.has(tgt_id):
		_add_favor(st, tgt_id, 35)
	_add_favor(st, int(plot["leader_id"]), -50)
	(st["plot_actions"] as Array).append({"action": "expose", "plot_id": plot_id, "day": sim.sim_day})
	return res


## Warn the plot's target (reduces secrecy & progress without triggering instant arrest).
func warn_plot_target(slot: int, plot_id: int) -> Dictionary:
	var chk := _require_active_slot(slot)
	if not bool(chk["ok"]):
		return chk
	var st: Dictionary = chk["slot_state"]
	var res := sim.apply_plot_warning(plot_id, slot)
	if not bool(res["ok"]):
		return res
	var plot: Dictionary = res["plot"]
	st["client_seq"] = int(st["client_seq"]) + 1
	st["reputation"] = snappedf(float(st["reputation"]) + 14.0, 0.000001)
	var tgt_id := int(plot["target_id"])
	if tgt_id != 0 and sim.notables.has(tgt_id):
		_add_favor(st, tgt_id, 22)
	(st["plot_actions"] as Array).append({"action": "warn", "plot_id": plot_id, "day": sim.sim_day})
	return res


## Blackmail the plot leader for coin hush-money and keep private leverage in THIS slot's ledger.
func blackmail_plotter(slot: int, plot_id: int) -> Dictionary:
	var chk := _require_active_slot(slot)
	if not bool(chk["ok"]):
		return chk
	var st: Dictionary = chk["slot_state"]
	var res := sim.apply_plot_blackmail(plot_id, slot)
	if not bool(res["ok"]):
		return res
	var payout := int(res["payout"])
	var plot: Dictionary = res["plot"]
	st["client_seq"] = int(st["client_seq"]) + 1
	st["coin"] = int(st["coin"]) + payout
	st["infamy"] = snappedf(float(st["infamy"]) + 0.14, 0.000001)
	_add_favor(st, int(plot["leader_id"]), -25)
	discover_plot_secret(slot, plot_id, "blackmail_leverage")
	(st["plot_actions"] as Array).append({"action": "blackmail", "plot_id": plot_id, "payout": payout, "day": sim.sim_day})
	return res


## Lobby the realm council to enact or repeal a policy (strictly per-slot cost & credit).
func lobby_policy(slot: int, realm_id: int, policy_id: String, support: bool = true, coin_spent: int = 0) -> Dictionary:
	var chk := _require_active_slot(slot)
	if not bool(chk["ok"]):
		return chk
	if not sim.realms.has(realm_id):
		return {"ok": false, "error": "unknown realm_id: %d" % realm_id}
	if not bool(sim.realms[realm_id]["alive"]):
		return {"ok": false, "error": "realm is not alive"}
	if not _Sim.POLICY_CATALOG.has(policy_id):
		return {"ok": false, "error": "unknown policy_id: %s" % policy_id}
	if coin_spent < 0:
		return {"ok": false, "error": "coin_spent must be >= 0"}
	var active_pre: Array = sim.realms[realm_id]["active_policies"]
	if support:
		if policy_id in active_pre:
			return {"ok": false, "error": "policy already active: %s" % policy_id}
		for ex_v in active_pre:
			if _Sim.policies_conflict(policy_id, String(ex_v)):
				return {"ok": false, "error": "conflicting_policy: %s conflicts with active %s" % [policy_id, String(ex_v)]}
	var st: Dictionary = chk["slot_state"]
	if coin_spent > int(st["coin"]):
		return {"ok": false, "error": "insufficient coin for policy lobby"}

	st["coin"] = int(st["coin"]) - coin_spent
	st["client_seq"] = int(st["client_seq"]) + 1
	var weight := snappedf(float(st["influence"]) + float(coin_spent) * 0.50, 0.000001)
	var lkey := "%s:%s" % [_Rng.to_hex64(realm_id), policy_id]
	if not lobby_tallies.has(lkey):
		lobby_tallies[lkey] = {"support": 0.0, "oppose": 0.0}
	var tally: Dictionary = lobby_tallies[lkey]
	if support:
		tally["support"] = snappedf(float(tally["support"]) + weight, 0.000001)
	else:
		tally["oppose"] = snappedf(float(tally["oppose"]) + weight, 0.000001)

	var enacted := false
	var repealed := false
	var active: Array = sim.realms[realm_id]["active_policies"]
	if support and not (policy_id in active) and float(tally["support"]) >= 30.0:
		var er := sim.enact_policy(realm_id, policy_id, int(st["actor_id"]), true)
		enacted = bool(er["ok"])
	elif (not support) and (policy_id in active) and float(tally["oppose"]) >= 30.0:
		var rr := sim.repeal_policy(realm_id, policy_id, int(st["actor_id"]), true)
		repealed = bool(rr["ok"])

	st["reputation"] = snappedf(float(st["reputation"]) + (6.0 if enacted or repealed else 2.0), 0.000001)
	(st["policy_lobbies"] as Array).append({
		"realm_id": realm_id,
		"policy_id": policy_id,
		"support": support,
		"coin_spent": coin_spent,
		"weight_added": weight,
		"enacted": enacted,
		"repealed": repealed,
		"day": sim.sim_day,
	})
	return {
		"ok": true,
		"slot": slot,
		"realm_id": realm_id,
		"policy_id": policy_id,
		"enacted": enacted,
		"repealed": repealed,
		"tally": tally.duplicate(true),
	}


## Back a notable's personal ambition (progress boost, optional blocker clearance, strictly per-slot favor).
func back_ambition(
	slot: int, notable_id: int, ambition_id: String,
	coin_gift: int = 0, clear_blocker: bool = false
) -> Dictionary:
	var chk := _require_active_slot(slot)
	if not bool(chk["ok"]):
		return chk
	if coin_gift < 0:
		return {"ok": false, "error": "coin_gift must be >= 0"}
	var st: Dictionary = chk["slot_state"]
	if coin_gift > int(st["coin"]):
		return {"ok": false, "error": "insufficient coin for ambition backing"}

	var progress_delta := snappedf(clampf(0.18 + float(coin_gift) * 0.005, 0.0, 10.0), 0.000001)
	var res := sim.boost_ambition(notable_id, ambition_id, progress_delta, clear_blocker)
	if not bool(res["ok"]):
		return res

	st["coin"] = int(st["coin"]) - coin_gift
	st["client_seq"] = int(st["client_seq"]) + 1
	st["reputation"] = snappedf(float(st["reputation"]) + 8.0, 0.000001)
	_add_favor(st, notable_id, 18 + int(coin_gift / 8))
	(st["backed_ambitions"] as Array).append({
		"notable_id": notable_id,
		"ambition_id": ambition_id,
		"coin_gift": coin_gift,
		"progress_delta": progress_delta,
		"cleared_blocker": clear_blocker,
		"day": sim.sim_day,
	})
	return {"ok": true, "slot": slot, "ambition": res["ambition"]}


func _add_favor(st: Dictionary, notable_id: int, delta: int) -> void:
	var favs: Dictionary = st["favors"]
	var k := _Rng.to_hex64(notable_id)
	favs[k] = int(favs.get(k, 0)) + delta


# ==============================================================================
# DETERMINISTIC FULL-BUNDLE JSON SAVE / LOAD WITH HEX64 & CHECKSUM HARDENING
# ==============================================================================

func to_raw_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	var ks: Array[int] = []
	for k in player_slots.keys():
		ks.append(int(k))
	ks.sort()
	for s: int in ks:
		slots_out[_Rng.to_hex64(s)] = (player_slots[s] as Dictionary).duplicate(true)

	var lob_out: Dictionary = {}
	var lks: Array = lobby_tallies.keys()
	lks.sort()
	for lk in lks:
		lob_out[String(lk)] = (lobby_tallies[lk] as Dictionary).duplicate(true)

	return {
		"format": SNAPSHOT_FORMAT,
		"version": SNAPSHOT_VERSION,
		"sim": sim.to_raw_dict() if sim != null else {},
		"player_slots": slots_out,
		"lobby_tallies": lob_out,
	}


func state_hash() -> String:
	return _Rng.to_hex64(_Rng.hash_variant(to_raw_dict()))


func to_dict() -> Dictionary:
	var raw := to_raw_dict()
	var h := _Rng.to_hex64(_Rng.hash_variant(raw))
	var enc: Dictionary = _Rng.encode_json_lossless(raw)
	enc["state_hash_hex"] = h
	return enc


func save_json() -> String:
	return JSON.stringify(to_dict(), "  ", true)


## Atomic validated restore of BOTH sim and all player slot ledgers.
func from_dict(d: Variant) -> Dictionary:
	if sim == null:
		return {"ok": false, "error": "sim reference is null"}
	if not (d is Dictionary):
		return {"ok": false, "error": "snapshot root must be Dictionary"}
	var dd: Dictionary = d
	if String(dd.get("format", "")) != SNAPSHOT_FORMAT:
		return {"ok": false, "error": "unsupported bundle format: %s" % String(dd.get("format", ""))}
	if not dd.has("state_hash_hex") or not (dd["state_hash_hex"] is String):
		return {"ok": false, "error": "missing state_hash_hex checksum"}
	var claimed_hash := String(dd["state_hash_hex"])
	if not bool(_Rng.from_hex64(claimed_hash)["ok"]):
		return {"ok": false, "error": "malformed state_hash_hex checksum"}

	var body := dd.duplicate(true)
	body.erase("state_hash_hex")
	var dec := _Rng.decode_json_lossless(body)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "decode error: %s" % String(dec.get("error", "not dict"))}
	var raw: Dictionary = dec["value"]

	if not (raw.get("version") is int) or int(raw["version"]) != SNAPSHOT_VERSION:
		return {"ok": false, "error": "unsupported bundle version"}
	if not raw.has("sim") or not (raw["sim"] is Dictionary):
		return {"ok": false, "error": "missing sim table"}
	if not raw.has("player_slots") or not (raw["player_slots"] is Dictionary):
		return {"ok": false, "error": "player_slots must be Dictionary"}
	if not raw.has("lobby_tallies") or not (raw["lobby_tallies"] is Dictionary):
		return {"ok": false, "error": "lobby_tallies must be Dictionary"}

	# Verify top-level checksum BEFORE parsing/mutating
	var computed_hash := _Rng.to_hex64(_Rng.hash_variant(raw))
	if computed_hash != claimed_hash:
		return {"ok": false, "error": "checksum mismatch: expected %s got %s" % [claimed_hash, computed_hash]}

	# Deep-validate player_slots BEFORE mutating
	var new_slots: Dictionary = {}
	for sk_v in (raw["player_slots"] as Dictionary).keys():
		var sk_p := _Rng.from_hex64(String(sk_v))
		if not bool(sk_p["ok"]):
			return {"ok": false, "error": "invalid hex64 player_slot key: %s" % String(sk_v)}
		var slot_int := int(sk_p["value"])
		if slot_int < 0:
			return {"ok": false, "error": "negative player_slot rejected: %d" % slot_int}
		var row_v: Variant = (raw["player_slots"] as Dictionary)[sk_v]
		if not (row_v is Dictionary):
			return {"ok": false, "error": "player_slot row must be Dictionary"}
		var row: Dictionary = row_v
		if not (row.get("player_slot") is int) or int(row["player_slot"]) != slot_int:
			return {"ok": false, "error": "player_slot mismatch in row"}
		if not (row.get("name") is String) or not (row.get("active") is bool):
			return {"ok": false, "error": "invalid name/active in player_slot row"}
		for ik: String in ["actor_id", "realm_id", "settlement_id", "client_seq", "coin"]:
			if not (row.get(ik) is int):
				return {"ok": false, "error": "invalid int field '%s' in player_slot row" % ik}
		if int(row["coin"]) < 0 or int(row["client_seq"]) < 0:
			return {"ok": false, "error": "negative coin or client_seq in player_slot row"}
		if not _Rng.is_finite_number(row.get("influence", NAN)) or float(row["influence"]) < 0.0 or float(row["influence"]) > 10000.0:
			return {"ok": false, "error": "invalid influence in player_slot row"}
		if not _Rng.is_finite_number(row.get("reputation", NAN)) or not _Rng.is_finite_number(row.get("infamy", NAN)):
			return {"ok": false, "error": "non-finite reputation/infamy in player_slot row"}
		if not (row.get("favors") is Dictionary) or not (row.get("endorsements") is Dictionary):
			return {"ok": false, "error": "invalid dict ledger types in player_slot row"}
		for ak: String in ["known_secrets", "backed_ambitions", "policy_lobbies", "plot_actions"]:
			if not (row.get(ak) is Array):
				return {"ok": false, "error": "missing or invalid '%s' array in player_slot row" % ak}
		new_slots[slot_int] = row.duplicate(true)

	# Deep-validate lobby_tallies BEFORE mutating
	var new_lobbies: Dictionary = {}
	for lk_v in (raw["lobby_tallies"] as Dictionary).keys():
		var lv: Variant = (raw["lobby_tallies"] as Dictionary)[lk_v]
		if not (lv is Dictionary):
			return {"ok": false, "error": "lobby tally must be Dictionary"}
		var ld: Dictionary = lv
		if not _Rng.is_finite_number(ld.get("support", NAN)) or not _Rng.is_finite_number(ld.get("oppose", NAN)):
			return {"ok": false, "error": "non-finite lobby tally"}
		if float(ld["support"]) < 0.0 or float(ld["oppose"]) < 0.0:
			return {"ok": false, "error": "negative lobby tally"}
		new_lobbies[String(lk_v)] = ld.duplicate(true)

	# Validate inner sim on a fresh clone first so live sim is never half-mutated!
	var sim_probe := _Sim.new(1)
	var inner_enc: Dictionary = _Rng.encode_json_lossless(raw["sim"])
	inner_enc["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(raw["sim"]))
	var sim_chk := sim_probe.from_dict(inner_enc)
	if not bool(sim_chk["ok"]):
		return {"ok": false, "error": "inner sim validation failed: %s" % String(sim_chk["error"])}

	# Commit atomically
	var sim_apply := sim.from_dict(inner_enc)
	if not bool(sim_apply["ok"]):
		return sim_apply
	player_slots = new_slots
	lobby_tallies = new_lobbies
	return {"ok": true, "state_hash": state_hash()}


func load_json(json_text: String) -> Dictionary:
	if json_text.strip_edges().is_empty():
		return {"ok": false, "error": "empty json"}
	var jp := JSON.new()
	if jp.parse(json_text) != OK:
		return {"ok": false, "error": "malformed json: %s" % jp.get_error_message()}
	var parsed: Variant = jp.data
	if not (parsed is Dictionary):
		return {"ok": false, "error": "malformed json: root must be object"}
	return from_dict(parsed)
