extends SceneTree
## docs/VISION.md P2: New Journey offers logical ways to begin (data/config/experiences.json, JourneyExperiences).
##   X1  the data: six ways, none chosen by default (the journey then asks the road on arrival, as before); every road is guided or sandbox; every take-over group names Chronicle
##       roles the spawn picker ranks
##   X2  "How you want to begin" on New Journey's first page: one toggle per way and the chosen one's pitch; A Land at
##       War sets the Shattered Provinces preset
##       A Merchant's Life lives by the roads to other towns: not on the page while the country is off (as shipped), back by
##       itself when it is on; a journey begun so still knows its way. PLANTED: every way offered fails the same check
##   X3  Rule a Realm takes over the highest-born resident of the place you begin (its ruler when the court sits
##       there); Serve a Household one of its guards, clerks or hands; going back to A Guided Beginning sets the
##       take-over aside
##   X4  through the launcher, Quick Begin with Rule a Realm: the valley boots in that person's life (the Chronicle's
##       slot 0 person), the journey keeps {id ruler, road sandbox}, and the opening's start choice is already
##       answered (The Road In set aside, nothing asked); with A Guided Beginning The Road In is under way
##   godot --headless --path game --script res://tests/slice_ws1/test_journey_experiences.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const LAUNCHER_SCENE := "res://scenes/launcher.tscn"

var _tmp_root := ""


func _initialize() -> void:
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _make_launcher(tag: String) -> RealmLauncher:
	var saves := _tmp_root.path_join(tag + "_saves")
	var prefs := _tmp_root.path_join(tag + "_prefs")
	DirAccess.make_dir_recursive_absolute(saves)
	DirAccess.make_dir_recursive_absolute(prefs)
	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = saves
	launcher.prefs_dir = prefs
	launcher.slot = 0
	root.add_child(launcher)
	return launcher


func _free_launcher(launcher: RealmLauncher) -> void:
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)


func _role_of(menu: MainMenu, pid: int) -> String:
	for n in menu.watch_mode.ch.get_notables(0):
		if int((n as Dictionary).get("id", 0)) == pid:
			return String((n as Dictionary).get("role", ""))
	return ""


func _go() -> void:
	var u = U.new("journey_experiences")
	OS.set_environment("REALM_REGION", "0")
	_tmp_root = OS.get_user_data_dir().path_join("journey_experiences")
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	# X1
	var exps := JourneyExperiences.all()
	var roads_ok := exps.all(func(e: Dictionary) -> bool: return String(e.get("road", "")) in ["guided", "sandbox"])
	var groups: Dictionary = JourneyExperiences.data().get("takeover_groups", {})
	var roles_ok := true
	for g: String in groups.keys():
		for r: Variant in groups[g]:
			roles_ok = roles_ok and M6SpawnPicker.TAKEOVER_RANK.has(String(r))
	var takes_ok := exps.all(func(e: Dictionary) -> bool: return String(e.get("takeover", "")) == "" or groups.has(String(e["takeover"])))
	u.check(exps.size() == 6 and JourneyExperiences.default_id() == "" and roads_ok and roles_ok and takes_ok,
		"X1: six ways to begin, none by default, roads and take-over groups valid", [exps.size(), roads_ok, roles_ok, takes_ok])

	var launcher := _make_launcher("x")
	await _frames(3)
	var menu := launcher.menu_node
	menu.ensure_initialized()
	# X2
	menu.start_new_game_flow(1)
	await _frames(2)
	var row := menu.find_child("ExperienceRow", true, false)
	var pitch := menu.find_child("ExperiencePitch", true, false) as Label
	var none_pressed := row != null and row.get_children().all(func(b: Node) -> bool: return not (b as Button).button_pressed)
	u.check(row != null and row.get_child_count() == 5 and none_pressed and pitch != null and pitch.text.begins_with("Choose one, or leave it"),
		"X2: the first page offers %d ways to begin, none pressed until chosen" % (row.get_child_count() if row != null else -1))
	var here := JourneyPlaces.region_on()
	var off := row != null and not here and menu.find_child("Experience_trade", true, false) == null
	JourneyExperiences.offer_all = true
	menu._rebuild_wizard_step_body()
	await _frames(2)
	var planted := menu.find_child("Experience_trade", true, false) != null
	JourneyExperiences.offer_all = false
	OS.set_environment("REALM_REGION", "1")
	menu._rebuild_wizard_step_body()
	await _frames(2)
	var on := menu.find_child("Experience_trade", true, false) != null
	OS.set_environment("REALM_REGION", "0")
	menu._rebuild_wizard_step_body()
	await _frames(2)
	u.check(off and planted and on and menu.find_child("Experience_trade", true, false) == null and not JourneyExperiences.find("trade").is_empty(),
		"X2: A Merchant's Life is offered with the country on and only then", [off, planted, on])
	var war_btn := menu.find_child("Experience_war", true, false) as Button
	if war_btn != null:
		war_btn.pressed.emit()
	await _frames(2)
	u.check(menu.experience_id == "war" and menu.schema_config.active_preset_id == "shattered_provinces",
		"X2: A Land at War sets the Shattered Provinces preset (%s)" % menu.schema_config.active_preset_id)
	# X3
	menu.select_preset("old_empire")
	menu.set_world_seed(9)
	menu.select_experience("ruler")
	menu.prepare_spawn_picker()
	var bg := menu.spawn_picker.get_selected_background(0)
	var sid := int(menu.spawn_picker.get_slot_state(0).get("settlement_id", 0))
	var cands: Array = menu.spawn_picker.takeover_candidates(menu.watch_mode.ch, sid, 0)
	var want := JourneyExperiences.takeover_pick(JourneyExperiences.find("ruler"), cands)
	u.check(bool(bg.get("takeover", false)) and int(bg.get("adopt_person", 0)) == want and want > 0 and _role_of(menu, want) in ["ruler", "heir", "noble"],
		"X3: Rule a Realm takes over %s (%s)" % [String(bg.get("character_name", "")), _role_of(menu, want)])
	menu.select_experience("servant")
	menu.prepare_spawn_picker()
	var bg2 := menu.spawn_picker.get_selected_background(0)
	var serve: Array = JourneyExperiences.data()["takeover_groups"]["serve"]
	u.check(bool(bg2.get("takeover", false)) and String(bg2.get("role", "")) in serve,      # (one of the common people may be taken: the Chronicle names them when the journey begins)
		"X3: Serve a Household takes over %s (%s, %d)" % [String(bg2.get("character_name", "")), String(bg2.get("role", "")), int(bg2.get("age", 0))])
	# X5: nobody begins a working life at seventy, in none of the six worlds; planted: as it was, somebody does
	var old: Array = []
	var was_old := 0
	for p: String in menu.schema_config.preset_order.slice(0, 6):
		menu.select_preset(p)
		menu.set_world_seed(3)
		for id: String in ["servant", "trade"]:
			menu.select_experience(id)
			menu.prepare_spawn_picker()
			var place := int(menu.spawn_picker.get_slot_state(0).get("settlement_id", 0))
			var folk: Array = menu.spawn_picker.takeover_everyone(menu.watch_mode.ch, place, 0)
			var who: Dictionary = menu.spawn_picker.get_selected_background(0)
			var most := int(((JourneyExperiences.data()["takeover_ages"] as Dictionary)[String(JourneyExperiences.find(id)["takeover"])] as Dictionary)["most"])
			if not bool(who.get("takeover", false)) or int(who.get("age", 99)) > most or int(who.get("age", 0)) < 18:
				old.append("%s %s: %s, %d" % [p, id, who.get("character_name", "?"), int(who.get("age", 0))])
			JourneyExperiences.planted_oldest = true
			var before := JourneyExperiences.takeover_pick(JourneyExperiences.find(id), folk)
			JourneyExperiences.planted_oldest = false
			was_old += folk.filter(func(c: Dictionary) -> bool: return int(c["id"]) == before and int(c["age"]) > most).size()
	u.check(old.is_empty() and was_old > 6, "X5: a guard and a merchant begin in the strength of their years in six worlds; planted: %d of 12 were too old" % was_old, old)
	menu.select_preset("old_empire")
	menu.set_world_seed(9)
	menu.select_experience("guided")
	menu.prepare_spawn_picker()
	u.check(not menu.spawn_picker.is_takeover(0), "X3: A Guided Beginning sets the take-over aside")
	# X4: Rule a Realm through Quick Begin
	menu.select_experience("ruler")
	var cfg := menu.launch_new_world()
	await _frames(6)
	var valley := launcher.active_world as LivingValley
	var me := 0
	if valley != null:
		for pl in valley.session.chronicle.call(&"players"):
			if int((pl as Dictionary).get("slot", -1)) == 0:
				me = int((pl as Dictionary).get("person", 0))
	for _i in 30:
		await physics_frame
	var line := OrientationLine.of(valley.session) if valley != null else null
	var j: Dictionary = valley.session.journey if valley != null else {}
	u.check(valley != null and me > 0 and me == int(cfg.get("adopt_person", -1))
			and String((j.get("experience", {}) as Dictionary).get("road", "")) == "sandbox" and String((j.get("experience", {}) as Dictionary).get("id", "")) == "ruler",
		"X4: the valley boots in the ruler's life (person %d) and the journey keeps the way it began %s" % [me, str(j.get("experience", {}))])
	u.check(line != null and not line.offer_pending(0) and not line.is_active(0) and not ValleyOrientation.is_asking(valley),
		"X4: Rule a Realm answered the start choice: The Road In is set aside and nothing is asked")
	await _free_launcher(launcher)
	# X4: A Guided Beginning
	var l2 := _make_launcher("g")
	await _frames(3)
	var m2 := l2.menu_node
	m2.ensure_initialized()
	m2.select_preset("old_empire")
	m2.set_world_seed(9)
	m2.select_experience("guided")
	m2.launch_new_world()
	await _frames(6)
	for _i in 30:
		await physics_frame
	var v2 := l2.active_world as LivingValley
	var line2 := OrientationLine.of(v2.session) if v2 != null else null
	u.check(line2 != null and not line2.offer_pending(0) and line2.is_active(0) and not ValleyOrientation.is_asking(v2),
		"X4: A Guided Beginning starts The Road In at once (step '%s')" % (line2.current_step_id(0) if line2 != null else ""))
	await _free_launcher(l2)
	quit(u.finish())
