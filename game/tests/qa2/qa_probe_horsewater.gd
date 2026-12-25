extends SceneTree
## QA probe on Z's batch: Bramble ridden into the millpond and the river, by keys: does she come out again? New
## Journey's buttons, "saddle" at the stable, W held toward the water, then eight directions for 4 s each (walking, then
## at a gallop with Shift), then a jump, then the interact key (dismount) and out on foot.
##   godot --headless --path game --script res://tests/qa2/qa_probe_horsewater.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func hold(dir: Vector3, sec: float, extra: Array = []) -> float:
	var a := p.v.player_actor.global_position
	p.v.player_ctrl.cam_yaw = atan2(-dir.x, -dir.z)
	Input.action_press(&"move_forward")
	for e: StringName in extra:
		Input.action_press(e)
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		p.v.player_ctrl.cam_yaw = atan2(-dir.x, -dir.z)
		await physics_frame
	Input.action_release(&"move_forward")
	for e: StringName in extra:
		Input.action_release(e)
	await p.frames(3)
	return Vector2(p.v.player_actor.global_position.x - a.x, p.v.player_actor.global_position.z - a.z).length()


func here() -> String:
	var g := p.v.player_actor.global_position
	return "mounted %s in water %s (%.1f,%.2f,%.1f) ground %.2f HUD '%s'" % [str(ValleyMounts.of(p.v).is_mounted(0)), str(p.v.player_actor.in_water), g.x, g.y, g.z, float(p.v.world.landscape.ground_y_at(g.x, g.z)), p.hud_prompt()]


func _run() -> void:
	p = QP.new(self, "horsewater")
	if not bool((await p.boot("sandbox")).get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	await p.visit(["side:mounts"], [["saddle"]], "the stable")
	print("[horse] after the stable: %s" % here())
	var mo := ValleyMounts.of(p.v)
	if not mo.owns_horse(0):
		mo.grant_horse(0, "bramble", "earned")          # not a player act: he would earn or buy her first
		print("[horse] HARNESS gave him the horse")
		await p.visit(["side:mounts"], [["saddle"]], "the stable")
	await p.frames(180)
	for i in 5:
		if mo.is_mounted(0):
			break
		await p.run_to(mo.body(0).global_position, 1.4)
		QP.LJ.face(p.v, mo.body(0).global_position)
		await p.frames(10)
		print("[horse] beside her: %s" % here())
		await p.press(&"interact")
		await p.frames(60)
	if not mo.is_mounted(0):
		print("[horse] NOT MOUNTED, giving up")
		quit(1)
		return
	print("[horse] in the saddle? %s" % here())
	for goal: Vector3 in [Vector3(-70, 0, 28), Vector3(-60, 0, 60)]:
		for i in 14:
			var g := p.v.player_actor.global_position
			await hold((goal - Vector3(g.x, 0, g.z)).normalized(), 2.0)
			if Vector2(goal.x - p.v.player_actor.global_position.x, goal.z - p.v.player_actor.global_position.z).length() < 4.0:
				break
		print("[horse] toward (%.0f,%.0f): %s" % [goal.x, goal.z, here()])
		var best := 0.0
		for gait: Array in [[], [&"sprint"], [&"jump"]]:
			for k in 8:
				var d := Vector3(sin(TAU * k / 8.0), 0, cos(TAU * k / 8.0))
				var b := p.v.player_actor.global_position
				var m := await hold(d, 4.0, gait)
				best = maxf(best, m)
				print("[horse]    %s dir (%.1f,%.1f): %.1f m, from (%.1f,%.2f,%.1f) to %s" % [str(gait), d.x, d.z, m, b.x, b.y, b.z, here()])
			if best > 12.0:
				break
	await p.press(&"interact")
	await p.frames(40)
	print("[horse] E: %s" % here())
	for k in 4:
		var d2 := Vector3(sin(TAU * k / 4.0), 0, cos(TAU * k / 4.0))
		print("[horse]    on foot (%.0f,%.0f): %.1f m, now %s" % [d2.x, d2.z, await hold(d2, 4.0), here()])
	quit(0)
