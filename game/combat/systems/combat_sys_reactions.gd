class_name CombatSysReactions
extends RefCounted
## How an enemy answers what the player keeps doing to it (data/combat/combat_systems.json ai_reactions):
## turtling behind a guard draws a guard-breaker, rolling early draws a delayed strike, a parry makes it wary,
## and a winded player gets pressed. Memory is per attacker per player_slot ("in a row": a landed blow clears the
## block and dodge counts), forgotten after memory_f ticks. Chances are drawn from RealmRng STREAM_MON_RESPONSE,
## keyed by the attacker, the tick and the rule's index: the same fight gives the same answers.
##
## Used by CombatSys (headless and the live valley), by MonsterAI (the barrow's occupants) and by
## ValleyCombatEncounters (the valley's bandits and wolves). The decision is a plain dictionary:
##   {rule: "" | rule id, do: "" | "guard_break" | "back_off" | "delay" | "press", attack_id, delay_f, back_off_f,
##    guard_break: bool}

const STREAM := RealmRng.STREAM_MON_RESPONSE

var world_seed := 1
var memory: Dictionary = {}      # "attacker|slot" -> {blocks, dodges, parries, last_tick, cd: {rule_id: until_tick}}


func _init(p_world_seed := 1) -> void:
	world_seed = p_world_seed


static func key_of(attacker_id: String, slot: int) -> String:
	return "%s|%d" % [attacker_id, slot]


## A stable 63-bit entity key for an attacker id (RealmRng needs an int).
static func entity_key(attacker_id: String) -> int:
	return RealmRng.hash_string(attacker_id) & 0x7FFFFFFFFFFFFFFF


func counts(attacker_id: String, slot: int, tick: int) -> Dictionary:
	var m: Dictionary = memory.get(key_of(attacker_id, slot), {})
	if m.is_empty() or tick - int(m.get("last_tick", -100000)) > CombatSysData.reaction_memory():
		return {"blocks": 0, "dodges": 0, "parries": 0}
	return {"blocks": int(m.get("blocks", 0)), "dodges": int(m.get("dodges", 0)), "parries": int(m.get("parries", 0))}


## Records how the player in `slot` answered a blow from `attacker_id`: result is one of hit, blocked,
## guard_broken, parry (or parried), dodged, missed.
func note(attacker_id: String, slot: int, result: String, tick: int) -> void:
	var k := key_of(attacker_id, slot)
	var m: Dictionary = memory.get(k, {})
	if m.is_empty() or tick - int(m.get("last_tick", -100000)) > CombatSysData.reaction_memory():
		var cd: Dictionary = m.get("cd", {}) if not m.is_empty() else {}
		m = {"blocks": 0, "dodges": 0, "parries": 0, "last_tick": tick, "cd": cd}
	match result:
		"blocked", "guard_broken", "guard_break":
			m["blocks"] = int(m["blocks"]) + 1
			m["dodges"] = 0
		"dodged":
			m["dodges"] = int(m["dodges"]) + 1
			m["blocks"] = 0
		"parry", "parried":
			m["parries"] = int(m["parries"]) + 1
		"hit", "downed", "killed":
			m["blocks"] = 0
			m["dodges"] = 0
		_:
			return
	m["last_tick"] = tick
	memory[k] = m


## The reaction for the next attack of `attacker_id` (an enemy of `kind`) on `slot` at `tick`. `attack_id` is the
## attack it would make; `ctx` may carry target_stamina_frac (0..1). A rule that fires starts its cooldown and,
## for guard_break / back_off, clears the count that triggered it.
func decide(attacker_id: String, kind: String, slot: int, attack_id: String, tick: int, ctx := {}) -> Dictionary:
	var c := counts(attacker_id, slot, tick)
	var k := key_of(attacker_id, slot)
	var m: Dictionary = memory.get(k, {})
	var cd: Dictionary = m.get("cd", {}) as Dictionary
	var out := decide_from(kind, c, attack_id, ctx, world_seed, entity_key(attacker_id), tick, cd)
	if String(out["rule"]) != "":
		if m.is_empty():
			m = {"blocks": 0, "dodges": 0, "parries": 0, "last_tick": tick, "cd": cd}
		cd[String(out["rule"])] = tick + int(out.get("cooldown_f", 0))
		m["cd"] = cd
		match String(out["do"]):
			"guard_break":
				m["blocks"] = 0
			"back_off":
				m["parries"] = 0
			"delay":
				m["dodges"] = 0
		memory[k] = m
	return out


## The pure rule walk (no memory): `c` = {blocks, dodges, parries}; `cooldowns` = {rule_id: until_tick}.
static func decide_from(kind: String, c: Dictionary, attack_id: String, ctx: Dictionary, p_seed: int, entity: int, tick: int, cooldowns := {}) -> Dictionary:
	var out := {"rule": "", "do": "", "attack_id": attack_id, "delay_f": 0, "back_off_f": 0, "guard_break": false, "cooldown_f": 0}
	var rules := CombatSysData.reaction_rules()
	for i in rules.size():
		var r: Dictionary = rules[i]
		var rid := String(r.get("id", ""))
		if tick < int(cooldowns.get(rid, -1)):
			continue
		var met := false
		match String(r.get("when", "")):
			"blocks":
				met = int(c.get("blocks", 0)) >= int(r.get("at_least", 2))
			"dodges":
				met = int(c.get("dodges", 0)) >= int(r.get("at_least", 2))
			"parries":
				met = int(c.get("parries", 0)) >= int(r.get("at_least", 1))
			"stamina_below":
				met = ctx.has("target_stamina_frac") and float(ctx["target_stamina_frac"]) < float(r.get("frac", 0.25))
		if not met:
			continue
		var act := String(r.get("do", ""))
		if act == "guard_break":
			var gb := CombatSysData.guard_break_attack(kind)
			if gb == "" and CombatSysData.has_enemy(kind) and (CombatSysData.section("ai_reactions").get("enemies", {}) as Dictionary).has(kind):
				continue                       # this enemy never breaks a guard (Ser Aldric)
			if gb != "":
				out["attack_id"] = gb
			out["guard_break"] = true
		if not RealmRng.draw_chance(p_seed, entity, STREAM, tick, i, float(r.get("chance", 1.0))):
			out["attack_id"] = attack_id
			out["guard_break"] = false
			continue
		out["rule"] = rid
		out["do"] = act
		out["cooldown_f"] = int(r.get("cooldown_f", 0))
		if act == "delay":
			out["delay_f"] = int(r.get("delay_f", 0))
		elif act == "back_off":
			out["back_off_f"] = int(r.get("back_off_f", 0))
		return out
	return out


func clear_slot(slot: int) -> void:
	for k_v: Variant in memory.keys():
		if String(k_v).ends_with("|%d" % slot):
			memory.erase(k_v)
