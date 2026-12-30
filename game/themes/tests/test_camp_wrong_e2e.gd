extends "res://themes/tests/camp_spear.gd"
## A wrong done in the second theme's camp, by real key and mouse events only: a town with no watch, no warrant and no coin.
##   W1  the knapping stone lends him spears
##   W8  a blow at one of the camp: it is answered in the theme's own words
##   W9  one of them killed: the goal line names the price of a life, Nira asks for nothing else, the hides are laid before the lodge;
##       by morning the dead has been taken up, who follows them has a name of the theme, and who keeps a place of the camp
##       cannot be killed
##   W11 what is heard: no hour bell, no hammer on an anvil
##   W10 the sweep: nothing drawn all the while speaks of the default theme, its law or its money
##   Planted: a word of the watch is caught by the sweep
##   godot --headless --path game --script res://themes/tests/test_camp_wrong_e2e.gd [-- whom=ser_aldric]   (exit = failures)


func _go() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")      # a run without a screen has no world sound of its own
	if not await _begin("camp_wrong_e2e"):
		quit(u.finish())
		return
	var v := d.v
	var about := ["ser_aldric", "odile_vane", "rowan_ash", "garren_pike", "harl_tenpenny", "maelis_coin", "vela_loom", "torwald_reed", "lyra_fenwick", "dain_copper", "orin_forge"]
	for x: String in OS.get_cmdline_user_args():      # whom=<key>: this one and no other
		if x.begins_with("whom="):
			about = [x.get_slice("=", 1)]
	# W8
	var a := _agent(about)
	if a == null or posmod(ValleyOrientation.visible_minute(v), 1440) / 60 >= 20 or posmod(ValleyOrientation.visible_minute(v), 1440) / 60 < 6:
		await d.at_site("long_hearth", ["sleep"])
		await d.frames(200)
		a = _agent(about)
	u.check(a != null, "W8: somebody is about")
	if a != null:
		await _draw("flint-tipped spear")
		var killed := false
		for _t in 4:                          # some get behind their own door
			killed = await _strike(a, func() -> bool: return _flag("killed_one"))
			u.check(_flag("struck_one") and _saw("The talk at the fire has stopped"), "W8: a blow at %s, and the camp answers in its own words" % a.speaker)
			if killed:
				break
			await d.frames(200)
			a = _agent(about)
		# W9
		await d.until(func() -> bool: return d.v.hud.goal_text().contains("four hides"), 5.0)
		u.check(killed and v.hud.goal_text().contains("four hides"), "W9: %s dies of it, and the goal line says what is asked" % a.speaker, [v.hud.goal_text(), v.town_fighters().dead.fallen()])
		await d.frames(120)
		d.look()
		if killed:
			d.note("he stands at %s, a page open: %s, down: %s" % [d.at(), v._is_any_modal_open(), v.player_actor.is_down()])
			var hides := _carried("mammoth_hide")
			var p := await d.at_site("bone_lodge", ["act:blood_price"])
			u.check(bool(p.ok) and _flag("blood_paid") and not _flag("killed_one") and _carried("mammoth_hide") == hides - 4.0, "W9: the hides are laid before the lodge", [p, hides, _carried("mammoth_hide")])
	# the night after, and the morning
	await d.at_site("long_hearth", ["dusk"])
	await d.at_site("long_hearth", ["sleep"])
	await d.frames(120)
	d.look()
	if a != null:
		u.check(d.v.town_fighters().dead.fallen().is_empty(), "W9: by morning the dead has been taken up", d.v.town_fighters().dead.fallen())
	_heirs()
	# W11
	var ws := WorldSound.of(v)
	var people: Object = ws.layer(&"people") if ws != null else null
	var cfg: Dictionary = people.get(&"cfg") if people != null else {}
	u.check(people != null and ((people.get(&"ears") as Object).get(&"towns") as Array).is_empty() and String(cfg["strokes"]["hammer"]["cue"]) != "pe_tool_anvil", "W11: no bell strikes the hours over the camp, and no hammer rings on iron",
		[people, cfg.get("bells", {}).get("home"), cfg.get("strokes", {}).get("hammer")])
	_sweep()
	quit(u.finish())


## Whoever follows the dead is one of the theme's people too, and nobody keeps a place of the camp but may be killed.
func _heirs() -> void:
	var st: Dictionary = (d.v.session.deeds.store.lives as Dictionary).duplicate(true)
	var bad: Array = []
	var some: Array = []
	var own: Array = (TownLives.cfg()["surnames"] as Array).duplicate()
	for key: String in st["base"]:                 # a child of the dead has their family's name
		var sp := String((st["base"][key] as Dictionary).get("speaker", ""))
		if sp.contains("-"):
			own.append(sp.get_slice(" ", 1))
	for key: String in st["base"]:
		for day in range(40000, 40006):
			TownLives._take_post(st, null, 9, key, day)
			var h: Dictionary = TownLives.holder(st, key)
			some.append(String(h["name"]))
			if not (words.found_in(String(h["name"])) as Array).is_empty() or not own.any(func(n: String) -> bool: return String(h["name"]).ends_with(n)):
				bad.append(h["name"])
	u.check(some.size() > 60 and bad.is_empty(), "W9: whoever follows the dead has a name of this theme: %s" % str(some.slice(0, 6)), bad.slice(0, 8))
	var dead := d.v.town_fighters().dead
	u.check(dead.needed_by("nira_hunt") != "" and dead.needed_by("dain_copper") == "", "W9: who keeps a place of the camp cannot be killed: %s" % dead.needed_by("nira_hunt"))
