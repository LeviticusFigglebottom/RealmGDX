extends SceneTree
## QA playtest 2: boots by clicks, walks ten metres, opens every panel key; says what the harness can and cannot do.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var p := PT.new(self, "smoke")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	p.log_row("arrive", "GOAL '%s' foes %d %s" % [p.goal(), p.foes().size(), str(p.body_state())])
	for r: Dictionary in p.foes():
		print("   foe %s %s %s hostile %s state %s" % [r.id, r.name, str(r.pos), str(r.hostile), r.state])
	await p.walk_keys(p.v.player_actor.global_position + Vector3(6, 0, 0), 1.0, 8.0)
	p.log_row("walked", str(p.body_state()))
	for k: String in ["F1", "I", "J", "M", "K", "L"]:
		await p.peek_panel(k)
	print("save: ", await p.save_key())
	print("load: ", await p.load_key(), " ", p.body_state())
	p.write_json()
	await p.finish()
	quit(0)
