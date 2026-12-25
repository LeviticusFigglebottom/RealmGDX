extends SceneTree
## QA playtest 2: how long F5 and F9 take with nothing else running; and the stall's whole card as it stands on the screen.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := PT.new(self, "loadtime")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	print("[time] New Journey itself: %d ms" % int(p.boot_info.get("boot_ms", 0)))
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
			continue
		await p.go(o.pos, 1.8)
		if p.hud_prompt().containsn("trade"):
			await p.key("E")
			await p.idle(1.0)
			print("[time] the stall on the screen: %s" % p.screen_text(900))
			var before := p.purse()
			await p.press_card("buy_grain")
			await p.idle(1.0)
			print("[time] bought: purse %d -> %d; then: %s" % [before, p.purse(), p.screen_text(500)])
			await p.close_all()
			break
	print("[time] F5 %s | F9 %s" % [await p.save_key(), await p.load_key()])
	print("[time] F9 again %s" % await p.load_key())
	quit(0)
