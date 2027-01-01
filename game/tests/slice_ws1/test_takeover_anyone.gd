extends SceneTree
## docs/VISION.md P4(d): New Journey lets the player live as anyone who already lives in the place they begin, from
## its ruler to its beggars, instead of a made-up newcomer.
##   T1  SpawnPicker.takeover_candidates lists every adult resident of the chosen place (no children), highest
##       standing first (ruler, heir, noble ... beggar), with their role, age and leanings in player words
##   T2  the origin page shows them as cards ("Or live as someone who is already here"); choosing one selects a
##       take-over background (adopt_notable, their name, a lot that fits their standing) and Next reads Begin Journey
##   T3  beginning the journey adopts that very person in the Chronicle (player slot 0's person is their id), skips
##       the character creator, keeps their name, and the session config carries adopt_person
##   T4  choosing the card again sets the take-over aside: a life of your own, the creator next again
##   T5  the capital of a realm offers its ruler, so a player can begin as the ruler of a kingdom
##   godot --headless --path game --script res://tests/slice_ws1/test_takeover_anyone.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")


func _initialize() -> void:
	_go.call_deferred()


func _find(n: Node, nm: String) -> Node:
	return n.find_child(nm, true, false)


func _go() -> void:
	var u = U.new("takeover_anyone")
	var packed: PackedScene = ResourceLoader.load("res://scenes/menu/main_menu.tscn")
	var menu: MainMenu = packed.instantiate()
	menu.player_slot = 0
	menu.saves_root = OS.get_user_data_dir().path_join("takeover_anyone/saves")
	menu.prefs_dir = OS.get_user_data_dir().path_join("takeover_anyone/prefs")
	menu.auto_quit_on_exit = false
	root.add_child(menu)
	menu.ensure_initialized()
	menu.start_new_game_flow(1)
	menu.select_preset("old_empire")
	menu.set_world_seed(9)
	var prep := menu.prepare_spawn_picker()
	u.check(bool(prep.get("ok", false)), "the realm is prepared", prep.get("error", ""))
	var sid := int(menu.spawn_picker.get_slot_state(0).get("settlement_id", 0))

	# T1
	var people: Array = menu.spawn_picker.takeover_candidates(menu.watch_mode.ch, sid, 0)
	var ranks: Array = people.map(func(p: Dictionary) -> int:
		var r := M6SpawnPicker.TAKEOVER_RANK.find(String(p["role"]))
		return M6SpawnPicker.TAKEOVER_RANK.size() if r < 0 else r)
	var sorted := ranks.duplicate()
	sorted.sort()
	var adults := people.all(func(p: Dictionary) -> bool: return int(p["age"]) >= 16 and String(p["role"]) != "child")
	var residents := 0
	for n in menu.watch_mode.ch.get_notables(0):
		if int((n as Dictionary).get("residence", 0)) == sid and int((n as Dictionary).get("age", 0)) >= 16 and String((n as Dictionary).get("role", "")) != "child":
			residents += 1
	u.check(people.size() >= 2 and people.size() == residents and adults and ranks == sorted,
		"T1: %d adult residents offered, highest standing first (%s)" % [people.size(), str(people.map(func(p: Dictionary) -> String: return String(p["role"])))])

	u.check(people.any(func(p: Dictionary) -> bool: return String(p["leanings"]) != "") and M6SpawnPicker.leanings(PackedInt32Array([40, 0, -30])) == "bold and sly",
		"T1b: the residents have something said of their nature (%s)" % String((people[0] as Dictionary)["leanings"]))

	# T2
	menu.set_wizard_step(MainMenu.STEP_ORIGIN)
	await process_frame
	var list := _find(menu, "TakeoverList")
	var pick: Dictionary = people[mini(TownFolk.page_size() - 2, people.size()) - 1]   # the humblest of the notables on the first page
	var card := _find(menu, "Takeover_%d" % int(pick["id"]))
	u.check(list != null and card != null and list.get_child_count() == mini(TownFolk.page_size(), menu.spawn_picker.takeover_everyone(menu.watch_mode.ch, sid, 0).size()),
		"T2: the origin page shows the residents as cards (%d)" % (list.get_child_count() if list != null else -1))
	if card != null:
		(card.find_child("Choose", true, false) as Button).pressed.emit()
	await process_frame
	var bg := menu.spawn_picker.get_selected_background(0)
	u.check(bool(bg.get("takeover", false)) and int(bg.get("adopt_person", 0)) == int(pick["id"]) and String(bg.get("archetype", "")) == "adopt_notable"
			and String(bg.get("character_name", "")) == String(pick["name"]) and menu._wizard_next_btn.text == "Begin Journey",
		"T2: choosing %s (%s) selects their life and Next reads '%s'" % [String(pick["name"]), String(pick["role"]), menu._wizard_next_btn.text])

	# T4 (before T3, which begins the journey)
	var card2 := _find(menu, "Takeover_%d" % int(pick["id"]))
	if card2 != null:
		(card2.find_child("Choose", true, false) as Button).pressed.emit()
	await process_frame
	u.check(not menu.spawn_picker.is_takeover(0) and menu._wizard_next_btn.text != "Begin Journey",
		"T4: choosing again sets the take-over aside ('%s')" % menu._wizard_next_btn.text)
	menu.choose_takeover(int(pick["id"]))

	# T3
	var started: Array = []
	menu.start_world.connect(func(cfg: Dictionary) -> void: started.append(cfg))
	menu._wizard_next_btn.pressed.emit()
	await process_frame
	var cfg: Dictionary = started[0] if not started.is_empty() else {}
	var me := 0
	for pl in menu.watch_mode.ch.players():
		if int((pl as Dictionary).get("slot", -1)) == 0:
			me = int((pl as Dictionary).get("person", 0))
	u.check(not started.is_empty() and int(cfg.get("adopt_person", 0)) == int(pick["id"]) and me == int(pick["id"])
			and menu.current_screen != MainMenu.SCREEN_CREATOR and String((cfg.get("creator", {}) as Dictionary).get("name", "")) == String(pick["name"]),
		"T3: the journey begins in %s's life (Chronicle person %d, adopt %d), no creator" % [String(pick["name"]), me, int(cfg.get("adopt_person", 0))])

	# T5
	var capital := 0
	var ruler_id := 0
	for r in menu.watch_mode.ch.get_realms():
		var rd: Dictionary = r
		if bool(rd.get("alive", false)) and int(rd.get("capital", 0)) > 0 and int(rd.get("leader", 0)) > 0:
			capital = int(rd["capital"])
			ruler_id = int(rd["leader"])
			break
	var at_cap: Array = menu.spawn_picker.takeover_candidates(menu.watch_mode.ch, capital, 1)
	u.check(capital > 0 and not at_cap.is_empty() and String((at_cap[0] as Dictionary)["role"]) == "ruler" and int((at_cap[0] as Dictionary)["id"]) == ruler_id,
		"T5: the capital offers its ruler first (%s)" % (str(at_cap[0]) if not at_cap.is_empty() else "none"))
	var tk := menu.spawn_picker.choose_takeover(menu.watch_mode.ch, capital, 1, ruler_id)
	u.check(bool(tk.get("ok", false)) and String((tk.get("background", {}) as Dictionary).get("summary", "")).contains("You rule"),
		"T5: taking over the ruler: %s" % String((tk.get("background", {}) as Dictionary).get("summary", "")))

	# T6: one lord. Whom the first page names is the one the journey ties him to, in every town, also where the ruler lives elsewhere.
	var J := preload("res://scenes/valley/journey_start.gd")
	var ch: Object = menu.watch_mode.ch
	var seen := {"here": 0, "elsewhere": 0}
	var two: Array = []
	var planted: Array = []
	for st: Dictionary in ch.call(&"get_settlements"):
		var town := int(st.get("id", 0))
		for c: Dictionary in menu.spawn_picker.takeover_candidates(ch, town, 1).filter(func(x: Dictionary) -> bool: return String(x["role"]) != "ruler").slice(0, 1):
			var b: Dictionary = menu.spawn_picker.choose_takeover(ch, town, 1, int(c["id"])).get("background", {})
			var ties: Array = b.get("social_ties", [])
			if ties.is_empty() or String((ties[0] as Dictionary).get("relation", "")) != "liege":
				continue
			var want := String((ties[0] as Dictionary)["person_name"])
			for p: bool in [false, true]:
				J.planted_lord_here = p
				var tie := J.resolve_opening_tie(ch, town, int(c["id"]), b)
				if String(tie.get("partner_name", "")) != want or not String(b["summary"]).contains(want):
					(planted if p else two).append([String(c["name"]), want, String(tie.get("partner_name", "")), String(tie.get("source", ""))])
				elif not p:
					seen["elsewhere" if String(tie["source"]) == "elsewhere" else "here"] += 1
			J.planted_lord_here = false
	u.check(two.is_empty() and int(seen["elsewhere"]) > 0 and not planted.is_empty(), "T6: one lord in every town, also one who lives elsewhere; planted, two", [seen, two.slice(0, 4), planted.slice(0, 2)])
	root.remove_child(menu)
	menu.free()
	quit(u.finish())
