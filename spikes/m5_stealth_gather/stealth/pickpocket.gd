class_name PickpocketSim
extends RefCounted
## Pickpocketing, Planting & M2/M4 Crime Attribution Kernel for M5 Track 6 (`M5_STEALTH_GATHER`, GAPS G-16 / G-18).
## Strictly MULTIPLAYER_READY: every attempt, witness alert, crime record, and bounty is keyed by `player_slot: int`.
##
## - Preconditions: proximity (<= 2.25 m), non-alerted target, valid NPC & pocket item.
## - Deterministic chance from stealth/pickpocket skill, target alertness, behind/front angle,
##   posture, lighting exposure, and item weight/value.
## - Success: silently transfers item to `player_slot` ledger without alerting target.
## - Failure / Witnessed: triggers observer `alerted` state, emits loud `"pickpocket_fail"` sound,
##   records M2/M4-compatible Crime Witness Record (`Theft`, `hops=0`, `traced=true`, `fine_cp`, `bounty_delta`),
##   and blocks repeat pickpocket attempts on alerted targets.

const MAX_PICKPOCKET_DIST_M := 2.25

var world_seed: int = 1337
var pockets_by_npc_id: Dictionary = {}     # int -> Array[Dictionary]
var crime_log: Array[Dictionary] = []      # M2/M4 fine/bounty compatible witness records
var bounty_by_slot: Dictionary = {}        # int -> int
var attempt_seq_by_slot: Dictionary = {}   # int -> int
var _crime_seq: int = 0


func _init(p_seed: int = 1337) -> void:
	world_seed = p_seed


func set_npc_pocket(npc_id: int, items: Array[Dictionary]) -> bool:
	if npc_id < 0:
		return false
	var clean: Array[Dictionary] = []
	for it: Dictionary in items:
		var iid_p := SgRng.as_string(it.get("item_id", ""))
		if not bool(iid_p.ok) or String(iid_p.value) == "":
			return false
		var iid := String(iid_p.value)
		var wp := SgRng.as_float(it.get("weight_kg", 0.2))
		if not bool(wp.ok) or float(wp.value) < 0.0:
			return false
		var vp := SgRng.as_int(it.get("value_cp", 10))
		if not bool(vp.ok) or int(vp.value) <= 0:
			return false
		var nm_p := SgRng.as_string(it.get("name", iid))
		var cid_p := SgRng.as_string(it.get("crafting_id", ""))
		var kd_p := SgRng.as_string(it.get("kind", "trinket"))
		if not (bool(nm_p.ok) and bool(cid_p.ok) and bool(kd_p.ok)):
			return false
		var rec := {
			item_id = iid,
			name = String(nm_p.value),
			crafting_id = String(cid_p.value),
			weight_kg = clampf(float(wp.value), 0.01, 25.0),
			value_cp = int(vp.value),
			kind = String(kd_p.value),
		}
		if it.has("planted_by_slot"):
			var pb_p := SgRng.as_int(it.get("planted_by_slot", -1))
			if not bool(pb_p.ok) or int(pb_p.value) < 0:
				return false
			rec["planted_by_slot"] = int(pb_p.value)
		if it.has("planted_tick"):
			var pt_p := SgRng.as_int(it.get("planted_tick", 0))
			if not bool(pt_p.ok) or int(pt_p.value) < 0:
				return false
			rec["planted_tick"] = int(pt_p.value)
		clean.append(rec)
	pockets_by_npc_id[npc_id] = clean
	return true


func get_npc_pocket(npc_id: int) -> Array[Dictionary]:
	if not pockets_by_npc_id.has(npc_id):
		return []
	var out: Array[Dictionary] = []
	for it: Dictionary in (pockets_by_npc_id[npc_id] as Array):
		out.append(it.duplicate(true))
	return out


func get_slot_bounty(slot: int) -> int:
	return int(bounty_by_slot.get(slot, 0))


func get_crimes_for_slot(slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Dictionary in crime_log:
		if int(c.offender_slot) == slot:
			out.append(c.duplicate(true))
	return out


func _find_item_idx(npc_id: int, item_id: String) -> int:
	if not pockets_by_npc_id.has(npc_id):
		return -1
	var arr: Array = pockets_by_npc_id[npc_id]
	for i in arr.size():
		if String((arr[i] as Dictionary).get("item_id", "")) == item_id:
			return i
	return -1


func _next_attempt(slot: int) -> int:
	var n := int(attempt_seq_by_slot.get(slot, 0)) + 1
	attempt_seq_by_slot[slot] = n
	return n


## Computes deterministic pickpocket feasibility, witness status, and probability.
func evaluate_pickpocket(
	slot: int,
	npc_id: int,
	item_id: String,
	stealth_sim: StealthSim,
	volume: VoxelVolume = null,
	skill_override: int = -1
) -> Dictionary:
	if slot < 0:
		return {ok = false, error = "invalid_slot"}
	if stealth_sim == null:
		return {ok = false, error = "null_stealth_sim"}
	var act := stealth_sim.get_actor_slot(slot)
	if act.is_empty():
		return {ok = false, error = "unregistered_actor_slot"}
	var npc := stealth_sim.get_observer(npc_id)
	if npc.is_empty():
		return {ok = false, error = "unknown_npc:%d" % npc_id}
	var item_idx := _find_item_idx(npc_id, item_id)
	if item_idx < 0:
		return {ok = false, error = "item_not_in_pocket:%s" % item_id}

	var apos: Vector3 = act.pos
	var npos: Vector3 = npc.pos
	var dist := apos.distance_to(npos)
	if dist > MAX_PICKPOCKET_DIST_M:
		return {ok = false, error = "too_far", dist = dist, max_dist = MAX_PICKPOCKET_DIST_M}

	var reach_los := stealth_sim.has_voxel_los(volume, apos + Vector3(0.0, 1.0, 0.0), npos + Vector3(0.0, 1.0, 0.0))
	if not bool(reach_los.clear):
		return {ok = false, error = "line_of_sight_blocked"}

	var target_alert := stealth_sim.get_observer_alert(npc_id, slot)
	if String(target_alert.state) == "alerted" or float(target_alert.awareness) >= 0.85:
		return {ok = false, error = "target_alerted", target_state = String(target_alert.state)}

	var item: Dictionary = (pockets_by_npc_id[npc_id] as Array)[item_idx]
	var light_info := stealth_sim.compute_light_exposure(slot, volume)
	var exposure := float(light_info.exposure)

	# Check all OTHER observers for direct visual witnessing
	var witness_ids: Array[int] = []
	var oids: Array = stealth_sim.observers_by_id.keys()
	oids.sort()
	for oid_v: Variant in oids:
		var oid := int(oid_v)
		if oid == npc_id:
			continue
		var s_eval := stealth_sim.evaluate_sight(oid, slot, volume)
		if bool(s_eval.visible):
			witness_ids.append(oid)

	# Check whether target NPC is looking directly at the pickpocket
	var target_sight := stealth_sim.evaluate_sight(npc_id, slot, volume)
	var flat_to_actor := Vector3(apos.x - npos.x, 0.0, apos.z - npos.z)
	var facing_dot := 0.0
	if flat_to_actor.length_squared() > 1e-6:
		facing_dot = (npc.facing as Vector3).dot(flat_to_actor.normalized())
	var behind_target := facing_dot < 0.10
	var caught_in_front := bool(target_sight.visible) and facing_dot > 0.45 and exposure >= 0.35

	var skill := clampi(skill_override if skill_override >= 0 else int(act.stealth_skill), 0, 100)
	var behind_mod := 0.22 if behind_target else (-0.38 if facing_dot > 0.45 else -0.06)
	var posture_mod := 0.16 if String(act.posture) == "crouch" else -0.14
	var skill_mod := float(skill) * 0.0080
	var light_pen := exposure * 0.38
	var item_pen := float(item.weight_kg) * 0.22 + log(1.0 + float(int(item.value_cp))) * 0.025
	var aw_pen := float(target_alert.awareness) * 0.50

	var chance := clampf(0.24 + behind_mod + posture_mod + skill_mod - light_pen - item_pen - aw_pen, 0.02, 0.96)
	return {
		ok = true,
		error = "",
		chance = chance,
		exposure = exposure,
		dist = dist,
		behind_target = behind_target,
		witnessed = not witness_ids.is_empty(),
		witness_ids = witness_ids,
		caught_in_front = caught_in_front,
		target_awareness = float(target_alert.awareness),
		item = item.duplicate(true),
	}


## Executes a pickpocket attempt for `slot` against `npc_id` for `item_id`.
func attempt_pickpocket(
	slot: int,
	npc_id: int,
	item_id: String,
	stealth_sim: StealthSim,
	volume: VoxelVolume = null,
	tick: int = 0,
	skill_override: int = -1
) -> Dictionary:
	var ev := evaluate_pickpocket(slot, npc_id, item_id, stealth_sim, volume, skill_override)
	if not bool(ev.get("ok", false)):
		return ev

	var seq := _next_attempt(slot)
	var roll := SgRng.draw_float01(world_seed, npc_id, SgRng.STREAM_PPL_WITNESS, tick, seq)
	var chance := float(ev.chance)
	var witnessed := bool(ev.witnessed)
	var caught_in_front := bool(ev.caught_in_front)
	var item: Dictionary = ev.item
	var act := stealth_sim.get_actor_slot(slot)
	var apos: Vector3 = act.pos

	if witnessed or caught_in_front or roll >= chance:
		# FAILURE / WITNESSED -> immediately alert target + witnesses, emit sound, record Crime Witness Record!
		var witnesses: Array[int] = []
		witnesses.append(npc_id)
		stealth_sim.force_alert(npc_id, slot, apos, "pickpocket_caught")
		for wid: int in (ev.witness_ids as Array):
			if not witnesses.has(wid):
				witnesses.append(wid)
			stealth_sim.force_alert(wid, slot, apos, "pickpocket_witnessed")

		stealth_sim.emit_sound(slot, apos, 10.5, 0.80, "pickpocket_fail", volume)

		_crime_seq += 1
		var fine_cp := maxi(15, int(item.value_cp) * 2)
		var crime := {
			crime_id = _crime_seq,
			deed_kind = "Theft",
			subtype = "pickpocket",
			offender_slot = slot,
			victim_id = npc_id,
			witness_ids = witnesses,
			hops = 0,          # Direct eyewitness (data/dialogue/deed_surfacing.json)
			confidence = 240,  # 0..255 Lvl
			traced = true,     # guard_exception arrest/fine trigger
			fine_cp = fine_cp,
			bounty_delta = fine_cp,
			item_id = item_id,
			pos = [apos.x, apos.y, apos.z],
			tick = tick,
		}
		crime_log.append(crime)
		bounty_by_slot[slot] = get_slot_bounty(slot) + fine_cp
		return {
			ok = false,
			succeeded = false,
			caught = true,
			witnessed = witnessed,
			chance = chance,
			roll = roll,
			error = "pickpocket_witnessed" if witnessed else "pickpocket_failed_caught",
			crime = crime.duplicate(true),
			item = {},
		}

	# SILENT SUCCESS -> remove item from NPC pocket without changing NPC alertness or recording crime!
	var idx := _find_item_idx(npc_id, item_id)
	(pockets_by_npc_id[npc_id] as Array).remove_at(idx)
	var stolen := item.duplicate(true)
	stolen["stolen"] = true
	stolen["stolen_from_npc_id"] = npc_id
	stolen["stolen_tick"] = tick
	return {
		ok = true,
		succeeded = true,
		caught = false,
		witnessed = false,
		chance = chance,
		roll = roll,
		error = "",
		crime = {},
		item = stolen,
	}


## Reverse pickpocket / planting (GAPS G-16 framing tool) using the same awareness/witness/LOS rules.
func attempt_plant(
	slot: int,
	npc_id: int,
	plant_item: Dictionary,
	stealth_sim: StealthSim,
	volume: VoxelVolume = null,
	tick: int = 0,
	skill_override: int = -1
) -> Dictionary:
	if slot < 0 or npc_id < 0 or tick < 0 or plant_item.is_empty():
		return {ok = false, error = "invalid_plant_params"}
	var iid_p := SgRng.as_string(plant_item.get("item_id", ""))
	if not bool(iid_p.ok) or String(iid_p.value) == "":
		return {ok = false, error = "invalid_plant_item_id"}
	var wp := SgRng.as_float(plant_item.get("weight_kg", 0.2))
	if not bool(wp.ok) or float(wp.value) < 0.0:
		return {ok = false, error = "invalid_plant_weight"}
	var vp := SgRng.as_int(plant_item.get("value_cp", 10))
	if not bool(vp.ok) or int(vp.value) <= 0:
		return {ok = false, error = "invalid_plant_value"}
	var iid := String(iid_p.value)
	var nm_p := SgRng.as_string(plant_item.get("name", iid))
	var cid_p := SgRng.as_string(plant_item.get("crafting_id", ""))
	var kd_p := SgRng.as_string(plant_item.get("kind", "planted"))
	if not (bool(nm_p.ok) and bool(cid_p.ok) and bool(kd_p.ok)):
		return {ok = false, error = "invalid_plant_fields"}

	if stealth_sim == null or stealth_sim.get_actor_slot(slot).is_empty():
		return {ok = false, error = "unregistered_actor_slot"}
	var npc := stealth_sim.get_observer(npc_id)
	if npc.is_empty():
		return {ok = false, error = "unknown_npc:%d" % npc_id}
	var act := stealth_sim.get_actor_slot(slot)
	var apos: Vector3 = act.pos
	var npos: Vector3 = npc.pos
	if apos.distance_to(npos) > MAX_PICKPOCKET_DIST_M:
		return {ok = false, error = "too_far"}
	var reach_los := stealth_sim.has_voxel_los(volume, apos + Vector3(0.0, 1.0, 0.0), npos + Vector3(0.0, 1.0, 0.0))
	if not bool(reach_los.clear):
		return {ok = false, error = "line_of_sight_blocked"}
	var al := stealth_sim.get_observer_alert(npc_id, slot)
	if String(al.state) == "alerted" or float(al.awareness) >= 0.85:
		return {ok = false, error = "target_alerted"}

	var rec := {
		item_id = iid,
		name = String(nm_p.value),
		crafting_id = String(cid_p.value),
		weight_kg = clampf(float(wp.value), 0.01, 25.0),
		value_cp = int(vp.value),
		kind = String(kd_p.value),
		planted_by_slot = slot,
		planted_tick = tick,
	}

	var light_info := stealth_sim.compute_light_exposure(slot, volume)
	var exposure := float(light_info.exposure)

	# Check witnesses deterministically (sorted observer IDs)
	var witness_ids: Array[int] = []
	var oids: Array = stealth_sim.observers_by_id.keys()
	oids.sort()
	for oid_v: Variant in oids:
		var oid := int(oid_v)
		if oid != npc_id and bool(stealth_sim.evaluate_sight(oid, slot, volume).visible):
			witness_ids.append(oid)

	var target_sight := stealth_sim.evaluate_sight(npc_id, slot, volume)
	var flat_to_actor := Vector3(apos.x - npos.x, 0.0, apos.z - npos.z)
	var facing_dot := 0.0
	if flat_to_actor.length_squared() > 1e-6:
		facing_dot = (npc.facing as Vector3).dot(flat_to_actor.normalized())
	var caught_in_front := bool(target_sight.visible) and facing_dot > 0.45 and exposure >= 0.35

	var skill := clampi(skill_override if skill_override >= 0 else int(act.stealth_skill), 0, 100)
	var chance := clampf(0.35 + float(skill) * 0.007 - float(rec.weight_kg) * 0.2 - exposure * 0.25, 0.05, 0.95)
	var seq := _next_attempt(slot)
	var roll := SgRng.draw_float01(world_seed, npc_id + 5000, SgRng.STREAM_PPL_WITNESS, tick, seq)
	if not witness_ids.is_empty() or caught_in_front or roll >= chance:
		var witnesses: Array[int] = []
		witnesses.append(npc_id)
		stealth_sim.force_alert(npc_id, slot, apos, "plant_caught")
		for wid: int in witness_ids:
			if not witnesses.has(wid):
				witnesses.append(wid)
			stealth_sim.force_alert(wid, slot, apos, "plant_witnessed")
		stealth_sim.emit_sound(slot, apos, 10.5, 0.80, "pickpocket_fail", volume)
		_crime_seq += 1
		var fine_cp := maxi(15, int(rec.value_cp) * 2)
		var crime := {
			crime_id = _crime_seq,
			deed_kind = "Theft",
			subtype = "plant",
			offender_slot = slot,
			victim_id = npc_id,
			witness_ids = witnesses,
			hops = 0,
			confidence = 240,
			traced = true,
			fine_cp = fine_cp,
			bounty_delta = fine_cp,
			item_id = iid,
			pos = [apos.x, apos.y, apos.z],
			tick = tick,
		}
		crime_log.append(crime)
		bounty_by_slot[slot] = get_slot_bounty(slot) + fine_cp
		return {
			ok = false,
			caught = true,
			witnessed = not witness_ids.is_empty(),
			error = "plant_witnessed" if not witness_ids.is_empty() else "plant_failed_caught",
			crime = crime.duplicate(true),
		}
	if not pockets_by_npc_id.has(npc_id):
		pockets_by_npc_id[npc_id] = []
	(pockets_by_npc_id[npc_id] as Array).append(rec)
	return {ok = true, caught = false, witnessed = false, planted = rec}


func to_dict() -> Dictionary:
	var p_out: Dictionary = {}
	var pkeys: Array = pockets_by_npc_id.keys()
	pkeys.sort()
	for k: Variant in pkeys:
		p_out[str(k)] = (pockets_by_npc_id[k] as Array).duplicate(true)

	var b_out: Dictionary = {}
	var bkeys: Array = bounty_by_slot.keys()
	bkeys.sort()
	for k: Variant in bkeys:
		b_out[str(k)] = int(bounty_by_slot[k])

	var a_out: Dictionary = {}
	var akeys: Array = attempt_seq_by_slot.keys()
	akeys.sort()
	for k: Variant in akeys:
		a_out[str(k)] = int(attempt_seq_by_slot[k])

	return {
		world_seed = world_seed,
		crime_seq = _crime_seq,
		pockets_by_npc_id = p_out,
		crime_log = crime_log.duplicate(true),
		bounty_by_slot = b_out,
		attempt_seq_by_slot = a_out,
	}


func state_hash() -> int:
	return SgRng.hash_variant(to_dict())


static func from_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {ok = false, error = "pickpocket_not_dict", sim = null}
	var src: Dictionary = d
	var seed_p := SgRng.as_int(src.get("world_seed", 1337))
	if not bool(seed_p.ok):
		return {ok = false, error = "invalid_world_seed", sim = null}
	var cseq_p := SgRng.as_int(src.get("crime_seq", 0))
	if not bool(cseq_p.ok) or int(cseq_p.value) < 0:
		return {ok = false, error = "invalid_crime_seq", sim = null}
	var pp := PickpocketSim.new(int(seed_p.value))
	pp._crime_seq = int(cseq_p.value)

	var pmap: Variant = src.get("pockets_by_npc_id", {})
	if not (pmap is Dictionary):
		return {ok = false, error = "invalid_pockets_map", sim = null}
	for pk: Variant in (pmap as Dictionary).keys():
		if not String(pk).is_valid_int() or String(pk).to_int() < 0:
			return {ok = false, error = "invalid_npc_pocket_key", sim = null}
		var arr_v: Variant = (pmap as Dictionary)[pk]
		if not (arr_v is Array):
			return {ok = false, error = "invalid_npc_pocket_list", sim = null}
		var typed: Array[Dictionary] = []
		for it_v: Variant in (arr_v as Array):
			if not (it_v is Dictionary):
				return {ok = false, error = "invalid_pocket_item", sim = null}
			typed.append((it_v as Dictionary).duplicate(true))
		if not pp.set_npc_pocket(String(pk).to_int(), typed):
			return {ok = false, error = "invalid_pocket_item_values", sim = null}

	var clog: Variant = src.get("crime_log", [])
	if not (clog is Array):
		return {ok = false, error = "invalid_crime_log", sim = null}
	for cv: Variant in (clog as Array):
		if not (cv is Dictionary):
			return {ok = false, error = "invalid_crime_row", sim = null}
		var cd: Dictionary = cv
		var off_p := SgRng.as_int(cd.get("offender_slot", -1))
		if not bool(off_p.ok) or int(off_p.value) < 0:
			return {ok = false, error = "negative_crime_slot", sim = null}
		if SgRng.has_non_finite(cd):
			return {ok = false, error = "non_finite_crime_row", sim = null}
		pp.crime_log.append(cd.duplicate(true))

	var bmap: Variant = src.get("bounty_by_slot", {})
	if not (bmap is Dictionary):
		return {ok = false, error = "invalid_bounty_map", sim = null}
	for bk: Variant in (bmap as Dictionary).keys():
		if not String(bk).is_valid_int() or String(bk).to_int() < 0:
			return {ok = false, error = "invalid_bounty_slot", sim = null}
		var bv_p := SgRng.as_int((bmap as Dictionary)[bk])
		if not bool(bv_p.ok) or int(bv_p.value) < 0:
			return {ok = false, error = "invalid_bounty_value", sim = null}
		pp.bounty_by_slot[String(bk).to_int()] = int(bv_p.value)

	var amap: Variant = src.get("attempt_seq_by_slot", {})
	if not (amap is Dictionary):
		return {ok = false, error = "invalid_attempt_map", sim = null}
	for ak: Variant in (amap as Dictionary).keys():
		if not String(ak).is_valid_int() or String(ak).to_int() < 0:
			return {ok = false, error = "invalid_attempt_slot", sim = null}
		var av_p := SgRng.as_int((amap as Dictionary)[ak])
		if not bool(av_p.ok) or int(av_p.value) < 0:
			return {ok = false, error = "invalid_attempt_value", sim = null}
		pp.attempt_seq_by_slot[String(ak).to_int()] = int(av_p.value)

	return {ok = true, error = "", sim = pp}
