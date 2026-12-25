extends SceneTree
## QA: one night outside the walls, the same loop on foot in every world (roads, deep wood, hillfort, altar, crag): who
## comes at him, what it costs, what he is told. He waits for dusk by the rest key, then walks; when something hostile
## is within 8 m he fights it. ... --script res://tests/qa/qa_play_nightwalk.gd -- preset=dark_age
const QP := preload("res://tests/qa/qa_play_lib.gd")
var p: QP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	p = QP.new(self, "nightwalk")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	p.stop_on_prompt = false
	await p.key("N")
	await p.frames(10)
	var ids := p.card_ids()
	var rq := ValleyRest.of(p.v)
	if rq != null and rq.card_open():
		rq._card.choice_selected.emit("wait_dusk")
	await p.idle(2.0)
	await p.close_all()
	print("NUM|dusk|%s hour %.1f (asked %s)" % [p.clock_str(), p.v.atmosphere_rig.get_hour(), str(ids)])
	var fights := 0
	var met := {}
	for at: Vector3 in [Vector3(60, 0, -10), Vector3(150, 0, -15), Vector3(188, 0, 32), Vector3(140, 0, 97), Vector3(109, 0, 147), Vector3(38, 0, 92), Vector3(-40, 0, 110),
			Vector3(-134, 0, 90), Vector3(-150, 0, 30), Vector3(-228, 0, -108), Vector3(-73, 0, -155), Vector3(16, 0, -144), Vector3(145, 0, -165), Vector3(192, 0, -69), Vector3(88, 0, -14)]:
		var hp := p.v.player_actor.hp
		var n0 := p.toasts.size()
		var via := await p.go(at, 5.0)
		var f := p.nearest_foe(30.0)
		if not f.is_empty():
			met[String(f.get("name", "?"))] = int(met.get(String(f.get("name", "?")), 0)) + 1
			var r := await p.fight(40.0, "met at night")
			fights += 1
			print("NUM|fight|%s: %s" % [String(f.get("name", "?")), JSON.stringify(r).left(260)])
		print("NUM|leg|%s to (%.0f,%.0f) by %s, hour %.1f, hp %.0f -> %.0f, foe within 30 m '%s', told %s" % [p.clock_str(), at.x, at.z, via, p.v.atmosphere_rig.get_hour(), hp, p.v.player_actor.hp, str(f.get("name", "")),
			str(p.toasts.slice(n0).map(func(t: Dictionary) -> String: return String(t.text).left(90)))])
		await p.close_all()
	print("NUM|end|%s fights %d, met %s, hp %.0f purse %d" % [p.clock_str(), fights, str(met), p.v.player_actor.hp, p.purse()])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)
