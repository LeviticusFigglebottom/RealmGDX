class_name CcSession
extends RefCounted
## Authoritative Multiplayer-Ready Session Orchestrator for M7 Track 2 (`M7_CRAFT_CRIME`).
## Composes `SimpleCraftSim`, `TrialSim`, `DisguiseSim`, and `UnderworldSim` under strict
## `player_slot: int` isolation (ZERO player singletons; ZERO raw RNG).
## Provides lossless hex64 int64 JSON Save/Load with embedded 64-bit checksum validation
## and strict zero-crash adversarial input hardening.

const SCHEMA_VERSION := 1

var data: CcData
var world_seed: int = 20261212
var current_tick: int = 0
var slots_by_id: Dictionary = {}   # int -> {slot, name, culture}

var craft: SimpleCraftSim
var trials: TrialSim
var disguise: DisguiseSim
var underworld: UnderworldSim


func _init(p_data: CcData, p_seed: int = 20261212) -> void:
	data = p_data
	world_seed = p_seed
	craft = SimpleCraftSim.new(p_data, p_seed)
	trials = TrialSim.new(p_data, p_seed)
	disguise = DisguiseSim.new(p_seed)
	underworld = UnderworldSim.new(p_seed)


func join_slot(slot: int, display_name: String, initial_coin: int = 300, culture: String = "hearthfolk") -> Dictionary:
	if data == null or not data.loaded:
		return {ok = false, error = "data_not_loaded"}
	if slot < 0 or initial_coin < 0 or initial_coin > CcRng.MAX_SAFE_JSON_INT or display_name.strip_edges() == "":
		return {ok = false, error = "invalid_join_params"}
	if not data.culture_laws.has(culture) and not data.cuisines.has(culture):
		return {ok = false, error = "unknown_culture:%s" % culture}
	if slots_by_id.has(slot):
		return {ok = false, error = "slot_already_active:%d" % slot}
	slots_by_id[slot] = {
		slot = slot,
		name = display_name,
		culture = culture,
	}
	trials.ensure_slot(slot, initial_coin, 10)
	disguise.ensure_slot(slot)
	underworld.ensure_slot(slot, initial_coin)
	craft._ensure_slot_lists(slot)
	return {ok = true, error = "", slot = slot}


func is_slot_active(slot: int) -> bool:
	return slots_by_id.has(slot)


func leave_slot(slot: int) -> Dictionary:
	if slot < 0 or not slots_by_id.has(slot):
		return {ok = false, error = "slot_not_active:%d" % slot}
	slots_by_id.erase(slot)
	craft.forge_sessions_by_slot.erase(slot)
	craft.cook_sessions_by_slot.erase(slot)
	trials.active_trials_by_slot.erase(slot)
	return {ok = true, error = "", slot = slot}


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in slots_by_id.keys():
		out.append(int(k))
	out.sort()
	return out


func slot_hash(slot: int) -> int:
	return CcRng.hash_variant({
		meta = slots_by_id.get(slot, {}),
		craft = CcRng.to_hex64(craft.slot_hash(slot)),
		trials = CcRng.to_hex64(trials.slot_hash(slot)),
		disguise = CcRng.to_hex64(disguise.slot_hash(slot)),
		underworld = CcRng.to_hex64(underworld.slot_hash(slot)),
	})


func _core_payload() -> Dictionary:
	var s_out := {}
	var sks := slots_by_id.keys()
	sks.sort()
	for k: Variant in sks:
		s_out[str(k)] = (slots_by_id[k] as Dictionary).duplicate(true)
	return {
		schema_version = SCHEMA_VERSION,
		world_seed_hex = CcRng.to_hex64(world_seed),
		current_tick_hex = CcRng.to_hex64(current_tick),
		slots_by_id = s_out,
		craft = craft.to_dict(),
		trials = trials.to_dict(),
		disguise = disguise.to_dict(),
		underworld = underworld.to_dict(),
	}


func state_hash() -> int:
	return CcRng.hash_variant(_core_payload())


func save_snapshot() -> Dictionary:
	var payload := _core_payload()
	var h := CcRng.hash_variant(payload)
	payload["state_hash_hex"] = CcRng.to_hex64(h)
	return payload


func save_json() -> String:
	return JSON.stringify(save_snapshot(), "  ")


static func load_snapshot(p_data: CcData, snap: Variant) -> Dictionary:
	if p_data == null or not p_data.loaded:
		return {ok = false, error = "data_not_loaded", session = null}
	if not (snap is Dictionary):
		return {ok = false, error = "snapshot_not_dict", session = null}
	var src: Dictionary = snap
	if CcRng.has_non_finite(src):
		return {ok = false, error = "non_finite_snapshot", session = null}

	var sv_p := CcRng.as_int(src.get("schema_version", -1))
	if not bool(sv_p.ok) or int(sv_p.value) != SCHEMA_VERSION:
		return {ok = false, error = "unsupported_schema_version", session = null}

	var hash_hex_p := CcRng.as_string(src.get("state_hash_hex", ""))
	if not bool(hash_hex_p.ok):
		return {ok = false, error = "missing_checksum", session = null}
	var hash_r := CcRng.from_hex64(String(hash_hex_p.value))
	if not bool(hash_r.ok):
		return {ok = false, error = "invalid_checksum_format", session = null}

	var seed_r := CcRng.from_hex64(src.get("world_seed_hex", ""))
	if not bool(seed_r.ok):
		return {ok = false, error = "invalid_world_seed_hex", session = null}

	var tk_r := CcRng.from_hex64(src.get("current_tick_hex", ""))
	if not bool(tk_r.ok) or int(tk_r.value) < 0:
		return {ok = false, error = "invalid_current_tick", session = null}

	# Verify exact embedded 64-bit checksum BEFORE hydrating subsystems
	var verify_payload := src.duplicate(true)
	verify_payload.erase("state_hash_hex")
	var computed_hash := CcRng.hash_variant(verify_payload)
	if CcRng.to_hex64(computed_hash) != String(hash_hex_p.value).strip_edges().to_lower():
		return {ok = false, error = "checksum_mismatch", session = null}

	var sm_v: Variant = src.get("slots_by_id", null)
	if not (sm_v is Dictionary):
		return {ok = false, error = "invalid_slots_by_id", session = null}

	var cr_r := SimpleCraftSim.from_dict(p_data, src.get("craft", null))
	if not bool(cr_r.ok):
		return {ok = false, error = "craft_load_failed:%s" % String(cr_r.error), session = null}
	var tr_r := TrialSim.from_dict(p_data, src.get("trials", null))
	if not bool(tr_r.ok):
		return {ok = false, error = "trials_load_failed:%s" % String(tr_r.error), session = null}
	var dg_r := DisguiseSim.from_dict(src.get("disguise", null))
	if not bool(dg_r.ok):
		return {ok = false, error = "disguise_load_failed:%s" % String(dg_r.error), session = null}
	var uw_r := UnderworldSim.from_dict(src.get("underworld", null))
	if not bool(uw_r.ok):
		return {ok = false, error = "underworld_load_failed:%s" % String(uw_r.error), session = null}

	var root_seed := int(seed_r.value)
	var cr_sim: SimpleCraftSim = cr_r.sim
	var tr_sim: TrialSim = tr_r.sim
	var dg_sim: DisguiseSim = dg_r.sim
	var uw_sim: UnderworldSim = uw_r.sim
	if cr_sim.world_seed != root_seed or tr_sim.world_seed != root_seed or dg_sim.world_seed != root_seed or uw_sim.world_seed != root_seed:
		return {ok = false, error = "subsystem_seed_mismatch", session = null}

	var sess := CcSession.new(p_data, root_seed)
	sess.current_tick = int(tk_r.value)
	sess.craft = cr_sim
	sess.trials = tr_sim
	sess.disguise = dg_sim
	sess.underworld = uw_sim

	for sk: Variant in (sm_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(sk):
			return {ok = false, error = "negative_slot_meta", session = null}
		var slot_idx := String(sk).to_int()
		var sval: Variant = (sm_v as Dictionary)[sk]
		if not (sval is Dictionary):
			return {ok = false, error = "invalid_slot_meta_entry", session = null}
		var smd: Dictionary = sval
		var m_sl := CcRng.as_int(smd.get("slot", -1))
		var m_nm := CcRng.as_string(smd.get("name", ""))
		var m_cu := CcRng.as_string(smd.get("culture", ""))
		if not (bool(m_sl.ok) and bool(m_nm.ok) and bool(m_cu.ok)):
			return {ok = false, error = "invalid_slot_meta_fields", session = null}
		if int(m_sl.value) != slot_idx or String(m_nm.value).strip_edges() == "":
			return {ok = false, error = "invalid_slot_meta_values", session = null}
		if not p_data.culture_laws.has(String(m_cu.value)) and not p_data.cuisines.has(String(m_cu.value)):
			return {ok = false, error = "invalid_slot_meta_culture", session = null}
		sess.slots_by_id[slot_idx] = {
			slot = slot_idx,
			name = String(m_nm.value),
			culture = String(m_cu.value),
		}

	# Final invariant check: reconstructed state_hash() must match checksum bit-for-bit!
	if CcRng.to_hex64(sess.state_hash()) != String(hash_hex_p.value).strip_edges().to_lower():
		return {ok = false, error = "post_hydrate_hash_mismatch", session = null}

	return {ok = true, error = "", session = sess}


## Silent JSON parser (uses JSON.new().parse so malformed JSON produces ZERO engine errors).
static func load_json(p_data: CcData, raw_json: String) -> Dictionary:
	if raw_json.strip_edges() == "":
		return {ok = false, error = "empty_json", session = null}
	var jp := JSON.new()
	var err := jp.parse(raw_json)
	if err != OK:
		return {ok = false, error = "malformed_json:%s" % jp.get_error_message(), session = null}
	return load_snapshot(p_data, jp.data)
