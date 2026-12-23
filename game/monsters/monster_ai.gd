class_name MonsterAI
extends RefCounted
## Deterministic per-tick combat & MatterSim-exploitation AI state machine for M5 Bestiary v1.
##
## States: idle, stalk, telegraph, attack, flank, exploit_matter, flee, enrage.
## Strictly MULTIPLAYER_READY.md & SaveGame (`BUBL`/`MNST`) compliant:
##   - ZERO player singletons; all actor targets, aggro, debuffs, and damage ledgers keyed by `player_slot: int`.
##   - Counter-based canonical RealmRng (STREAM_MON_BESTIARY) — ZERO randf()/randi()/RandomNumberGenerator.
##   - Lossless $i64-safe `to_save_dict()` / `from_save_dict(d)` with `schema_version = 1` for SaveGame `BUBL/MNST`.

const SCHEMA_VERSION := 1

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
var monster_data_ref: MonsterData = null
## Cloud WE: the share of its sight the weather leaves it (WildBestiary, out of doors only; 1.0 under the ground).
var sight_k: float = 1.0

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

# Lane b-combat-sys: answers to the player's block, dodge and parry (data/combat/combat_systems.json ai_reactions).
# Combat memory only: it is not saved (a fight does not survive Continue) and not part of state_hash().
var reactions: CombatSysReactions = null
var ticks_per_step := 6                      # 60 Hz combat ticks per AI step (the barrow steps the AI at 10 Hz)
var pending_reaction: Dictionary = {}        # the answer loaded into the current telegraph ({} = none)
var cornered_steps := 0                      # AI steps it fights on at the last of its health: it had nowhere to flee
var back_off_steps := 0                      # AI steps left keeping its distance after a parry


func _init(p_world_seed: int = 1, p_monster_id: int = 1, p_resolved_species: Dictionary = {}, p_monster_data: MonsterData = null) -> void:
	world_seed = p_world_seed
	monster_id = p_monster_id
	monster_data_ref = p_monster_data
	if not p_resolved_species.is_empty():
		setup_from_species(p_resolved_species)


func bind_monster_data(p_monster_data: MonsterData) -> void:
	monster_data_ref = p_monster_data
	if species_data.is_empty() and species_id != "" and monster_data_ref != null and monster_data_ref.loaded:
		var r := monster_data_ref.resolve_species(species_id)
		if bool(r.get("ok", false)):
			species_data = r.duplicate(true)


func setup_from_species(resolved: Dictionary) -> bool:
	if resolved.is_empty() or not bool(resolved.get("ok", true)):
		species_data = {}
		species_id = ""
		return false
	var sid := String(resolved.get("id", ""))
	if sid == "":
		species_data = {}
		species_id = ""
		return false
	species_data = resolved.duplicate(true)
	species_id = sid
	var stats: Dictionary = resolved.get("stats", {})
	var raw_hp := float(stats.get("health", 80.0))
	max_hp = maxf(1.0, raw_hp) if is_finite(raw_hp) else 80.0
	hp = max_hp
	var raw_morale := float(stats.get("morale", 50.0))
	morale = clampf(raw_morale, 0.0, 100.0) if is_finite(raw_morale) else 50.0
	blame_slot = 10 + posmod(monster_id, 200)
	return true


## GameSession subsystem hooks (`BUBL` chunk, `MNST` section).
func save_chunk_tag() -> String:
	return "BUBL"


func save_section_tag() -> String:
	return "MNST"


## Registers or updates an actor slot (player_slot >= 0). Strictly isolated per slot.
func set_actor_slot(player_slot: int, pos: Vector3, actor_hp: float = 100.0, holding_torch: bool = false, active: bool = true) -> bool:
	if player_slot < 0 or not pos.is_finite() or not is_finite(actor_hp):
		return false
	var safe_hp := maxf(0.0, actor_hp)
	actors_by_slot[player_slot] = {
		"slot": player_slot,
		"pos": pos,
		"hp": safe_hp,
		"max_hp": safe_hp,
		"alive": safe_hp > 0.0,
		"holding_torch": holding_torch,
		"active": active,
	}
	_ensure_slot_tables(player_slot)
	return true


func _ensure_slot_tables(player_slot: int) -> void:
	if not aggro_by_slot.has(player_slot):
		aggro_by_slot[player_slot] = 0.0
	if not debuffs_by_slot.has(player_slot) or typeof(debuffs_by_slot[player_slot]) != TYPE_DICTIONARY:
		debuffs_by_slot[player_slot] = {"snared": 0, "burning": 0, "venom": 0, "fear": 0, "chilled": 0}
	else:
		var deb: Dictionary = debuffs_by_slot[player_slot]
		for dk: String in ["snared", "burning", "venom", "fear", "chilled"]:
			deb[dk] = maxi(0, int(deb.get(dk, 0)))
	if not damage_dealt_by_slot.has(player_slot):
		damage_dealt_by_slot[player_slot] = 0.0
	if not damage_taken_from_slot.has(player_slot):
		damage_taken_from_slot[player_slot] = 0.0


func get_slot_state(player_slot: int) -> Dictionary:
	if player_slot < 0:
		return {"actor": {}, "aggro": 0.0, "debuffs": {}, "damage_dealt": 0.0, "damage_taken_from": 0.0}
	return {
		"actor": (actors_by_slot.get(player_slot, {}) as Dictionary).duplicate(true),
		"aggro": float(aggro_by_slot.get(player_slot, 0.0)),
		"debuffs": (debuffs_by_slot.get(player_slot, {}) as Dictionary).duplicate(true),
		"damage_dealt": float(damage_dealt_by_slot.get(player_slot, 0.0)),
		"damage_taken_from": float(damage_taken_from_slot.get(player_slot, 0.0)),
	}


func apply_damage_from_slot(player_slot: int, base_damage: float, damage_type: String) -> float:
	if player_slot < 0 or not actors_by_slot.has(player_slot) or hp <= 0.0:
		return 0.0
	if not is_finite(base_damage) or base_damage <= 0.0:
		return 0.0
	var actor: Dictionary = actors_by_slot[player_slot]
	if not bool(actor.get("active", true)) or not bool(actor.get("alive", true)):
		return 0.0
	_ensure_slot_tables(player_slot)
	var mult := maxf(0.0, damage_multiplier(damage_type))
	var final_dmg := base_damage * mult
	if not is_finite(final_dmg):
		return 0.0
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
	if not cell_pos.is_finite():
		cell_pos = Vector3(24.0, 2.0, 24.0)
	tick_index += 1
	state_ticks += 1
	if exploit_cooldown > 0:
		exploit_cooldown -= 1

	var sim_mods := _eval_sim_response_mods(active_sim_responses)
	var torch_repel_disabled := bool(sim_mods.get("torch_repel_disabled", false))
	var flee_thresh_mult := float(sim_mods.get("flee_threshold_mult", 1.0))

	var sorted_slots := actors_by_slot.keys()
	sorted_slots.sort()
	for s_var in sorted_slots:
		var slot := int(s_var)
		if slot < 0:
			continue
		var actor: Dictionary = actors_by_slot[slot]
		if not bool(actor.get("active", true)) or not bool(actor.get("alive", true)):
			continue
		_ensure_slot_tables(slot)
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

	var env := {"hottest": 20.0, "fire_frac": 0.0, "sanctity": 0.0, "fuel_cells": 0, "counts": {}}
	if reactor != null:
		env = reactor.sense_environment(cell_pos, 8.0)
	last_env = env

	target_slot = _pick_target_slot()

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

	var low_hp_flee := hp < max_hp * (0.20 * flee_thresh_mult) and morale < 60.0 and state != &"enrage" and cornered_steps <= 0
	cornered_steps = maxi(0, cornered_steps - 1)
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

	if reactor != null and exploit_cooldown == 0 and _try_exploit_matter(reactor, t_pos, env):
		return _tick_summary()

	if species_id == "hearth_drake" and reactor != null and exploit_uses > 0 and not town_fire_triggered:
		var t_env := reactor.sense_environment(t_pos, 8.0)
		var burning_n := int(t_env.get("burning_solids", 0))
		var fire_n := int((t_env.counts as Dictionary).get("fire", 0))
		var ash_n := int((t_env.counts as Dictionary).get("ash", 0))
		var char_n := int((t_env.counts as Dictionary).get("char", 0))
		if burning_n > 0 or fire_n > 0 or ash_n > 0 or char_n > 0:
			if burning_n > 0 or ash_n > 0 or char_n > 0 or int((t_env.counts as Dictionary).get("smoke", 0)) > 0:
				town_fire_triggered = true
				events_log.append({
					"tick": tick_index,
					"kind": "town_fire_sparks",
					"culprit_species": species_id,
					"provoked_by_slot": provoked_by_slot,
					"blame_slot": blame_slot,
				})
				if reactor.chronicle != null:
					reactor.emit_fire_deed(species_id, provoked_by_slot, blame_slot, 1.5, monster_id)

	var reach_cells := _primary_reach_cells()
	if back_off_steps > 0 and state != &"telegraph":
		back_off_steps -= 1
		_transition(&"stalk")
		_step_away_from_target(1.2)
		return _tick_summary()
	if state == &"telegraph":
		telegraph_ticks_left -= 1
		if telegraph_ticks_left <= 0:
			_transition(&"attack")
			_execute_attack(target_slot)
		return _tick_summary()

	if dist_cells <= reach_cells:
		pending_reaction = _react(target_slot)
		if String(pending_reaction.get("do", "")) == "back_off":
			back_off_steps = maxi(1, ceili(float(pending_reaction.get("back_off_f", 0)) / float(maxi(ticks_per_step, 1))))
			pending_reaction = {}
			_transition(&"stalk")
			_step_away_from_target(1.2)
			return _tick_summary()
		_transition(&"telegraph")
		telegraph_ticks_left = 1
		return _tick_summary()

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

		if k == "ignites_when_angered" or (k == "emits" and String(h.get("substance", "")) == "heat"):
			if provoked_by_slot >= 0 or float(aggro_by_slot.get(target_slot, 0.0)) > 0.0:
				reactor.drake_fire_breath(target_pos, 6.5, 820.0, blame_slot)
				_transition(&"exploit_matter")
				exploit_uses += 1
				exploit_cooldown = 4
				events_log.append({"tick": tick_index, "kind": "exploit_matter_fire_breath", "slot": target_slot, "blame_slot": blame_slot})
				return true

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
			if target_slot >= 0 and actors_by_slot.has(target_slot):
				var ta: Dictionary = actors_by_slot[target_slot]
				if bool(ta.get("holding_torch", false)) and cell_pos.distance_to(ta.pos as Vector3) <= 10.0:
					return "heat"
		elif field == "sanctity":
			var thr := float(rb.get("above", 0.3))
			if float(env.get("sanctity", 0.0)) >= thr:
				return "sanctity"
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
	var sight_m := float((species_data.get("stats", {}) as Dictionary).get("sight_m", 30.0))
	var sight_cells := (sight_m if sight_k >= 1.0 else WeatherActs.loses_at(sight_m, sight_k, "beast_loses")) * 16.0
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


func _execute_attack(slot: int) -> void:
	if not actors_by_slot.has(slot):
		return
	var a: Dictionary = actors_by_slot[slot]
	if not bool(a.get("alive", true)):
		return
	var base := float((species_data.get("stats", {}) as Dictionary).get("damage", 12.0))
	var jitter := 0.95 + RealmRng.draw_f01(world_seed, monster_id, RealmRng.STREAM_MON_BESTIARY, tick_index, slot) * 0.10
	var dmg := base * jitter
	var deb: Dictionary = debuffs_by_slot[slot]
	if int(deb.get("snared", 0)) > 0:
		dmg *= 1.35
	if state == &"enrage":
		dmg *= 1.25
	a["hp"] = maxf(0.0, float(a["hp"]) - dmg)
	a["alive"] = float(a["hp"]) > 0.0
	damage_dealt_by_slot[slot] = float(damage_dealt_by_slot[slot]) + dmg

	for atk: Dictionary in species_data.get("attacks", []):
		var app := String(atk.get("applies", ""))
		if app == "venom":
			deb["venom"] = maxi(int(deb["venom"]), 3)
		elif app == "fear":
			deb["fear"] = maxi(int(deb["fear"]), 3)
	if species_id == "restless_ghost":
		deb["chilled"] = maxi(int(deb["chilled"]), 3)

	var hit_ev := {"tick": tick_index, "kind": "attack_hit", "slot": slot, "dmg": snappedf(dmg, 0.01)}
	if bool(pending_reaction.get("guard_break", false)):
		hit_ev["guard_break"] = true
		hit_ev["attack_id"] = String(pending_reaction.get("attack_id", ""))
	pending_reaction = {}
	events_log.append(hit_ev)


## Lane b-combat-sys: how the player in `slot` answered this monster's blow (hit, blocked, guard_broken, parried,
## dodged). The next telegraph may answer it (CombatSysReactions).
func note_player_defence(slot: int, result: String) -> void:
	if reactions == null:
		reactions = CombatSysReactions.new(world_seed)
	reactions.note(_reaction_id(), slot, result, tick_index * ticks_per_step)


func _reaction_id() -> String:
	return "mon_%d" % monster_id


## The answer for the telegraph about to start on `slot` ({} when the player has given it nothing to answer).
func _react(slot: int) -> Dictionary:
	if reactions == null or slot < 0:
		return {}
	var attacks: Array = species_data.get("attacks", [])
	var first := String((attacks[0] as Dictionary).get("id", "")) if not attacks.is_empty() else ""
	var ctx := {}
	if actors_by_slot.has(slot):
		var a: Dictionary = actors_by_slot[slot]
		ctx["target_stamina_frac"] = clampf(float(a.get("stamina_frac", 1.0)), 0.0, 1.0)
	var rx := reactions.decide(_reaction_id(), species_id, slot, first, tick_index * ticks_per_step, ctx)
	if String(rx.get("rule", "")) == "":
		return {}
	events_log.append({"tick": tick_index, "kind": "ai_reaction", "slot": slot, "rule": String(rx["rule"]), "do": String(rx["do"]),
		"attack_id": String(rx["attack_id"]), "delay_f": int(rx["delay_f"]), "back_off_f": int(rx["back_off_f"])})
	return rx


func _step_toward_target(t_pos: Vector3, step_len: float, flank_rad: float) -> void:
	if not t_pos.is_finite() or not cell_pos.is_finite() or not is_finite(step_len) or step_len <= 0.0:
		return
	var delta := Vector3(t_pos.x - cell_pos.x, 0.0, t_pos.z - cell_pos.z)
	if delta.length() < 0.01:
		return
	var dir := delta.normalized().rotated(Vector3.UP, flank_rad)
	cell_pos += dir * minf(step_len, delta.length())


func _step_away_from_target(step_len: float) -> void:
	if not cell_pos.is_finite() or not is_finite(step_len) or step_len <= 0.0:
		return
	var ref := Vector3(24.0, cell_pos.y, 24.0)
	if target_slot >= 0 and actors_by_slot.has(target_slot):
		var cand: Vector3 = (actors_by_slot[target_slot] as Dictionary).get("pos", ref)
		if cand.is_finite():
			ref = cand
	var delta := Vector3(cell_pos.x - ref.x, 0.0, cell_pos.z - ref.z)
	var dir := delta.normalized() if delta.length() > 0.05 else Vector3(1.0, 0.0, 0.0)
	cell_pos += dir * step_len


func _transition(next_state: StringName) -> void:
	if state != next_state:
		state = next_state
		state_ticks = 0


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


# ------------------------------------------------------------------ Serialization (`BUBL/MNST`) & Deterministic Hash

## Lossless $i64-safe save dictionary (includes `schema_version = 1` per docs/SAVES.md §4).
func to_save_dict() -> Dictionary:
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
		"schema_version": SCHEMA_VERSION,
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


func to_dict() -> Dictionary:
	return to_save_dict()


static func _safe_vec3(raw_val: Variant, fallback: Vector3) -> Vector3:
	if typeof(raw_val) == TYPE_ARRAY:
		var arr: Array = raw_val
		if arr.size() >= 3:
			var v := Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
			if v.is_finite():
				return v
	return fallback


static func _safe_float(raw_val: Variant, fallback: float) -> float:
	if (typeof(raw_val) == TYPE_INT or typeof(raw_val) == TYPE_FLOAT) and not (raw_val is bool):
		var f := float(raw_val)
		if is_finite(f):
			return f
	return fallback


static func _safe_int(raw_val: Variant, fallback: int) -> int:
	if typeof(raw_val) == TYPE_INT and not (raw_val is bool):
		return int(raw_val)
	if typeof(raw_val) == TYPE_FLOAT:
		var f := float(raw_val)
		if is_finite(f):
			return int(f)
	elif typeof(raw_val) == TYPE_STRING and (raw_val as String).is_valid_int():
		return int(raw_val)
	return fallback


## In-place restore from a SaveGame `BUBL/MNST` or `to_save_dict()` dictionary.
func from_save_dict(d: Dictionary) -> void:
	world_seed = _safe_int(d.get("world_seed", 1), 1)
	monster_id = _safe_int(d.get("monster_id", 1), 1)
	var sid := String(d.get("species_id", ""))
	species_id = sid
	species_data = {}
	if monster_data_ref != null and monster_data_ref.loaded and sid != "":
		var r := monster_data_ref.resolve_species(sid)
		if bool(r.get("ok", false)):
			setup_from_species(r)
	cell_pos = _safe_vec3(d.get("cell_pos", null), Vector3(24.0, 2.0, 24.0))
	max_hp = maxf(1.0, _safe_float(d.get("max_hp", max_hp), max_hp))
	hp = clampf(_safe_float(d.get("hp", max_hp), max_hp), 0.0, max_hp)
	morale = clampf(_safe_float(d.get("morale", 50.0), 50.0), 0.0, 100.0)
	var st_sn := StringName(String(d.get("state", "idle")))
	state = st_sn if st_sn in STATES else &"idle"
	state_ticks = maxi(0, _safe_int(d.get("state_ticks", 0), 0))
	tick_index = maxi(0, _safe_int(d.get("tick_index", 0), 0))
	target_slot = maxi(-1, _safe_int(d.get("target_slot", -1), -1))
	telegraph_ticks_left = maxi(0, _safe_int(d.get("telegraph_ticks_left", 0), 0))
	exploit_cooldown = maxi(0, _safe_int(d.get("exploit_cooldown", 0), 0))
	exploit_uses = maxi(0, _safe_int(d.get("exploit_uses", 0), 0))
	blame_slot = clampi(_safe_int(d.get("blame_slot", 10), 10), 0, 255)
	provoked_by_slot = maxi(-1, _safe_int(d.get("provoked_by_slot", -1), -1))
	town_fire_triggered = bool(d.get("town_fire_triggered", false))

	actors_by_slot.clear()
	aggro_by_slot.clear()
	debuffs_by_slot.clear()
	damage_dealt_by_slot.clear()
	damage_taken_from_slot.clear()

	var actors_raw: Variant = d.get("actors_by_slot", {})
	if typeof(actors_raw) == TYPE_DICTIONARY:
		var actors_in: Dictionary = actors_raw
		for k_var in actors_in:
			var ks := String(k_var)
			if not ks.is_valid_int():
				continue
			var slot := int(ks)
			if slot < 0 or typeof(actors_in[k_var]) != TYPE_DICTIONARY:
				continue
			var a: Dictionary = actors_in[k_var]
			var a_max_hp := maxf(0.0, _safe_float(a.get("max_hp", 100.0), 100.0))
			var a_hp := clampf(_safe_float(a.get("hp", a_max_hp), a_max_hp), 0.0, maxf(a_max_hp, 0.0))
			actors_by_slot[slot] = {
				"slot": slot,
				"pos": _safe_vec3(a.get("pos", null), Vector3.ZERO),
				"hp": a_hp,
				"max_hp": a_max_hp,
				"alive": bool(a.get("alive", a_hp > 0.0)) and a_hp > 0.0,
				"holding_torch": bool(a.get("holding_torch", false)),
				"active": bool(a.get("active", true)),
			}
			_ensure_slot_tables(slot)

	var aggro_raw: Variant = d.get("aggro_by_slot", {})
	if typeof(aggro_raw) == TYPE_DICTIONARY:
		for k_var in (aggro_raw as Dictionary):
			var ks := String(k_var)
			if ks.is_valid_int() and int(ks) >= 0:
				aggro_by_slot[int(ks)] = maxf(0.0, _safe_float((aggro_raw as Dictionary)[k_var], 0.0))

	var deb_raw: Variant = d.get("debuffs_by_slot", {})
	if typeof(deb_raw) == TYPE_DICTIONARY:
		for k_var in (deb_raw as Dictionary):
			var ks := String(k_var)
			if not ks.is_valid_int() or int(ks) < 0 or typeof((deb_raw as Dictionary)[k_var]) != TYPE_DICTIONARY:
				continue
			var raw_deb: Dictionary = (deb_raw as Dictionary)[k_var]
			var clean_deb := {"snared": 0, "burning": 0, "venom": 0, "fear": 0, "chilled": 0}
			for dk_var in raw_deb:
				var dk := String(dk_var)
				clean_deb[dk] = maxi(0, _safe_int(raw_deb[dk_var], 0))
			debuffs_by_slot[int(ks)] = clean_deb

	var dealt_raw: Variant = d.get("damage_dealt_by_slot", {})
	if typeof(dealt_raw) == TYPE_DICTIONARY:
		for k_var in (dealt_raw as Dictionary):
			var ks := String(k_var)
			if ks.is_valid_int() and int(ks) >= 0:
				damage_dealt_by_slot[int(ks)] = maxf(0.0, _safe_float((dealt_raw as Dictionary)[k_var], 0.0))

	var taken_raw: Variant = d.get("damage_taken_from_slot", {})
	if typeof(taken_raw) == TYPE_DICTIONARY:
		for k_var in (taken_raw as Dictionary):
			var ks := String(k_var)
			if ks.is_valid_int() and int(ks) >= 0:
				damage_taken_from_slot[int(ks)] = maxf(0.0, _safe_float((taken_raw as Dictionary)[k_var], 0.0))

	for slot_key in actors_by_slot:
		_ensure_slot_tables(int(slot_key))
	if target_slot >= 0 and not actors_by_slot.has(target_slot):
		target_slot = -1


## GameSession-compatible instance `from_dict(d)` for single-monster BUBL/MNST persistence.
func from_dict(d: Dictionary) -> Dictionary:
	from_save_dict(d)
	return {"ok": true, "error": ""}


## Convenience static factory restoring a MonsterAI from a save dictionary + MonsterData.
static func from_save(d: Dictionary, monster_data: MonsterData = null) -> MonsterAI:
	var ai := MonsterAI.new(1, 1, {}, monster_data)
	ai.from_save_dict(d)
	return ai


func state_hash() -> int:
	var sha := RealmRng.hash_variant(to_save_dict())
	if sha.length() >= 16:
		var parsed := RealmRng.from_hex64(sha.substr(0, 16), true)
		if bool(parsed["ok"]):
			return int(parsed["value"])
	return RealmRng.hash_string(JSON.stringify(to_save_dict(), "", true))


## Multi-monster active Bubble store persisting into SaveGame `BUBL` chunk (`MNST` section).
class BubbleStore extends RefCounted:
	var monster_data: MonsterData = null
	var monsters_by_id: Dictionary = {} # int monster_id -> MonsterAI

	func _init(p_monster_data: MonsterData = null) -> void:
		monster_data = p_monster_data

	func save_chunk_tag() -> String:
		return "BUBL"

	func save_section_tag() -> String:
		return "MNST"

	func add_monster(ai: MonsterAI) -> void:
		if ai != null:
			if ai.monster_data_ref == null and monster_data != null:
				ai.monster_data_ref = monster_data
			monsters_by_id[ai.monster_id] = ai

	func get_monster(mid_val: int) -> MonsterAI:
		return monsters_by_id.get(mid_val, null)

	func to_save_dict() -> Dictionary:
		var out_list: Array = []
		var ids := monsters_by_id.keys()
		ids.sort()
		for id_v in ids:
			out_list.append((monsters_by_id[int(id_v)] as MonsterAI).to_save_dict())
		return {
			"schema_version": MonsterAI.SCHEMA_VERSION,
			"monsters": out_list,
		}

	func from_save_dict(d: Dictionary) -> void:
		monsters_by_id.clear()
		var arr_v: Variant = d.get("monsters", [])
		if arr_v is Array:
			for m_v in (arr_v as Array):
				if m_v is Dictionary:
					var ai := MonsterAI.from_save(m_v as Dictionary, monster_data)
					monsters_by_id[ai.monster_id] = ai

	func to_dict() -> Dictionary:
		return to_save_dict()

	func from_dict(d: Dictionary) -> Dictionary:
		from_save_dict(d)
		return {"ok": true, "error": ""}

	func state_hash() -> int:
		var sha := RealmRng.hash_variant(to_save_dict())
		if sha.length() >= 16:
			var parsed := RealmRng.from_hex64(sha.substr(0, 16), true)
			if bool(parsed["ok"]):
				return int(parsed["value"])
		return RealmRng.hash_string(JSON.stringify(to_save_dict(), "", true))
