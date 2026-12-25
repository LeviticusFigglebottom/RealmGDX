extends SceneTree
## QA playtest 2: what a measure of grain costs at the stalls on the first evening and the next two mornings, and how
## long F5, F9 and Continue's own load take with nothing else running.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := PT.new(self, "price")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	for day in 3:
		for o: Dictionary in p.v._deeds_presenter().observers():
			if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
				continue
			await p.go(o.pos, 1.8)
			if p.hud_prompt().containsn("trade"):
				await p.key("E")
				await p.idle(0.6)
				var rows: Array = root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and (b.text.containsn("grain") or b.text.containsn("buy"))).map(func(b: Button) -> String: return b.text)
				print("[price] %s, purse %d: %s | %s" % [p.clock_str(), p.purse(), str(rows), p.card_text().left(200)])
				await p.close_all()
				break
		ValleyOrientation.sleep_until_morning(p.v)
		await p.idle(3.0)
		while p.v.atmosphere_rig.get_hour() < 8.6:
			await p.idle(2.0)
	print("[price] F5 %s | F9 %s" % [await p.save_key(), await p.load_key()])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
