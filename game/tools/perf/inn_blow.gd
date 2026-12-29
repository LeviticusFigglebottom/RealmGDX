extends "res://tools/perf/long_ride.gd"
## Where a frame goes in the Flagon, and what the first blow there costs (05_PLAYTEST_3 F1, F2, F5): a new journey from the menu, in by
## the door, a while at rest among the people, then blows at people who sit there, each made by the hero's own arm. Every frame over
## `long` ms names whose turn it was, how many pipelines were made in it, and which signals' listeners ran how long.
##   godot --path game --script res://tools/perf/inn_blow.gd -- normalprio out=<dir> --saves-root=<dir> --prefs-dir=<dir> [long=25] [rest=8] [blows=6] [hour=20]
## For cold shaders give the run a user folder of its own (APPDATA), as whow3.sh does.

const PIPES := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

var _long := 25.0
var _heard: Dictionary = {}
var _all_ms: Array[float] = []


func _pipes() -> int:
	var n := 0
	for p: int in PIPES:
		n += int(Performance.get_monitor(p as Performance.Monitor))
	return n


## Every listener of `sig` behind a clock (as in first_blow_perf.gd).
func _clock_on(sig: Signal, argc: int) -> void:
	for cn: Dictionary in sig.get_connections():
		var c: Callable = cn.callable
		if c.get_object() == null or int(cn.flags) & CONNECT_DEFERRED:
			continue
		var scr := c.get_object().get_script() as Script
		var who := "%s > %s.%s" % [sig.get_name(), scr.resource_path.get_file() if scr != null else c.get_object().get_class(), c.get_method()]
		sig.disconnect(c)
		var timed := func(args: Array) -> void:
			var t := Time.get_ticks_usec()
			c.callv(args)
			_heard[who] = float(_heard.get(who, 0.0)) + (Time.get_ticks_usec() - t) / 1000.0
		match argc:
			1: sig.connect(func(x: Variant) -> void: timed.call([x]))
			2: sig.connect(func(x: Variant, y: Variant) -> void: timed.call([x, y]))


## Lives through `s` seconds, frame by frame. Tells the frames over the line and gives [middle, 99th, longest].
func _watch(what: String, s: float) -> Array:
	var ms_all: Array[float] = []
	var t0 := Time.get_ticks_usec()
	var pipes := _pipes()
	while Time.get_ticks_usec() - t0 < int(s * 1.0e6):
		_mark_at = Time.get_ticks_usec()
		var from := _mark_at
		_heard.clear()
		await process_frame
		var ms := (Time.get_ticks_usec() - from) / 1000.0
		var parts := _parts
		_parts = []
		_mark_new()
		var now := _pipes()
		ms_all.append(ms)
		if ms > _long:
			var told: Array = _heard.keys().filter(func(k: String) -> bool: return _heard[k] > 1.0)
			print("LONG %s at %.2f s %.1f ms, %d pipelines; %s%s" % [what, (from - t0) / 1.0e6, ms, now - pipes, "; ".join(_whose(parts).slice(0, 7).map(func(w: Array) -> String: return "%s %.1f" % w)),
				(" | " + "; ".join(told.map(func(k: String) -> String: return "%s %.1f" % [k, _heard[k]]))) if not told.is_empty() else ""])
		pipes = now
	_all_ms = ms_all.duplicate()
	ms_all.sort()
	var out := [ms_all[ms_all.size() / 2], ms_all[ms_all.size() * 99 / 100], ms_all[-1]]
	print("%s: %d frames, middle %.1f, 99th %.1f, longest %.1f ms" % [what, ms_all.size(), out[0], out[1], out[2]])
	return out


func _run() -> void:
	var opt := {"long": 25.0, "rest": 8.0, "blows": 6.0, "hour": 20.0}
	for a: String in OS.get_cmdline_user_args():
		if opt.has(a.get_slice("=", 0)):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1).to_float()
	_long = opt["long"]
	DirAccess.make_dir_recursive_absolute(_out)
	if DisplayServer.get_name() != "headless":
		await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	_menu().call("start_new_game_flow", 1)
	await _seconds(1.0)
	_menu().call("launch_new_world")
	await _until(func() -> bool: return _valley() != null, 120.0)
	await _until(func() -> bool: return not bool(_launcher.call(&"is_veiled")), 300.0)
	await _seconds(8.0)
	var lv := _valley() as LivingValley
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
	await _seconds(20.0)                      # the inn is built behind play
	var ck := lv.living_clock as LivingClock         # by day most of the regulars are out: he comes in the evening
	var wait_min := posmod(roundi(opt["hour"] * 60.0) - ck._tick(), 1440)
	ck.advance_minutes(wait_min)
	await _until(func() -> bool: return ck.pending_jobs().is_empty() and not ck.passing(), 60.0)
	ck.rig.set_hour(posmod(ck._tick(), 1440) / 60.0, false)
	ck._last_run_minutes = ck.rig.get_run_minutes()
	ck.settle(0)
	await _seconds(4.0)
	print("EVENING day %d, %.2f h" % [ck._tick() / 1440, ck.rig.get_hour()])
	_mark_all()
	await _watch("SQUARE at rest", opt["rest"])
	var door := FlagonDoor.of(lv)
	(lv.world as ValleyWorld).teleport_player(lv.player_actor, (door.entry()["outside"] as Vector3) + Vector3(0, 0.05, 0))
	await _seconds(1.0)
	door.enter()
	await _until(func() -> bool: return String(_launcher.get(&"active_scene_id")) == "inn", 120.0)
	await _until(func() -> bool: return not bool(_launcher.call(&"is_veiled")), 60.0)
	var inn := current_scene if current_scene != null and current_scene.get(&"bubble") != null else _find_inn(root)
	if inn == null:
		print("INN BLOW FAIL no inn")
		quit(1)
		return
	await _watch("INN first seconds", 4.0)
	await _watch("INN at rest", opt["rest"])
	var bubble: Object = inn.get(&"bubble")
	var me: RigActor = (inn.get(&"pc") as PlayerController).actor
	var npcs: Dictionary = bubble.get(&"npcs")
	_clock_on(bubble.get(&"deed_recorded"), 1)
	for id: int in npcs:
		_clock_on((npcs[id] as RigActor).hit_taken, 1)
	var ids: Array = npcs.keys().filter(func(id: int) -> bool: return npcs[id].call(&"is_present") and not npcs[id].is_down() and StringName(npcs[id].get(&"sitting")) != &"")
	print("INN BLOW %d people sit there; %s" % [ids.size(), ", ".join(npcs.keys().map(func(id: int) -> String: return "%s %s" % [npcs[id].name, npcs[id].get(&"mode")]))])
	if ids.is_empty():
		print("INN BLOW FAIL nobody to strike")
	for k in mini(int(opt["blows"]), ids.size() * 3):
		var v: RigActor = npcs[ids[k / 3]]
		if v.is_down():
			continue
		var d := Vector3(sin(v.rotation.y), 0.0, cos(v.rotation.y))
		if k % 3 == 0:
			me.global_position = v.global_position + d.rotated(Vector3.UP, PI * 0.5) * 1.1 + Vector3.UP * 0.05
		var to := v.global_position - me.global_position
		me.set(&"face_yaw", atan2(to.x, to.z))
		me.rotation.y = atan2(to.x, to.z)
		await _seconds(0.4)
		var hits := [0]
		v.hit_taken.connect(func(_i: Dictionary) -> void: hits[0] += 1, CONNECT_ONE_SHOT)
		me.command(&"attack_press", {"dir": &"right" if k % 2 == 0 else &"left"})
		me.command(&"attack_release")
		await _watch("BLOW %d at %s" % [k + 1, String(v.name)], 2.5)
		print("   it %s; hp %.0f; first frames ms %s" % ["landed" if hits[0] > 0 else "MISSED", v.vitals.hp, _all_ms.slice(0, 60).filter(func(x: float) -> bool: return x > 12.0).map(func(x: float) -> float: return snappedf(x, 0.1))])
	await _watch("INN after the blows", opt["rest"])
	print("INN BLOW DONE")
	OS.kill(OS.get_process_id())


func _find_inn(n: Node) -> Node:
	if n.get(&"bubble") != null and n.get(&"pc") != null:
		return n
	for c: Node in n.get_children():
		var r := _find_inn(c)
		if r != null:
			return r
	return null
