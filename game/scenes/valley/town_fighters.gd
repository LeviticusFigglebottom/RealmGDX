class_name TownFighters
extends RefCounted
## Belorgard's people when somebody raises a hand to them (lane people, 29 December).
##
## A townsman is a cheap figure (ValleyResidents.Agent) until a blow is lifted against him. From that moment the same person
## stands in the fighting body every outlaw of the valley has (EncounterActor, through ValleyCombatEncounters'
## spawn_battle_fighter): own face, own clothes, the same place and the same pose. When it is over and nobody looks, or
## behind their own door, the figure goes on with their day.
##
##   his blow must be MEANT: they are locked on, or it is a heavy one, or the second within WARN_S. A first light cut, punch or
##   shove they start back from, turn to him and say so; it does no harm. While a foe is at him, nobody of the town is in the
##   way of his blade unless he has locked on them. No child is ever a target.
##   struck: the bold, the hot-headed and the watch strike back; the others run home. Who goes down comes to again.
##
## Local slot; no save of its own: a wound lasts the day (`_hurt`), nobody is killed here yet.

const HOLD := {"town_fight": true}
const MOST := 6                       # bodies at once
const RAISE_M := 2.7                  # a weapon lifted this near to somebody, and
const RAISE_COS := 0.62               # this far (52 degrees) before him, is lifted against them
const LOCK_RAISE_M := 4.5
const WARN_S := 10.0
const FOE_NEAR_M := 9.0
const DOWN_S := 40.0
const UP_S := 1.3
const CALM_S := 7.0                   # nothing more has come: they go back to their day
const GIVE_UP_M := 18.0
const FIGHT_S := 25.0                 # as long after the last blow the angry stay angry
const FLEE_MPS := 4.3
const WALK_MPS := 1.44
const UNSEEN_M := 45.0
const HP := {"adult": 46.0, "youth": 38.0, "elder": 30.0}
const GUARD_HP := 78.0

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const E := preload("res://people/people_enums.gd")

var _lv: WeakRef = null
var rows: Dictionary = {}             # eid -> {a: Agent, f: fighter record, warned_at, last_at, told, guard}
var _warned: Dictionary = {}          # eid -> when he last lifted a hand to them (outlives the body)
var _hurt: Dictionary = {}            # key -> {day, frac}
var _swing := -1
var _t := 0.0
var last_said := ""                   # tests
var warnings := 0                     # tests
static var planted_all_meant := false # tests only (test_struck_people): every blow counts as meant


func _init(lv: Node) -> void:
	_lv = weakref(lv)


func valley() -> LivingValley:
	return _lv.get_ref() as LivingValley if _lv != null else null


func _enc() -> ValleyCombatEncounters:
	var lv := valley()
	return lv.combat_encounters if lv != null and is_instance_valid(lv.combat_encounters) else null


func _res() -> ValleyResidents:
	var lv := valley()
	return lv.ai_director.residents if lv != null and is_instance_valid(lv.ai_director) and is_instance_valid(lv.ai_director.residents) else null


func row_of(key: String) -> Dictionary:
	for e: int in rows:
		if (rows[e]["a"] as ValleyResidents.Agent).key == key:
			return rows[e]
	return {}


# ------------------------------------------------------------------ every frame

func tick(dt: float) -> void:
	_t += dt
	var lv := valley()
	var res := _res()
	if lv == null or res == null or _enc() == null or lv.player_actor == null:
		return
	var hero := lv.player_actor
	if hero.fsm != null and hero.fsm.state == ActionFSM.State.WINDUP and hero.fsm.swing_id != _swing and _strikes():
		_swing = hero.fsm.swing_id
		raised(hero, hero.fsm.heavy)
	for e: int in rows.keys():
		_go_on(rows[e], res, hero)


## A bow is drawn and a staff casts: their shots are no blow of this kind.
func _strikes() -> bool:
	return not (valley().fight_archetype(0) in ["recurve_bow", "spell_staff"])


## He lifts his weapon (or his fist): is it against one of the town, and does he mean it?
func raised(hero: RigActor, heavy: bool) -> void:
	var lv := valley()
	var locked := lv.player_ctrl.lock.target_id if lv.player_ctrl != null and lv.player_ctrl.lock != null else ""
	var busy := _foe_at(hero.global_position)
	for e: int in rows:                  # with a foe at him, what he meant a minute ago he does not mean now
		if busy and _id(e) != locked:
			(rows[e]["f"] as Dictionary)["meant"] = bool((rows[e]["f"] as Dictionary).get("aggro", false))
	var a := _before(hero, locked)
	if a == null or (busy and _id(a.eid) != locked):
		return
	var r: Dictionary = rows.get(a.eid, {})
	if r.is_empty():
		r = _step_in(a)
		if r.is_empty():
			return
	var f: Dictionary = r["f"]
	if String(f["state"]) == "floored":
		return
	var meant := planted_all_meant or heavy or _id(a.eid) == locked or _t - float(_warned.get(a.eid, -1000.0)) <= WARN_S or bool(f.get("aggro", false))
	_warned[a.eid] = _t
	r["last_at"] = _t
	f["meant"] = meant
	if not meant:
		warnings += 1
		f["state"] = "startled"
		f["state_t"] = 0.0
		_say(a, "warned_fist" if lv.fight_archetype(0) == "unarmed" else "warned", 2 if lv.fight_archetype(0) == "unarmed" else 3)


static func _id(eid: int) -> String:
	return "resident:%d" % eid


## Whom he has before him: the one he has locked, else the nearest within reach and before his face. Never a child, nobody
## another matter holds (a talk, an errand), and nobody indoors.
func _before(hero: RigActor, locked: String) -> ValleyResidents.Agent:
	var res := _res()
	var at := hero.global_position
	var face := Vector3(sin(hero.face_yaw), 0.0, cos(hero.face_yaw))
	var best: ValleyResidents.Agent = null
	var best_d := INF
	for a: ValleyResidents.Agent in res.agents:
		if a.age == "child" or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
			continue
		if not rows.has(a.eid) and (a.hidden_as_duelist or a.summoned or res.external_hold.has(a.eid)):
			continue
		var to := a.pos - at
		if absf(to.y) > 1.8:
			continue
		to.y = 0.0
		var d := to.length()
		if _id(a.eid) == locked and d <= LOCK_RAISE_M:
			return a
		if d < best_d and d <= RAISE_M and (d < 0.3 or to.dot(face) / d >= RAISE_COS):
			best = a
			best_d = d
	return best


## A foe or a beast that is at him, near.
func _foe_at(at: Vector3) -> bool:
	var lv := valley()
	var all: Array = _enc().get_lock_on_candidates(0, false)
	var wild := lv._wild_foes()
	if wild != null:
		all = all + wild.get_lock_on_candidates(0)
	for r: Dictionary in all:
		if bool(r.get("valid", false)) and String(r.get("kind", "")) != ValleyCombatEncounters.TOWNSMAN and bool(r.get("aggro", r.get("hostile", false))) \
				and (r.get("feet", r["point"]) as Vector3).distance_to(at) <= FOE_NEAR_M:
			return true
	return false


# ------------------------------------------------------------------ into the other body and back

func _step_in(a: ValleyResidents.Agent) -> Dictionary:
	if rows.size() >= MOST:
		return {}
	var enc := _enc()
	var res := _res()
	var guard := _is_guard(a)
	var most := GUARD_HP if guard else float(HP.get(a.age, 46.0))
	var spec := {
		"id": _id(a.eid), "brain_id": "townsman", "kind": ValleyCombatEncounters.TOWNSMAN, "display_name": a.speaker, "faction": "belorgard",
		"pos": a.pos, "look": res.look_again(a), "archetype": "ash_spear" if a.held_r == &"spear" else "unarmed",
		"hostile": false, "at_ease": true, "hp": most, "poise": 40.0 if guard else 22.0, "attack_damage": 9.0 if guard else 5.0, "attack_poise": 8.0,
		"move_speed": 3.2, "armor_type": "leather" if guard else "cloth", "armor_dr": 0.15 if guard else 0.0, "person_key": a.key,
	}
	var f := enc.spawn_battle_fighter(spec)
	if f.is_empty():
		return {}
	var was: Dictionary = _hurt.get(a.key, {})
	if int(was.get("day", -1)) == res.clock.day():
		f["hp"] = maxf(1.0, most * float(was["frac"]))
	f["yaw"] = a.yaw
	var actor := f["actor"] as EncounterActor
	actor.place(a.pos, a.yaw)
	res.external_hold[a.eid] = HOLD
	a.hidden_as_duelist = true
	if a.rig != null and is_instance_valid(a.rig):
		actor.take_over(a.rig)
		a.rig.visible = false
	res.places.release_seat(a.key)
	a.seated = false
	var r := {"a": a, "f": f, "last_at": _t, "told": false, "guard": guard, "going": ""}
	rows[a.eid] = r
	return r


func _step_out(r: Dictionary, indoors: bool) -> void:
	var a: ValleyResidents.Agent = r["a"]
	var f: Dictionary = r["f"]
	var res := _res()
	_hurt[a.key] = {"day": res.clock.day(), "frac": float(f["hp"]) / float(f["max_hp"])}
	a.pos = f["pos"]
	a.yaw = float(f["yaw"])
	rows.erase(a.eid)
	_enc().remove_battle_fighter(String(f["id"]))
	if indoors:
		a.phase = ValleyResidents.PH_INDOORS
		a.final_phase = ValleyResidents.PH_INDOORS
		a.seat_id = ""
	elif a.rig != null and is_instance_valid(a.rig):
		a.rig.visible = true
	res.back_to_day(a)


func _is_guard(a: ValleyResidents.Agent) -> bool:
	return PeopleSim._is_guard(_store(), _pid(a)) if _pid(a) != 0 else false


func _store() -> Object:
	var lv := valley()
	return lv.session.deeds.ensure() if lv != null and lv.session != null and lv.session.deeds != null else null


func _pid(a: ValleyResidents.Agent) -> int:
	var s := _store()
	return int(s.call(&"person_by_key", StringName(a.key))) if s != null else 0


# ------------------------------------------------------------------ what they do

func _go_on(r: Dictionary, res: ValleyResidents, hero: RigActor) -> void:
	var a: ValleyResidents.Agent = r["a"]
	var f: Dictionary = r["f"]
	if not is_instance_valid(f.get("actor")) or res.agent(a.key) != a:
		rows.erase(a.eid)
		return
	res.external_hold[a.eid] = HOLD          # (the watch's own errand gives its man back in the middle of a fight)
	a.hidden_as_duelist = true
	a.pos = f["pos"]
	a.yaw = float(f["yaw"])
	var state := String(f["state"])
	var far := a.pos.distance_to(hero.global_position)
	if state == "floored":
		if float(f["state_t"]) >= DOWN_S:
			var actor := f["actor"] as EncounterActor
			actor.take_over(actor.rig, UP_S)
			actor.get_up(1.0)
			f["hp"] = float(f["max_hp"]) * 0.35
			f["meant"] = false
			f["state"] = "idle"
			_run_home(r, WALK_MPS)
		return
	if state == "startled":
		return
	if bool(f["aggro"]):
		if hero.is_down() or far > GIVE_UP_M or _t - float(r["last_at"]) > FIGHT_S:
			f["aggro"] = false
			f["state"] = "idle"
			f["state_t"] = 0.0
		return
	if String(r["going"]) == "":
		if _t - float(r["last_at"]) < CALM_S:
			f["home_pos"] = f["pos"]
			return
		_send(r, "place", a.target, WALK_MPS)
		return
	if state == "idle":                      # out of a stagger or a fright: on he goes
		f["state"] = "on_foot"
		f["state_t"] = 0.0
	var way: PackedVector2Array = f.get("way", PackedVector2Array())
	var there := int(f.get("way_i", 0)) >= way.size()
	if String(r["going"]) == "home" and there:
		_step_out(r, true)
	elif String(r["going"]) == "place" and _unseen(a.pos):
		_step_out(r, false)


func _unseen(at: Vector3) -> bool:
	var lv := valley()
	var cam := lv.get_viewport().get_camera_3d() if lv.is_inside_tree() else null
	if cam == null or cam.global_position.distance_to(at) > UNSEEN_M:
		return true
	return not cam.is_position_in_frustum(at + Vector3.UP * 0.2) and not cam.is_position_in_frustum(at + Vector3.UP) \
		and not cam.is_position_in_frustum(at + Vector3.UP * 1.7)


func _send(r: Dictionary, what: String, to: Vector2, pace: float) -> void:
	var f: Dictionary = r["f"]
	var res := _res()
	var from := Vector2((f["pos"] as Vector3).x, (f["pos"] as Vector3).z)
	r["going"] = what
	f["way"] = res.nav.plain_path(from, to) if res.nav != null else PackedVector2Array([to])
	f["way_i"] = 0
	f["way_mps"] = pace
	if String(f["state"]) != "staggered":
		f["state"] = "on_foot"
		f["state_t"] = 0.0


func _run_home(r: Dictionary, pace: float) -> void:
	var a: ValleyResidents.Agent = r["a"]
	_send(r, "home", _res().places.home(String(a.person.get("home", "")))["door"] as Vector2, pace)


## A blow has landed on one of them (ValleyDeedsPresenter.on_combat_hit).
func on_hit(hit: Dictionary) -> void:
	var r: Dictionary = {}
	for e: int in rows:
		if _id(e) == String(hit.get("target_id", "")):
			r = rows[e]
	if r.is_empty():
		return
	var a: ValleyResidents.Agent = r["a"]
	var f: Dictionary = r["f"]
	r["last_at"] = _t
	if not bool(r["told"]):
		r["told"] = true
		var dp := valley()._deeds_presenter()
		if dp != null:
			dp.struck_townsman(a.key)
	if String(f["state"]) == "floored" or bool(f["aggro"]):
		return
	if String(r["going"]) == "home":
		return
	var tr: Array = _store().persons[_pid(a)].traits if _pid(a) != 0 else [0, 0, 0, 0, 0, 0, 0, 0]
	if bool(r["guard"]) or E.pole(tr, &"bold") >= 30 or E.pole(tr, &"hot") >= 50:
		f["aggro"] = true
		f["home_pos"] = f["pos"]
		if String(f["state"]) != "staggered":
			f["state"] = "chase"
			f["state_t"] = 0.0
		_say(a, "fights", 2)
	else:
		_run_home(r, FLEE_MPS)
		_say(a, "flees", 2)


func _say(a: ValleyResidents.Agent, what: String, n: int) -> void:
	var lv := valley()
	last_said = ScreenWords.w("valley.town_fighters.%s_%d" % [what, 1 + posmod(a.eid + int(_t), n)])
	var r: Dictionary = rows.get(a.eid, {})
	if r.is_empty():
		return
	var f: Dictionary = r["f"]
	BarkLabel.spawn((f["actor"] as Node3D).get_parent(), a.pos + Vector3(0.0, 1.95, 0.0), last_said, 2.6, 60, a.eid)
	WorldSound.utter(lv, {"id": a.eid, "sex": String((a.person.get("look", {}) as Dictionary).get("sex", "m"))}, last_said, a.pos + Vector3.UP * 1.55, true)
