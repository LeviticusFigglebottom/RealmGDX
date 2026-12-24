extends SceneTree
## QA play audit, round 3 (AUDIT_2): the FIRST-TIMER who reads nothing, against AUDIT_1 item 7's limits. New Journey
## by button clicks (Title -> New Journey -> Begin Journey; the seed typed 11, the way to begin left open), then keys
## only, as round 2's run B (qa_play_firsttimer60.gd): to the Flagon's door (the journal's first objective), E only
## under a prompt, the first button on every card, the panel keys at about 20 minutes, drifting round the town.
## Every ten played minutes the lib logs the goal line's exact words. After the hour: the counts per ten minutes
## (toasts on both channels, distinct prompts, keys, panels, new capitalised words and proper names, followers), the
## first 20 toasts and prompts, and the game's own pacing gate (ValleyFirstHour: held, dropped). Then on to 5 h and
## toward 30 h: by day the same drift; at night the Flagon under the rest's words (the game's own prompt).
##
## Run: godot --headless --path game --script res://tests/qa/qa_play_firsttimer3.gd   (about 35 min)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const FT := preload("res://tests/qa/qa_play_firsttimer.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func gate_line(p: QP) -> String:
	var fh := p.v.get_node_or_null("ValleyFirstHour")
	if fh == null:
		return "(no ValleyFirstHour)"
	return "gate: shown %d, held %d, dropped %d, queue %d, names on screen %d" % [(fh.get(&"shown") as Array).size(), int(fh.get(&"held")),
		int(fh.get(&"dropped")), (fh.get(&"queue") as Array).size(), (fh.get(&"name_log") as Array).size()]


func hour_report(p: QP, label: String) -> void:
	p.log_row("SAMPLE %s" % label, "played %d | GOAL '%s' | purse %d hp %d | quests %s | followers %d %s | %s" % [p.played_min(), p.goal(), p.purse(),
		roundi(p.v.player_actor.hp), str(p.quests()), p.followers.size(), str(p.followers.map(func(f: Dictionary) -> String: return "%s %s" % [f.at, f.text])), gate_line(p)])


func _run() -> void:
	var p := QP.new(self, "firsttimer3")
	var wall := Time.get_ticks_msec()
	if not await p.boot_clicks(""):
		quit(1)
		return
	p.log_row("arrive (clicks: New Journey, Begin Journey)", "GOAL '%s' | toasts so far %d | %s" % [p.goal(), p.toasts.size(), gate_line(p)])
	p.doing = "standing at the arrival spot, reading nothing"
	await p.idle(4.0)
	p.log_row("stand 4 s at arrival", "prompt '%s' GOAL '%s'" % [p.hud_prompt(), p.goal()])
	p.doing = "to the Flagon's door (the first quest)"
	var via := await p.go(Vector3(-22, 0, -14.4), 2.0)
	p.log_row("at the Flagon forecourt", "HUD '%s', pick '%s', GOAL '%s'" % [p.hud_prompt(), p.v.interact_prompt(), p.goal()], via)
	if p.hud_prompt() != "":
		await p.use_prompt(QP.first_choice, "(the quest's door)", 2)
	else:
		# E with no words on the HUD (round 2 run A slept 12 h here): the E rule says nothing must happen.
		var t0 := p.tick()
		var c0 := p.purse()
		await p.key("E")
		await p.frames(10)
		p.log_row("E at the quest's door with NO prompt", "clock %+d purse %+d panel '%s'" % [p.tick() - t0, p.purse() - c0, p.panel()], "key")
		await p.close_all()
	while p.played_min() < 20:
		await p.roam(FT.TOWN.slice(0, 4), 20, QP.first_choice, 40.0)
	for k: String in ["I", "J", "M", "K", "F1", "L"]:
		await p.peek_panel(k)
	await p.key("F1")
	var g := 0
	while p.played_min() < 60 and g < 5:
		g += 1
		await p.roam(FT.TOWN, 60, QP.first_choice, 120.0)
	hour_report(p, "1h")
	p.print_bins()
	print("  FIRST 20 TOASTS:")
	for i in mini(20, p.toasts.size()):
		var t: Dictionary = p.toasts[i]
		print("   T%02d [%s +%dm %s] %s" % [i + 1, String(t.at), int(t.played), String(t.get("ch", "")), String(t.text)])
	print("  FIRST 20 PROMPTS:")
	for i in mini(20, p.prompt_log.size()):
		var t: Dictionary = p.prompt_log[i]
		print("   P%02d [%s +%dm] %s" % [i + 1, String(t.at), int(t.played), String(t.text)])
	print("  GOAL LOG: %s" % JSON.stringify(p.goal_log))
	print("  goal hidden %d of %d free frames" % [p.goal_hidden_frames, p.goal_frames])
	# Hours 1-5: keep drifting; sleep when the night comes, under the rest's words.
	while p.played_min() < 300 and Time.get_ticks_msec() - wall < 1500000:
		var m := posmod(p.tick(), 1440)
		if m >= 22 * 60 or m < 5 * 60:
			var slept := await p.sleep_flagon("(night)")
			if slept <= 0:
				await p.roam(FT.TOWN, p.played_min() + 30, QP.first_choice, 45.0)
			continue
		await p.roam(FT.TOWN, mini(300, p.played_min() + 60), QP.first_choice, 90.0)
	hour_report(p, "5h")
	# Toward 30 h: days of the same; nights at the Flagon.
	var guard := 0
	while p.played_min() < 1800 and guard < 40 and Time.get_ticks_msec() - wall < 3000000:
		guard += 1
		var m := posmod(p.tick(), 1440)
		if m >= 22 * 60 or m < 5 * 60:
			var slept := await p.sleep_flagon("(night)")
			if slept <= 0:
				await p.roam(FT.TOWN, p.played_min() + 30, QP.first_choice, 45.0)
			continue
		await p.roam(FT.TOWN, mini(1800, p.played_min() + 90), QP.first_choice, 130.0)
	hour_report(p, "end")
	await p.key("F5")
	await p.frames(5)
	p.log_row("quick save F5", "")
	p.print_bins()
	print("  toast repeats: " + str(p.summary().toast_repeats))
	print("  prompts seen: " + str(p.prompts_seen))
	print("  stuck spots: %s" % JSON.stringify(p.stuck_spots))
	print("  hitches (%d): %s" % [p.hitches.size(), JSON.stringify(p.hitches)])
	print("  loads: %s" % JSON.stringify(p.loads))
	print("  keys: " + str(p.keys_used) + " panels: " + str(p.panels_seen) + " how: " + str(p.how))
	print("  errors %d warn %d: %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.write_json()
	await p.finish()
	quit(0)
