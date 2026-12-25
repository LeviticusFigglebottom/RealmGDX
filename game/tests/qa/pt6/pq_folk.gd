extends "res://tests/qa/pt2/pt_firsthour.gd"
## QA AUDIT_6, the lead's point 2: from the first minute he talks to everybody on his way to the Flagon, before Marta's welcome.
## Whoever he stops before: does a prompt come, after how long, does E open words, what are they? He walks up by keys, stops at
## 1.6 m, waits up to 2 s. n=<people> seed=N. What he meets that is no person (systems) is listed with its minute.
var n_max := 14
var last_said := ""
var tally := {"asked": 0, "answered": 0, "no_prompt": 0, "other_prompt": 0, "gone": 0}


func name_of(o: Dictionary) -> String:
	return str(o.get("name", o.get("display_name", o.get("key", o.get("id", "?")))))


func _run() -> void:
	var seed_v := 1
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("n="):
			n_max = int(s.trim_prefix("n="))
	p = PT.new(self, "folk")
	if not await p.boot_clicks("", seed_v):
		quit(1)
		return
	var ta := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(p.v) and Time.get_ticks_msec() - ta < 20000:
		await p.idle(0.2)
	print("[folk] the question asked: %s" % str(ValleyOrientation.is_asking(p.v)))
	await p.key("ENTER")
	await p.idle(1.0)
	print("[folk] arrival %s goal '%s'" % [p.clock_str(), p.goal()])
	var done := {}
	var first := true
	for _k in n_max * 2:
		if int(tally.asked) >= n_max:
			break
		var best := {}
		var bd := 60.0
		for o: Dictionary in p.v._deeds_presenter().observers():
			var d := p.v.player_actor.global_position.distance_to(o.pos)
			if not done.has(str(o.id)) and d < bd:
				bd = d
				best = o
		if best.is_empty():
			break
		if first:
			print("[folk] an observer's keys: %s" % str(best.keys()))
			first = false
		done[str(best.id)] = true
		await one(best)
	print("[folk] TALLY %s; goal '%s'; step '%s'" % [str(tally), p.goal(), step()])
	print("[folk] prompts in order %s" % JSON.stringify(p.prompt_log))
	print("[folk] notices %s" % JSON.stringify(p.toasts))
	print("[folk] names %s" % JSON.stringify(p.names_by_bin()))
	p.print_bins()
	print("[folk] stuck %s" % JSON.stringify(p.stuck_spots))
	print("[folk] errors %d %s" % [p.trap.count, str(p.trap.lines).left(900)])
	quit(0)


## Every text on the screen now, whatever draws it.
func on_screen() -> Array:
	var out: Array = []
	for c: Node in root.find_children("*", "Control", true, false):
		if not (c as Control).is_visible_in_tree():
			continue
		var t := ""
		if c is Label or c is Button:
			t = String(c.get("text"))
		elif c is RichTextLabel:
			t = (c as RichTextLabel).get_parsed_text()
		t = t.strip_edges().replace("\n", " ")
		if t.length() > 1 and not out.has(t):
			out.append(t)
	return out


func where_now(id: String) -> Vector3:
	for o: Dictionary in p.v._deeds_presenter().observers():
		if str(o.id) == id:
			return o.pos
	return Vector3.INF


func one(o: Dictionary) -> void:
	var id := str(o.id)
	last_said = ""
	var via := ""
	var d := INF
	for _t in 4:                                  # people walk: up to him again
		var at := where_now(id)
		if at == Vector3.INF:
			break
		via = await p.go(at, 1.5, false)
		at = where_now(id)
		if at == Vector3.INF:
			break
		d = p.v.player_actor.global_position.distance_to(at)
		if d < 2.4:
			break
	if d > 3.0:
		tally.gone += 1
		print("[folk] %s: not reached (%.1f m, %s)" % [name_of(o), d, via])
		return
	tally.asked += 1
	var t := Time.get_ticks_msec()
	var pr := ""
	var others := {}
	while Time.get_ticks_msec() - t < 2500:
		var at2 := where_now(id)
		if at2 != Vector3.INF:
			p.look_at(at2)
		await p.idle(0.1)
		pr = p.hud_prompt()
		if pr.containsn("talk"):
			break
		if pr != "":
			others[pr] = true
	var ms := Time.get_ticks_msec() - t
	if pr == "":
		tally.no_prompt += 1
		print("[folk] %s [%s]: DUMB, no word on the HUD in %d ms at %.1f m; body near: %s" % [name_of(o), p.clock_str(), ms, d, str(p.v.interact_prompt())])
		return
	if not pr.containsn("talk"):
		tally.other_prompt += 1
	var was := on_screen()
	await p.key("E")
	await p.idle(1.6)
	var said := " | ".join(on_screen().filter(func(x: String) -> bool: return not was.has(x))).left(700)
	last_said = said
	var open := p.panel()
	if open != "":
		tally.answered += 1
	print("[folk] %s [%s] '%s' after %d ms (before it %s) -> panel '%s': %s" % [name_of(o), p.clock_str(), pr, ms, str(others.keys()), open, said])
	await p.close_all()
