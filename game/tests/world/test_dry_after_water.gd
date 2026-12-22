extends SceneTree
## The word "Swimming" goes when the hero stands on dry ground: walked with the real controls round Belorgard's bridge and mill pond.
##   DW1  off the stone bridge's west end onto the turf beside the road: never in the water on the way, dry at the end
##   DW2  out of the mill pond by its steps onto the landing on the weir: swimming at first, then standing on the stone and dry
##   DW3  planted: with the water asked 3 m higher, the same landing counts as water
##   godot --headless --path game --script res://tests/world/test_dry_after_water.gd

var _fails := 0
var _lv: LivingValley
var _swam := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	_fails += 0 if c else 1


func _wait(n: int) -> void:
	for _i in n:
		await physics_frame


func _wet() -> bool:
	var st := _lv.session.swim.state_of(_lv.local_slot)      # what the HUD reads
	return bool(st.get("in_water", false)) or bool(st.get("swimming", false)) or _lv.player_actor.is_swimming


func _go(to: Vector2, near: float, most: int) -> float:
	var a := _lv.player_actor
	_swam = 0
	for _i in most:
		var d := to - Vector2(a.global_position.x, a.global_position.z)
		if d.length() < near:
			break
		_lv.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
		_lv.player_ctrl.cam_pitch = -0.09
		Input.action_press(&"move_forward")
		await physics_frame
		_swam += 1 if _wet() else 0
	Input.action_release(&"move_forward")
	await _wait(60)
	return to.distance_to(Vector2(a.global_position.x, a.global_position.z))


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var tmp := OS.get_user_data_dir().path_join("dry_after_water")
	DirAccess.make_dir_recursive_absolute(tmp)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.autosave_root = tmp
	_lv.prefs_dir = tmp
	_lv.enable_autosave = false
	root.add_child(_lv)
	await _wait(30)
	var o := ValleyOrientation.of(_lv)
	if o != null:
		if ValleyOrientation.is_asking(_lv):
			o.call("_on_road_choice", "skip")
		o.choose("skip")
	var w := _lv.world
	var a := _lv.player_actor

	w.teleport_player(a, Vector3(-74.0, 4.0, 7.0))
	await _wait(90)
	var from := a.global_position
	var left := await _go(Vector2(-83.5, 7.5), 0.6, 600)
	var swam := _swam
	left = maxf(left, await _go(Vector2(-87.0, 3.0), 0.8, 600))
	swam += _swam
	_ok("DW1", left < 1.5 and swam == 0 and not _wet() and a.is_on_floor(), "from the bridge %s to the turf %s: %.1f m short, %d ticks in the water, wet at the end %s" % [from, a.global_position, left, swam, _wet()])

	var land: Vector2 = preload("res://world/grammar/valley_site_plan.gd").MILL_LANDING
	w.teleport_player(a, Vector3(land.x + 5.0, w.water_level - 0.9, land.y + 4.5))
	await _wait(60)
	var swimming := a.is_swimming
	await _go(land + Vector2(0.5, 6.0), 0.8, 600)          # round to the steps
	left = await _go(land, 0.7, 900)
	_ok("DW2", swimming and left < 1.6 and not _wet() and a.is_on_floor(), "from the pond (swimming %s) to the landing %s, its stone at %.2f: %.1f m short, wet at the end %s" % [swimming, a.global_position, w.ground_y_at(land.x, land.y), left, _wet()])

	var asked: Callable = _lv.session.swim.water_query
	_lv.session.swim.water_query = func(p: Vector3) -> float: return float(asked.call(p)) if is_finite(float(asked.call(p))) and float(asked.call(p)) > p.y else w.water_level + 3.0
	await _wait(3)
	_ok("DW3", _wet(), "planted: water asked 3 m higher is noticed on the landing")
	print("DRY AFTER WATER: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)
