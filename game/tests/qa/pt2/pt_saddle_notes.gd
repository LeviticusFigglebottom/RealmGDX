extends SceneTree
## QA, the notes for players: what a rider is told when he strikes from the saddle; and the stall's card with its price.
## seed 1, as a new player gets it.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := PT.new(self, "saddle")
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	var found := false
	for tries in 3:                                      # the market keeps hours: this evening, then the morning
		for o: Dictionary in p.v._deeds_presenter().observers():
			if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
				continue
			await p.go(o.pos, 1.8)
			if not p.hud_prompt().containsn("trade"):
				continue
			await p.key("E")
			await p.idle(1.0)
			print("[notes] %s, the stall as it stands on the screen: %s" % [p.clock_str(), p.screen_text(700)])
			var before := p.purse()
			var n0 := p.toasts.size()
			await p.press_card("buy_grain")
			await p.idle(1.0)
			print("[notes] bought: purse %d -> %d, said %s" % [before, p.purse(), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))])
			await p.close_all()
			found = true
			break
		if found:
			break
		ValleyOrientation.sleep_until_morning(p.v)       # HARNESS
		await p.idle(2.0)
		while p.v.atmosphere_rig.get_hour() < 8.6:
			await p.idle(2.0)
	if not found:
		print("[notes] no kept stall met")
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")                # HARNESS: the road gives her on its sixth step
	m.saddle_horse(0)
	await p.teleport(Vector3(6, 0, 34))
	await p.key("H")
	for _i in 60:
		await p.idle(0.5)
		if p.hud_prompt().containsn("mount") or p.hud_prompt().containsn("ride"):
			break
	print("[notes] horse: HUD '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(3.0)
	print("[notes] in the saddle: %s, HUD '%s'" % [JSON.stringify(p.body_state()), p.hud_prompt()])
	for what: String in ["left mouse", "G"]:
		var n1 := p.toasts.size()
		if what == "G":
			await p.key("G")
		else:
			await p.click_left()
		await p.idle(1.0)
		print("[notes] %s in the saddle: said %s" % [what, str(p.toasts.slice(n1).map(func(x: Dictionary) -> String: return String(x.text)))])
	print("[notes] errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
