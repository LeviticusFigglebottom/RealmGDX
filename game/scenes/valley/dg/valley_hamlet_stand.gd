class_name ValleyHamletStand
extends RefCounted
## Lane DG perils: settlers who stand and fight when the place is raided (docs/cloud/dg/HAMLET.md "The raid seen"). Alone
## they bar the door, as they always did; when he stands by the hearth himself, the fit among them come out to him with
## what they have in their hands. Bodies, arms and brains are the encounters' own (spawn_battle_fighter, side "a"), blows
## between them and the raiders go by the encounters' rule for one's own people (apply_ally_melee_hit), as in a battle.
##   Who is brave is that for good (one draw a person). Nobody dies of it: who died in this raid the Chronicle has said
## already. Whoever has had enough goes in at his door. Numbers: data/ai/player_hamlet.json "stand".

signal came_out(slot: int, n: int)

const ROWS_OWN := 71000                    # target rows of the settlers and of the raiders, apart from every other fight's
const ROWS_FOE := 71100

## Tests only: the rule of this name does not hold.
static var planted: StringName = &""

var hamlet: ValleyHamlet = null
var own: Array[Dictionary] = []            # {id, folk, door, state: out | hurt | in, t}
var _called := false
var _due: Array[ValleyHamletPeople.Folk] = []      # still to come out, one a frame: a body is dear
var _wait := 0.0
var _enc: ValleyCombatEncounters = null
var _before := Callable()                  # whose rows the encounters asked for before
var _men: Array = []                       # the raid's own rows (ValleyHamletRaid.live.men)
var _rows_t := -1.0
var _rows_own: Array = []
var _rows_foe: Array = []
var _who := {}                             # row slot -> fighter id


func _init(p_hamlet: ValleyHamlet) -> void:
	var zzt := Time.get_ticks_usec()
	hamlet = p_hamlet


static func num(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float((ValleyHamlet.data().get("stand", {}) as Dictionary).get(key, 0.0))


## Those who would come out: grown, not old, and brave.
func fit() -> Array[ValleyHamletPeople.Folk]:
	var zzt := Time.get_ticks_usec()
	var out: Array[ValleyHamletPeople.Folk] = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd fit:43")
	var s := hamlet._session()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd fit:44")
	var sd := int(s.get(&"world_seed")) if s != null else 1
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd fit:45")
	for f: ValleyHamletPeople.Folk in hamlet.people.folk:
		if f.age == "adult" and out.size() < int(num("most")) and RealmRng.draw_f01(sd, f.seed_v, RealmRng.STREAM_PPL_SCHEDULE, 77, 0) < num("brave"):
			out.append(f)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd fit:48")
	return out


## Each frame of a raid (ValleyHamletRaid._run). `hero_m`: how far he is from the hearth.
func tick(enc: ValleyCombatEncounters, slot: int, men: Array, hero_m: float, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_men = men
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd tick:54")
	if not _called:
		_wait = _wait + dt if hero_m <= num("near_m") else 0.0
		if _wait >= num("after_s") and not men.any(func(m: Dictionary) -> bool: return String(m["state"]) == "due"):
			_called = true
			_call_out(enc, men)
	elif not _due.is_empty():
		_come_out(enc, slot, _due.pop_front() as ValleyHamletPeople.Folk)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd tick:61")
	if own.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd tick:63")
	for m: Dictionary in men:
		_blow(enc, enc._targets_by_id.get(String(m["id"]), {}), "b")
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd tick:65")
	for o: Dictionary in own:
		_lead(enc, o, dt)


## The fit among them are called; from now on the encounters ask here whom they and the raiders fight.
func _call_out(enc: ValleyCombatEncounters, men: Array) -> void:
	var zzt := Time.get_ticks_usec()
	_due = fit() if planted != &"nobody_dares" else ([] as Array[ValleyHamletPeople.Folk])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _call_out:72")
	if _due.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _call_out:74")
	for k in men.size():
		var m: Dictionary = enc._targets_by_id.get(String((men[k] as Dictionary)["id"]), {})
		if not m.is_empty():
			m["row_slot"] = ROWS_FOE + k
			_who[ROWS_FOE + k] = String(m["id"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _call_out:79")
	_enc = enc
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _call_out:80")
	_before = enc.battle_rows_fn
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _call_out:81")
	enc.battle_rows_fn = rows_for


## One of them, out of his door.
func _come_out(enc: ValleyCombatEncounters, slot: int, f: ValleyHamletPeople.Folk) -> void:
	var zzt := Time.get_ticks_usec()
	var d := ValleyHamlet.data()["stand"] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _come_out:87")
	var arms: Array = d["arms"]
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _come_out:88")
	var door := hamlet.people._door(f)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _come_out:89")
	var spec: Dictionary = ((WildEncounterDirector.doc().get("fighter_kits", {}) as Dictionary).get("bandit_skirmisher", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _come_out:90")
	var id := "stand_%d_%s" % [slot, f.key.replace(":", "_")]
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _come_out:91")
	var at := Vector3(door.x, hamlet.world.ground_y_at(door.x, door.y), door.y)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _come_out:92")
	spec.merge({"id": id, "display_name": f.full_name, "kind": "soldier", "faction": "settlers", "role": &"commoner", "sex": StringName(f.sex), "culture": StringName(hamlet._culture()),
			"hostile": false, "friendly": true, "side": "a", "pos": at, "patrol_points": [at], "person_seed": f.seed_v & 0xFFFFFF, "loot_index": 0, "with_trail": false,
			"archetype": String(arms[f.seed_v % arms.size()]), "shield_kind": "", "armor_type": "cloth", "armor_dr": 0.0, "hp": num("hp"), "attack_damage": num("blow"),
			"brain_id": "bandit_skirmisher"}, true)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _come_out:96")
	var g := enc.spawn_battle_fighter(spec)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _come_out:97")
	if not g.is_empty():
		var row := ROWS_OWN + own.size()
		g["row_slot"] = row
		_who[row] = id
		f.fights = true
		own.append({"id": id, "folk": f, "door": door, "state": "out", "t": 0.0})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _come_out:103")
	if _due.is_empty() and not own.is_empty():
		hamlet._toast(ValleyHamlet.word("stand_out_1" if own.size() == 1 else "stand_out", {"n": own.size(), "place": hamlet.place_name(slot), "name": (own[0]["folk"] as ValleyHamletPeople.Folk).full_name}))
		came_out.emit(slot, own.size())


## ValleyCombatEncounters.battle_rows_fn while they are out: whom `f` fights. Everybody else's fights stay theirs.
func rows_for(f: Dictionary, rows: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var rs := int(f.get("row_slot", 0))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd rows_for:111")
	if String(_who.get(rs, "")) != String(f["id"]):
		return _before.call(f, rows) if _before.is_valid() and f.has("side") else rows
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd rows_for:113")
	if _enc.sim_time != _rows_t:
		_rows_t = _enc.sim_time
		_rows_own.clear()
		_rows_foe.clear()
		for o: Dictionary in own:
			if String(o["state"]) == "out":
				_row(String(o["id"]), _rows_own)
		for m: Dictionary in _men:
			if not (String(m["state"]) in ["beaten", "away"]):
				_row(String(m["id"]), _rows_foe)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd rows_for:123")
	return _rows_foe if rs < ROWS_FOE else rows + _rows_own


func _row(id: String, into: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = _enc._targets_by_id.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _row:128")
	if g.is_empty() or not bool(g["alive"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _row:130")
	into.append({"slot": int(g["row_slot"]), "actor": g.get("actor"), "pos": g["pos"], "sprinting": false, "gait": "", "untouchable": false, "down": false,
		"proxy": false, "fighter_id": id})


## One settler, each frame: at whoever is there, or in at his door when he has had enough.
func _lead(enc: ValleyCombatEncounters, o: Dictionary, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = enc._targets_by_id.get(String(o["id"]), {})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _lead:137")
	if String(o["state"]) == "in" or g.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _lead:139")
	if not bool(g["alive"]):
		return                                     # struck down by his friend's hand: he lies there until it is over, and gets up
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _lead:141")
	if String(o["state"]) == "out" and float(g["hp"]) < float(g["max_hp"]) * num("enough"):
		o["state"] = "hurt"
		enc._release_tokens(String(o["id"]))
		var d: Vector2 = o["door"]
		g["home_pos"] = Vector3(d.x, (g["pos"] as Vector3).y, d.y)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _lead:146")
	if String(o["state"]) == "hurt":
		o["t"] = float(o["t"]) + dt
		g["aggro"] = false
		if String(g["state"]) != "staggered":
			g["state"] = "flee"
		var to: Vector2 = o["door"]
		if Vector2((g["pos"] as Vector3).x, (g["pos"] as Vector3).z).distance_to(to) < 1.4 or float(o["t"]) > num("home_s"):
			o["state"] = "in"
			_in(enc, o, true)
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _lead:156")
	_blow(enc, g, "a")
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _lead:157")
	var foes := rows_for(g, [])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _lead:158")
	if foes.is_empty() == bool(g["aggro"]):
		g["aggro"] = not foes.is_empty()
		if not (String(g["state"]) in ["staggered", "windup", "active", "recover"]):
			g["state"] = "chase" if bool(g["aggro"]) else "idle"
			enc._release_tokens(String(o["id"]))


## A blow of theirs or on them, by rule, on the first frame it lands. The player's own body is struck as ever, by the blade.
func _blow(enc: ValleyCombatEncounters, f: Dictionary, side: String) -> void:
	var zzt := Time.get_ticks_usec()
	if f.is_empty() or not bool(f["alive"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _blow:169")
	if String(f["state"]) != "active":
		f["battle_struck"] = false
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _blow:172")
	var tid := String(_who.get(int(f.get("target_slot", -1)), ""))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _blow:173")
	if tid == "" or bool(f.get("battle_struck", false)):
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _blow:175")
	f["battle_struck"] = true
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _blow:176")
	var dmg := float(f["attack_damage"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _blow:177")
	if side == "b":
		var left := float((enc._targets_by_id.get(tid, {}) as Dictionary).get("hp", 0.0))
		dmg = minf(dmg, (left - 1.0) * 0.6) if planted != &"they_die" else 1000.0
		if dmg < 1.0:
			return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _blow:182")
	var yaw := float(f["yaw"])
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _blow:183")
	enc.apply_ally_melee_hit(tid, {"damage": dmg, "armor_pierce": 0.1, "poise_damage": float(f["attack_poise"]), "from": f["pos"], "dir": Vector3(sin(yaw), 0.0, cos(yaw)),
		"reach_m": float(f["reach_m"]) + 0.55, "arc_deg": 130.0, "row_slot": int(f["row_slot"]), "side": side, "credit": {"slot": -1, "settler": String(f["id"])}})


## His own figure again, where the fight left him; `inside`: in at his door.
func _in(enc: ValleyCombatEncounters, o: Dictionary, inside: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var f := o["folk"] as ValleyHamletPeople.Folk
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _in:190")
	var g: Dictionary = enc._targets_by_id.get(String(o["id"]), {}) if enc != null else {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _in:191")
	if not g.is_empty():
		f.pos = g["pos"]
		f.yaw = float(g["yaw"])
		enc.remove_battle_fighter(String(o["id"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _in:195")
	f.fights = false
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _in:196")
	f.walk = null
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd _in:197")
	f.phase = "in" if inside else ""               # else the hour says where he goes


## The raid is over, or the valley goes.
func clear(enc: ValleyCombatEncounters) -> void:
	var zzt := Time.get_ticks_usec()
	for o: Dictionary in own:
		if String(o["state"]) != "in":
			_in(enc, o, false)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd clear:205")
	own.clear()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd clear:206")
	_due.clear()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd clear:207")
	if enc != null and enc == _enc and enc.battle_rows_fn == Callable(self, &"rows_for"):
		enc.battle_rows_fn = _before
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd clear:209")
	_enc = null
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd clear:210")
	_before = Callable()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd clear:211")
	_who.clear()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd clear:212")
	_men = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd clear:213")
	_rows_t = -1.0
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd clear:214")
	_called = false
	zzt = LoadTrace.zz(zzt, "valley_hamlet_stand.gd clear:215")
	_wait = 0.0
