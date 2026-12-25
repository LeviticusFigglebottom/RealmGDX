extends SceneTree
## The hero cannot leave a level (cloud QA: holding W in the barrow carried him out of it, x 8201 to 7732, while the
## country's fall net warned 8,508 times). In the live valley, by the W key itself, the foes held still:
##   BK1  from the barrow's entrance and from the middle of every room, W held in eight directions: he is never out of the
##        level nor under it, and nobody has to put him back
##   BK2  planted: set outside a wall, he is out of the level, falls, and is put back on the last firm ground he stood on
##        within a second, once; one more fall, one more rescue
##   BK3  planted: with the keeper off the same body is still falling after a second
## godot --headless --path game --script res://scenes/valley/tests/test_barrow_keeps_him.gd -- [secs=4]

var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor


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


func _run() -> void:
	var secs := 4.0
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("secs="):
			secs = float(s.trim_prefix("secs="))
	var base := OS.get_user_data_dir().path_join("test_barrow_keeps_him")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(6)
	a = lv.player_actor
	var w := lv.world
	lv.action_toggle_dungeon()
	await _phys(20)
	for rec: Dictionary in w.dungeon_bestiary.occupants:
		rec.hold_t = 1e9
	var starts: Array = [["the entrance", a.global_position]]
	var plan: DungeonGrammar.Plan = w.dungeon_built.plan
	for id: Variant in plan.rooms:
		var r: Dictionary = plan.rooms[id]
		var c := w.dungeon_bestiary._stand_at(Vector3((r.lo.x + r.hi.x) / 2, r.floor_y, (r.lo.z + r.hi.z) / 2))
		if c.x >= 0:
			starts.append([String(id), w.dungeon_bestiary.cell_to_world(Vector3(c)) + Vector3(0, 0.05, 0)])
	_ok("BK0", lv._in_dungeon and starts.size() >= 5, "he is down in the barrow, %d places to walk from" % starts.size())
	var out: Array[String] = []
	var walked := 0.0
	for st: Array in starts:
		for d in 8:
			w.teleport_player(a, st[1])
			a.vitals.hp = a.vitals.max_hp
			a.hp = a.vitals.max_hp
			lv.player_ctrl.cam_yaw = TAU * d / 8.0
			await _phys(2)
			var from := a.global_position
			var r0 := w.level_rescues
			Input.action_press(&"move_forward")
			var why := ""
			for i in int(secs * 60.0):
				await physics_frame
				if why == "":
					why = w.level_out_reason(a.global_position)
			Input.action_release(&"move_forward")
			walked += from.distance_to(a.global_position)
			if why != "" or w.level_rescues != r0:
				out.append("%s heading %d: %s (rescues %d)" % [st[0], d * 45, why, w.level_rescues - r0])
	_ok("BK1", out.is_empty() and walked > 40.0, "W held %.0f s in 8 directions from %d places, %.0f m in all: never out of the level %s" % [secs, starts.size(), walked, "; ".join(out.slice(0, 6))])

	w.teleport_player(a, starts[0][1])
	await _phys(40)
	var firm := a.global_position
	var vol: VoxelVolume = w.dungeon_built.volume
	var off := ValleySiteDungeons.local_off_of(vol.get_size())
	var beyond := ValleyWorld.dungeon_origin(0) + (Vector3(-20.0, 30.0, vol.get_size().z * 0.5) + off) / 16.0
	var n0 := w.level_rescues
	(w._firm[a.get_instance_id()] as Dictionary).at = beyond       # (so that it is a fall, not an arrival elsewhere)
	a.global_position = beyond
	await _phys(60)
	_ok("BK2", w.level_rescues == n0 + 1 and a.global_position.distance_to(firm) < 1.0 and a.is_on_floor(), "outside the wall: back within %.2f m of his last firm ground, %d rescue" % [a.global_position.distance_to(firm), w.level_rescues - n0])
	w.set_physics_process(false)
	a.global_position = beyond
	await _phys(60)
	_ok("BK3", w.level_out_reason(a.global_position) != "" and a.global_position.y < beyond.y - 2.0, "planted: with the keeper off he is %.1f m lower and falling" % (beyond.y - a.global_position.y))
	w.set_physics_process(true)
	await _phys(30)
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)
