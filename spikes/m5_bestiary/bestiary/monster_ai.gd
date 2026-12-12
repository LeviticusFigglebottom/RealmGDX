class_name MonsterAI
extends RefCounted
## Deterministic per-tick combat & MatterSim-exploitation AI state machine for M5 Bestiary v1.
##
## States: idle, stalk, telegraph, attack, flank, exploit_matter, flee, enrage.
## Strictly MULTIPLAYER_READY.md compliant:
##   - ZERO player singletons; all actor targets, aggro, debuffs, and damage ledgers are keyed by `player_slot: int`.
##   - Counter-seeded local RNG derived from `(world_seed, monster_id, tick)` — ZERO global randf()/randi().
##   - Full JSON-safe `to_dict()` / `from_dict()` snapshot round-trip + deterministic FNV-1a 64-bit `state_hash()`.

const STATES := [
	&"idle",
	&"stalk",
	&"telegraph",
	&"attack",
	&"flank",
	&"exploit_matter",
	&"flee",
	&"enrage",
]

var world_seed: int = 1
var monster_id: int = 1
var species_id: String = ""
var species_data: Dictionary = {}

var cell_pos := Vector3(24.0, 2.0, 24.0)
var hp: float = 100.0
var max_hp: float = 100.0
var morale: float = 50.0
var state: StringName = &"idle"
var state_ticks: int = 0
var tick_index: int = 0
var target_slot: int = -1
var telegraph_ticks_left: int = 0
var exploit_cooldown: int = 0
var exploit_uses: int = 0
var blame_slot: int = 10
var provoked_by_slot: int = -1
var town_fire_triggered: bool = false
var last_env: Dictionary = {}

# Strictly per-player-slot tables (MULTIPLAYER_READY.md: never a single global player!)
var actors_by_slot: Dictionary = {}          # int slot -> {slot, pos: Vector3, hp, max_hp, alive, holding_torch, active}
var aggro_by_slot: Dictionary = {}           # int slot -> float
var debuffs_by_slot: Dictionary = {}         # int slot -> {snared, burning, venom, fear, chilled}
var damage_dealt_by_slot: Dictionary = {}    # int slot -> float
var damage_taken_from_slot: Dictionary = {}  # int slot -> float
var events_log: Array[Dictionary] = []


func _init(p_world_seed: int = 1, p_monster_id: int = 1, p_resolved_species: Dictionary = {}) -> void:
	world_seed = p_world_seed
	monster_id = p_monster_id
	if not p_resolved_species.is_empty():
		setup_from_species(p_resolved_species)


func setup_from_species(resolved: Dictionary) -> void:
	species_data = resolved.duplicate(true)
	species_id = String(resolved.get("id", ""))
	var stats: Dictionary = resolved.get("stats", {})
	max_hp = float(stats.get("health", 80.0))
	hp = max_hp
	morale = float(stats.get("morale", 50.0))
	blame_slot = 10 + posmod(monster_id, 200)


## Registers or updates an actor slot (player_slot >= 0). Strictly isolated per slot.
func set_actor_slot(player_slot: int, pos: Vector3, actor_hp: float = 100.0, holding_torch: bool = false, active: bool = true) -> void:
	actors_by_slot[player_slot] = {
		"slot": player_slot,
		"pos": pos,
		"hp": actor_hp,
		"max_hp": actor_hp,
		"alive": actor_hp > 0.0,
		"holding_torch": holding_torch,
		"active": active,
	}
	if not aggro_by_slot.has(player_slot):
		aggro_by_slot[player_slot] = 0.0
	if not debuffs_by_slot.has(player_slot):
		debuffs_by_slot[player_slot] = {"snared": 0, "burning": 0, "venom": 0, "fear": 0, "chilled": 0}
	if not damage_dealt_by_slot.has(player_slot):
		damage_dealt_by_slot[player_slot] = 0.0
	if not damage_taken_from_slot.has(player_slot):
		damage_taken_from_slot[player_slot] = 0.0


func get_slot_state(player_slot: int) -> Dictionary:
	return {
		"actor": (actors_by_slot.get(player_slot, {}) as Dictionary).duplicate(true),
		"aggro": float(aggro_by_slot.get(player_slot, 0.0)),
		"debuffs": (debuffs_by_slot.get(player_slot, {}) as Dictionary).duplicate(true),
		"damage_dealt": float(damage_dealt_by_slot.get(player_slot, 0.0)),
		"damage_taken_from": float(damage_taken_from_slot.get(player_slot, 0.0)),
	}


## Applies incoming damage from a specific player_slot using data-driven weak/resist multipliers.
func apply_damage_from_slot(player_slot: int, base_damage: float, damage_type: String) -> float:
	if not actors_by_slot.has(player_slot) or hp <= 0.0:
		return 0.0
	var mult := damage_multiplier(damage_type)
	var final_dmg := base_damage * mult
	hp = maxf(0.0, hp - final_dmg)
	aggro_by_slot[player_slot] = float(aggro_by_slot.get(player_slot, 0.0)) + maxf(final_dmg, 5.0)
	damage_taken_from_slot[player_slot] = float(damage_taken_from_slot.get(player_slot, 0.0)) + final_dmg
	provoked_by_slot = player_slot
	if hp > 0.0 and hp < max_hp * 0.40:
		var temp: Array = species_data.get("temperament", [0, 0, 0, 0, 0, 0, 0, 0])
		var hot_trait := int(temp[7]) if temp.size() > 7 else 0
		if hot_trait >= 30:
			_transition(&"enrage")
	return final_dmg


func damage_multiplier(damage_type: String) -> float:
	var matter: Dictionary = species_data.get("matter", {})
	var weak: Dictionary = matter.get("weak", {})
	var resist: Dictionary = matter.get("resist", {})
	if weak.has(damage_type):
		return float(weak[damage_type])
	if resist.has(damage_type):
		return float(resist[damage_type])
	return 1.0


## Deterministic per-tick AI update reacting to live MatterSim (`reactor`) and active `sim_responses`.
func step_tick(reactor: SimReactor = null, active_sim_responses: Array[String] = []) -> Dictionary:
	tick_index += 1
	state_ticks += 1
	if exploit_cooldown > 0:
		exploit_cooldown -= 1

	var rng := _tick_rng(tick_index)
	var sim_mods := _eval_sim_response_mods(active_sim_responses)
	var torch_repel_disabled := bool(sim_mods.get("torch_repel_disabled", false))
	var flee_thresh_mult := float(sim_mods.get("flee_threshold_mult", 1.0))

	# 1. Tick per-slot debuffs & live MatterSim hazards ONLY on the affected player_slot.
	var sorted_slots := actors_by_slot.keys()
	sorted_slots.sort()
	for s_var in sorted_slots:
		var slot := int(s_var)
		var actor: Dictionary = actors_by_slot[slot]
		if not bool(actor.get("active", true)) or not bool(actor.get("alive", true)):
			continue
		var deb: Dictionary = debuffs_by_slot[slot]
		for dk: String in ["snared", "burning", "venom", "fear", "chilled"]:
			if int(deb.get(dk, 0)) > 0:
				deb[dk] = int(deb[dk]) - 1
		if reactor != null:
			var a_pos: Vector3 = actor.pos
			var a_env := reactor.sense_environment(a_pos, 3.0)
			if int((a_env.counts as Dictionary).get("mon_web", 0)) > 0:
				deb["snared"] = maxi(int(deb["snared"]), 3)
				events_log.append({"tick": tick_index, "kind": "web_snare", "slot": slot})
			if float(a_env.get("fire_frac", 0.0)) > 0.0 or float(a_env.get("hottest", 20.0)) >= 280.0:
				deb["burning"] = maxi(int(deb["burning"]), 2)
				var fire_dmg := 6.0
				actor["hp"] = maxf(0.0, float(actor["hp"]) - fire_dmg)
				actor["alive"] = float(actor["hp"]) > 0.0
				damage_dealt_by_slot[slot] = float(damage_dealt_by_slot[slot]) + fire_dmg
				events_log.append({"tick": tick_index, "kind": "fire_hazard_damage", "slot": slot, "dmg": fire_dmg})
		if int(deb["venom"]) > 0:
			actor["hp"] = maxf(0.0, float(actor["hp"]) - 2.0)
			actor["alive"] = float(actor["hp"]) > 0.0
			damage_dealt_by_slot[slot] = float(damage_dealt_by_slot[slot]) + 2.0

	if hp <= 0.0:
		_transition(&"idle")
		return _tick_summary()

	# 2. Sense live MatterSim around monster.
	var env := {"hottest": 20.0, "fire_frac": 0.0, "sanctity": 0.0, "fuel_cells": 0, "counts": {}}
	if reactor != null:
		env = reactor.sense_environment(cell_pos, 8.0)
	last_env = env

	# 3. Select target player_slot deterministically (highest aggro, then nearest, then lowest slot ID).
	target_slot = _pick_target_slot()

	# 4. Check MatterSim repulsions (`repelled_by` from species/archetype data).
	var repel_reason := _check_matter_repulsion(env, torch_repel_disabled)
	if repel_reason != "":
		if repel_reason == "sanctity":
			var s_dmg := 5.0 * damage_multiplier("sanctity")
			hp = maxf(0.0, hp - s_dmg)
			events_log.append({"tick": tick_index, "kind": "sanctity_repel", "sanctity": float(env.get("sanctity", 0.0)), "dmg": s_dmg})
		elif repel_reason == "heat":
			if species_id == "giant_spider" and float(env.get("fire_frac", 0.0)) > 0.0:
				var h_dmg := 4.0 * damage_multiplier("heat")
				hp = maxf(0.0, hp - h_dmg)
			events_log.append({"tick": tick_index, "kind": "fire_repel", "hottest": float(env.get("hottest", 20.0))})
		_transition(&"flee")
		_step_away_from_target(2.2)
		return _tick_summary()

	# Morale check (scaled by sim_response flee_threshold_mult).
	var low_hp_flee := hp < max_hp * (0.20 * flee_thresh_mult) and morale < 60.0 and state != &"enrage"
	if low_hp_flee:
		_transition(&"flee")
		_step_away_from_target(1.8)
		return _tick_summary()

	if target_slot < 0:
		_transition(&"idle")
		return _tick_summary()

	var target_actor: Dictionary = actors_by_slot[target_slot]
	var t_pos: Vector3 = target_actor.pos
	var dist_cells := cell_pos.distance_to(t_pos)

	# 5. Live MatterSim exploitation (`exploit_matter` state driven by species hooks!).
	if reactor != null and exploit_cooldown == 0 and _try_exploit_matter(reactor, t_pos, env):
		return _tick_summary()

	# 6. Check if a previously started drake fire has now ignited fuel cells in live MatterSim -> town_fire_sparks!
	if species_id == "hearth_drake" and reactor != null and exploit_uses > 0 and not town_fire_triggered:
		var t_env := reactor.sense_environment(t_pos, 8.0)
		var burning_n := int(t_env.get("burning_solids", 0))
		var fire_n := int((t_env.counts as Dictionary).get("fire", 0))
		var ash_n := int((t_env.counts as Dictionary).get("ash", 0))
		var char_n := int((t_env.counts as Dictionary).get("char", 0))
		if burning_n > 0 or fire_n > 0 or ash_n > 0 or char_n > 0:
			# Verify real fuel was present/consumed (not merely ephemeral breath ember on bare stone)
			if burning_n > 0 or ash_n > 0 or char_n > 0 or int((t_env.counts as Dictionary).get("smoke", 0)) > 0:
				town_fire_triggered = true
				events_log.append({
					"tick": tick_index,
					"kind": "town_fire_sparks",
					"culprit_species": species_id,
					"provoked_by_slot": provoked_by_slot,
					"blame_slot": blame_slot,
				})

	# 7. Combat FSM: telegraph -> attack, or stalk/flank toward target.
	var reach_cells := _primary_reach_cells()
	if state == &"telegraph":
		telegraph_ticks_left -= 1
		if telegraph_ticks_left <= 0:
			_transition(&"attack")
			_execute_attack(target_slot, rng)
		return _tick_summary()

	if dist_cells <= reach_cells:
		_transition(&"telegraph")
		telegraph_ticks_left = 1
		return _tick_summary()

	# Approach via flank (pack hunters) or stalk.
	var behs: Array = species_data.get("behaviour_ids", [])
	if "hunt_pack" in behs and (tick_index % 3 == 0):
		_transition(&"flank")
		_step_toward_target(t_pos, 2.0, 0.55 if (monster_id % 2 == 0) else -0.55)
	else:
		_transition(&"stalk")
		_step_toward_target(t_pos, 2.4, 0.0)
	return _tick_summary()


func _try_exploit_matter(reactor: SimReactor, target_pos: Vector3, monster_env: Dictionary) -> bool:
	var hooks: Array = species_data.get("hooks", [])
	for h: Dictionary in hooks:
		var k := String(h.get("kind", ""))
		# Giant Spider: actively spins live `mon_web` MatterSim voxels across the combat lane.
		if k == "builds" and String(h.get("material", "")) == "mon_web":
			var t_env := reactor.sense_environment(target_pos, 5.0)
			var web_here := int((t_env.counts as Dictionary).get("mon_web", 0))
			var fire_here := float(t_env.get("fire_frac", 0.0))
			if web_here < 10 and fire_here <= 0.0 and float(monster_env.get("hottest", 20.0)) < 150.0:
				var c := Vector3i(int(round(target_pos.x)), int(round(target_pos.y)), int(round(target_pos.z)))
				var placed := reactor.spin_spider_web(c, 5, 4, blame_slot)
				if placed > 0:
					_transition(&"exploit_matter")
					exploit_uses += 1
					exploit_cooldown = 4
					events_log.append({"tick": tick_index, "kind": "exploit_matter_web", "placed": placed, "slot": target_slot})
					return true

		# Hearth Drake: breathes fire (`add_heat` + `ember_motes`) into MatterSim when provoked or targeting fuel!
		if k == "ignites_when_angered" or (k == "emits" and String(h.get("substance", "")) == "heat"):
			if provoked_by_slot >= 0 or float(aggro_by_slot.get(target_slot, 0.0)) > 0.0:
				reactor.drake_fire_breath(target_pos, 6.5, 820.0, blame_slot)
				_transition(&"exploit_matter")
				exploit_uses += 1
				exploit_cooldown = 4
				events_log.append({"tick": tick_index, "kind": "exploit_matter_fire_breath", "slot": target_slot, "blame_slot": blame_slot})
				return true

		# Goblin Tribe: throws lit torch at flammable targets / spider webs.
		if k == "carries_light" and species_id == "goblin_tribe":
			var t_env := reactor.sense_environment(target_pos, 5.0)
			if int(t_env.get("fuel_cells", 0)) > 0 and float(t_env.get("fire_frac", 0.0)) <= 0.0:
				reactor.goblin_throw_torch(target_pos, blame_slot)
				_transition(&"exploit_matter")
				exploit_uses += 1
				exploit_cooldown = 5
				events_log.append({"tick": tick_index, "kind": "exploit_matter_torch_throw", "slot": target_slot})
				return true
	return false


func _check_matter_repulsion(env: Dictionary, torch_repel_disabled: bool) -> String:
	var matter: Dictionary = species_data.get("matter", {})
	var repels: Array = matter.get("repelled_by", [])
	for rb: Dictionary in repels:
		var field := String(rb.get("field", ""))
		if field == "heat":
			if torch_repel_disabled:
				continue
			var thr := float(rb.get("above_c", 200.0))
			if float(env.get("hottest", 20.0)) >= thr or float(env.get("fire_frac", 0.0)) > 0.0:
				return "heat"
			# Check if nearest active target holds a lit torch within firelight radius
			if target_slot >= 0 and actors_by_slot.has(target_slot):
				var ta: Dictionary = actors_by_slot[target_slot]
				if bool(ta.get("holding_torch", false)) and cell_pos.distance_to(ta.pos as Vector3) <= 10.0:
					return "heat"
		elif field == "sanctity":
			var thr := float(rb.get("above", 0.3))
			if float(env.get("sanctity", 0.0)) >= thr:
				return "sanctity"
	# Giant spiders also recoil when their web arena is actively on fire (heat weakness 1.8x).
	if species_id == "giant_spider":
		if float(env.get("fire_frac", 0.0)) > 0.0 or float(env.get("hottest", 20.0)) >= 200.0:
			return "heat"
	return ""


func _eval_sim_response_mods(active_sim_responses: Array[String]) -> Dictionary:
	var out := {"torch_repel_disabled": false, "flee_threshold_mult": 1.0, "raid_mult": 1.0}
	var sr_map: Dictionary = species_data.get("sim_responses", {})
	for r_id: String in active_sim_responses:
		if not sr_map.has(r_id):
			continue
		var eff: Dictionary = (sr_map[r_id] as Dictionary).get("effect", {})
		if bool(eff.get("torch_repel_disabled", false)):
			out["torch_repel_disabled"] = true
		if eff.has("flee_threshold_mult"):
			out["flee_threshold_mult"] = minf(float(out["flee_threshold_mult"]), float(eff["flee_threshold_mult"]))
		if eff.has("raid_mult"):
			out["raid_mult"] = float(out["raid_mult"]) * float(eff["raid_mult"])
	return out


func _pick_target_slot() -> int:
	var sight_cells := float((species_data.get("stats", {}) as Dictionary).get("sight_m", 30.0)) * 16.0
	var slots := actors_by_slot.keys()
	slots.sort()
	var best_slot := -1
	var best_score := -1e18
	for s_var in slots:
		var slot := int(s_var)
		var a: Dictionary = actors_by_slot[slot]
		if not bool(a.get("active", true)) or not bool(a.get("alive", true)):
			continue
		var dist := cell_pos.distance_to(a.pos as Vector3)
		if dist > sight_cells:
			continue
		var ag := float(aggro_by_slot.get(slot, 0.0))
		# Deterministic priority: aggro dominates, then proximity, then lowest slot id.
		var score := ag * 100.0 - dist * 0.5 - float(slot) * 0.001
		if score > best_score:
			best_score = score
			best_slot = slot
	return best_slot


func _primary_reach_cells() -> float:
	var attacks: Array = species_data.get("attacks", [])
	if attacks.is_empty():
		return 5.0
	var r_m := float((attacks[0] as Dictionary).get("reach_m", 1.2))
	return maxf(4.0, minf(r_m * 4.0, 12.0))


func _execute_attack(slot: int, rng: RandomNumberGenerator) -> void:
	if not actors_by_slot.has(slot):
		return
	var a: Dictionary = actors_by_slot[slot]
	if not bool(a.get("alive", true)):
		return
	var base := float((species_data.get("stats", {}) as Dictionary).get("damage", 12.0))
	var jitter := 0.95 + rng.randf() * 0.10
	var dmg := base * jitter
	var deb: Dictionary = debuffs_by_slot[slot]
	# Ambush bonus against snared targets (giant_spider web_trap!)
	if int(deb.get("snared", 0)) > 0:
		dmg *= 1.35
	if state == &"enrage":
		dmg *= 1.25
	a["hp"] = maxf(0.0, float(a["hp"]) - dmg)
	a["alive"] = float(a["hp"]) > 0.0
	damage_dealt_by_slot[slot] = float(damage_dealt_by_slot[slot]) + dmg

	# Apply species attack status effects strictly to target `player_slot`.
	for atk: Dictionary in species_data.get("attacks", []):
		var app := String(atk.get("applies", ""))
		if app == "venom":
			deb["venom"] = maxi(int(deb["venom"]), 3)
		elif app == "fear":
			deb["fear"] = maxi(int(deb["fear"]), 3)
	if species_id == "restless_ghost":
		deb["chilled"] = maxi(int(deb["chilled"]), 3)

	events_log.append({"tick": tick_index, "kind": "attack_hit", "slot": slot, "dmg": snappedf(dmg, 0.01)})


func _step_toward_target(t_pos: Vector3, step_len: float, flank_rad: float) -> void:
	var delta := Vector3(t_pos.x - cell_pos.x, 0.0, t_pos.z - cell_pos.z)
	if delta.length() < 0.01:
		return
	var dir := delta.normalized().rotated(Vector3.UP, flank_rad)
	cell_pos += dir * minf(step_len, delta.length())


func _step_away_from_target(step_len: float) -> void:
	var ref := Vector3(24.0, cell_pos.y, 24.0)
	if target_slot >= 0 and actors_by_slot.has(target_slot):
		ref = (actors_by_slot[target_slot] as Dictionary).pos
	var delta := Vector3(cell_pos.x - ref.x, 0.0, cell_pos.z - ref.z)
	var dir := delta.normalized() if delta.length() > 0.05 else Vector3(1.0, 0.0, 0.0)
	cell_pos += dir * step_len


func _transition(next_state: StringName) -> void:
	if state != next_state:
		state = next_state
		state_ticks = 0


func _tick_rng(t: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	var s: int = (world_seed * 6364136223846793005 + monster_id * 1442695040888963407 + t * 2654435761) & 0x7fffffffffffffff
	r.seed = s
	return r


func _tick_summary() -> Dictionary:
	return {
		"tick": tick_index,
		"species_id": species_id,
		"state": String(state),
		"hp": snappedf(hp, 0.01),
		"target_slot": target_slot,
		"exploit_uses": exploit_uses,
		"town_fire_triggered": town_fire_triggered,
		"cell_pos": cell_pos,
	}


# ------------------------------------------------------------------ Serialization & Deterministic Hash

func to_dict() -> Dictionary:
	var actors_ser := {}
	var sorted_slots := actors_by_slot.keys()
	sorted_slots.sort()
	for s_var in sorted_slots:
		var slot := int(s_var)
		var a: Dictionary = actors_by_slot[slot]
		var p: Vector3 = a.pos
		actors_ser[str(slot)] = {
			"slot": slot,
			"pos": [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)],
			"hp": snappedf(float(a.hp), 0.001),
			"max_hp": snappedf(float(a.max_hp), 0.001),
			"alive": bool(a.alive),
			"holding_torch": bool(a.holding_torch),
			"active": bool(a.active),
		}
	var aggro_ser := {}
	var deb_ser := {}
	var dealt_ser := {}
	var taken_ser := {}
	for s_var in sorted_slots:
		var k := str(int(s_var))
		aggro_ser[k] = snappedf(float(aggro_by_slot.get(int(s_var), 0.0)), 0.001)
		deb_ser[k] = (debuffs_by_slot.get(int(s_var), {}) as Dictionary).duplicate(true)
		dealt_ser[k] = snappedf(float(damage_dealt_by_slot.get(int(s_var), 0.0)), 0.001)
		taken_ser[k] = snappedf(float(damage_taken_from_slot.get(int(s_var), 0.0)), 0.001)
	return {
		"world_seed": world_seed,
		"monster_id": monster_id,
		"species_id": species_id,
		"cell_pos": [snappedf(cell_pos.x, 0.001), snappedf(cell_pos.y, 0.001), snappedf(cell_pos.z, 0.001)],
		"hp": snappedf(hp, 0.001),
		"max_hp": snappedf(max_hp, 0.001),
		"morale": snappedf(morale, 0.001),
		"state": String(state),
		"state_ticks": state_ticks,
		"tick_index": tick_index,
		"target_slot": target_slot,
		"telegraph_ticks_left": telegraph_ticks_left,
		"exploit_cooldown": exploit_cooldown,
		"exploit_uses": exploit_uses,
		"blame_slot": blame_slot,
		"provoked_by_slot": provoked_by_slot,
		"town_fire_triggered": town_fire_triggered,
		"actors_by_slot": actors_ser,
		"aggro_by_slot": aggro_ser,
		"debuffs_by_slot": deb_ser,
		"damage_dealt_by_slot": dealt_ser,
		"damage_taken_from_slot": taken_ser,
	}


static func from_dict(d: Dictionary, monster_data: MonsterData) -> MonsterAI:
	var resolved := monster_data.resolve_species(String(d.get("species_id", "")))
	var ai := MonsterAI.new(int(d.get("world_seed", 1)), int(d.get("monster_id", 1)), resolved)
	var cp: Array = d.get("cell_pos", [24.0, 2.0, 24.0])
	ai.cell_pos = Vector3(float(cp[0]), float(cp[1]), float(cp[2]))
	ai.hp = float(d.get("hp", ai.max_hp))
	ai.max_hp = float(d.get("max_hp", ai.max_hp))
	ai.morale = float(d.get("morale", 50.0))
	ai.state = StringName(String(d.get("state", "idle")))
	ai.state_ticks = int(d.get("state_ticks", 0))
	ai.tick_index = int(d.get("tick_index", 0))
	ai.target_slot = int(d.get("target_slot", -1))
	ai.telegraph_ticks_left = int(d.get("telegraph_ticks_left", 0))
	ai.exploit_cooldown = int(d.get("exploit_cooldown", 0))
	ai.exploit_uses = int(d.get("exploit_uses", 0))
	ai.blame_slot = int(d.get("blame_slot", 10))
	ai.provoked_by_slot = int(d.get("provoked_by_slot", -1))
	ai.town_fire_triggered = bool(d.get("town_fire_triggered", false))

	var actors_in: Dictionary = d.get("actors_by_slot", {})
	for k: String in actors_in:
		var slot := int(k)
		var a: Dictionary = actors_in[k]
		var pa: Array = a.get("pos", [0, 0, 0])
		ai.actors_by_slot[slot] = {
			"slot": slot,
			"pos": Vector3(float(pa[0]), float(pa[1]), float(pa[2])),
			"hp": float(a.get("hp", 100.0)),
			"max_hp": float(a.get("max_hp", 100.0)),
			"alive": bool(a.get("alive", true)),
			"holding_torch": bool(a.get("holding_torch", false)),
			"active": bool(a.get("active", true)),
		}
	for k: String in d.get("aggro_by_slot", {}):
		ai.aggro_by_slot[int(k)] = float((d.aggro_by_slot as Dictionary)[k])
	for k: String in d.get("debuffs_by_slot", {}):
		var raw_deb: Dictionary = (d.debuffs_by_slot as Dictionary)[k]
		var clean_deb := {}
		for dk: String in raw_deb:
			clean_deb[dk] = int(raw_deb[dk])
		ai.debuffs_by_slot[int(k)] = clean_deb
	for k: String in d.get("damage_dealt_by_slot", {}):
		ai.damage_dealt_by_slot[int(k)] = float((d.damage_dealt_by_slot as Dictionary)[k])
	for k: String in d.get("damage_taken_from_slot", {}):
		ai.damage_taken_from_slot[int(k)] = float((d.damage_taken_from_slot as Dictionary)[k])
	return ai


func state_hash() -> int:
	var canonical := JSON.stringify(to_dict(), "", true)
	var h: int = -3750763034362895579
	for b: int in canonical.to_utf8_buffer():
		h = (h ^ b) * 1099511628211
	return h
