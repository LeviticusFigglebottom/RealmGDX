extends "res://tests/qa/pt2/pt_lives.gd"
## QA row 9: a plot, by keys and card buttons, at the map table by the yard. way=<experience id> (ruler, guided...) or
## live=<words on the card of a life> (the "Who you are" page). Reads the table, opens "Plots against ...", starts one, finds a
## claimant, F5 and F9 in the middle, wins the court over, strikes. hush=1: stops after reading the page.
## HARNESS: buttons pressed by their signal; nights and hours by the inn's own card (ValleyRest) or, with skip=1, sleep_until_morning.
const TABLE := Vector3(-31.5, 0, -23.7)


func a(k: String, d := "") -> String:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with(k + "="):
			return s.trim_prefix(k + "=")
	return d


func the_card() -> Control:
	var c: Control = p.v.hud_orchestrator.interaction_card if p.v.hud_orchestrator != null else null
	return c if c != null and bool(c.call(&"is_open")) else null


func rows() -> Array:
	var out: Array = []
	if the_card() == null:
		return out
	for i in 48:
		var b: Button = the_card().call(&"choice_button_at", i) as Button
		if b != null and b.is_visible_in_tree():
			out.append({"id": String(b.get_meta(&"choice_id", "")), "text": b.text, "on": not b.disabled, "b": b})
	return out


func show_card(what: String) -> void:
	var out: Array = []
	if the_card() != null:
		for n: Node in the_card().find_children("*", "", true, false):
			if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
				if n is Label:
					out.append((n as Label).text)
				elif n is RichTextLabel:
					out.append((n as RichTextLabel).get_parsed_text())
				elif n is Button:
					out.append("[%s%s]" % [(n as Button).text, " (shut)" if (n as Button).disabled else ""])
	print("[plot] %s | %s | %s" % [p.clock_str(), what, " / ".join(out).replace("\n", " ").left(3200)])


func click(prefix: String) -> String:
	for r: Dictionary in rows():
		if String(r.id).begins_with(prefix) and bool(r.on):
			(r.b as Button).pressed.emit()
			await p.frames(6)
			print("[plot] clicked '%s' (%s)" % [String(r.text), String(r.id)])
			return String(r.id)
	return ""


func at_table() -> bool:
	for _t in 3:
		await p.close_all()
		await p.go(TABLE, 1.4)
		await p.key("E")
		await p.idle(0.8)
		if rows().any(func(r: Dictionary) -> bool: return String(r.id) == "realm_plots"):
			return true
		if the_card() != null:
			show_card("something else opened")
	return false


func open_plots(page := "") -> bool:
	if not await at_table():
		return false
	await click("realm_plots")
	if page != "":
		await click("plots_page:" + page)
	return true


func st() -> String:
	var s: Dictionary = p.v.session.plot_desk().state(p.v.local_slot)
	return "in_plot %s members %s claimant '%s' standing %s strike %s rising %s ruler '%s'" % [str(s.get("in_plot")), str(s.get("members")), str(s.get("claimant_name")), str(s.get("standing")), str(s.get("strike")), str(s.get("revolt")), str(s.get("ruler_name"))]


func _run() -> void:
	var who := a("live")
	var w := a("way", "ruler")
	p = PT.new(self, "plot_" + (who if who != "" else w).replace(" ", "_"))
	var ok := (await live_as(who)) if who != "" else (await p.boot_clicks(w, int(a("seed", "11"))))
	if not ok:
		print("[plot] not begun")
		quit(1)
		return
	await p.idle(3.0)
	look("on arrival", 1500)
	if not await at_table():
		print("[plot] the map table did not open: HUD '%s' at %s" % [p.hud_prompt(), p.place()])
	show_card("the map table")
	print("[plot] by the game's own books: %s" % st())
	await click("realm_plots")
	show_card("the plots page")
	if a("hush") == "1" or rows().filter(func(r: Dictionary) -> bool: return bool(r.on) and (String(r.id).begins_with("plot_start") or String(r.id).begins_with("plot_join"))).is_empty():
		print("[plot] no plot can be begun here")
		await click("plots_back")
		await click("realm_decrees")
		show_card("the decrees")
		await done()
		return
	var got := await click("plot_start")
	if got == "":
		got = await click("plot_join")
	await p.idle(1.0)
	show_card("after %s" % got)
	print("[plot] books: %s; toasts %s" % [st(), str(p.toasts.slice(-4))])
	if the_card() == null:
		await open_plots("claimant")
	show_card("the claimant's page")
	for _i in 4:
		var b := await click("plot_back:")
		if b == "":
			break
		await p.idle(0.8)
		show_card("after backing")
		print("[plot] books: %s" % st())
		if String(p.v.session.plot_desk().state(p.v.local_slot).get("claimant_name", "")) != "":
			break
		if the_card() == null and not await open_plots("claimant"):
			break
	await p.close_all()
	print("[plot] before the save: %s" % st())
	print("[plot] F5 %s" % await p.save_key())
	print("[plot] F9 %s" % await p.load_key())
	await p.idle(2.0)
	print("[plot] after the load: %s" % st())
	for day in int(a("days", "3")):
		if not await open_plots("court"):
			print("[plot] the table is shut to him on day %d: %s" % [day, st()])
			break
		show_card("the court's page, visit %d" % day)
		for _w in 3:
			var c := await click("plot_win_persuade:")
			if c == "":
				break
			await p.idle(0.8)
			show_card("after it")
			if the_card() == null and not await open_plots("court"):
				break
		print("[plot] books: %s" % st())
		await p.close_all()
		ValleyOrientation.sleep_until_morning(p.v)        # HARNESS
		await p.idle(2.5)
		look("the morning")
		await p.close_all()
	if await open_plots("blow"):
		show_card("the blow's page")
		var hit := await click("plot_strike")
		if hit == "":
			hit = await click("plot_revolt")
		await p.idle(2.0)
		show_card("after the blow")
		print("[plot] books: %s; last %s" % [st(), str(p.v.session.plot_desk().last_result(p.v.local_slot)).left(900)])
		await p.close_all()
	await p.idle(2.0)
	look("the world after")
	print("[plot] F5 %s F9 %s" % [await p.save_key(), await p.load_key()])
	print("[plot] after: %s" % st())
	await folk(5)
	await p.key("J")
	await p.idle(0.8)
	look("journal")
	await p.close_all()
	await done()


func done() -> void:
	await p.close_all()
	print("[plot] toasts %s" % str(p.toasts.map(func(x: Dictionary) -> String: return String(x.text))).left(1800))
	print("[plot] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1200)])
	quit(0)
