extends SceneTree
## QA play 2, round 3 (AUDIT_2), item 3 check of qa_play_erule's grid: at each spot where the grid saw E act with no
## words (user args: x,z pairs after `--`, e.g. `-- 10,40 15,40`), the player WALKS there by keys (W held, camera
## turned; stepped only where stuck), stands still for 1 s, faces north (as the grid did), reads the HUD, waits
## another 0.5 s and reads it again, then presses E. Logged: HUD words before, what opened. A spot counts as silent
## only if the HUD showed no words for the whole 1.5 s and E opened something.
##   godot --headless --path game --script res://tests/qa2/qa_play_erule2.gd -- 10,40 15,40
const QP := preload("res://tests/qa2/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	p = QP.new(self, "erule2")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	var spots: Array = []
	for a: String in OS.get_cmdline_user_args():
		if a.contains(","):
			spots.append(Vector3(float(a.get_slice(",", 0)), 0.0, float(a.get_slice(",", 1))))
	var silent := 0
	var tried := 0
	var rows: Array = []
	for s: Vector3 in spots:
		await p.run_to(s, 0.0)
		p.v.player_actor.face_yaw = 0.0
		if p.v.player_ctrl != null:
			p.v.player_ctrl.cam_yaw = 0.0
		var seen := {}
		for k in 9:
			await p.frames(10)
			seen[p.hud_prompt()] = true
		var said := p.hud_prompt()
		var r := await p.e_probe("spot (%.0f,%.0f) stood at %s" % [s.x, s.z, str(p.v.player_actor.global_position)])
		tried += 1
		var quiet: bool = seen.size() == 1 and seen.has("")
		if quiet and bool(r.acted):
			silent += 1
		rows.append({"spot": "(%.0f,%.0f)" % [s.x, s.z], "hud_seen": seen.keys(), "opened": "%s %s" % [String(r.modal), String(r.card)], "silent": quiet and bool(r.acted)})
		await p.close_all()
	# Item 8 (N fix-time): the wait key anywhere in the valley.
	await p.run_to(Vector3(-6.0, 0.0, -18.0))
	var t0 := p.tick()
	await p.press(&"rest_wait")
	await p.frames(6)
	var wc := p.read_card()
	p.log_row("market cross", p.hud_prompt(), "key rest_wait", "card '%s' (clock %+d)" % [String(wc.get("title", "")), p.tick() - t0], {"card": wc})
	var got := await p.click_choice(["hour"])
	await p.frames(10)
	p.log_row("market cross", "", "click " + got, "clock %+d, now %s" % [p.tick() - t0, p.clock()])
	await p.close_all()
	await p.press(&"rest_wait")
	await p.frames(6)
	var wc2 := p.read_card()
	p.log_row("market cross", "", "key rest_wait again", "card '%s'" % String(wc2.get("title", "")), {"card": wc2})
	var got2 := await p.click_choice(["dusk", "midday", "light", "until"])
	await p.frames(10)
	p.log_row("market cross", "", "click " + got2, "clock %+d, now %s" % [p.tick() - t0, p.clock()])
	await p.close_all()
	print("[erule2] RESULT tried %d silent %d %s" % [tried, silent, JSON.stringify(rows)])
	await p.finish({"rows": rows, "silent": silent})
	quit(0)
