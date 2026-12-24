extends SceneTree
## The Sunken Flagon says the hour it is and the crowd it has (QA AUDIT_8 section 2: "Dusk", "full tonight" at 15:12), in the
## inn itself, come into by its door from the journey's town. STAGED: the door's config (minute and town), as the launcher gives it.
##   IH1  at 15:12 the pinned line and the card say afternoon, and what they say of the crowd fits who is in the room
##   IH2  the card names the journey's town, never the inn data's own
##   IH3  come in again at 20:00 the card says evening, and it did not open anew for that
##   IH4  every hour of the day has its word, and full, half empty and empty are told apart
##   IH5  PLANTED FAULT: the old fixed line fails the check of IH1
##   godot --headless --path game --script res://tests/life/test_inn_hour.gd

var _fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, saw: Variant = "") -> void:
	_fails += int(not ok)
	print("  [%s] [%s] %s -- %s" % ["PASS" if ok else "FAIL", id, what, str(saw)])


## Does `line` fit this hour and this many heads?
func _fits(line: String, word: String, heads: int) -> bool:
	var full := heads >= OpeningArrivalDirector.FULL_HEADS
	return line.begins_with(word + ",") and line.contains("is full") == full


func _cfg(minute: int) -> Dictionary:
	return {"via": "door", "interior": "sunken_flagon", "interior_minute": minute, "interior_day_tick": 0, "local_place": "Belorgard"}


func _run() -> void:
	var sc: Node = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.call(&"apply_session_config", _cfg(15 * 60 + 12))
	root.add_child(sc)
	for i in 30:
		await process_frame
	var hud: Object = sc.get("hud")
	var st: Object = sc.get("bubble").store
	var dir: OpeningArrivalDirector = sc.get("arrival_director")
	var heads := InnPresenter.patrons(st).size()
	var pinned := String((hud.get("_pin_lines") as Array).back())
	_ok("IH1", _fits(pinned, "Afternoon", heads), "the pinned line at 15:12", "%s | %d in the room" % [pinned, heads])
	var eyebrow := String((hud.get("_horizon_eyebrow") as Label).text)
	_ok("IH1", eyebrow.begins_with("Afternoon at"), "the card at 15:12", eyebrow)
	_ok("IH5", not _fits("Dusk, the 1st of Thaw. The Sunken Flagon is full tonight.", "Afternoon", heads) and not _fits(pinned, "Dusk", heads), "planted: the old line fails")
	_ok("IH2", dir.town() == "Belorgard" and not JSON.stringify(dir.call(&"_build_horizon_prompt", {"arrival_active": false})).to_lower().contains("brackenford"), "the journey's town", dir.town())
	var left := float(hud.get("_horizon_left_s"))
	sc.call(&"reenter_interior", _cfg(20 * 60))
	eyebrow = String((hud.get("_horizon_eyebrow") as Label).text)
	_ok("IH3", eyebrow.begins_with("Evening at") and float(hud.get("_horizon_left_s")) <= left, "come in again at 20:00", eyebrow)
	var words := {}
	for h in 24:
		words[h] = OpeningArrivalDirector.hour_word(h * 60)
	var seen := {}
	for n in [0, 4, 9]:
		seen[OpeningArrivalDirector.arrival_line(600, "x", n)] = true
	_ok("IH4", words[2] == "night" and words[8] == "morning" and words[12] == "noon" and words[15] == "afternoon" and words[18] == "dusk" and words[20] == "evening" and words[23] == "night" and seen.size() == 3, "words by hour and crowd", words)
	sc.queue_free()
	for i in 4:
		await process_frame
	print("INN HOUR: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
