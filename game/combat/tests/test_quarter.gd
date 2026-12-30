extends SceneTree
## The hero asks for quarter in the valley (game/combat/quarter.gd, data/combat/defeat.json `quarter`):
##   QU1  a robber who takes it says his price first, and nobody strikes until it is paid; no wound, and they go
##   QU2  they leave him be afterwards, though he stands there; struck again, they fight again
##   QU3  whoever stands up before the price is paid keeps his purse and his fight
##   QU4  a wolf, a soldier in a battle and one who comes for vengeance give none, say so once, and fight on
##   QU5  a journey without mercy (combat.npc_mercy 0) knows no quarter; with much of it more robbers take it
##   PQ   planted: without the holding of blades he is struck while he kneels
## godot --headless --path game --script res://combat/tests/test_quarter.gd

const JourneyKnobs := preload("res://core/journey_knobs.gd")
const DT := 1.0 / 30.0
const AT := Vector3(200, 0, 202.0)

var _p := 0
var _f := 0
var _mat := StandardMaterial3D.new()
var _said: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _field(mercy := 1.0) -> ValleyCombatEncounters:
	var enc := ValleyCombatEncounters.new()
	enc.set_meta(JourneyKnobs.META, {"combat.npc_mercy": mercy})
	root.add_child(enc)
	enc.build_encounters(null, 7, false)
	for f: Dictionary in enc._fighters:
		f["present"] = false
	_said = []
	enc.quarter_said.connect(func(_slot: int, what: String, _who: String) -> void: _said.append(what))
	return enc


func _clear(enc: ValleyCombatEncounters) -> void:
	enc.prepare_for_teardown()
	root.remove_child(enc)
	enc.free()


func _man(enc: ValleyCombatEncounters, id: String, kind: String, at: Vector3, traits := {"kind": 60, "greedy": 90}, person := 55) -> Dictionary:
	var f := enc.spawn_battle_fighter({"id": id, "display_name": id, "kind": kind, "faction": "test", "role": &"guard", "gear_kit": &"outlaw",
		"archetype": "falchion", "material_tier": "iron", "shield_kind": "", "armor_type": "leather", "armor_dr": 0.1, "impact_material": "flesh",
		"hp": 85.0, "poise": 40.0, "attack_damage": 12.0, "attack_poise": 14.0, "move_speed": 3.2, "hostile": true, "pos": at, "patrol_points": [at],
		"person_seed": person, "with_trail": false, "side": "b", "brain_id": "bandit_skirmisher", "traits": traits})
	f["aggro"] = true
	f["state"] = "chase"
	return f


func _hero(enc: ValleyCombatEncounters) -> RigActor:
	var a := RigWorld.spawn_actor(enc, AT, PI, _mat, _mat, GearLayers.hero_desc(&"soldier"), &"blade")
	a.slot = 0
	a.standalone = false
	return a


## `secs` of the fight with the hero standing where he is. {hurt, blows (wind-ups begun)}.
func _go(enc: ValleyCombatEncounters, a: RigActor, secs: float) -> Dictionary:
	var had := a.vitals.hp
	var blows := 0
	var was := {}
	for i in int(secs / DT):
		a.tick(DT)
		a.global_position = AT
		enc.set_player_targets([{"slot": 0, "actor": a}])
		enc.tick_encounters(DT, AT, false, false, false)
		for f: Dictionary in enc._fighters:
			blows += int(String(f["state"]) == "windup" and String(was.get(f["id"], "")) != "windup")
			was[f["id"]] = String(f["state"])
	return {"hurt": had - a.vitals.hp, "blows": blows}


func _run() -> void:
	await process_frame
	var enc := _field()
	var two := [_man(enc, "one", "bandit", AT + Vector3(0, 0, -2.0)), _man(enc, "two", "bandit", AT + Vector3(1.5, 0, -3.0), {"kind": 60, "greedy": 90}, 56)]
	var a := _hero(enc)
	_go(enc, a, 0.5)
	a.vitals.reset()
	a.yield_to(0)
	_ok("QU1", a.yielded, "he kneels")
	var r := _go(enc, a, 1.5)
	_ok("QU1", _said == ["demand"] and a.yielded, "first the price is named: %s" % [_said])
	var r2 := _go(enc, a, 3.2)
	_ok("QU1", _said == ["demand", "taken"] and float(r.hurt) + float(r2.hurt) <= 0.0 and int(r.blows) + int(r2.blows) == 0 and not a.yielded and not a.is_down(),
		"then it is taken, he stands again unhurt: %s, hurt %.1f, blows begun %d" % [_said, float(r.hurt) + float(r2.hurt), int(r.blows) + int(r2.blows)])
	r = _go(enc, a, 12.0)
	var off := two.map(func(f: Dictionary) -> float: return snappedf(AT.distance_to(f["pos"]), 0.1))
	_ok("QU2", float(r.hurt) <= 0.0 and int(r.blows) == 0 and float(off.min()) > 12.0, "they go and leave him be: %s m off after 12 s, blows %d" % [off, r.blows])
	var f0: Dictionary = two[0]
	_ok("QU2", enc.quarter.let_go(f0, 0), "the first has let him go")
	f0["hurt_at"] = enc.sim_time + DT
	_ok("QU2", not enc.quarter.let_go(f0, 0), "struck again he has not")
	_clear(enc)

	enc = _field()
	_man(enc, "one", "bandit", AT + Vector3(0, 0, -2.0))
	a = _hero(enc)
	_go(enc, a, 0.3)
	a.vitals.reset()
	a.yield_to(0)
	_go(enc, a, 1.5)
	a.rise()
	r = _go(enc, a, 8.0)
	_ok("QU3", _said == ["demand"] and int(r.blows) > 0, "he stands up before it is paid: no more is said of it (%s) and the fight goes on (%d blows)" % [_said, r.blows])
	_clear(enc)

	for row: Array in [["soldier", {}], ["bandit", {"vengeful": true}]]:
		enc = _field()
		var f := _man(enc, "one", row[0], AT + Vector3(0, 0, -2.0))
		f.merge(row[1], true)
		a = _hero(enc)
		_go(enc, a, 0.3)
		a.vitals.reset()
		a.yield_to(0)
		r = _go(enc, a, 8.0)
		_ok("QU4", _said == ["refused"] and int(r.blows) > 0, "a %s%s gives none: %s, %d blows after it" % [row[0], " who comes for vengeance" if (row[1] as Dictionary).has("vengeful") else "", _said, r.blows])
		_clear(enc)
	enc = _field()
	var w: Dictionary = enc._wolves[0]
	enc._brain_init(w)
	w["pos"] = AT + Vector3(0, 0, -3.0)
	w["aggro"] = true
	a = _hero(enc)
	enc.sim_time = 1.0
	a.yield_to(0)
	var rows := [{"slot": 0, "actor": a, "pos": AT}]
	enc.quarter.tick(rows)
	enc.sim_time += 1.0
	enc.quarter.tick(rows)
	enc.quarter.tick(rows)
	_ok("QU4", _said == ["beast"] and not enc.quarter.holds(0), "a wolf gives none, and it is said once: %s" % [_said])
	_clear(enc)

	var share := {}
	for mercy: float in [0.0, 1.0, 2.0]:
		enc = _field(mercy)
		var yes := 0
		for i in 60:
			yes += int(enc.quarter.takes_it({"kind": "bandit", "temper": FoeTemper.person_of({"id": "b%d" % i, "kind": "bandit", "person_seed": i}, false, 7)}, 1))
		share[mercy] = yes
		_clear(enc)
	_ok("QU5", int(share[0.0]) == 0 and int(share[1.0]) >= 24 and int(share[1.0]) < 60 and int(share[2.0]) > int(share[1.0]), "of sixty robbers so many take it, by the journey's mercy: %s" % [share])

	enc = _field()
	_man(enc, "one", "bandit", AT + Vector3(0, 0, -1.6))
	a = _hero(enc)
	a.vitals.reset()
	a.yield_to(0)
	enc.quarter.asks[0] = {"at": INF, "state": "refused", "by": enc._fighters[-1]}      # (nothing is ever answered and nothing holds them)
	r = _go(enc, a, 6.0)
	_ok("PQ", float(r.hurt) > 0.0, "planted: with nothing to hold their blades he is struck on his knees (%.0f)" % float(r.hurt))
	_clear(enc)
	print("QUARTER: %d checks, %d failed" % [_p + _f, _f])
	quit(1 if _f > 0 else 0)
