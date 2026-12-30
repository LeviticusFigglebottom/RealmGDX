extends SceneTree
## QA AUDIT_8: the regulars of the Sunken Flagon live in the town the Flagon stands in. Played by keys on next6 0515da930: Marta,
## asked about herself, is "the best chandler in Brackenford"; Brannoc says "Welcome to Brackenford". The town is Belorgard, in
## every world: inn_cast.json's own settlement, with its own lord, is never rewritten for the journey (TownWorld.refresh does it
## for the valley's people only, and leaves the name).
##   QI1  the set-up: he is in the inn, through its own door, by E
##   QI2  the inn's people name the town outside the door as theirs
##   QI3  ... and its ruler and realm as the valley's people do
##   QI4  the control: the valley's people do name the town outside the door
## RED on next6 0515da930: QI2, QI3.   godot --headless --path game --script res://tests/qa/pt8/test_q8_inn_town.gd
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_ROOMS", "0")      # an old journey's Flagon, behind its own door; a new journey has the open hall, whose people are the town's
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	fails += int(not ok)
	print("  [%s] %s %s" % ["ok" if ok else "FAIL", id, what])


func _run() -> void:
	var p := PT.new(self, "q8_inn")
	if not await p.boot_clicks("", 1):
		quit(1)
		return
	await p.idle(2.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	var out: Dictionary = (p.v._deeds_presenter()._deeds().store.settlement_info as Dictionary).duplicate(true)
	var town := p.place()
	var e: Dictionary = FlagonDoor.of(p.v).entry()
	await p.teleport((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 1.2)       # HARNESS: set down before the door
	p.look_at(e["door"])
	await p.idle(0.8)
	await p.key("E")
	var la: RealmLauncher = p.j.launcher
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 90000:
		await process_frame
	await p.idle(3.0)
	_ok("QI1", la.active_scene_id == "inn", "he is in '%s'" % la.active_scene_id)
	if la.active_scene_id == "inn":
		var si: Dictionary = la.active_world.bubble.store.settlement_info
		_ok("QI4", town.contains(str(out.get("name", "?"))), "outside, '%s': the people say '%s'" % [town, out.get("name")])
		_ok("QI2", str(si.get("name")) == str(out.get("name")), "inside they live in '%s', outside in '%s'" % [si.get("name"), out.get("name")])
		_ok("QI3", str(si.get("ruler")) == str(out.get("ruler")), "inside under '%s', outside under '%s' (%s)" % [si.get("ruler"), out.get("ruler"), out.get("faction")])
	print("test_q8_inn_town: %d failed" % fails)
	quit(1 if fails > 0 else 0)
