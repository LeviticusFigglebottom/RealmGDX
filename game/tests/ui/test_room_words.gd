extends "res://tests/ui/test_toast_whole.gd"
## Walking into a room under ground never puts a stack of words on the screen (owner, playtest 3).
##   RW1 the room's name stands there at once, one row
##   RW2 the story of the place, its kind and what became of it come after it, one row at a time, every word of them
##   RW3 what happens meanwhile (a thing picked up) goes first, and nothing of the story is lost
##   RW4 the next room's name takes the place of the last one's, though that has not been read
##   RW5 in a fight only the name; the rest when it is over
##   RW6 planted: all of it at once is more than one row
## godot --headless --path game --script res://tests/ui/test_room_words.gd


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var hud: HudT = HudT.new()
	root.add_child(hud)
	await process_frame
	await process_frame
	hud.set_process(false)
	var plan := SitePresetProof.plan_for("house_that_counts")
	var more: Array[String] = [SiteSize.label(plan) + ".", String(SiteFurnish.furnish(plan).story_line), "The bells are rung for each of the dead, and they still count."]
	var name_line := "%s: the chapel" % SiteDungeonStory.title_name(plan, {})
	var whole := " ".join(PackedStringArray([name_line] + more))
	hud.room_words(name_line, more)
	_ok(hud._status_toast_lbl.text == name_line and hud._status_toast_timer > 0.0, "RW1 the room's name at once", hud._status_toast_lbl.text)
	var p := await _panels(hud)
	_ok(p.all(func(x: Array) -> bool: return int(x[2]) == 1), "RW2 never more than one row", str(p))
	_ok(_all(p) == whole, "RW2 every word of it, in order", _all(p))
	hud.toasts_anew()
	hud.room_words(name_line, more)
	for t in 8:
		hud.tick_hud_effects(0.05)
	hud.show_toast("Taken: a silver ring.")
	_ok(hud._status_toast_lbl.text == "Taken: a silver ring.", "RW3 what happens goes first, alone", hud._status_toast_lbl.text)
	p = await _panels(hud)
	_ok(p.all(func(x: Array) -> bool: return int(x[2]) == 1) and _all(p) == "Taken: a silver ring. " + whole, "RW3 and nothing of the place is lost", _all(p))
	hud.toasts_anew()
	hud.room_words(name_line, more)
	hud.tick_hud_effects(0.05)
	hud.room_words("The bone cellar", [] as Array[String])
	_ok(hud._status_toast_lbl.text == "The bone cellar", "RW4 the room he is in, not the one before", hud._status_toast_lbl.text)
	p = await _panels(hud)
	_ok(not _all(p).contains("the chapel") and _all(p).contains(more[2]), "RW4 the story goes on, the old name does not", _all(p))
	hud.toasts_anew()
	hud.room_words(name_line, more)
	hud.set_blade(true, 0.05)
	var in_fight := {}
	for t in 400:
		hud.set_blade(true, 0.05)
		if hud._status_toast_timer > 0.0:
			in_fight[hud._status_toast_lbl.text] = true
		hud.tick_hud_effects(0.05)
	hud.set_blade(false, 99.0)
	hud.tick_hud_effects(0.05)
	p = await _panels(hud)
	_ok(in_fight.keys() == [name_line] and _all(p) == " ".join(PackedStringArray(more)), "RW5 in a fight the name alone, the rest after it", "%s, then %s" % [in_fight.keys(), _all(p)])
	hud.toasts_anew()
	HudT.planted_room_stack = true
	hud.room_words(name_line, more)
	await process_frame
	await process_frame
	var rows := hud._status_toast_lbl.get_line_count()
	HudT.planted_room_stack = false
	_ok(rows > 1, "RW6 planted: all at once is a stack", "%d rows" % rows)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	hud.free()
	quit(0 if _bad == 0 else 1)
