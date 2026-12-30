extends SceneTree
## What a swing costs in the walked valley: in the air and at a straw man, third person and first. First plain times (every frame of the swing,
## how many physics steps it held, how long they and the script's own turn took, pipelines made), then, when the run has a debugger
## (`-d`), the same swings again under the engine's script profiler, which names the functions: "swing" against "still".
##   yes c | godot -d --path game --resolution 1280x720 --script res://tools/perf/valley_swing.gd [-- only=tp]
## It asks nothing that an older build does not have, so the same file measures any of them.

const LJ := preload("res://tests/life/life_journey.gd")
const PIPES := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

var v: LivingValley
var _rig: Script = load("res://actors/player/rig_actor.gd")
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
		rows.append([(t - _last) / 1000.0, _steps, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, p - _pipes_was, v.player_actor.fsm.state, _clocks()])
		_pipes_was = p
	_last = t
	_steps = 0
	return false


## What the clocks in the code say of the frame just over (a build with RigActor.PROF, put in for the measuring), dearest first.
func _clocks() -> String:
	var pr: Variant = _rig.get(&"PROF")
	if not (pr is Dictionary) or (pr as Dictionary).is_empty():
		return ""
	var ks: Array = (pr as Dictionary).keys().filter(func(k: String) -> bool: return pr[k][0] > 1000 or pr[k][1] > 40)
	ks.sort_custom(func(a: String, b: String) -> bool: return pr[a][0] > pr[b][0])
	var t := ", ".join(ks.slice(0, 24).map(func(k: String) -> String: return "%s %.1f/%d" % [k.strip_edges(), pr[k][0] / 1000.0, pr[k][1]]))
	(pr as Dictionary).clear()
	return t


func _f(n: int) -> void:
	for i in n:
		await physics_frame


func _tell(what: String) -> void:
	var ms := rows.map(func(r: Array) -> float: return r[0])
	ms.sort()
	var worst := rows.duplicate()
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("VS %-34s %3d frames, middle %5.1f, longest: %s" % [what, ms.size(), ms[ms.size() / 2], "; ".join(worst.slice(0, 5).map(func(r: Array) -> String:
		return "%.0f ms (%d steps, %.0f a step, script %.0f, %d pipes, state %d)" % r.slice(0, 6)))])
	for r: Array in worst.slice(0, 2):
		if String(r[6]) != "" and r[0] > 25.0:
			print("VS    %.0f ms: %s" % [r[0], r[6]])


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
			e.keycode = OS.find_keycode_from_string("Escape")
			e.physical_keycode = OS.find_keycode_from_string("Escape")
			e.pressed = down
			Input.parse_input_event(e)
			for i in 4:
				await process_frame


## He fights `n` outlaws in the open for `secs` seconds: he strikes again and again, they do as their brains bid them.
func _fight(what: String, at: Vector3, n: int, secs: float) -> void:
	var enc := v.combat_encounters
	LJ.stand(v, at)
	await _f(30)
	for k in n:
		var way := Vector3(sin(TAU * k / n), 0.0, cos(TAU * k / n))
		enc.spawn_battle_fighter({"id": "vs_%d" % k, "display_name": "Outlaw", "kind": "bandit", "faction": "x", "archetype": ["arming_sword", "ash_spear", "flanged_mace"][k % 3],
			"material_tier": "iron", "shield_kind": "", "hp": 4000.0, "poise": 400.0, "armor_dr": 0.0, "attack_damage": 4.0, "attack_poise": 1.0,
			"windup_sec": 0.45, "active_sec": 0.15, "recover_sec": 0.5, "move_speed": 3.0, "pos": LJ.ground(v, at + way * 3.0), "side": "b",
			"brain_id": "bandit_skirmisher", "with_trail": false})
		var man: Dictionary = enc._fighters[-1]
		man["aggro"] = true
		man["state"] = "chase"
	await _f(90)                       # (the bodies are built: that is another matter)
	rows = []
	_pipes_was = _pipes()
	on = true
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	var blows := 0
	while Time.get_ticks_msec() < end:
		var a := v.player_actor
		a.vitals.hp = a.vitals.max_hp
		a.vitals.stamina = a.vitals.max_stamina
		if not a.fsm.is_attack():
			LJ.face(v, enc._fighters[-1 - blows % n]["pos"])
			v.player_ctrl.cam_yaw = a.face_yaw + PI
			Input.action_press(&"attack")
			await _f(3)
			Input.action_release(&"attack")
			blows += 1
		await _f(6)
	on = false
	_tell("%s, %d blows" % [what, blows])
	var over := [0, 0, 0]
	for row: Array in rows:
		for i in 3:
			over[i] += int(row[0] > [33.4, 50.0, 80.0][i])
	print("VS    %s: frames over 33/50/80 ms: %s" % [what, over])
	for k in n:
		enc.remove_battle_fighter("vs_%d" % k)
	await _f(60)


func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
		elif a == "old=1":                      # as it was: the edge planned twice a tick, every step of the way gone through
			for sw: String in ["edge_once", "way_known", "steps_known"]:
				if _rig.get(sw) != null:
					_rig.set(sw, false)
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
	if EngineDebugger.is_active() and only != "plain":
		turns.append(["profiled", 2])
	if only == "fight":
		turns = []
	for turn: Array in turns:
		for view: StringName in [&"tp", &"fp"]:
			if only in ["tp", "fp"] and String(view) != only:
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
	for view: StringName in [&"tp", &"fp"]:
		v.player_ctrl.set_view(view)
		for n: int in [1, 6]:
			await _fight("%s against %d" % [view, n], air, n, 10.0)
	print("VS DONE")
	OS.kill(OS.get_process_id())
