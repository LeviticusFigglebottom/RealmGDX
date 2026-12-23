extends SceneTree
## A hero who was struck down is given a breath when he gets up (LivingValley.BREATH_S). In the live valley, in the
## barrow and in the open, the foes' own fighting:
##   BR1  down by a foe's blow he gets up on his feet with the breath running, and is told of it
##   BR2  while it runs nobody takes health from him and they stand off out of reach, not in his chest; walking keeps it
##   BR3  when it is over they come on, and he can go down a second time
##   BR4  his own blow ends it at once; a raised guard and a step do not
##   BR5  planted: without the breath the same foes hurt him before it would have run out
##   BR6  a friendly bout lost is as it was: whole, a second's grace, its own words
##   BR7  the same in the open against a bandit: no blow is begun on him while it runs
##   BR8  alone, he is told only that he is on his feet
## godot --headless --path game --script res://scenes/valley/tests/test_valley_breath.gd

var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var _told: Array[String] = []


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


func _until(what: Callable, secs: float) -> bool:
	for i in int(secs * 60.0):
		if bool(what.call()):
			return true
		await physics_frame
	return bool(what.call())


func _fresh() -> void:
	a.vitals.hp = a.vitals.max_hp
	a.hp = a.vitals.max_hp


func _low() -> void:
	a.vitals.hp = 1.0
	a.hp = 1.0


func _words() -> String:
	return String(lv.hud.last_toast_text()) if lv.hud.has_method(&"last_toast_text") else String(_toast_text(lv.hud))


## The words on the screen: whatever label says how he got up.
func _toast_text(n: Node) -> String:
	if n is Label and (n as Label).text.begins_with("You get "):
		return (n as Label).text
	if n is RichTextLabel and (n as RichTextLabel).get_parsed_text().begins_with("You get "):
		return (n as RichTextLabel).get_parsed_text()
	for c: Node in n.get_children():
		var t := _toast_text(c)
		if t != "":
			return t
	return ""


## Down by the foe's own blow, then until he stands again. False when nobody struck him in time.
func _felled() -> bool:
	_low()
	if not await _until(func() -> bool: return a.is_down(), 25.0):
		return false
	return await _until(func() -> bool: return not a.is_down(), 6.0)


func _run() -> void:
	var base := OS.get_user_data_dir().path_join("test_valley_breath")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(6)
	a = lv.player_actor
	lv.action_toggle_dungeon()
	await _phys(20)
	var b := lv.world.dungeon_bestiary
	var gob := {}
	for rec: Dictionary in b.occupants:
		if String(rec.species) == "goblin_tribe" and gob.is_empty():
			gob = rec
		else:
			rec.hold_t = 1e9                    # the others keep still: one foe, one count
	_ok("BR0", not gob.is_empty() and lv._in_dungeon, "in the barrow, before a goblin")
	var by := b.cell_to_world(Vector3(gob.cell)) + Vector3(0.0, 0.05, 0.0)
	var spot := by
	for k in 16:
		var c := b._stand_at(Vector3(gob.cell) + Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0)) * 26.0)
		if c.x >= 0 and not b.wall_between(Vector3(c), Vector3(gob.cell)):
			spot = b.cell_to_world(Vector3(c)) + Vector3(0.0, 0.05, 0.0)
			break
	lv.world.teleport_player(a, spot)
	var fell := await _felled()
	var told := _words()
	_ok("BR1", fell and lv._revive_grace_t > lv.BREATH_S - 0.5 and told.contains("They give you a breath"), "he is up with %.1f s of breath, told '%s'" % [lv._revive_grace_t, told])
	_fresh()
	var hp0 := a.hp
	await _phys(75)                             # (time for it to step back)
	var near := INF                             # while he stands behind his guard
	var walks := INF                            # while he walks away from it
	var from := a.global_position
	Input.action_press(&"block")
	while lv._revive_grace_t > 0.15:
		var g := b.cell_to_world(gob.cell)
		var off := Vector2(a.global_position.x - g.x, a.global_position.z - g.z)
		if lv._revive_grace_t >= 3.0:
			near = minf(near, off.length())
		else:
			walks = minf(walks, off.length())
			Input.action_release(&"block")
			lv.player_ctrl.cam_yaw = atan2(-off.x, -off.y)      # (his back to it)
			Input.action_press(&"move_forward")
		await physics_frame
	Input.action_release(&"move_forward")
	_ok("BR2", a.hp >= hp0 and near > 1.6 and walks > 1.6 and bool(gob.awake), "health %.0f to %.0f, it stood %.1f m off at the nearest while he stood, %.1f while he walked %.1f m away, still minding him" % [hp0, a.hp, near, walks, from.distance_to(a.global_position)])
	var again := await _felled()
	_ok("BR3", again, "after it he goes down a second time and gets up")
	_fresh()
	Input.action_press(&"block")
	await _phys(20)
	Input.action_release(&"block")
	var kept := lv._revive_grace_t
	await _phys(20)
	a.command(&"attack_press", {"dir": &"right"})
	await _phys(3)
	a.command(&"attack_release", {})
	await _phys(2)
	_ok("BR4", kept > 4.0 and lv._revive_grace_t <= 0.0, "%.1f s left behind his guard, %.1f after his own blow" % [kept, lv._revive_grace_t])
	await _until(func() -> bool: return a.fsm.state == ActionFSM.State.IDLE, 4.0)
	fell = await _felled()
	lv._revive_grace_t = 0.0                     # planted
	_fresh()
	var hurt := await _until(func() -> bool: return a.hp < a.vitals.max_hp - 0.5, 6.0)
	_ok("BR5", fell and hurt, "planted: without the breath he is hurt within its six seconds")

	for rec: Dictionary in b.occupants:
		rec.hold_t = 1e9
		rec.awake = false
	_fresh()
	lv._bout_lost = true
	lv._downed_t = 0.0
	await _until(func() -> bool: return lv._downed_t < 0.0, 4.0)
	_ok("BR6", lv._revive_grace_t <= 1.0 and is_equal_approx(a.hp, a.vitals.max_hp) and _words().begins_with("You get up, bruised"), "a bout lost: %.1f s, health %.0f, '%s'" % [lv._revive_grace_t, a.hp, _words()])
	lv._downed_t = 0.0
	await _until(func() -> bool: return lv._downed_t < 0.0, 4.0)
	_ok("BR8", _words() == "You get back on your feet.", "nobody after him: '%s'" % _words())

	lv.action_toggle_dungeon()
	await _phys(20)
	# One of the bandits of the camp, at his own place; his fellows are held out of it.
	var man := {}
	for f: Dictionary in lv.combat_encounters._fighters:
		if String(f.kind) == "bandit" and man.is_empty() and not bool(f.get("ranged", false)):
			man = f
		elif String(f.kind) == "bandit":
			f["alive"] = false
	var at: Vector3 = man["pos"]
	for k in 16:
		var p := at + Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0)) * 2.0
		p.y = float(lv.world.ground_y_at(p.x, p.z)) + 0.1
		if absf(p.y - at.y) < 0.6 and not HitSweeper.world_blocks(a.get_world_3d().direct_space_state, p + Vector3(0, 1.1, 0), at + Vector3(0, 1.1, 0), lv._player_shot_exclude()):
			lv.world.teleport_player(a, p)
			break
	man["aggro"] = true
	fell = await _felled()
	_fresh()
	hp0 = a.hp
	var begun := 0
	while lv._revive_grace_t > 0.1:
		begun += int(String(man.state) in ["windup", "active"] and lv._revive_grace_t < 5.0)
		await physics_frame
	_ok("BR7", fell and a.hp >= hp0 and begun == 0, "in the open: down %s, health %.0f to %.0f, %d ticks of a blow begun" % [fell, hp0, a.hp, begun])
	print("VALLEY_BREATH_SUMMARY: passed=%d failed=%d" % [_p, _f])
	lv.queue_free()
	await _phys(3)
	quit(int(_f > 0))
