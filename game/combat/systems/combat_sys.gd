class_name CombatSys
extends RefCounted
## The combat systems logic under the feel and animation lanes (production plan P3, lane b-combat-sys): parry
## windows, poise and stagger, stamina costs and attack rhythm, combo chains, enemy telegraphs and the AI's answers
## to the player's block and dodge. Data: data/combat/combat_systems.json (CombatSysData) plus the per-weapon rows
## of data/combat/profiles.json. Docs: docs/slice/b-combat-sys/README.md.
##
## Deterministic and tick-based: step() advances one tick (1/60 s); nothing reads the wall clock and every chance
## is a RealmRng draw. Fighters are keyed by id; a player fighter is "p<slot>" and is always addressed by its
## player_slot (no player singleton). No nodes: the feel, VFX, audio and animation lanes attach to the signals.
##
## Hooks (every info is a Dictionary carrying at least {tick}; see the README for the full field lists):
##   parry_success      a blow met a fresh guard: {defender_id, slot, attacker_id, attack_id, perfect, window_tick, riposte_until}
##   guard_hit          a blow met a guard: {defender_id, slot, attacker_id, result: blocked|guard_broken, stamina_cost}
##   dodge_success      a blow passed through dodge i-frames: {defender_id, slot, attacker_id, iframe_tick}
##   strike_landed      a blow hit flesh: {defender_id, slot, attacker_id, attack_id, poise_damage, poise_result}
##   stagger_started    {fighter_id, slot, cause: hit|poise_break|knockdown|parried|guard_break, ticks, until}
##   stagger_ended      {fighter_id, slot, cause}
##   poise_broken       {fighter_id, slot, damage, knockdown}
##   telegraph_started  {attacker_id, kind, attack_id, target_slot, windup_f, active_f, recover_f, strike_tick, cue,
##                       cue_tick, parryable, blockable, guard_break, heavy, reaction}
##   telegraph_cue      the readable "now" tell, cue_lead_f before the blow: same fields
##   telegraph_struck   the active frame: same fields plus {result} when auto-resolved
##   telegraph_ended    recover over, or cancelled: {attacker_id, attack_id, cancelled}
##   combo_step         {fighter_id, slot, archetype, step_index, step_id, step_name, dir, heavy, on_beat, buffered,
##                       stamina_cost, dmg_mult, poise_mult, riposte, finisher, windup_f, active_f, recover_f}
##   combo_reset        {fighter_id, slot, reason: window_missed|heavy|staggered|weapon}
##   stamina_gated      an action refused for stamina: {fighter_id, slot, action, cost, stamina, winded}
##   winded             stamina hit 0: {fighter_id, slot, until}
##   ai_reaction        an enemy chose an answer: {attacker_id, kind, slot, rule, do, attack_id, delay_f, back_off_f}

signal parry_success(info: Dictionary)
signal guard_hit(info: Dictionary)
signal dodge_success(info: Dictionary)
signal strike_landed(info: Dictionary)
signal stagger_started(info: Dictionary)
signal stagger_ended(info: Dictionary)
signal poise_broken(info: Dictionary)
signal telegraph_started(info: Dictionary)
signal telegraph_cue(info: Dictionary)
signal telegraph_struck(info: Dictionary)
signal telegraph_ended(info: Dictionary)
signal combo_step(info: Dictionary)
signal combo_reset(info: Dictionary)
signal stamina_gated(info: Dictionary)
signal winded(info: Dictionary)
signal ai_reaction(info: Dictionary)

const LOG_CAP := 512

var tick := 0
var world_seed := 1
var fighters: Dictionary = {}       # id -> CombatSysFighter
var telegraphs: Dictionary = {}     # attacker id -> telegraph record
var reactions: CombatSysReactions
var events: Array[Dictionary] = []  # every hook fired, in order (capped at LOG_CAP; tests and the digest read it)
var back_off_until: Dictionary = {} # attacker id -> tick it may attack again


func _init(p_world_seed := 1) -> void:
	world_seed = p_world_seed
	reactions = CombatSysReactions.new(p_world_seed)


static func player_id(slot: int) -> String:
	return "p%d" % slot


# ------------------------------------------------------------------ fighters

## Registers (or re-arms) the player fighter of `slot` with a weapon archetype (profiles.json key).
func add_player(slot: int, archetype := "arming_sword", stance: StringName = &"guard", profile := "tp") -> CombatSysFighter:
	var f := CombatSysFighter.new(player_id(slot), slot, "player")
	f.max_stamina = CombatSysData.num("stamina", "max", 100.0)
	f.stamina = f.max_stamina
	f.max_poise = CombatSysData.max_poise("player")
	f.poise = f.max_poise
	f.stance = stance
	f.profile = profile
	fighters[f.id] = f
	set_weapon(slot, archetype)
	return f


## An enemy fighter of `kind` (a telegraphs key such as bandit_skirmisher or skeleton).
func add_enemy(id: String, kind: String) -> CombatSysFighter:
	var f := CombatSysFighter.new(id, -1, kind)
	f.max_poise = CombatSysData.max_poise(kind)
	f.poise = f.max_poise
	f.max_stamina = CombatSysData.num("stamina", "max", 100.0)
	f.stamina = f.max_stamina
	fighters[id] = f
	return f


func remove_fighter(id: String) -> void:
	fighters.erase(id)
	telegraphs.erase(id)
	back_off_until.erase(id)


func remove_player(slot: int) -> void:
	remove_fighter(player_id(slot))
	reactions.clear_slot(slot)


func fighter(id: String) -> CombatSysFighter:
	return fighters.get(id, null) as CombatSysFighter


func player(slot: int) -> CombatSysFighter:
	return fighter(player_id(slot))


## Swaps the weapon of `slot`: new parry, i-frames and chain numbers; the chain starts again.
func set_weapon(slot: int, archetype: String) -> void:
	var f := player(slot)
	if f == null:
		return
	var changed := f.archetype != archetype
	f.archetype = archetype
	f.iframes_f = CombatSysData.iframes(archetype, f.profile)
	f.chain_from_f = CombatSysData.chain_from(archetype, f.profile)
	if changed and f.combo_index >= 0:
		_reset_combo(f, "weapon")


func set_stance(slot: int, stance: StringName) -> void:
	var f := player(slot)
	if f != null:
		f.stance = stance


# ------------------------------------------------------------------ guard and parry

## The guard goes up (or down). Raising it opens the parry window unless it was lowered less than
## regrab_lockout_f ticks ago (mashing the guard opens nothing).
func set_guard(slot: int, up: bool) -> void:
	var f := player(slot)
	if f == null:
		return
	_set_guard(f, up)


func _set_guard(f: CombatSysFighter, up: bool) -> void:
	if up == f.guard_up:
		return
	f.guard_up = up
	if up:
		f.guard_up_tick = tick
		var lock := CombatSysData.ticks("parry", "regrab_lockout_f", 18)
		var can := not f.staggered(tick) and tick - f.guard_down_tick >= lock and parry_window_f(f) > 0
		f.parry_start = tick if can else -1
	else:
		f.guard_down_tick = tick
		f.parry_start = -1


func parry_window_f(f: CombatSysFighter) -> int:
	return CombatSysData.parry_ticks(f.archetype, f.stance, f.profile)


func parry_open_for(f: CombatSysFighter) -> bool:
	return f != null and f.guard_up and f.parry_start >= 0 and tick - f.parry_start < parry_window_f(f)


func parry_open(slot: int) -> bool:
	return parry_open_for(player(slot))


## Ticks left in the parry window of `slot` (0 when closed).
func parry_ticks_left(slot: int) -> int:
	var f := player(slot)
	if not parry_open_for(f):
		return 0
	return parry_window_f(f) - (tick - f.parry_start)


# ------------------------------------------------------------------ stamina

## True when `f` may start an action costing `cost`: not winded, and at least gate_share of the cost in hand.
func can_afford(f: CombatSysFighter, cost: float) -> bool:
	return not f.winded(tick) and f.stamina > 0.0 and f.stamina >= cost * CombatSysData.num("stamina", "gate_share", 0.5)


func _spend(f: CombatSysFighter, cost: float) -> void:
	f.stamina = maxf(0.0, f.stamina - cost)
	f.spent_tick = tick
	if f.stamina <= 0.0 and not f.winded(tick):
		f.winded_until = tick + CombatSysData.ticks("stamina", "winded_f", 72)
		_emit(&"winded", {"fighter_id": f.id, "slot": f.slot, "until": f.winded_until})


func _gate(f: CombatSysFighter, action: String, cost: float) -> bool:
	if can_afford(f, cost):
		return true
	_emit(&"stamina_gated", {"fighter_id": f.id, "slot": f.slot, "action": action, "cost": snappedf(cost, 0.01),
		"stamina": snappedf(f.stamina, 0.01), "winded": f.winded(tick)})
	return false


# ------------------------------------------------------------------ dodge

## Starts a dodge for `slot`: {ok, reason, iframes_f, cost}. Refused while staggered, attacking past the wind-up,
## on cooldown, or without the stamina.
func dodge(slot: int, mirror := false) -> Dictionary:
	var f := player(slot)
	if f == null:
		return {"ok": false, "reason": "no_fighter"}
	if mirror:
		# The live game already started the roll (ActionFSM, Vitals): record it, no gate, no cost.
		f.dodge_tick = tick
		f.dodge_ready_tick = tick + f.iframes_f
		f.phase = CombatSysFighter.Phase.IDLE
		_set_guard(f, false)
		return {"ok": true, "iframes_f": f.iframes_f, "cost": 0.0, "mirror": true}
	if f.staggered(tick):
		return {"ok": false, "reason": "staggered"}
	if f.phase == CombatSysFighter.Phase.ACTIVE:
		return {"ok": false, "reason": "committed"}
	if tick < f.dodge_ready_tick:
		return {"ok": false, "reason": "cooldown"}
	var cost := CombatSysData.dodge_cost(f.profile)
	if not _gate(f, "dodge", cost):
		return {"ok": false, "reason": "stamina", "cost": cost}
	_spend(f, cost)
	f.dodge_tick = tick
	f.dodge_ready_tick = tick + f.iframes_f + CombatSysData.dodge_cooldown(f.profile)
	if f.attacking():
		f.phase = CombatSysFighter.Phase.IDLE      # a dodge cancels a wind-up or a recover
	_set_guard(f, false)
	return {"ok": true, "iframes_f": f.iframes_f, "cost": cost}


# ------------------------------------------------------------------ attacks and combo chains

## A press of the attack button by `slot`. Inside the chain window the next combo step starts (on the beat in its
## first on_beat_f ticks, for less stamina); just before it the press is buffered; earlier presses are dropped.
## Returns {ok, reason, step_index, on_beat, buffered, cost}. `step_override` >= 0 forces the step index (the
## live valley passes WeaponLoadoutController's own counter so the two never disagree). `mirror`: the live game
## already started the swing (its FSM and Vitals gate and charge it): the step and its rhythm are recorded and
## combo_step fires, nothing is refused or spent.
func attack(slot: int, heavy := false, step_override := -1, mirror := false) -> Dictionary:
	var f := player(slot)
	if f == null:
		return {"ok": false, "reason": "no_fighter"}
	if mirror:
		var on_beat := false
		if f.phase == CombatSysFighter.Phase.RECOVER:
			var wm := _chain_window(f)
			var relm := tick - f.phase_tick
			on_beat = relm >= int(wm[0]) and relm < int(wm[0]) + CombatSysData.ticks("rhythm", "on_beat_f", 8)
		return _start_attack(f, heavy, step_override, on_beat, false, true)
	if f.staggered(tick):
		return {"ok": false, "reason": "staggered"}
	if f.attacking():
		var w := _chain_window(f)
		var rel := tick - f.phase_tick if f.phase == CombatSysFighter.Phase.RECOVER else -999
		if f.phase == CombatSysFighter.Phase.RECOVER and rel >= int(w[0]):
			return _start_attack(f, heavy, step_override, rel < int(w[0]) + CombatSysData.ticks("rhythm", "on_beat_f", 8), false)
		var to_open := _ticks_to_window(f)
		if to_open <= CombatSysData.ticks("rhythm", "buffer_f", 10):
			f.buffered = true
			f.buffered_heavy = heavy
			return {"ok": true, "reason": "buffered", "buffered": true, "step_index": -1}
		return {"ok": false, "reason": "too_early"}
	return _start_attack(f, heavy, step_override, false, false)


## [open, close] of the chain window in ticks from the start of the recover.
func _chain_window(f: CombatSysFighter) -> Array:
	var r := int(f.timing["r"])
	return [mini(f.chain_from_f, r), r + CombatSysData.ticks("rhythm", "grace_f", 12)]


func _ticks_to_window(f: CombatSysFighter) -> int:
	var w := _chain_window(f)
	match f.phase:
		CombatSysFighter.Phase.WINDUP:
			return int(f.timing["w"]) - (tick - f.phase_tick) + int(f.timing["a"]) + int(w[0])
		CombatSysFighter.Phase.ACTIVE:
			return int(f.timing["a"]) - (tick - f.phase_tick) + int(w[0])
		CombatSysFighter.Phase.RECOVER:
			return int(w[0]) - (tick - f.phase_tick)
	return 0


func _start_attack(f: CombatSysFighter, heavy: bool, step_override: int, on_beat: bool, was_buffered: bool, mirror := false) -> Dictionary:
	var steps := CombatSysData.combo(f.archetype)
	var chaining := f.attacking() and f.phase == CombatSysFighter.Phase.RECOVER
	var idx := 0
	if step_override >= 0:
		idx = step_override
	elif chaining and not steps.is_empty():
		idx = (f.combo_index + 1) % steps.size()
	if heavy:
		idx = 0 if step_override < 0 else idx
	var step: Dictionary = (steps[idx % steps.size()] as Dictionary) if not steps.is_empty() else {}
	var cost := CombatSysData.attack_cost(f.archetype, heavy, f.profile) * float(step.get("stamina_mult", 1.0))
	if on_beat:
		cost *= CombatSysData.num("rhythm", "on_beat_stamina_mult", 0.8)
	if not mirror:
		if not _gate(f, "heavy" if heavy else "attack", cost):
			return {"ok": false, "reason": "stamina", "cost": cost}
		_spend(f, cost)
	var riposte := tick < f.riposte_until
	f.riposte_until = -1
	f.heavy = heavy
	f.timing = CombatSysData.attack_timing(f.archetype, heavy, f.profile)
	f.phase = CombatSysFighter.Phase.WINDUP
	f.phase_tick = tick
	f.combo_index = idx
	f.buffered = false
	f.swing_seq += 1
	_set_guard(f, false)
	var info := {
		"fighter_id": f.id, "slot": f.slot, "archetype": f.archetype, "step_index": idx,
		"step_id": String(step.get("id", "")), "step_name": String(step.get("name", "")), "dir": String(step.get("dir", "right")),
		"heavy": heavy, "on_beat": on_beat, "buffered": was_buffered, "stamina_cost": snappedf(cost, 0.01),
		"dmg_mult": float(step.get("dmg_mult", 1.0)) * (CombatSysData.num("parry", "riposte_dmg_mult", 1.5) if riposte else 1.0),
		"poise_mult": float(step.get("poise_mult", 1.0)), "riposte": riposte,
		"finisher": heavy or (not steps.is_empty() and idx == steps.size() - 1),
		"windup_f": int(f.timing["w"]), "active_f": int(f.timing["a"]), "recover_f": int(f.timing["r"]),
		"swing_seq": f.swing_seq, "mirror": mirror,
	}
	_emit(&"combo_step", info)
	var out := info.duplicate()
	out["ok"] = true
	out["reason"] = "chained" if chaining else "started"
	out["cost"] = cost
	return out


func _reset_combo(f: CombatSysFighter, reason: String) -> void:
	var had := f.combo_index >= 0
	f.combo_index = -1
	f.buffered = false
	if had:
		_emit(&"combo_reset", {"fighter_id": f.id, "slot": f.slot, "reason": reason})


## Poise damage this fighter's current swing deals (profiles.json light/heavy x the step's poise_mult).
func swing_poise(f: CombatSysFighter) -> float:
	var steps := CombatSysData.combo(f.archetype)
	var pm := 1.0
	if f.combo_index >= 0 and not steps.is_empty():
		pm = float((steps[f.combo_index % steps.size()] as Dictionary).get("poise_mult", 1.0))
	return CombatSysData.attack_poise(f.archetype, f.heavy, f.profile) * pm


# ------------------------------------------------------------------ poise and stagger

## Applies `amount` poise damage to fighter `id`: &"" absorbed, &"stagger" (poise broke) or &"knockdown".
func apply_poise(id: String, amount: float, cause := "hit") -> StringName:
	var f := fighter(id)
	if f == null or amount <= 0.0:
		return &""
	f.poise_hit_tick = tick
	var hyper := CombatSysData.num("poise", "hyper_armour_mult", 2.0) if (CombatSysData.hyper_armour(f.kind) and f.phase == CombatSysFighter.Phase.ACTIVE) else 1.0
	if amount > f.max_poise * CombatSysData.num("poise", "knockdown_frac", 0.6) * hyper:
		f.poise = f.max_poise * CombatSysData.num("poise", "reset_frac", 0.5)
		_emit(&"poise_broken", {"fighter_id": f.id, "slot": f.slot, "damage": snappedf(amount, 0.01), "knockdown": true})
		_stagger(f, CombatSysData.ticks("poise", "knockdown_f", 84), "knockdown")
		return &"knockdown"
	f.poise -= amount / hyper
	if f.poise <= 0.0:
		f.poise = f.max_poise * CombatSysData.num("poise", "reset_frac", 0.5)
		_emit(&"poise_broken", {"fighter_id": f.id, "slot": f.slot, "damage": snappedf(amount, 0.01), "knockdown": false})
		_stagger(f, CombatSysData.ticks("poise", "break_stagger_f", 36), "poise_break" if cause == "hit" else cause)
		return &"stagger"
	return &""


## Staggers fighter `id` for `ticks` (the longer of this and a stagger already running).
func stagger(id: String, ticks: int, cause := "hit") -> void:
	var f := fighter(id)
	if f != null:
		_stagger(f, ticks, cause)


func _stagger(f: CombatSysFighter, ticks: int, cause: String) -> void:
	var until := tick + ticks
	if until <= f.stagger_until:
		return
	f.stagger_until = until
	f.stagger_cause = cause
	f.phase = CombatSysFighter.Phase.IDLE
	_set_guard(f, false)
	if f.combo_index >= 0:
		_reset_combo(f, "staggered")
	if telegraphs.has(f.id):
		cancel_telegraph(f.id)
	_emit(&"stagger_started", {"fighter_id": f.id, "slot": f.slot, "cause": cause, "ticks": ticks, "until": until})


# ------------------------------------------------------------------ enemy telegraphs

## Enemy `attacker_id` (registered with add_enemy) winds up `attack_id` at the player in `target_slot`. The AI's
## reaction memory may swap the attack for a guard-breaker, hold the wind-up longer, back the enemy off (then
## nothing starts: {started: false, back_off_f}), or press. opts: {auto_resolve: true} resolves the blow against
## the target's guard and dodge at the active frame; the live game passes false and reports the result itself
## (report_blow). Returns the telegraph record (see telegraph_started) with {started}.
func begin_telegraph(attacker_id: String, attack_id: String, target_slot: int, opts := {}) -> Dictionary:
	var a := fighter(attacker_id)
	if a == null:
		return {"started": false, "reason": "no_fighter"}
	if a.staggered(tick):
		return {"started": false, "reason": "staggered"}
	if telegraphs.has(attacker_id):
		return {"started": false, "reason": "busy"}
	if tick < int(back_off_until.get(attacker_id, -1)):
		return {"started": false, "reason": "backing_off", "back_off_f": int(back_off_until[attacker_id]) - tick}
	var ctx := {}
	var tgt := player(target_slot)
	if tgt != null:
		ctx["target_stamina_frac"] = tgt.stamina / maxf(tgt.max_stamina, 1.0)
	var rx := reactions.decide(attacker_id, a.kind, target_slot, attack_id, tick, ctx) if bool(opts.get("react", true)) else {"rule": "", "do": "", "attack_id": attack_id, "delay_f": 0, "back_off_f": 0, "guard_break": false}
	if String(rx["rule"]) != "":
		_emit(&"ai_reaction", {"attacker_id": attacker_id, "kind": a.kind, "slot": target_slot, "rule": String(rx["rule"]),
			"do": String(rx["do"]), "attack_id": String(rx["attack_id"]), "delay_f": int(rx["delay_f"]), "back_off_f": int(rx["back_off_f"])})
	if String(rx["do"]) == "back_off":
		back_off_until[attacker_id] = tick + int(rx["back_off_f"])
		return {"started": false, "reason": "backing_off", "back_off_f": int(rx["back_off_f"]), "reaction": rx}
	var row := CombatSysData.telegraph(a.kind, String(rx["attack_id"]))
	var windup := int(row["windup_f"]) + int(rx["delay_f"])
	var rec := row.duplicate()
	rec["attacker_id"] = attacker_id
	rec["kind"] = a.kind
	rec["attack_id"] = String(rx["attack_id"])
	rec["target_slot"] = target_slot
	rec["start_tick"] = tick
	rec["windup_f"] = windup
	rec["strike_tick"] = tick + windup
	rec["cue_tick"] = tick + windup - int(row["cue_lead_f"])
	rec["end_tick"] = tick + windup + int(row["active_f"]) + int(row["recover_f"])
	rec["guard_break"] = bool(row["guard_break"]) or bool(rx["guard_break"])
	rec["reaction"] = String(rx["do"])
	rec["reaction_rule"] = String(rx["rule"])
	rec["auto_resolve"] = bool(opts.get("auto_resolve", true))
	rec["cued"] = false
	rec["struck"] = false
	telegraphs[attacker_id] = rec
	a.phase = CombatSysFighter.Phase.WINDUP
	a.phase_tick = tick
	_emit(&"telegraph_started", _tele_info(rec))
	var out := rec.duplicate()
	out["started"] = true
	return out


## The live game began a wind-up it times itself (ValleyCombatEncounters, DungeonBestiary): fire telegraph_started
## with the data row's cue and answer flags so the feel lanes have one hook for both. Nothing is tracked.
func note_live_telegraph(attacker_id: String, kind: String, attack_id: String, target_slot: int, windup_f: int) -> Dictionary:
	var row := CombatSysData.telegraph(kind, attack_id)
	var rec := row.duplicate()
	rec["attacker_id"] = attacker_id
	rec["kind"] = kind
	rec["attack_id"] = attack_id
	rec["target_slot"] = target_slot
	rec["windup_f"] = maxi(windup_f, CombatSysData.telegraph_floor()) if windup_f > 0 else int(row["windup_f"])
	rec["strike_tick"] = tick + int(rec["windup_f"])
	rec["cue_tick"] = int(rec["strike_tick"]) - int(row["cue_lead_f"])
	rec["reaction"] = ""
	var info := _tele_info(rec)
	info["live"] = true
	_emit(&"telegraph_started", info)
	return info


func cancel_telegraph(attacker_id: String) -> void:
	var rec: Dictionary = telegraphs.get(attacker_id, {})
	if rec.is_empty():
		return
	telegraphs.erase(attacker_id)
	var a := fighter(attacker_id)
	if a != null:
		a.phase = CombatSysFighter.Phase.IDLE
	_emit(&"telegraph_ended", {"attacker_id": attacker_id, "attack_id": String(rec["attack_id"]), "cancelled": true})


func telegraph_of(attacker_id: String) -> Dictionary:
	return telegraphs.get(attacker_id, {}) as Dictionary


func _tele_info(rec: Dictionary) -> Dictionary:
	var out := {}
	for k: String in ["attacker_id", "kind", "attack_id", "target_slot", "windup_f", "active_f", "recover_f", "strike_tick",
			"cue", "cue_tick", "cue_lead_f", "parryable", "blockable", "guard_break", "heavy", "ranged", "poise", "reaction"]:
		out[k] = rec.get(k)
	return out


# ------------------------------------------------------------------ resolving a blow

## Resolves a blow of `attacker_id` on `defender_id` now, against the defender's dodge, parry window and guard.
## blow: {attack_id, parryable, blockable, guard_break, heavy, poise} (a telegraph record fits; missing keys take
## a light, parryable, blockable blow with 12 poise). Returns {result: hit|blocked|guard_broken|parry|dodged,
## perfect, stamina_cost, poise_result}. Fires the matching hook and feeds the AI reaction memory.
func resolve_strike(attacker_id: String, defender_id: String, blow := {}) -> Dictionary:
	var d := fighter(defender_id)
	var out := {"result": "missed", "perfect": false, "stamina_cost": 0.0, "poise_result": ""}
	if d == null:
		return out
	var aid := String(blow.get("attack_id", ""))
	var base := {"defender_id": d.id, "slot": d.slot, "attacker_id": attacker_id, "attack_id": aid}
	if not d.staggered(tick) and d.in_iframes(tick):
		out["result"] = "dodged"
		var di := base.duplicate()
		di["iframe_tick"] = tick - d.dodge_tick
		_emit(&"dodge_success", di)
	elif not d.staggered(tick) and d.guard_up and bool(blow.get("parryable", true)) and not bool(blow.get("guard_break", false)) and parry_open_for(d):
		var wt := tick - d.parry_start
		var perfect := wt < CombatSysData.ticks("parry", "perfect_f", 3)
		out["result"] = "parry"
		out["perfect"] = perfect
		d.riposte_until = tick + CombatSysData.ticks("parry", "riposte_f", 36)
		var pi := base.duplicate()
		pi["perfect"] = perfect
		pi["window_tick"] = wt
		pi["riposte_until"] = d.riposte_until
		_emit(&"parry_success", pi)
		var att := fighter(attacker_id)
		if att != null:
			if telegraphs.has(attacker_id):
				cancel_telegraph(attacker_id)
			att.poise_hit_tick = tick
			if perfect and bool(CombatSysData.section("parry").get("perfect_breaks_poise", true)):
				att.poise = att.max_poise * CombatSysData.num("poise", "reset_frac", 0.5)
				_emit(&"poise_broken", {"fighter_id": att.id, "slot": att.slot, "damage": snappedf(att.max_poise, 0.01), "knockdown": false, "cause": "perfect_parry"})
			else:
				att.poise = maxf(0.0, att.poise - att.max_poise * CombatSysData.num("parry", "attacker_poise_frac", 0.5))
			_stagger(att, CombatSysData.ticks("parry", "attacker_stagger_f", 72), "parried")
	elif not d.staggered(tick) and d.guard_up and bool(blow.get("blockable", true)):
		var cost := CombatSysData.block_cost(d.archetype, bool(blow.get("heavy", false)), d.profile)
		var broken := bool(blow.get("guard_break", false)) or d.winded(tick) or d.stamina < cost
		out["stamina_cost"] = cost
		_spend(d, minf(cost, d.stamina))
		out["result"] = "guard_broken" if broken else "blocked"
		var gi := base.duplicate()
		gi["result"] = out["result"]
		gi["stamina_cost"] = snappedf(cost, 0.01)
		_emit(&"guard_hit", gi)
		if broken:
			_stagger(d, CombatSysData.ticks("poise", "guard_break_stagger_f", 54), "guard_break")
	else:
		out["result"] = "hit"
		var pd := float(blow.get("poise", 12.0))
		var pr := apply_poise(d.id, pd, "hit")
		if pr == &"" and bool(blow.get("heavy", false)):
			_stagger(d, CombatSysData.ticks("poise", "hit_stagger_f", 17), "hit")
		out["poise_result"] = String(pr)
		var hi := base.duplicate()
		hi["poise_damage"] = pd
		hi["poise_result"] = String(pr)
		_emit(&"strike_landed", hi)
	if d.is_player():
		reactions.note(attacker_id, d.slot, String(out["result"]), tick)
	return out


## The live game decided a blow elsewhere (RigActor.receive_hit in the valley and the barrow): record it so the
## hooks fire and the AI remembers. result: hit | blocked | guard_broken | parry | dodged | missed.
func report_blow(attacker_id: String, slot: int, result: String, info := {}) -> void:
	var base := {"defender_id": player_id(slot), "slot": slot, "attacker_id": attacker_id,
		"attack_id": String(info.get("attack_id", "")), "reported": true}
	match result:
		"parry", "parried":
			var f := player(slot)
			if f != null:
				f.riposte_until = tick + CombatSysData.ticks("parry", "riposte_f", 36)
			var pi := base.duplicate()
			pi["perfect"] = bool(info.get("perfect", false))
			pi["window_tick"] = (tick - f.parry_start) if (f != null and f.parry_start >= 0) else -1
			pi["riposte_until"] = f.riposte_until if f != null else -1
			_emit(&"parry_success", pi)
			if fighter(attacker_id) != null:
				_stagger(fighter(attacker_id), CombatSysData.ticks("parry", "attacker_stagger_f", 72), "parried")
		"blocked", "guard_broken", "guard_break":
			var gi := base.duplicate()
			gi["result"] = "guard_broken" if result != "blocked" else "blocked"
			gi["stamina_cost"] = float(info.get("stamina_cost", 0.0))
			_emit(&"guard_hit", gi)
		"dodged":
			_emit(&"dodge_success", base)
		"hit":
			var hi := base.duplicate()
			hi["poise_damage"] = float(info.get("poise", 0.0))
			hi["poise_result"] = ""
			_emit(&"strike_landed", hi)
		_:
			return
	reactions.note(attacker_id, slot, result, tick)


# ------------------------------------------------------------------ the tick

## Advances `n` ticks: attack phases and the chain window, buffered presses, stamina and poise regeneration,
## stagger ends, telegraph cues, strikes and ends.
func step(n := 1) -> void:
	for _i in n:
		tick += 1
		_step_once()


func _step_once() -> void:
	var ids := fighters.keys()
	ids.sort()
	for id_v: Variant in ids:
		var f: CombatSysFighter = fighters[id_v]
		if f.stagger_until >= 0 and tick >= f.stagger_until:
			var cause := f.stagger_cause
			f.stagger_until = -1
			f.stagger_cause = ""
			_emit(&"stagger_ended", {"fighter_id": f.id, "slot": f.slot, "cause": cause})
		_step_attack(f)
		# Stamina: regen after the delay, slower behind a raised guard, none while winded.
		if not f.winded(tick) and tick - f.spent_tick >= CombatSysData.ticks("stamina", "regen_delay_f", 36):
			var rate := CombatSysData.num("stamina", "regen_per_tick", 0.4)
			if f.guard_up:
				rate *= CombatSysData.num("stamina", "guard_regen_scale", 0.5)
			f.stamina = minf(f.max_stamina, f.stamina + rate)
		if tick - f.poise_hit_tick >= CombatSysData.ticks("poise", "regen_delay_f", 90):
			f.poise = minf(f.max_poise, f.poise + CombatSysData.num("poise", "regen_per_tick", 0.5))
	var att := telegraphs.keys()
	att.sort()
	for a_v: Variant in att:
		var rec: Dictionary = telegraphs.get(a_v, {})
		if rec.is_empty():
			continue
		if not bool(rec["cued"]) and tick >= int(rec["cue_tick"]):
			rec["cued"] = true
			_emit(&"telegraph_cue", _tele_info(rec))
		if not bool(rec["struck"]) and tick >= int(rec["strike_tick"]):
			rec["struck"] = true
			var a := fighter(String(a_v))
			if a != null:
				a.phase = CombatSysFighter.Phase.ACTIVE
				a.phase_tick = tick
			var si := _tele_info(rec)
			if bool(rec["auto_resolve"]) and player(int(rec["target_slot"])) != null:
				var res := resolve_strike(String(a_v), player_id(int(rec["target_slot"])), rec)
				si["result"] = String(res["result"])
				si["perfect"] = bool(res["perfect"])
			_emit(&"telegraph_struck", si)
			if not telegraphs.has(a_v):
				continue                         # parried: the attacker reels, the telegraph is over
			if a != null:
				a.phase = CombatSysFighter.Phase.RECOVER
				a.phase_tick = tick
		if tick >= int(rec["end_tick"]):
			telegraphs.erase(a_v)
			var a2 := fighter(String(a_v))
			if a2 != null:
				a2.phase = CombatSysFighter.Phase.IDLE
			_emit(&"telegraph_ended", {"attacker_id": String(a_v), "attack_id": String(rec["attack_id"]), "cancelled": false})


func _step_attack(f: CombatSysFighter) -> void:
	if not f.is_player() or f.phase == CombatSysFighter.Phase.IDLE:
		return
	var el := tick - f.phase_tick
	match f.phase:
		CombatSysFighter.Phase.WINDUP:
			if el >= int(f.timing["w"]):
				f.phase = CombatSysFighter.Phase.ACTIVE
				f.phase_tick = tick
		CombatSysFighter.Phase.ACTIVE:
			if el >= int(f.timing["a"]):
				f.phase = CombatSysFighter.Phase.RECOVER
				f.phase_tick = tick
		CombatSysFighter.Phase.RECOVER:
			var w := _chain_window(f)
			if f.buffered and el >= int(w[0]):
				_start_attack(f, f.buffered_heavy, -1, false, true)
				return
			if el >= int(w[1]):
				f.phase = CombatSysFighter.Phase.IDLE
				var was_heavy := f.heavy
				_reset_combo(f, "heavy" if was_heavy else "window_missed")


# ------------------------------------------------------------------ hooks plumbing, state

func _emit(sig: StringName, info: Dictionary) -> void:
	info["tick"] = tick
	info["hook"] = String(sig)
	events.append(info)
	while events.size() > LOG_CAP:
		events.remove_at(0)
	emit_signal(sig, info)


## Events of one hook name since `from_tick` (tests and tools).
func events_of(hook: String, from_tick := -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in events:
		if String(e.get("hook", "")) == hook and int(e.get("tick", 0)) >= from_tick:
			out.append(e)
	return out


func snapshot() -> Dictionary:
	var fs := {}
	for id_v: Variant in fighters.keys():
		fs[String(id_v)] = (fighters[id_v] as CombatSysFighter).snapshot()
	var ts := {}
	for a_v: Variant in telegraphs.keys():
		ts[String(a_v)] = _tele_info(telegraphs[a_v])
	return {"tick": tick, "fighters": fs, "telegraphs": ts, "events": events.size()}


## SHA-256 of the state and the hook log: two runs of the same inputs must give the same digest.
func digest() -> String:
	return RealmRng.hash_variant({"state": snapshot(), "events": events})
