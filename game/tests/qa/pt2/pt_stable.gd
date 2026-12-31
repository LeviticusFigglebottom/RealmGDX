extends SceneTree
## QA, SP's A16, the night in the stable: he rides up to Harrow's Stable, gets off by E, asks at the door, puts her in,
## sleeps at the Flagon by its own card, and comes for her in the morning. seed 11. HARNESS: the horse; set down 25 m off.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func at_door(label: String) -> void:
	var m := ValleyMounts.of(p.v)
	var n0 := p.toasts.size()
	for off: Vector3 in [Vector3.ZERO, Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(0, 0, 1.5), Vector3(0, 0, -1.5)]:
		await p.go(m.stable_anchor() + off, 0.6)
		p.look_at(m.stable_anchor())
		await p.idle(0.4)
		if p.hud_prompt().containsn("table"):
			break
	print("[stable] %s, %s: HUD '%s', she is %s" % [label, p.clock_str(), p.hud_prompt(), str(m.horse_state(0).get("state", "?"))])
	await p.key("E")
	await p.idle(1.0)
	print("[stable]    card %s %s" % [p.card_text().left(400), str(p.card_ids())])
	for id: String in p.card_ids():
		if id.contains("stable") or id.contains("board") or id == "take" or id.contains("fetch"):
			var c0 := p.purse()
			await p.press_card(id)
			await p.idle(1.0)
			print("[stable]    '%s': purse %d -> %d, card %s, she is %s, told %s" % [id, c0, p.purse(), p.card_text().left(300), str(m.horse_state(0).get("state", "?")), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))])
			break
	await p.close_all()


func _run() -> void:
	p = PT.new(self, "stable")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await p.teleport(m.stable_anchor() + Vector3(-20, 0, 12))
	m.body(0).place(p.v.player_actor.global_position + Vector3(1.5, 0, 0), 0.0)
	await p.idle(1.0)
	await p.key("E")
	await p.idle(1.5)
	print("[stable] mounted %s" % str(m.is_mounted(0)))
	await p.walk_keys(m.stable_anchor(), 4.0, 25.0)
	await p.key("E")
	await p.idle(1.5)
	print("[stable] E at the stable: mounted %s, HUD '%s'" % [str(m.is_mounted(0)), p.hud_prompt()])
	if m.is_mounted(0):
		m.dismount(0, true)                              # HARNESS
		await p.idle(1.0)
	await at_door("evening")
	ValleyOrientation.sleep_until_morning(p.v)           # HARNESS: the night itself is played elsewhere
	await p.idle(3.0)
	await at_door("morning")
	await p.key("H")
	await p.idle(10.0)
	print("[stable] whistled: she is %s, %.1f m off" % [str(m.horse_state(0).get("state", "?")), m.body(0).global_position.distance_to(p.v.player_actor.global_position)])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)
