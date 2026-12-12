class_name M7ProgressionWorld
extends RefCounted
## Unified Multiplayer-Ready Coordinator integrating all 4 M7 Track 1 systems:
##   1. M7WeaponSkills    (progression/weapon_skills.gd)
##   2. M7FactionLedger   (progression/faction_ledger.gd)
##   3. M7CompanionParty  (progression/companion_party.gd)
##   4. M7PropertyDeeds   (progression/property_deeds.gd)
## Provides unified per-slot join/leave lifecycle, cross-system deed dispatch, standing-checked
## property buying, per-slot isolation hashing, and atomic checksummed hex64 JSON save/load.

const _Rng = preload("res://core/progression_rng.gd")
const _WeaponSkills = preload("res://progression/weapon_skills.gd")
const _FactionLedger = preload("res://progression/faction_ledger.gd")
const _CompanionParty = preload("res://progression/companion_party.gd")
const _PropertyDeeds = preload("res://progression/property_deeds.gd")

const FORMAT_TAG := "realm-m7-progression-world"
const FORMAT_VERSION := 1

var world_seed: int = 1
var current_tick: int = 1440 * 10

var weapon_skills: _WeaponSkills
var faction_ledger: _FactionLedger
var companion_party: _CompanionParty
var property_deeds: _PropertyDeeds

var _slots: Dictionary = {} # int player_slot -> {player_slot, display_name, home_settlement_id, joined_tick}


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val
	weapon_skills = _WeaponSkills.new()
	faction_ledger = _FactionLedger.new(seed_val)
	companion_party = _CompanionParty.new(seed_val)
	property_deeds = _PropertyDeeds.new()


func join_player(player_slot: int, display_name: String, starting_coin_cp: int = 1000, home_settlement_id: int = 1001) -> Dictionary:
	if not _Rng.is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot"}
	if _slots.has(player_slot):
		return {"ok": false, "error": "player_slot already joined"}
	if display_name.strip_edges().is_empty():
		return {"ok": false, "error": "display_name required"}
	if not _Rng.is_valid_int(starting_coin_cp) or starting_coin_cp < 0:
		return {"ok": false, "error": "starting_coin_cp must be non-negative int"}
	if not _Rng.is_valid_int(home_settlement_id) or not faction_ledger.settlements.has(home_settlement_id):
		return {"ok": false, "error": "unknown home_settlement_id"}

	var r1 := weapon_skills.register_slot(player_slot)
	var r2 := faction_ledger.register_slot(player_slot)
	var r3 := companion_party.register_slot(player_slot)
	var r4 := property_deeds.register_slot(player_slot, starting_coin_cp)
	if not (bool(r1["ok"]) and bool(r2["ok"]) and bool(r3["ok"]) and bool(r4["ok"])):
		# Rollback atomically
		if weapon_skills.has_slot(player_slot): weapon_skills.unregister_slot(player_slot)
		if faction_ledger.has_slot(player_slot): faction_ledger.unregister_slot(player_slot)
		if companion_party.has_slot(player_slot): companion_party.unregister_slot(player_slot)
		if property_deeds.has_slot(player_slot): property_deeds.unregister_slot(player_slot)
		return {"ok": false, "error": "slot registration rollback"}

	_slots[player_slot] = {
		"player_slot": player_slot,
		"display_name": display_name,
		"home_settlement_id": home_settlement_id,
		"joined_tick": current_tick,
	}
	return {"ok": true, "player_slot": player_slot, "display_name": display_name}


func leave_player(player_slot: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	weapon_skills.unregister_slot(player_slot)
	faction_ledger.unregister_slot(player_slot)
	companion_party.unregister_slot(player_slot)
	property_deeds.unregister_slot(player_slot)
	_slots.erase(player_slot)
	return {"ok": true, "player_slot": player_slot}


func has_slot(player_slot: int) -> bool:
	return _Rng.is_valid_slot(player_slot) and _slots.has(player_slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func advance_ticks(delta_ticks: int) -> Dictionary:
	if not _Rng.is_valid_int(delta_ticks) or delta_ticks < 0:
		return {"ok": false, "error": "delta_ticks must be non-negative int"}
	var nxt := _Rng.add_int_safe(current_tick, delta_ticks)
	if not bool(nxt["ok"]):
		return {"ok": false, "error": "current_tick overflow"}
	current_tick = int(nxt["value"])
	return {"ok": true, "current_tick": current_tick}


## Route a live player deed atomically through FactionLedger (reputation + spillover)
## and CompanionParty (8-axis approval reactions + loyalty/warning/walkout thresholds).
func dispatch_deed(player_slot: int, faction_id: String, deed_kind: String, settlement_id: int = 1001, magnitude: float = 1.0, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	# Pre-validate BOTH subsystems BEFORE mutating either (100% atomic on error!)
	if not faction_ledger.factions.has(faction_id):
		return {"ok": false, "error": "unknown faction_id: %s" % faction_id}
	if not _Rng.is_valid_finite_number(magnitude) or magnitude <= 0.0 or magnitude > 5.0:
		return {"ok": false, "error": "magnitude must be finite in (0, 5]"}
	if settlement_id < 0 or (settlement_id > 0 and not faction_ledger.settlements.has(settlement_id)):
		return {"ok": false, "error": "invalid or unknown settlement_id: %d" % settlement_id}
	if faction_ledger.resolve_canonical_deed(deed_kind).is_empty() or companion_party.resolve_canonical_deed(deed_kind).is_empty():
		return {"ok": false, "error": "unknown deed_kind: %s" % deed_kind}

	var fac_res := faction_ledger.record_deed(player_slot, faction_id, deed_kind, settlement_id, magnitude, opts)
	if not bool(fac_res["ok"]):
		return fac_res
	var comp_res := companion_party.apply_deed(player_slot, deed_kind, magnitude, opts)
	if not bool(comp_res["ok"]):
		return comp_res
	return {
		"ok": true,
		"player_slot": player_slot,
		"deed_kind": deed_kind,
		"faction": fac_res,
		"companions": comp_res,
	}


## Buy a generated CottageGrammar dwelling using the slot's live settlement standing from FactionLedger.
func buy_property(player_slot: int, building_id: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	var prop := property_deeds.get_property(building_id)
	if prop.is_empty():
		return {"ok": false, "error": "unknown building_id: %d" % building_id}
	var setl_id := int(prop["settlement_id"])
	var srep := faction_ledger.get_settlement_rep(player_slot, setl_id)
	var standing := int(srep.get("standing", 0))
	return property_deeds.purchase_property(player_slot, building_id, standing)


func slot_hash(player_slot: int) -> String:
	if not has_slot(player_slot):
		return ""
	var payload := {
		"meta": _slots[player_slot],
		"weapon_skills": weapon_skills.slot_hash(player_slot),
		"faction_ledger": faction_ledger.slot_hash(player_slot),
		"companion_party": companion_party.slot_hash(player_slot),
		"property_deeds": property_deeds.slot_hash(player_slot),
	}
	return _Rng.to_hex64(_Rng.hash_variant(payload))


func state_hash() -> String:
	return _Rng.to_hex64(_Rng.hash_variant(save_snapshot(false)))


func save_snapshot(include_checksum: bool = true) -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		var sd: Dictionary = (_slots[sid] as Dictionary).duplicate(true)
		sd["player_slot_hex"] = _Rng.to_hex64(sid)
		sd["joined_tick_hex"] = _Rng.to_hex64(int(sd["joined_tick"]))
		sd.erase("player_slot")
		sd.erase("joined_tick")
		slots_out[str(sid)] = sd

	var snap := {
		"format": FORMAT_TAG,
		"version": FORMAT_VERSION,
		"world_seed_hex": _Rng.to_hex64(world_seed),
		"current_tick_hex": _Rng.to_hex64(current_tick),
		"slots": slots_out,
		"weapon_skills": weapon_skills.to_dict(true),
		"faction_ledger": faction_ledger.to_dict(true),
		"companion_party": companion_party.to_dict(true),
		"property_deeds": property_deeds.to_dict(true),
	}
	if include_checksum:
		snap["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(snap))
	return snap


func save_json() -> String:
	return JSON.stringify(save_snapshot(true), "  ", true) + "\n"


func load_snapshot(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot must be a Dictionary"}
	var d: Dictionary = snap
	if not (d.get("format") is String) or String(d["format"]) != FORMAT_TAG or not _Rng.is_valid_int(d.get("version")) or int(d["version"]) != FORMAT_VERSION:
		return {"ok": false, "error": "incompatible world snapshot format/version"}

	# Verify outer checksum strictly
	if not (d.get("state_hash_hex") is String):
		return {"ok": false, "error": "missing or invalid outer checksum"}
	var claimed := String(d["state_hash_hex"])
	if claimed.length() != 16:
		return {"ok": false, "error": "missing or invalid outer checksum"}
	var cp := d.duplicate(true)
	cp.erase("state_hash_hex")
	var expected := _Rng.to_hex64(_Rng.hash_variant(cp))
	if claimed != expected:
		return {"ok": false, "error": "checksum mismatch: expected %s got %s" % [expected, claimed]}

	var ws_hx := _Rng.from_hex64(d.get("world_seed_hex", ""))
	var tk_hx := _Rng.from_hex64(d.get("current_tick_hex", ""))
	if not bool(ws_hx["ok"]) or not bool(tk_hx["ok"]) or int(tk_hx["value"]) < 0:
		return {"ok": false, "error": "invalid world_seed_hex or current_tick_hex"}
	if not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "slots must be a Dictionary"}

	var parsed_slots: Dictionary = {}
	var raw_s: Dictionary = d["slots"]
	for sk: Variant in raw_s.keys():
		var pk := _Rng.parse_slot_key(sk)
		if not bool(pk["ok"]):
			return {"ok": false, "error": String(pk["error"])}
		var slot_id := int(pk["slot"])
		var sv: Variant = raw_s[sk]
		if not (sv is Dictionary):
			return {"ok": false, "error": "slot meta must be a Dictionary"}
		var sd: Dictionary = sv
		if sd.has("player_slot_hex"):
			var shx := _Rng.from_hex64(sd["player_slot_hex"])
			if not bool(shx["ok"]) or int(shx["value"]) < 0 or int(shx["value"]) != slot_id:
				return {"ok": false, "error": "invalid or mismatched player_slot_hex"}
		if parsed_slots.has(slot_id):
			return {"ok": false, "error": "duplicate slot_id %d in world snapshot" % slot_id}
		var jt := 0
		if sd.has("joined_tick_hex"):
			var jhx := _Rng.from_hex64(sd["joined_tick_hex"])
			if not bool(jhx["ok"]) or int(jhx["value"]) < 0:
				return {"ok": false, "error": "invalid joined_tick_hex"}
			jt = int(jhx["value"])
		elif sd.has("joined_tick"):
			if not _Rng.is_valid_int(sd["joined_tick"]) or int(sd["joined_tick"]) < 0:
				return {"ok": false, "error": "invalid joined_tick"}
			jt = int(sd["joined_tick"])
		if not (sd.get("display_name") is String):
			return {"ok": false, "error": "display_name must be String in snapshot"}
		var dname := String(sd["display_name"]).strip_edges()
		if dname.is_empty():
			return {"ok": false, "error": "empty display_name in snapshot"}
		if not _Rng.is_valid_int(sd.get("home_settlement_id", 1001)):
			return {"ok": false, "error": "invalid home_settlement_id in snapshot"}
		var home_sid := int(sd.get("home_settlement_id", 1001))
		parsed_slots[slot_id] = {
			"player_slot": slot_id,
			"display_name": dname,
			"home_settlement_id": home_sid,
			"joined_tick": jt,
		}

	# Validate all 4 subsystems into fresh staging instances BEFORE mutating live state (100% atomic!)
	var seed_val := int(ws_hx["value"])
	var next_ws := _WeaponSkills.new()
	var r1 := next_ws.from_dict(d.get("weapon_skills"), true)
	if not bool(r1["ok"]):
		return {"ok": false, "error": "weapon_skills: " + String(r1["error"])}

	var next_fl := _FactionLedger.new(seed_val)
	var r2 := next_fl.from_dict(d.get("faction_ledger"), true)
	if not bool(r2["ok"]):
		return {"ok": false, "error": "faction_ledger: " + String(r2["error"])}

	var next_cp := _CompanionParty.new(seed_val)
	var r3 := next_cp.from_dict(d.get("companion_party"), true)
	if not bool(r3["ok"]):
		return {"ok": false, "error": "companion_party: " + String(r3["error"])}

	var next_pd := _PropertyDeeds.new()
	var r4 := next_pd.from_dict(d.get("property_deeds"), true)
	if not bool(r4["ok"]):
		return {"ok": false, "error": "property_deeds: " + String(r4["error"])}

	# Cross-module seed, settlement, and slot consistency checks
	if next_fl.world_seed != seed_val or next_cp.world_seed != seed_val:
		return {"ok": false, "error": "cross-module world_seed mismatch"}
	for sid_v: Variant in parsed_slots.keys():
		var hs := int((parsed_slots[sid_v] as Dictionary)["home_settlement_id"])
		if not next_fl.settlements.has(hs):
			return {"ok": false, "error": "unknown home_settlement_id %d in snapshot" % hs}

	var expected_slots: Array[int] = []
	for sid_v: Variant in parsed_slots.keys():
		expected_slots.append(int(sid_v))
	expected_slots.sort()
	if next_ws.active_slots() != expected_slots \
		or next_fl.active_slots() != expected_slots \
		or next_cp.active_slots() != expected_slots \
		or next_pd.active_slots() != expected_slots:
		return {"ok": false, "error": "cross-module player_slot table mismatch"}

	# Atomic swap
	world_seed = seed_val
	current_tick = int(tk_hx["value"])
	_slots = parsed_slots
	weapon_skills = next_ws
	faction_ledger = next_fl
	companion_party = next_cp
	property_deeds = next_pd
	return {"ok": true, "state_hash": state_hash()}


func load_json(raw_json: String) -> Dictionary:
	if raw_json.strip_edges().is_empty():
		return {"ok": false, "error": "empty JSON string"}
	var jp := JSON.new()
	if jp.parse(raw_json) != OK:
		return {"ok": false, "error": "malformed JSON payload"}
	var parsed: Variant = jp.data
	if parsed == null or not (parsed is Dictionary):
		return {"ok": false, "error": "JSON root must be a Dictionary"}
	return load_snapshot(parsed)
