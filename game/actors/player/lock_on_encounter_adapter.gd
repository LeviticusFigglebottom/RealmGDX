class_name LockOnEncounterAdapter
extends RefCounted
## ADAPTER, to be deleted when the AI track's encounter enemies join group `lock_on_target` themselves
## (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 2.5; request in requests/camera.md).
##
## The valley's encounter enemies (ValleyCombatEncounters) are dictionaries, not nodes, so they cannot be in
## a group. This turns them into LockOnTargeter candidates and gives the telegraph VFX the windup progress
## of each one. It only reads: `get_lock_on_candidates(slot)` if the encounter node has it, otherwise the
## target rows it keeps today (id, pos, alive, kind, height, state, state_t, windup_sec, hp, max_hp).

## Kinds a player would lock on to. Deer flee and dummies are furniture.
const LOCKABLE_KINDS := ["bandit", "duelist", "wolf", "dummy"]


static func rows(encounters: Object) -> Array:
	if encounters == null or not is_instance_valid(encounters):
		return []
	if encounters.has_method(&"get_lock_on_candidates"):
		var got: Variant = encounters.call(&"get_lock_on_candidates", 0)
		return got as Array if got is Array else []
	if encounters.has_method(&"_all_targets"):
		var all: Variant = encounters.call(&"_all_targets")
		return all as Array if all is Array else []
	return []


## Candidate rows for LockOnTargeter.providers. `lockable_only` false returns every living thing a weapon
## can hit (deer included), which is what the melee reach test and the telegraph VFX walk.
static func candidates(encounters: Object, _slot: int = 0, lockable_only := true) -> Array:
	var out: Array = []
	for t_v: Variant in rows(encounters):
		if not (t_v is Dictionary):
			continue
		var t: Dictionary = t_v
		if t.has("point") and t.has("valid"):
			out.append(t)                       # already a candidate row (the AI track's own method)
			continue
		var kind := String(t.get("kind", ""))
		if (lockable_only and not LOCKABLE_KINDS.has(kind)) or not t.has("pos"):
			continue
		var h := float(t.get("height", 1.6))
		var pos: Vector3 = t["pos"]
		var state := String(t.get("state", "idle"))
		var windup := maxf(float(t.get("windup_sec", 0.0)), 0.0001)
		out.append({
			"id": "enc:" + String(t.get("id", "")),
			"encounter_id": String(t.get("id", "")),
			"point": pos + Vector3(0.0, h * 0.68, 0.0),
			"feet": pos,
			"height": h,
			"valid": bool(t.get("alive", false)) and state != "yielded",
			"kind": kind,
			"name": String(t.get("display_name", kind.capitalize())),
			"hp": float(t.get("hp", 0.0)),
			"max_hp": maxf(float(t.get("max_hp", 1.0)), 1.0),
			"state": state,
			"windup_frac": clampf(float(t.get("state_t", 0.0)) / windup, 0.0, 1.0) if state == "windup" else 0.0,
			"windup_sec": windup,
			"heavy": float(t.get("attack_poise", 0.0)) >= 30.0 or bool(t.get("guard_break", false)),
			"hostile": bool(t.get("aggro", false)) or bool(t.get("spar_active", false)),
			"node": t.get("node", null),
			"impact_material": String(t.get("impact_material", "flesh")),
			"aggro": bool(t.get("aggro", false)),
			"radius": float(t.get("radius", 0.45)),
			"yaw": float(t.get("yaw", 0.0)),
		})
	return out
