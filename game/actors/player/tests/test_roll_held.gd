extends SceneTree
## The roll's button does something (the owner's third playtest; the king's fight by keys lost 8 presses of 14): a press that comes too
## early is kept and he rolls at the first moment he may. Through the player's own controller, tick by tick.
##   RH1  with any weapon, pressed at any moment from the blow landing on: he rolls; the longest wait of each weapon is told
##   RH2  he rolls the way the keys point THEN
##   RH3  the newest press counts: a roll puts out the blow that waits, a blow puts out the roll that waits
##   RH4  thrown down, or a page open: no roll comes afterwards
##   RH5  out of breath he does not roll, and it is seen and heard
##   RH6  a minute of fight by keys, the same presses as it was and as it is: what became of each
##   RH7  Shift tapped, let go early in a blow's recovery: he rolls; held he runs and does not (where Shift is bound so)
##   PLANT  as it was (hold_s 0) presses of RH1 are lost
##   godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_roll_held.gd

const DT := 1.0 / 60.0
const WEAPONS := ["arming_sword", "great_dane_axe", "ash_spear", "rondel_dagger", "spell_staff", "bastard_longsword"]
var _p := 0
var _f := 0
var a: RigActor
var pc: PlayerController
var _said: Array = []
var _winded := 0
var _rolls := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _go(n: int) -> void:
	for i in n:
		pc.poll(DT)
		a.tick(DT)


func _calm() -> void:
	for k: StringName in [&"attack", &"block", &"dodge", &"sprint", &"move_left", &"move_right", &"move_forward", &"move_back"]:
		Input.action_release(k)
	_go(100)
	a.vitals.reset()
	_said.clear()
	_winded = 0
	_rolls = 0


func _tap(k: StringName, ticks := 2) -> void:
	Input.action_press(k)
	_go(ticks)
	Input.action_release(k)


func _until(s: ActionFSM.State) -> bool:
	for i in 120:
		if a.fsm.state == s:
			return true
		_go(1)
	return false


func _with(weapon: String) -> void:
	a.fsm.set_tuning(CombatProfiles.resolve(weapon, "tp"), weapon, CombatProfiles.doc().get("shared", {}) as Dictionary)


## [presses, rolled, longest wait s] of one press at every second tick from the blow landing to its end.
func _early(weapon: String) -> Array:
	_with(weapon)
	var n := 0
	var most := 0.0
	var got := 0
	for late in range(0, 60, 2):
		_calm()
		_tap(&"attack")
		if not _until(ActionFSM.State.ACTIVE):
			return [0, 0, 0.0]
		_go(late)
		if not a.fsm.state in [ActionFSM.State.ACTIVE, ActionFSM.State.RECOVER]:
			break
		n += 1
		_said.clear()
		_tap(&"dodge")
		_go(45)
		for s: Array in _said:
			if s[0] == &"rolled":
				got += 1
				most = maxf(most, s[1])
	return [n, got, most]


## A minute of fight: he strikes, rolls, guards and moves at moments drawn from `seed_`, and is struck now and then.
func _fight(seed_: int) -> Dictionary:
	_calm()
	_with("arming_sword")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := {presses = 0, rolls = 0}
	var up := {}
	for i in 3600:
		for k: StringName in up.keys():
			if i >= int(up[k]):
				Input.action_release(k)
				up.erase(k)
		if rng.randf() < 0.022 and not up.has(&"attack"):
			Input.action_press(&"attack")
			up[&"attack"] = i + rng.randi_range(3, 9)
		if rng.randf() < 0.010 and not up.has(&"dodge"):
			Input.action_press(&"dodge")
			up[&"dodge"] = i + rng.randi_range(3, 9)
			out.presses += 1
		if rng.randf() < 0.02:
			var way: StringName = [&"move_left", &"move_right", &"move_forward", &"move_back"][rng.randi() % 4]
			Input.action_press(way)
			up[way] = i + rng.randi_range(10, 50)
		if rng.randf() < 0.004:
			a.fsm.stagger(0.5)
		a.vitals.hp = a.vitals.max_hp
		_go(1)
	for s: Array in _said:
		out[String(s[0])] = int(out.get(String(s[0]), 0)) + 1
	out.rolls = _rolls
	return out


func _run() -> void:
	PlayerController._ensure_actions()
	var arena := RigArena.new()
	root.add_child(arena)
	for i in 2:
		await process_frame
	pc = RigWorld.spawn_player(arena, arena.ground(60, 100, 0.5), 0.0, arena.mat, arena.glow)
	pc.hosted = true
	a = pc.actor
	for i in 8:
		await physics_frame
	pc.set_physics_process(false)
	a.set_physics_process(false)
	a.roll_said.connect(func(what: StringName, waited: float) -> void: _said.append([what, waited]))
	a.noise.connect(func(kind: StringName, _at: Vector3) -> void: _winded += int(kind == &"winded"))
	a.fsm.state_changed.connect(func(_from: ActionFSM.State, to: ActionFSM.State) -> void: _rolls += int(to == ActionFSM.State.DODGE))

	var lost := 0
	for w: String in WEAPONS:
		var r := _early(w)
		_ok("RH1", r[0] > 4 and r[1] == r[0], "%s: %d presses from the blow landing on, %d rolls; the longest waited %.2f s" % [w, r[0], r[1], r[2]])
		RigActor.hold_s = 0.0
		var was := _early(w)
		RigActor.hold_s = RigActor.ROLL_HELD_S
		print("       as it was: %d of %d" % [was[1], was[0]])
		lost += int(was[0]) - int(was[1])
	_ok("PLANT", lost > 20, "as it was %d of these presses did nothing" % lost)

	_with("arming_sword")
	_calm()
	_tap(&"attack")
	_until(ActionFSM.State.ACTIVE)
	Input.action_press(&"move_left")
	_tap(&"dodge")
	Input.action_release(&"move_left")
	Input.action_press(&"move_right")
	_until(ActionFSM.State.DODGE)
	var right := Vector3(cos(pc.cam_yaw), 0.0, -sin(pc.cam_yaw))
	_ok("RH2", a._dodge_v.normalized().dot(right) > 0.9, "pressed going left, the keys to the right when he may: he goes %.2f to the right" % a._dodge_v.normalized().dot(right))

	_calm()
	_tap(&"attack")
	_until(ActionFSM.State.ACTIVE)
	var blow := a.fsm.swing_id
	_tap(&"attack")
	_tap(&"dodge")
	_go(80)
	_ok("RH3", _rolls == 1 and a.fsm.swing_id == blow, "a blow waits, then the roll is pressed: %d roll, %d further blows" % [_rolls, a.fsm.swing_id - blow])
	_calm()
	_tap(&"attack")
	_until(ActionFSM.State.ACTIVE)
	blow = a.fsm.swing_id
	_tap(&"dodge")
	_tap(&"attack")
	_go(80)
	_ok("RH3", _rolls == 0 and a.fsm.swing_id == blow + 1, "a roll waits, then a blow is pressed: %d rolls, %d further blow" % [_rolls, a.fsm.swing_id - blow])

	for how: String in ["thrown down", "a page"]:
		_calm()
		_tap(&"attack")
		_until(ActionFSM.State.ACTIVE)
		_tap(&"dodge")
		if how == "a page":
			pc.input_enabled = false
			_go(2)
			pc.input_enabled = true
		else:
			a.fsm.stagger(0.3)
		_go(80)
		_ok("RH4", _rolls == 0, "%s while the roll waits: %d rolls, %s" % [how, _rolls, _said])

	_calm()
	a.vitals.stamina = 2.0
	_tap(&"dodge")
	_ok("RH5", _rolls == 0 and _winded == 1 and _said.size() == 1 and _said[0][0] == &"breath", "2 breath left: %d rolls, the gasp %d times, %s" % [_rolls, _winded, _said])

	var sums := {}
	for s: float in [0.0, 0.2, 0.3, 0.45, RigActor.ROLL_HELD_S]:
		RigActor.hold_s = s
		var sum := {}
		for q in 3:
			var r := _fight(31 + q)
			for k: String in r:
				sum[k] = int(sum.get(k, 0)) + int(r[k])
		sums[s] = sum
		print("       held %.2f s, three minutes: %s" % [s, sum])
	RigActor.hold_s = RigActor.ROLL_HELD_S
	var old: Dictionary = sums[0.0]
	var now: Dictionary = sums[RigActor.ROLL_HELD_S]
	_ok("RH6", now.rolls > old.rolls and int(now.get("late", 0)) * 4 <= int(old.get("late", 0)), "presses that did nothing, too early: %d of %d as it was, %d of %d now; rolls %d, %d" % [
		int(old.get("late", 0)), old.presses, int(now.get("late", 0)), now.presses, old.rolls, now.rolls])

	if pc.has_method(&"_run_key_tapped"):
		for ticks: int in [6, 24]:
			_calm()
			Input.action_press(&"move_forward")
			_tap(&"attack")
			_until(ActionFSM.State.ACTIVE)
			await _shift(ticks)
			_go(60)
			_ok("RH7", _rolls == int(ticks == 6), "Shift down for %.2f s from the blow landing: %d rolls, %s" % [ticks * DT, _rolls, _said])
		_calm()
		Input.action_press(&"move_forward")
		await _shift(24)
		_go(10)
		_ok("RH7", _rolls == 0, "Shift held 0.40 s, walking: %d rolls" % _rolls)
		_calm()
		Input.action_press(&"move_forward")
		_go(5)
		await _shift(6)
		_go(1)
		_ok("RH7", _rolls == 1 and float(_said[0][1]) == 0.0, "Shift tapped, walking: %d roll at once, %s" % [_rolls, _said])
	else:
		print("       RH7 not asked: Shift is not bound to the roll on this branch")
	_calm()
	print("ROLL_HELD_SUMMARY: passed=%d failed=%d" % [_p, _f])
	arena.queue_free()
	await process_frame
	quit(1 if _f > 0 else 0)


func _shift(ticks: int) -> void:
	var e: InputEventKey                       # the key itself, as it is bound (a made-up action event is not heard)
	for b: InputEvent in InputMap.action_get_events(&"sprint"):
		if b is InputEventKey and KEY_SHIFT in [(b as InputEventKey).keycode, (b as InputEventKey).physical_keycode]:
			e = b.duplicate()
	if e == null:
		_ok("RH7", false, "Shift is not bound to the run")
		return
	e.pressed = true
	Input.action_press(&"sprint")
	pc._note_tap(e)
	# (his finger is timed by the clock, as the game times it: the ticks under it go at their own pace)
	var t0 := Time.get_ticks_usec()
	var gone := 0
	while Time.get_ticks_usec() - t0 < int(ticks * DT * 1e6):
		_go(1)
		await process_frame
		gone += 1
		OS.delay_usec(maxi(int(minf(gone, ticks) * DT * 1e6) - (Time.get_ticks_usec() - t0), 0))
	var up := e.duplicate() as InputEventKey
	up.pressed = false
	pc._note_tap(up)
	Input.action_release(&"sprint")
	_go(1)
