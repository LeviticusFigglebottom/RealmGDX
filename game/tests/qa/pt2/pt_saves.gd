extends SceneTree
## QA playtest 2: F5 and F9 (and the pause menu's way out, then Continue) at awkward moments, by keys: walking, right
## after V (first person), in a talk, on a panel, swimming, in mid-spar, in the barrow, riding, lying down beaten.
## Run: godot --headless --path game --script res://tests/qa/pt2/pt_saves.gd [-- part=a|b]
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT
var table: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## F5 now, go on for `after` seconds, F9; both states side by side.
func trial(what: String, after := 3.0) -> void:
	var s0 := p.body_state()
	var e0 := p.trap.count
	var said: String = await p.save_key()
	await p.idle(after)
	var s1 := p.body_state()
	var back: String = await p.load_key()
	await p.idle(2.0)
	var s2 := p.body_state()
	var diffs: Array = []
	for k: String in s0:
		if str(s0[k]) != str(s2[k]):
			diffs.append("%s %s -> %s" % [k, str(s0[k]), str(s2[k])])
	var walked := 0.0
	await p.close_all()
	if not p.v.player_actor.is_down():
		var from := p.v.player_actor.global_position
		for d: Vector3 in [Vector3(5, 0, 0), Vector3(-5, 0, 0), Vector3(0, 0, 5)]:
			await p.walk_keys(from + d, 1.0, 3.0)
			walked = maxf(walked, from.distance_to(p.v.player_actor.global_position))
	var row := {"what": what, "save_said": said, "load_said": back, "at_save": s0, "before_load": s1, "after_load": s2, "changed": diffs, "can_walk_m": snappedf(walked, 0.1), "errors": p.trap.count - e0}
	table.append(row)
	p.log_row("SAVE/LOAD: " + what, JSON.stringify(row), "key")


func menu_and_back(what: String) -> void:
	var s0 := p.body_state()
	var launcher: RealmLauncher = p.j.launcher
	await p.close_all()
	await p.key("ESC")
	await p.frames(10)
	var pm: Node = p.v.pause_menu
	var btns: Array = []
	if pm != null:
		btns = pm.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree())
	print("    pause menu buttons: %s" % str(btns.map(func(b: Button) -> String: return "%s='%s'" % [b.name, b.text])))
	var ret: Button = null
	for b: Button in btns:
		if b.text.containsn("title") or b.text.containsn("menu"):
			ret = b
	if ret == null:
		p.log_row("menu and back: " + what, "no way to the title among the pause menu's buttons", "key")
		return
	ret.pressed.emit()
	for _i in 60:
		await process_frame
	var menu := launcher.menu_node
	var seen: Array = menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree()).map(func(b: Button) -> String: return "%s='%s'%s" % [b.name, b.text.left(30), " (off)" if b.disabled else ""])
	print("    on the title: %s" % str(seen))
	var cont := menu.find_child("ContinueButton", true, false) as Button
	if cont == null or cont.disabled:
		table.append({"what": "title and Continue: " + what, "result": "no Continue button to press", "buttons": seen})
		return
	var t := Time.get_ticks_msec()
	cont.pressed.emit()
	for _i in 600:
		await process_frame
		if launcher.active_world is LivingValley and (launcher.active_world as LivingValley)._ready_done:
			break
	p.v = launcher.active_world as LivingValley
	if p.v == null:
		table.append({"what": "title and Continue: " + what, "result": "Continue brought no world"})
		quit(1)
		return
	for _i in 60:
		await process_frame
	var s2 := p.body_state()
	var diffs: Array = []
	for k: String in s0:
		if str(s0[k]) != str(s2[k]):
			diffs.append("%s %s -> %s" % [k, str(s0[k]), str(s2[k])])
	var row := {"what": "title and Continue: " + what, "ms": Time.get_ticks_msec() - t, "at_leaving": s0, "after": s2, "changed": diffs}
	table.append(row)
	p.log_row("TITLE AND CONTINUE: " + what, JSON.stringify(row), "click")


func _run() -> void:
	var part := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.trim_prefix("part=")
	p = PT.new(self, "saves_" + (part if part != "" else "all"))
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	if part in ["", "a"]:
		await p.walk_keys(p.v.player_actor.global_position + Vector3(8, 0, 0), 1.0, 6.0)
		await trial("standing in the open")
		await p.key("V")
		await trial("right after V (the view just changed)", 0.2)
		p.log_row("the view after loading", str(p.v.player_ctrl.view))
		# in a talk
		var al: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
		var who := ValleyTalk.of(p.v)
		var best := Vector3.INF
		var ai: Variant = p.v.ai_director
		if ai != null and ai.residents != null:
			for k: String in ai.residents.by_key:
				var ag: Variant = ai.residents.by_key[k]
				if int(ag.phase) == 0 and p.v.player_actor.global_position.distance_to(ag.pos) < p.v.player_actor.global_position.distance_to(best):
					best = ag.pos
		if best != Vector3.INF:
			var via := await p.go(best, 1.4)
			await p.frames(10)
			p.log_row("by a resident", "HUD '%s'" % p.hud_prompt(), via)
			await p.key("E")
			await p.frames(20)
			p.log_row("E", "talk open %s" % str(who.is_open()))
			await trial("in a talk")
			await p.close_all()
		await p.key("I")
		await p.frames(6)
		await trial("with the inventory open")
		await p.close_all()
		await p.key("SPACE")
		await trial("in the air (jump, then F5)", 0.5)
		await p.go(al.get("pos", Vector3.ZERO), 2.0)
		await p.key("E")
		await p.frames(20)
		var ids := p.card_ids()
		if not ids.is_empty():
			await p.press_card(PT.choose(ids, ["spar", "fight"], ["leave"]))
			await p.close_all()
		await p.duel("mash", 5.0, "Ser Aldric (start)", 14.0)
		await trial("in mid-spar", 1.0)
		await menu_and_back("from the yard")
	if part in ["", "b"]:
		await p.go(Vector3(-58, 0, 28), 2.0)
		await p.walk_keys(Vector3(-80, 0, 28), 2.0, 30.0)
		await p.idle(1.0)
		await trial("swimming in the millpond")
		await p.teleport(Vector3(13, 0, 15))
		await p.key("E")
		await p.frames(40)
		p.log_row("down the barrow", str(p.body_state()))
		await p.walk_keys(p.v.player_actor.global_position + Vector3(0, 0, 6), 1.0, 5.0)
		await trial("in the barrow")
		await menu_and_back("from inside the barrow")
		if p.v != null and p.v._in_dungeon:
			var nf := p.nearest_foe(80.0)
			if not nf.is_empty():
				await p.seek(nf["pos"], 3.0, 40.0)
				await p.duel("mash", 6.0, "in the barrow (start)", 12.0)
				await trial("in a fight in the barrow", 1.0)
		if p.v != null and p.v._in_dungeon:
			await p.key("E")
			await p.frames(40)
		var crag: Vector3 = p.v.world.watchtower_pos
		await p.teleport(Vector3(crag.x, 0, crag.z))
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 120000 and not p.v.player_actor.is_down():
			await p.idle(0.1)
		p.log_row("stood among the outlaws until beaten", str(p.body_state()))
		if p.v.player_actor.is_down():
			await trial("lying down, beaten", 0.2)
			await p.idle(6.0)
			p.log_row("six seconds later", str(p.body_state()))
	print("\nSAVES")
	for r: Dictionary in table:
		print("  %s\n     changed: %s | %s" % [r.what, str(r.get("changed", r.get("result", ""))), "walks %s m, errors %s, %s / %s" % [str(r.get("can_walk_m", "-")), str(r.get("errors", "-")), str(r.get("save_said", "")), str(r.get("load_said", ""))]])
	print("errors %d warnings %d %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	p.write_json()
	await p.finish()
	quit(0)
