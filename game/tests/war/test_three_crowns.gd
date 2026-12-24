extends SceneTree
## Cloud U (docs/cloud/u/CROWNS.md): "Rule a Realm" offers three crowns taken from the living world, so that a player can
## begin a war they may lose.
##   PICK     CrownPicker alone on the worlds of seeds 1, 2, 3, 5 and 11: every crown is a living realm of the Chronicle
##            with its true ruler, capital, towns, people and coin; the three are distinct, or a missing one has its
##            reason; the great one is what Rule a Realm took before, wherever that was a ruler; the beset one's neighbour can send at least 1.5
##            times every hand it can call out; the same world grown twice gives the same rows
##   MENU     New Journey: the row counts the realms once, not per frame; the cards' words; the d-pad reaches every card;
##            nothing is cut at 16:9 and 16:10 and at text sizes 0.75, 1 and 1.5; a new seed counts them again; leaving
##            Rule a Realm gives the first place back; the origin page honours the choice
##   JOURNEY  one journey per crown by button clicks (seed 11): the player is that ruler, the walked town that capital,
##            the journey remembers the crown, the decrees offer wars on its neighbours
## A table of the crowns is printed for the balance.
##   godot --headless --path game --script res://tests/war/test_three_crowns.gd   (exit = failures)
## FAULTS: the judge itself is shown forged rows on every run (the great realm three times; a neighbour too weak).

const QP := preload("res://tests/qa/qa_play_common.gd")
const Reach := preload("res://polish/pad_reach_audit.gd")
const SEEDS: Array[int] = [1, 2, 3, 5, 11]
const JOURNEY_SEED := 11

var _fails := 0
var _checks := 0
var _tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if cond else "FAIL", gate, label, ("  (" + detail + ")") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _menu(parent: Node, tag: String) -> MainMenu:
	var menu := (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	menu.saves_root = _tmp.path_join(tag + "_saves")
	menu.prefs_dir = _tmp.path_join(tag + "_prefs")
	DirAccess.make_dir_recursive_absolute(menu.saves_root)
	DirAccess.make_dir_recursive_absolute(menu.prefs_dir)
	menu.auto_quit_on_exit = false
	parent.add_child(menu)
	menu.ensure_initialized()
	return menu


func _run() -> void:
	_tmp = OS.get_user_data_dir().path_join("three_crowns")
	var only := OS.get_environment("CROWNS_ONLY")      # a part alone, for a quick look: pick | menu | journey
	var rows11: Array = await _pick_part()
	if only in ["", "menu"]:
		await _menu_part()
	if only in ["", "journey"]:
		for r: Dictionary in rows11:
			await _journey(r)
	print("test_three_crowns: %d checks, %d failed" % [_checks, _fails])
	quit(_fails)


# ------------------------------------------------------------------ PICK

## What is wrong with a world's rows, against the Chronicle's own records ([] when nothing is).
func _judge(ch: Object, picked: Dictionary, today: int) -> Array[String]:
	var bad: Array[String] = []
	var realms := {}
	for r: Dictionary in ch.call(&"get_realms"):
		realms[int(r["id"])] = r
	var people := {}
	for n: Dictionary in ch.call(&"get_notables", 0):
		people[int(n["id"])] = n
	var seen := {}
	for row: Dictionary in picked["rows"]:
		var id := String(row["id"])
		var r: Dictionary = realms.get(int(row["realm"]), {})
		if seen.has(int(row["realm"])):
			bad.append("%s is the same realm as %s" % [id, seen[int(row["realm"])]])
		seen[int(row["realm"])] = id
		if r.is_empty() or not bool(r["alive"]) or int(r["leader"]) != int(row["ruler"]) or int(r["capital"]) != int(row["capital"]) \
				or String(r["name"]) != String(row["realm_name"]) or String(r["leader_name"]) != String(row["ruler_name"]) \
				or int(r["settlements"]) != int(row["towns"]) or int(r["population"]) != int(row["people"]) or floori(float(r["treasury"])) != int(row["treasury"]):
			bad.append("%s is not the Chronicle's realm" % id)
		var who: Dictionary = people.get(int(row["ruler"]), {})
		if who.is_empty() or String(who["role"]) != "ruler" or int(who["age"]) < 16 or int(who["residence"]) != int(row["seat"]):
			bad.append("%s has no grown ruler at home" % id)
		if id == CrownPicker.GREAT and String((people.get(today, {}) as Dictionary).get("role", "")) == "ruler" and int(row["ruler"]) != today:
			bad.append("great is not the ruler taken before")
		if id == CrownPicker.BESET:
			# The neighbour from the Chronicle's own war table, not from the row.
			var theirs := 0
			var ours := 0
			for t: Dictionary in ch.call(&"war_targets", int(row["ruler"])):
				var o: Dictionary = realms[int(t["realm"])]
				var host := int((ch.call(&"get_realm_policy", int(t["realm"])) as Dictionary).get("army_troops", 0))
				for back: Dictionary in ch.call(&"war_targets", int(o["leader"])):
					if host == 0:
						host = int(back["levy"])
					if int(back["realm"]) == int(row["realm"]):
						ours = maxi(int(back["enemy_levy"]), int((ch.call(&"get_realm_policy", int(row["realm"])) as Dictionary).get("army_troops", 0)))
				theirs = maxi(theirs, host)
			if ours <= 0 or float(theirs) < 1.5 * float(ours) or theirs != int((row["strongest"] as Dictionary).get("men", 0)):
				bad.append("beset's neighbour sends %d to its %d" % [theirs, ours])
		var said: Dictionary = row["words"]
		var text := "%s %s %s" % [said["title"], said["subtitle"], " ".join(said["lines"])]
		if text.contains("{") or text.contains("new_game.") or not text.containsn(String(row["realm_name"])) or not text.contains(String(row["ruler_name"])):
			bad.append("%s's words: %s" % [id, text])
	for id: String in CrownPicker.IDS:
		if not seen.values().has(id) and String((picked["missing"] as Dictionary).get(id, "")).length() < 20:
			bad.append("%s is missing without a reason" % id)
	return bad


func _grow(menu: MainMenu, seed_val: int) -> Object:
	menu.set_world_seed(seed_val)
	menu.start_watch_world(load("res://core/journey_knobs.gd").prologue_years(menu.schema_config))      # the past the menu itself gives this realm
	return menu.watch_mode.ch


func _pick_part() -> Array:
	var menu := _menu(root, "pick")
	menu.select_preset("old_empire")
	menu.select_experience("ruler")            # as the player's click: it sets the levy floor by the people
	var table: Array[String] = ["CROWNS | seed | crown | realm | towns | people | men now (every hand) | treasury | strongest neighbour | its men | at war with"]
	var rows11: Array = []
	for sd: int in SEEDS:
		var ch := _grow(menu, sd)
		var before := String(ch.call(&"state_hash"))
		var picked := CrownPicker.pick(ch)
		var home := int(menu.spawn_picker.inspect_settlements(ch)[0]["id"])
		var today := JourneyExperiences.takeover_pick(JourneyExperiences.find("ruler"), menu.spawn_picker.takeover_candidates(ch, home, 0))
		var bad := _judge(ch, picked, today)
		_ok("PICK", "seed %d: %d crowns of the living world, distinct or with a reason" % [sd, (picked["rows"] as Array).size()], bad.is_empty() and not (picked["rows"] as Array).is_empty(), "; ".join(bad))
		_ok("PICK", "seed %d: reading them leaves the world as it was" % sd, String(ch.call(&"state_hash")) == before)
		for r: Dictionary in picked["rows"]:
			var them: Dictionary = r["strongest"]
			table.append("CROWNS | %d | %s | %s | %d | %d | %d (%d) | %d | %s | %d | %s" % [sd, r["id"], r["realm_name"], r["towns"], r["people"], r["men"], r["men_full"],
				r["treasury"], them.get("realm_name", "none"), int(them.get("men", 0)), ", ".join(r["at_war_with"]) if not (r["at_war_with"] as Array).is_empty() else "nobody"])
		# The lead's rule (INBOX_U 2026-12-22 17:00 ET): the great one is outweighed by nobody much, the middling one by one
		# neighbour, the beset one by several where several border it, and more heavily than the middling one.
		var by := {}
		for r: Dictionary in picked["rows"]:
			by[String(r["id"])] = r
		_ok("MIDDLE", "seed %d: nobody much outweighs the great crown" % sd, by.has("great") and int(by["great"]["stronger"]) == 0)
		if by.has("middling") and by.has("beset"):
			var m: Dictionary = by["middling"]
			var z: Dictionary = by["beset"]
			_ok("MIDDLE", "seed %d: the middling crown stands between: one neighbour outweighs it, less heavily than the beset one" % sd,
				int(m["stronger"]) <= 1 and int(z["stronger"]) >= int(m["stronger"]) and float(m["outweighed"]) <= float(z["outweighed"])
				and int(m["men_full"]) < int(by["great"]["men_full"]) and int(m["men_full"]) >= int(z["men_full"]),
				"men %d / %d / %d, outweighed by %d (%.1fx) and %d (%.1fx)" % [int(by["great"]["men_full"]), int(m["men_full"]), int(z["men_full"]),
					int(m["stronger"]), float(m["outweighed"]), int(z["stronger"]), float(z["outweighed"])])
		for id: String in picked["missing"]:
			table.append("CROWNS | %d | %s | %s" % [sd, id, picked["missing"][id]])
		if sd == SEEDS[0]:
			var again := CrownPicker.pick(_grow(menu, sd))
			_ok("PICK", "seed %d grown twice gives the same rows" % sd, JSON.stringify(again) == JSON.stringify(picked))
			ch = menu.watch_mode.ch
			var forged := picked.duplicate(true)
			for i in (forged["rows"] as Array).size():
				var id := String(forged["rows"][i]["id"])
				forged["rows"][i] = (forged["rows"][0] as Dictionary).duplicate(true)
				forged["rows"][i]["id"] = id
			_ok("FAULT", "the great realm offered three times is caught", not _judge(ch, forged, today).is_empty())
			var weak := picked.duplicate(true)
			(weak["rows"] as Array)[0]["id"] = CrownPicker.BESET
			(weak["rows"] as Array).resize(1)
			_ok("FAULT", "the great realm called beset is caught", _judge(ch, weak, today).any(func(b: String) -> bool: return b.begins_with("beset")))
		if sd == JOURNEY_SEED:
			rows11 = picked["rows"]
	_ok("PICK", "seed %d, whose journeys are played, offers all three" % JOURNEY_SEED, rows11.size() == 3)
	for line: String in table:
		print(line)
	menu.queue_free()
	await _frames(3)
	return rows11


# ------------------------------------------------------------------ MENU

func _until_counted(menu: MainMenu) -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		await _frames(1)
		var row := menu.find_child("CrownRow", true, false)
		if row != null:
			return row
	return null


## Labels whose words do not fit: cut inside themselves, or outside their card or the window.
func _cut(row: Control) -> Array[String]:
	var out: Array[String] = []
	var page := row.get_viewport().get_visible_rect()
	for card: Control in row.get_children():
		var box := card.get_global_rect()
		if box.position.x < page.position.x or box.end.x > page.end.x:
			out.append("%s leaves the page" % card.name)
		for l: Label in card.find_children("*", "Label", true, false):
			var at := l.get_global_rect()
			if l.get_visible_line_count() < l.get_line_count() or at.end.x > box.end.x + 0.5 or at.end.y > box.end.y + 0.5 or at.size.x < 40.0:
				out.append("%s: '%s'" % [card.name, l.text.left(40)])
	return out


func _menu_part() -> void:
	InputBinder.new(true).apply_slot_to_input_map(0)
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.gui_disable_input = false
	root.add_child(vp)
	var menu := _menu(vp, "menu")
	menu.select_preset("old_empire")
	menu.set_world_seed(JOURNEY_SEED)
	menu.start_new_game_flow(1)
	await _frames(3)
	_ok("MENU", "no crowns before Rule a Realm is chosen, and no world grown", menu.find_child("CrownRow", true, false) == null and menu.watch_mode.ch == null)
	(menu.find_child("Experience_ruler", true, false) as Button).pressed.emit()
	await _frames(1)
	var line := menu.find_child("CrownStatus", true, false) as Label
	_ok("MENU", "a line stands while the realms are counted", line != null and line.is_visible_in_tree() and line.text.begins_with("Counting"), line.text if line != null else "none")
	var row := await _until_counted(menu) as Control
	_ok("MENU", "the crowns appear by themselves", row != null and row.get_child_count() >= 1)
	if row == null:
		return
	var world := menu.watch_mode.ch.get_instance_id()
	var held := row.get_instance_id()
	await _frames(60)
	_ok("MENU", "counted once: 60 frames later the same world and the same cards", menu.watch_mode.ch.get_instance_id() == world and is_instance_id_valid(held) and menu.find_child("CrownRow", true, false) == row)
	_ok("MENU", "the great crown is the default", (row.get_child(0) as Button).button_pressed and String(row.get_child(0).name) == "Crown_great")
	for card: Node in row.get_children():
		var text := " / ".join(card.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text))
		var of: Dictionary = menu.crowns().filter(func(r: Dictionary) -> bool: return "Crown_" + String(r["id"]) == String(card.name))[0]
		var them: Dictionary = of["strongest"]
		_ok("MENU", "%s says its realm, ruler, towns, coin and neighbour in numbers" % card.name, not text.containsn("missing:") and not text.contains("{")
			and [of["realm_name"], of["ruler_name"], "%d towns" % int(of["towns"]) if int(of["towns"]) > 1 else "one town", "%s in the treasury" % CrownPicker.number(int(of["treasury"])),
				"%s can" % them["realm_name"] if CrownPicker.standing(of) == "stronger" else String(them["realm_name"]), "%d men to your %d" % [int(them["men"]), int(of["men"])]].all(
				func(part: String) -> bool: return text.containsn(part)), text)

	# Words fit at every supported size, 16:9 and 16:10.
	for w: int in [1600, 1440]:
		vp.size = Vector2i(w, 900)
		for ts: float in [0.75, 1.0, 1.5]:
			menu.prefs_store.set_pref(0, "accessibility.text_size", ts)
			menu._rebuild_themes()
			menu._rebuild_wizard_step_body()
			await _frames(4)
			var cut := _cut(menu.find_child("CrownRow", true, false) as Control)
			_ok("MENU", "%d wide, text %.2f: every word of every card shows" % [w, ts], cut.is_empty(), "; ".join(cut))
	menu.prefs_store.set_pref(0, "accessibility.text_size", 1.0)
	menu._rebuild_themes()
	menu._rebuild_wizard_step_body()
	vp.size = Vector2i(1600, 900)
	await _frames(4)

	# The d-pad reaches the cards; accept chooses, and focus stays on the chosen card.
	var reach: Dictionary = await Reach.reach(menu.get("_new_game_view") as Control, vp, {"Close": "B", "WizardBackButton": "B"})
	var left: Array = (reach["unreachable"] as Array).map(func(c: Control) -> String: return String(c.name))
	_ok("MENU", "the d-pad reaches everything on the page", left.is_empty(), ", ".join(left))
	menu.set_world_seed(JOURNEY_SEED)          # the walk steps the seed box
	row = await _until_counted(menu) as Control
	var last := row.get_child(row.get_child_count() - 1) as Button
	var last_id := String(last.name).trim_prefix("Crown_")
	last.grab_focus()
	await _frames(1)
	Reach.push_pad(vp, JOY_BUTTON_A)
	await _frames(3)
	var f := vp.gui_get_focus_owner()
	_ok("MENU", "A on a card chooses it and focus stays there", menu.crown_id == last_id and f != null and String(f.name) == "Crown_" + last_id, "%s, focus %s" % [menu.crown_id, f.name if f != null else "none"])

	# The origin page begins in that capital, as that ruler; choosing another way gives the first place back.
	var want: Dictionary = menu.chosen_crown()
	(menu.find_child("WizardNextButton", true, false) as Button).pressed.emit()
	await _frames(3)
	var bg := menu.spawn_picker.get_selected_background(0)
	_ok("MENU", "the origin page begins as the chosen crown's ruler", int(menu.spawn_picker.get_slot_state(0)["settlement_id"]) == int(want["capital"]) and int(bg.get("adopt_person", 0)) == int(want["ruler"]),
		String(bg.get("summary", "")))
	(menu.find_child("WizardBackButton", true, false) as Button).pressed.emit()
	await _frames(2)
	(menu.find_child("Experience_servant", true, false) as Button).pressed.emit()
	await _frames(2)
	menu.prepare_spawn_picker()
	_ok("MENU", "Serve a Household begins in the first place on offer again", int(menu.spawn_picker.get_slot_state(0)["settlement_id"]) == int(menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)[0]["id"])
		and menu.find_child("CrownRow", true, false) == null)

	_ok("MENU", "the levy floor by the people goes with Rule a Realm", not menu.schema_config.get_user_overrides().has("politics.war_levy_floor_share"))

	# A new seed: the old crowns go at once, the new world's come.
	(menu.find_child("Experience_ruler", true, false) as Button).pressed.emit()
	await _until_counted(menu)
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = 5
	await _frames(1)
	_ok("MENU", "a new seed takes the old crowns away at once", menu.find_child("CrownRow", true, false) == null)
	await _until_counted(menu)
	var fresh := CrownPicker.pick(menu.watch_mode.ch)
	_ok("MENU", "and offers the new world's", int(menu.watch_mode.ch.call(&"get_seed")) == 5 and int((menu.crowns()[0] as Dictionary)["realm"]) == int((fresh["rows"][0] as Dictionary)["realm"]))
	vp.queue_free()
	await _frames(4)


# ------------------------------------------------------------------ JOURNEY

func _journey(want: Dictionary) -> void:
	var id := String(want["id"])
	var p := QP.new(self, "crown_" + id)
	var b: Dictionary = await p.boot("ruler", JOURNEY_SEED, id)
	var v := p.v
	_ok("JOURNEY", "%s: New Journey, Rule a Realm, its card, Begin Journey: the valley" % id, bool(b.get("ok", false)) and bool(b.get("crown_chosen", false)), String(b.get("crown_card", "")))
	if v != null:
		var exp: Dictionary = v.session.journey.get("experience", {})
		_ok("JOURNEY", "%s: the player is %s" % [id, want["ruler_name"]], int(b.get("person", 0)) == int(want["ruler"]), "person %d, wanted %d" % [int(b.get("person", 0)), int(want["ruler"])])
		_ok("JOURNEY", "%s: the walked town is where the ruler lives (the capital: %s)" % [id, want["capital_name"]], v.session.active_settlement_id == int(want["seat"]))
		_ok("JOURNEY", "%s: the journey remembers it" % id, String(exp.get("crown", "")) == id and String(exp.get("id", "")) == "ruler", str(exp))
		var wars: Array = v.session.directive_desk().options(v.local_slot).filter(func(o: Dictionary) -> bool: return String(o["id"]).begins_with("declare_war:"))
		var open: Array = wars.filter(func(o: Dictionary) -> bool: return bool(o["enabled"]))
		var strongest := String((want["strongest"] as Dictionary).get("realm_name", ""))
		_ok("JOURNEY", "%s: the decrees offer %d wars (%d open), %s among them" % [id, wars.size(), open.size(), strongest],
			not open.is_empty() and wars.any(func(o: Dictionary) -> bool: return String(o["realm_name"]) == strongest),
			String((open[0] as Dictionary)["hint"]) if not open.is_empty() else "")
	if p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	await _frames(8)
