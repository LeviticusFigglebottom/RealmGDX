extends SceneTree
## Whom the lock takes: a king who fights the hero and three of his people who only stand and wait, on the player's own controller,
## with rows as DungeonBestiary writes them (hostile, `aggro` = awake).
##   LC1  the key takes the king, wherever the three stand: nearer, in the middle of the picture, and he 43 degrees off
##   LC2  the key with one of the waiting held goes over to the king; held on the king it lets go
##   LC3  a flick goes from the king to one who waits, and back; of a fighter and a waiting one on that side the fighter is first
##   LC4  the king falls: over to another who fights at 12 m, not to one who waits at 3 m; with nobody fighting the nearest who waits
##   LC5  of two who fight, the one nearer the middle at the same distance
##   LC6  one who fights another hero comes before one who waits, and after one who fights this one
##   LC7  nobody fights: the key takes one who waits; a townsman comes after him
##   LC8  planted (fights_first false): LC1 is red
## Run: godot --headless --path game --script res://actors/player/tests/test_lock_choice.gd   (exit = failed checks)

var _n := 0
var _fails := 0
var _rows: Array = []
var _pc: PlayerController


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, yes: bool, what: String) -> void:
	_n += 1
	_fails += int(not yes)
	print("  %s %s %s" % ["PASS" if yes else "FAIL", id, what])


func _give(_slot: int) -> Array:
	return _rows


## One of them `deg` to the right of the middle of the picture, `m` from the hero.
func _one(id: String, deg: float, m: float, awake := true, more := {}) -> Dictionary:
	var yaw := _pc.cam_yaw
	var way := Vector3(-sin(yaw), 0.0, -cos(yaw)).rotated(Vector3.UP, -deg_to_rad(deg))
	var at := _pc.actor.global_position + way * m
	var r := {"id": id, "encounter_id": id, "pos": at, "feet": at, "point": at + Vector3(0, 1.1, 0), "height": 1.8, "radius": 0.4, "valid": true, "fallen": false,
		"state": "stalk" if awake else "patrol", "hostile": true, "aggro": awake, "target_slot": -1, "node": null}
	r.merge(more, true)
	return r


func _key() -> String:
	_pc.press_lock_on()
	return _pc.lock.target_id


func _pass(s: float) -> void:
	_pc.lock.update(s, self, _pc.actor.global_position, _pc.cam.global_position, null, [])


func _three(middle: float) -> Array:
	return [_one("bones_1", middle, 2.5, false), _one("bones_2", middle - 14.0, 4.0, false), _one("bones_3", middle + 14.0, 4.0, false)]


func _chosen() -> String:
	var wrong := ""
	for king_deg: float in [0.0, 20.0, -30.0, 43.0, -43.0]:
		for m: float in [2.5, 6.0, 12.0]:
			_pc.lock.clear()
			_rows = _three(0.0) + [_one("king", king_deg, m)]
			var got := _key()
			if got != "king" and wrong == "":
				wrong = "the king %.0f degrees off at %.1f m: %s" % [king_deg, m, got if got != "" else "nobody"]
	return wrong


func _run() -> void:
	var arena := RigArena.new()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	_pc = RigWorld.spawn_player(arena, arena.ground(60, 100, 0.0), 0.0, arena.mat, arena.glow)
	for i in 10:
		await physics_frame
	_pc.set_view(&"tp")
	_pc.set_process(false)
	_pc.update_camera(1.0 / 60.0)
	_pc.lock.add_provider(_give)
	var wrong := _chosen()
	_ok("LC1", wrong == "", "the key takes the king before three who wait, 15 ways %s" % wrong)

	_pc.lock.clear()
	_rows = _three(0.0)
	var held := _key()
	_rows.append(_one("king", 25.0, 6.0))
	_pass(0.3)
	var next := _key()
	_ok("LC2", held.begins_with("bones") and next == "king", "held %s, the key again: %s" % [held, next])
	_pass(0.3)
	_ok("LC2", _key() == "", "held on the king the key lets go")

	_rows = [_one("king", 0.0, 5.0), _one("bones_1", -20.0, 3.0, false), _one("bones_2", 15.0, 3.0, false), _one("guard", 35.0, 5.0)]
	_key()
	_pass(0.3)
	_pc._switch_lock(-1.0)
	var left := _pc.lock.target_id
	_pass(0.3)
	_pc._switch_lock(1.0)
	var back := _pc.lock.target_id
	_pass(0.3)
	_pc._switch_lock(1.0)
	_ok("LC3", left == "bones_1" and back == "king" and _pc.lock.target_id == "guard", "flick left %s, right %s, right %s" % [left, back, _pc.lock.target_id])

	for guard: bool in [true, false]:
		_pc.lock.clear()
		_rows = [_one("king", 0.0, 3.0), _one("bones_1", 10.0, 3.0, false), _one("bones_2", 30.0, 5.0, false)] + ([_one("guard", 25.0, 12.0)] if guard else [])
		_key()
		(_rows[0] as Dictionary)["valid"] = false
		_pass(0.1)
		_ok("LC4", _pc.lock.target_id == ("guard" if guard else "bones_1"), "the king falls, %s: %s" % ["a guard fights at 12 m" if guard else "nobody else fights", _pc.lock.target_id])

	_pc.lock.clear()
	_rows = [_one("a_side", 28.0, 5.0), _one("z_middle", 4.0, 5.0), _one("b_side", -20.0, 5.0)]
	_ok("LC5", _key() == "z_middle", "of three who fight: %s" % _pc.lock.target_id)
	_pc.lock.clear()
	_rows = [_one("bones_1", 0.0, 2.0, false), _one("his", 10.0, 5.0, true, {"target_slot": 1})]
	var other := _key()
	_pc.lock.clear()
	_rows.append(_one("mine", 25.0, 9.0, true, {"target_slot": 0}))
	_ok("LC6", other == "his" and _key() == "mine", "%s, then %s" % [other, _pc.lock.target_id])
	_pc.lock.clear()
	_rows = [_one("bones_1", 20.0, 8.0, false), _one("townsman", 0.0, 2.0, false, {"hostile": false, "bystander": true})]
	_ok("LC7", _key() == "bones_1", "nobody fights: %s" % _pc.lock.target_id)

	LockOnTargeter.fights_first = false
	wrong = _chosen()
	LockOnTargeter.fights_first = true
	_ok("LC8", wrong != "", "planted: %s" % wrong)
	print("LOCK CHOICE: %d checks, %d failed" % [_n, _fails])
	quit(_fails)
