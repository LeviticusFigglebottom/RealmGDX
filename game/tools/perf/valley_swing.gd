extends SceneTree
## What a swing costs in the walked valley: in the air and at a straw man, third person and first. First plain times (every frame of the swing,
## how many physics steps it held, how long they and the script's own turn took, pipelines made), then, when the run has a debugger
## (`-d`), the same swings again under the engine's script profiler, which names the functions: "swing" against "still".
##   yes c | godot -d --path game --resolution 1280x720 --script res://tools/perf/valley_swing.gd [-- only=tp]
## It asks nothing that an older build does not have, so the same file measures any of them.

const LJ := preload("res://tests/life/life_journey.gd")
const PIPES := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

var v: LivingValley
var rows: Array = []
var on := false
var _last := 0
var _steps := 0
var _pipes_was := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _physics_process(_d: float) -> bool:
	_steps += 1
	return false


func _pipes() -> int:
	var n := 0
	for p: int in PIPES:
		n += int(Performance.get_monitor(p as Performance.Monitor))
	return n


func _process(_d: float) -> bool:
	var t := Time.get_ticks_usec()
	if on:
		var p := _pipes()
		rows.append([(t - _last) / 1000.0, _steps, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, p - _pipes_was, v.player_actor.fsm.state])
		_pipes_was = p
	_last = t
	_steps = 0
	return false


func _f(n: int) -> void:
	for i in n:
		await physics_frame


func _tell(what: String) -> void:
	var ms := rows.map(func(r: Array) -> float: return r[0])
	ms.sort()
	var worst := rows.duplicate()
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("VS %-34s %3d frames, middle %5.1f, longest: %s" % [what, ms.size(), ms[ms.size() / 2], "; ".join(worst.slice(0, 5).map(func(r: Array) -> String:
		return "%.0f ms (%d steps, %.0f a step, script %.0f, %d pipes, state %d)" % r))])


func _blow() -> void:
	v.player_actor.vitals.stamina = v.player_actor.vitals.max_stamina
	Input.action_press(&"attack")
	await _f(3)
	Input.action_release(&"attack")
	var swung := false
	for i in 100:
		await physics_frame
		swung = swung or v.player_actor.fsm.is_attack()
		if swung and not v.player_actor.fsm.is_attack():
			break
	if not swung:
		print("VS NO SWING, state ", v.player_actor.fsm.state, " modal ", v._is_any_modal_open())
	await _f(20)


func _clear() -> void:
	for k in 5:
		if not v._is_any_modal_open():
			return
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ESCAPE
			e.physical_keycode = KEY_ESCAPE
			e.pressed = down
			Input.parse_input_event(e)
			for i in 4:
				await process_frame


func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
	var j: Dictionary = await LJ.begin(self, "valley_swing")
	v = j.get("v")
	if v == null:
		print("VS FAIL ", j.get("error"))
		quit(1)
		return
	for i in 900:
		await process_frame
	await _clear()
	v.player_ctrl.set(&"force_captured_input_for_test", true)
	v.player_ctrl.set(&"mouse_owner", null)
	var air := v.player_actor.global_position
	var straw := Vector3.INF
	for t: Dictionary in v.combat_encounters.get_lock_on_candidates(0, false):
		if String(t["id"]).begins_with("dummy") and (straw == Vector3.INF or air.distance_to(t["point"]) < air.distance_to(straw)):
			straw = t["point"]
	print("VS armed ", v.player_actor.weapon != null, " ", v.player_actor.weapon.get_meta(&"model", v.player_actor.weapon.get_meta(&"archetype", "?")) if v.player_actor.weapon != null else "", " straw at ", straw, " residents ", v.ai_director.residents.agents.size() if v.ai_director != null and v.ai_director.residents != null else -1)
	var turns: Array = [["plain", 3]]
	if EngineDebugger.is_active():
		turns.append(["profiled", 2])
	for turn: Array in turns:
		for view: StringName in [&"tp", &"fp"]:
			if only != "" and String(view) != only:
				continue
			v.player_ctrl.set_view(view)
			for at: String in ["air", "straw"]:
				if at == "straw" and straw == Vector3.INF:
					continue
				if at == "air":
					LJ.stand(v, air)
				else:
					LJ.stand(v, straw + Vector3(1.1, 0.0, 0.0), straw)
					v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI
				await _f(90)
				var what := "%s %s %s" % [turn[0], view, at]
				if turn[0] == "profiled":
					EngineDebugger.profiler_enable(&"scripts", true)
				rows = []
				_pipes_was = _pipes()
				on = true
				await _f(60)
				on = false
				if turn[0] == "profiled":
					print("VS PROFILE still ", what)
					EngineDebugger.profiler_enable(&"scripts", false)
					print("VS PROFILE END")
				_tell(what + " still")
				if turn[0] == "profiled":
					EngineDebugger.profiler_enable(&"scripts", true)
				for k in int(turn[1]):
					rows = []
					_pipes_was = _pipes()
					on = true
					await _blow()
					on = false
					_tell("%s blow %d" % [what, k + 1])
				if turn[0] == "profiled":
					print("VS PROFILE swing ", what)
					EngineDebugger.profiler_enable(&"scripts", false)
					print("VS PROFILE END")
	print("VS DONE")
	OS.kill(OS.get_process_id())
