class_name Quarter
extends RefCounted
## The hero asks for quarter in the valley (Y held, RigActor.yield_to) and those who fight him answer. data/combat/defeat.json
## `quarter` and `yield_rules`. The nearest of them speaks for all of his side:
##   a robber may take it (his mercy, his greed, the journey's combat.npc_mercy). He says first what he wants; while he waits
##   nobody strikes; then he takes the share of the purse a robbing takes, spares him (a Spared deed) and they go. Nobody is
##   wounded and nobody wakes elsewhere. Whoever stands up before that has chosen to go on.
##   a beast, a soldier in a battle and one who has come for vengeance give none: they say so, and he may rise and fight.
## One of these per ValleyCombatEncounters; its records are the encounter's own fighters.

const JourneyKnobs := preload("res://core/journey_knobs.gd")
const KEY_QUARTER := 47

var enc: ValleyCombatEncounters
var asks: Dictionary = {}        # target slot -> {at, state "asked"|"demand"|"refused", by (fighter), actor}
var _n := 0


static func rules() -> Dictionary:
	return CombatData.combat("defeat").get("quarter", {}) as Dictionary


static func num(key: String, or_else: float) -> float:
	return float(rules().get(key, or_else))


func _init(e: ValleyCombatEncounters) -> void:
	enc = e


## The nearest who fights him, a man or a beast; {} when nobody does.
func nearest_foe(slot: int, at: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var m := num("hear_m", 18.0)
	for list: Array in [enc._fighters, enc._wolves]:
		for f: Dictionary in list:
			if not against(f, slot) or String(f.get("kind", "")) == "duelist":
				continue
			var d := at.distance_to(f["pos"] as Vector3)
			if d < m:
				m = d
				best = f
	return best


static func against(f: Dictionary, slot: int) -> bool:
	return bool(f.get("alive", false)) and bool(f.get("aggro", false)) and bool(f.get("hostile", true)) and not bool(f.get("friendly", false)) \
			and int(f.get("target_slot", slot)) in [slot, -1] and not (String(f.get("state", "")) in ["flee", "return", "yielded", "floored", "defeated"])


## Would he take it? The same man of the same world answers the same question the same way.
func takes_it(f: Dictionary, n: int) -> bool:
	if String(f.get("kind", "")) not in ["bandit", "chief"] or bool(f.get("vengeful", false)):
		return false
	var knob := DefeatRules.npc_mercy_scale(JourneyKnobs.of_node(enc))
	var who: Dictionary = f.get("temper", {})
	if knob <= 0.0 or who.is_empty():
		return knob > 0.0
	var p := FoeTemper.param("mercy", who) + num("greed", 0.6) * FoeTemper.term("greedy+", who)
	return RealmRng.draw_f01(enc.world_seed, int(who.get("key", 0)), RealmRng.STREAM_MON_RESPONSE, KEY_QUARTER, n) < p * knob


## Does this fighter wait, his blade still, because the one he fights has asked and is not yet refused?
func holds(slot: int) -> bool:
	return asks.has(slot) and String(asks[slot].state) != "refused"


## Has he let this one go (until he is struck again)?
func let_go(f: Dictionary, slot: int) -> bool:
	return int(f.get("gave_slot", -1)) == slot and enc.sim_time < float(f.get("gave_until", 0.0)) and float(f.get("hurt_at", -100.0)) < float(f.get("gave_at", 0.0))


## Each tick, before the fighters act.
func tick(rows: Array) -> void:
	for r: Dictionary in rows:
		var slot := int(r["slot"])
		var a := r.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or bool(r.get("ally", false)):
			continue
		if not a.yielded or a.is_down():
			if asks.has(slot):
				var was: Dictionary = asks[slot]
				asks.erase(slot)
				if String(was.state) == "demand" and not a.is_down() and bool(was.by.alive):
					enc.foe_shouts(was.by, String(rules().get("took_back", "")))
			continue
		if not asks.has(slot):
			var by := nearest_foe(slot, a.global_position)
			if by.is_empty():
				continue
			asks[slot] = {"at": enc.sim_time, "state": "asked", "by": by}
			_stay(slot)
			continue
		_answer(slot, a, asks[slot])


func _answer(slot: int, a: RigActor, q: Dictionary) -> void:
	var by: Dictionary = q.by
	var since := enc.sim_time - float(q.at)
	match String(q.state):
		"asked":
			if since < num("answer_s", 0.9):
				return
			q.at = enc.sim_time
			_n += 1
			if not bool(by.get("no_quarter", false)) and bool(by.alive) and takes_it(by, _n):
				q.state = "demand"
				enc.foe_shouts(by, String(rules().get("demand", "")))
				enc.quarter_said.emit(slot, "demand", String(by.get("display_name", "")))
				return
			q.state = "refused"
			for f: Dictionary in enc._fighters:
				if against(f, slot):
					f["no_quarter"] = true
			var beast := String(by.get("kind", "")) == "wolf"
			if not beast:
				enc.foe_shouts(by, String(rules().get("refuse", "")))
			enc.quarter_said.emit(slot, "beast" if beast else "refused", String(by.get("display_name", "")))
		"demand":
			if since < num("demand_s", 3.0):
				return
			asks.erase(slot)
			var body := by.get("actor") as RigActor
			for f: Dictionary in enc._fighters:
				if against(f, slot):
					_leave(f, slot, a.global_position)
			enc.quarter_said.emit(slot, "taken", String(by.get("display_name", "")))
			if body != null and is_instance_valid(body):
				body.spare(a.actor_id)
			if a.yielded:                       # (spare finds him by his number; whoever cannot be found gets up all the same)
				a.rise()


## They stand off where they are: a blow half begun is not struck.
func _stay(slot: int) -> void:
	for f: Dictionary in enc._fighters:
		if against(f, slot) and String(f["state"]) == "windup":
			enc._release_tokens(String(f["id"]))
			f["state"] = "chase"
			f["state_t"] = 0.0
			(f["actor"] as RigActor).fsm.revive()


## He goes his way with what he got: off from where the hero is, and leaves him be.
func _leave(f: Dictionary, slot: int, from: Vector3) -> void:
	enc._release_tokens(String(f["id"]))
	f["gave_slot"] = slot
	f["gave_at"] = enc.sim_time
	f["gave_until"] = enc.sim_time + num("leaves_be_s", 600.0)
	f["aggro"] = false
	f["blocking"] = false
	if f.has("side") or f["home_pos"].distance_to(from) < num("goes_m", 45.0):
		var way := ((f["pos"] as Vector3) - from) * Vector3(1, 0, 1)
		way = way.normalized() if way.length() > 0.1 else Vector3.FORWARD
		var to := (f["pos"] as Vector3) + way * num("goes_m", 45.0)
		f["home_pos"] = to if f.has("side") else f["home_pos"]
	f["state"] = "return"
	f["state_t"] = 0.0
