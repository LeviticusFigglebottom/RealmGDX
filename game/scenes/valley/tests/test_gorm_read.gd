extends SceneTree
## Gorm is the first heavy man every newcomer meets, and his two blows are answered differently: what comes low no parry turns, what
## comes from above it does. One parry is set against each of them in a real fight in his camp.
##   GR1  both of his blows come, and the low one is the one no guard holds
##   GR2  a parry at the last moment turns the one from above and does not turn the low one
##   GR3  a roll leaves both in the air; who only stands there is struck by both
##   GR4  the picture says the rule: unguardable comes from below, what can be parried does not
##   GF   planted: with the rule of the two swapped, GR2 and GR4 see it
## godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_gorm_read.gd

const DT := 1.0 / 60.0
const GORM := "bandit_cleaver"
var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var ce: ValleyCombatEncounters
var landed: Array[String] = []
var meets := {}                 # attack id -> seconds from the start of its wind-up to its touch, taken from who only stood there
var _wound := 0.0
var _now := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


func _gorm() -> Dictionary:
	return ce._targets_by_id[GORM]


## His blows met by `how` (stand, parry, roll) until each has come twice: {breaks: Array of results, holds: Array of results, drawn: {..}}.
func _fight(how: String) -> Dictionary:
	var g := _gorm()
	while a.is_down():
		await physics_frame
	lv.world.teleport_player(a, (g["pos"] as Vector3) + Vector3(0.0, 0.2, 2.0))
	await _phys(10)
	landed.clear()
	var out := {"breaks": [], "holds": [], "drawn": {}, "ids": {}}
	var cur := {}
	var was := ""
	var t := 0.0
	_wound = 0.0
	while t < 70.0 and ((out.breaks as Array).size() < 2 or (out.holds as Array).size() < 2):
		await physics_frame
		t += DT
		a.vitals.hp = a.vitals.max_hp
		a.vitals.stamina = a.vitals.max_stamina
		g["hp"] = g["max_hp"]
		var st := String(g["state"])
		var d := (g["pos"] as Vector3) - a.global_position
		d.y = 0.0
		a.face_yaw = atan2(d.x, d.z)
		lv.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
		if st == "windup" and was != "windup":
			_wound = 0.0
			_now = String(g["attack_id"])
			landed.clear()
			cur = {"near": d.length() < 2.3, "breaks": bool(g["guard_break"]), "id": String(g["attack_id"]), "windup": float(g["windup_sec"])}
		_wound += DT
		if not cur.is_empty() and st == "windup" and _wound > 0.3:
			var body := g.get("actor") as RigActor
			if body != null:
				cur["drawn"] = String(body.fsm.dir)
		var left := float(meets.get(cur.get("id", ""), float(cur.get("windup", 9.0)))) - _wound
		var busy := st in ["windup", "active"]
		if busy and not cur.is_empty() and not bool(cur.get("done", false)) and how != "stand" and left <= (0.05 if how == "parry" else 0.25):
			cur["done"] = true
			if how == "parry":
				a.command(&"block", {"on": true})
			else:
				a.dodge(-d.normalized())
		if not busy:
			a.command(&"block", {"on": false})
			if was == "active" and not cur.is_empty():
				var k := "breaks" if bool(cur["breaks"]) else "holds"
				if bool(cur.near):                     # (one begun out of his reach says nothing: a broken guard had thrown him back)
					(out[k] as Array).append("missed" if landed.is_empty() else landed.back())
				out.drawn[k] = cur.get("drawn", "")
				out.ids[k] = cur["id"]
				cur = {}
		var go := d.normalized() if d.length() > 1.7 and not busy else Vector3.ZERO
		a.command(&"move", {"dir": go, "sprint": false})
		was = st
	a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	a.command(&"block", {"on": false})
	await _phys(20)
	print("  %s: %s" % [how, out])
	return out


static func _all(r: Array, of: Array) -> bool:
	return r.size() >= 2 and r.all(func(x: String) -> bool: return x in of)


static func _low(drawn: String) -> bool:
	return drawn in ["under", "low"]


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var base := OS.get_user_data_dir().path_join("test_gorm_read")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(30)
	a = lv.player_actor
	ce = lv.combat_encounters
	lv.player_ctrl.input_enabled = false
	if lv.ai_director != null:
		lv.ai_director.set_hour(12.0)
	lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "heater_shield")
	lv.action_select_weapon_slot(1)
	await _phys(30)
	ce.enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
		if String(ev.get("attacker_id", "")) == GORM:
			landed.append(String(ev.get("result", "")))
			if String(ev.get("result", "")) == "hit" and not meets.has(_now):
				meets[_now] = _wound)
	for f: Dictionary in ce._fighters.duplicate():        # he alone: the rest of his camp is not in this fight
		if String(f["id"]) != GORM:
			ce._fighters.erase(f)
	var s := await _fight("stand")
	_ok("GR1", (s.breaks as Array).size() >= 2 and (s.holds as Array).size() >= 2, "no guard holds %s, a parry turns %s" % [s.ids.get("breaks", "?"), s.ids.get("holds", "?")])
	_ok("GR3", _all(s.breaks, ["hit"]) and _all(s.holds, ["hit"]), "who stands there is struck: %s %s" % [s.breaks, s.holds])
	var r := await _fight("roll")
	_ok("GR3", _all(r.breaks, ["dodged", "missed"]) and _all(r.holds, ["dodged", "missed"]), "a roll: %s %s" % [r.breaks, r.holds])
	var p := await _fight("parry")
	_ok("GR2", _all(p.holds, ["parry"]) and _all(p.breaks, ["guard_broken"]), "a parry against %s: %s, against %s: %s" % [p.ids.get("holds", "?"), p.holds, p.ids.get("breaks", "?"), p.breaks])
	_ok("GR4", _low(String(p.drawn.get("breaks", ""))) and String(p.drawn.get("holds", "")) != "" and not _low(String(p.drawn.get("holds", ""))), "drawn: %s" % [p.drawn])
	var rows: Array = ce._brain.enemy(GORM)["attacks"]
	for row: Dictionary in rows:
		row["guard_break"] = not bool(row.get("guard_break", false))
	var w := await _fight("parry")
	_ok("GF", String(w.ids.get("breaks", "")) == String(p.ids.get("holds", "!")) and not (_low(String(w.drawn.get("breaks", ""))) and not _low(String(w.drawn.get("holds", "")))), "planted, the rules swapped: %s %s" % [w.ids, w.drawn])
	for row: Dictionary in rows:
		row["guard_break"] = not bool(row.get("guard_break", false))
	print("GORM_READ_SUMMARY: passed=%d failed=%d" % [_p, _f])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _phys(3)
	quit(1 if _f > 0 else 0)
