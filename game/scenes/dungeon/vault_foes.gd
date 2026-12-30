class_name VaultFoes
extends RefCounted
## The Sunken Vault's bones and its lodgers as one list of foes, for the hero's swing (DungeonFight.host.fight_foes), his
## lock and the blow's feel (CombatFeelHooks): the few calls those make, each handed to the bestiary that has the body.

var parts: Array[DungeonBestiary] = []


func _init(p_parts: Array[DungeonBestiary]) -> void:
	parts = p_parts


func _of(id: String) -> DungeonBestiary:
	for b: DungeonBestiary in parts:
		if is_instance_valid(b) and not b.find(id).is_empty():
			return b
	return null


func get_lock_on_candidates(slot: int = 0, lockable_only := true) -> Array:
	var out: Array = []
	for b: DungeonBestiary in parts:
		if is_instance_valid(b):
			out.append_array(b.get_lock_on_candidates(slot, lockable_only))
	return out


## The swing has chosen its target already (moveset.target_id); one that names nobody goes to each in turn.
func apply_player_melee_hit(origin: Vector3, forward: Vector3, moveset: Dictionary, attacker_pos: Vector3, slot: int = 0) -> Dictionary:
	var own := _of(String(moveset.get("target_id", "")))
	if own != null:
		return own.apply_player_melee_hit(origin, forward, moveset, attacker_pos, slot)
	var res := {"hit": false, "target_id": "", "damage": 0.0, "hit_stop_ms": 0}
	for b: DungeonBestiary in parts:
		if is_instance_valid(b) and not bool(res.get("hit", false)):
			res = b.apply_player_melee_hit(origin, forward, moveset, attacker_pos, slot)
	return res


## The first of them all on the way from `from` to `to` (they have no colliders); {} when there is none.
func sweep(from: Vector3, to: Vector3) -> Dictionary:
	var out := {}
	for b: DungeonBestiary in parts:
		var hit := b.projectile_sweep(from, to) if is_instance_valid(b) else {}
		if not hit.is_empty() and (out.is_empty() or float(hit.t) < float(out.t)):
			out = hit
	return out


func is_player_in_combat(slot: int = 0) -> bool:
	return parts.any(func(b: DungeonBestiary) -> bool: return is_instance_valid(b) and b.is_player_in_combat(slot))


func cut_stagger(id: String, left: float) -> void:
	var b := _of(id)
	if b != null:
		b.cut_stagger(id, left)


func nudge_target(id: String, delta: Vector3) -> void:
	var b := _of(id)
	if b != null:
		b.nudge_target(id, delta)
