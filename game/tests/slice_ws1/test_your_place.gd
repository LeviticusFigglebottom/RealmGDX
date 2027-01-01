extends SceneTree
## docs/VISION.md P4(d): a journey that takes over someone who already lives here arrives knowing it.
##   Y1  a take-over of one of the place's guards, clerks or hands (no way to begin chosen): the start choice is
##       "Your Place", its body is who you are and whom you answer to, its plaques "Show me the valley" / "Take up my
##       life", and the second says what a servant's place lets them do; the town goes by its one walked name; the opening tie is their own lord ("liege"),
##       not a stranger's hook
##   Y2  the same for the highest-born resident (a ruler, heir or noble): the second plaque names the War Council
##       Table's decrees and the Realm Ledger's key; the opening tie is the one who keeps their counsel
##   Y3  the panel itself shows those words when asked; taking up the life sets The Road In aside
##   Y4  a made character gets the stranger's card
##   godot --headless --path game --script res://tests/slice_ws1/test_your_place.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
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


## Boots a journey in old_empire seed 9 that takes over the first candidate whose role is in `roles` ([] = no
## take-over). Returns {launcher, valley, pid, role}.
func _boot(tag: String, roles: Array) -> Dictionary:
	var launcher := _make_launcher(tag)
	await _frames(3)
	var menu := launcher.menu_node
	menu.ensure_initialized()
	menu.select_preset("old_empire")
	menu.set_world_seed(9)
	menu.select_experience("")
	menu.prepare_spawn_picker()
	var pid := 0
	var role := ""
	if not roles.is_empty():
		var sid := int(menu.spawn_picker.get_slot_state(0).get("settlement_id", 0))
		for c: Variant in menu.spawn_picker.takeover_candidates(menu.watch_mode.ch, sid, 0):
			if String((c as Dictionary).get("role", "")) in roles:
				pid = int((c as Dictionary).get("id", 0))
				role = String((c as Dictionary).get("role", ""))
				break
		menu.choose_takeover(pid)
	menu.launch_new_world()
	await _frames(6)
	for _i in 20:
		await physics_frame
	return {"launcher": launcher, "valley": launcher.active_world as LivingValley, "pid": pid, "role": role}


func _go() -> void:
	var u = U.new("your_place")
	_tmp_root = OS.get_user_data_dir().path_join("your_place")
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var groups: Dictionary = JourneyExperiences.data().get("takeover_groups", {})

	# Y1: a servant
	var b := await _boot("s", groups.get("serve", []))
	var v: LivingValley = b.valley
	var o := ValleyOrientation.of(v) if v != null else null
	var place := o.takeover_info() if o != null else {}
	var off := o.way_words() if o != null else {}
	var op: Dictionary = v.session.journey.get("opening", {}) if v != null and v.session.journey.get("opening") is Dictionary else {}
	u.check(int(b.pid) > 0 and int(place.get("person", 0)) == int(b.pid) and String(place.get("group", "")) == "serve",
		"Y1: the valley knows it took over %s (%s, group %s)" % [String(place.get("name", "")), String(b.role), String(place.get("group", ""))])
	u.check(String(off.get("title", "")) == "Your Place" and String(off.get("body", "")).contains(String(place.get("name", "?")))
			and String(off.get("body", "")).contains("You answer to") and String(off.get("told", "")) == "Take up my life"
			and (String(off.get("told_hint", "")).contains("notice board") or (TownDuty.place_words(v) != "" and String(off.get("told_hint", "")).contains(TownDuty.place_words(v).left(24)))) and not String(off.get("body", "")).contains("a stranger")
			and String(off.get("body", "")).contains(v.session.settlement_name()) and (v.session.recorded_name() == v.session.settlement_name() or not String(off.get("body", "")).contains(v.session.recorded_name())),
		"Y1: the start choice is Your Place, in their own life", off)
	u.check(String(op.get("kind", "")) == "liege" and String(op.get("hook", "")).contains("expects to hear from you"),
		"Y1: the opening tie is their own lord: %s" % String(op.get("hook", "")))

	# Y3: no card comes up over his own morning: somebody of that life says it (ValleyOwnLife, test_own_life)
	var asked := o.ask_road_choice() if o != null else true
	await _frames(2)
	u.check(not asked and not o.has_question() and v.find_child("RoadChoicePanel", true, false) == null, "Y3: no page is laid before a life he has taken up (asked=%s)" % str(asked))
	var line := OrientationLine.of(v.session) if v != null else null
	u.check(line != null and not line.offer_pending(0) and line.is_resident(0) and not ValleyOrientation.is_asking(v),
		"Y3: he is a resident, and nothing more is asked")
	await _free_launcher(b.launcher)

	# Y2: a ruler, heir or noble
	var b2 := await _boot("r", groups.get("rule", []))
	var v2: LivingValley = b2.valley
	var o2 := ValleyOrientation.of(v2) if v2 != null else null
	var off2 := o2.way_words() if o2 != null else {}
	var op2: Dictionary = v2.session.journey.get("opening", {}) if v2 != null and v2.session.journey.get("opening") is Dictionary else {}
	u.check(int(b2.pid) > 0 and String(off2.get("title", "")) == "Your Place"
			and String(off2.get("told_hint", "")).contains("War Council Table") and not String(off2.get("told_hint", "")).contains("{open_ledger}"),
		"Y2: a %s's place names the decrees and the Realm Ledger: %s" % [String(b2.role), String(off2.get("told_hint", ""))])
	var want_kind := "counsel" if String(b2.role) == "ruler" else "liege"
	u.check(String(op2.get("kind", "")) == want_kind and String(op2.get("hook", "")) != "" and not String(op2.get("hook", "")).contains("compass"),
		"Y2: the opening tie fits a %s (%s): %s" % [String(b2.role), String(op2.get("kind", "")), String(op2.get("hook", ""))])
	await _free_launcher(b2.launcher)

	# Y4: a made character
	var b3 := await _boot("m", [])
	var v3: LivingValley = b3.valley
	var o3 := ValleyOrientation.of(v3) if v3 != null else null
	var off3 := o3.way_offer() if o3 != null else {}
	u.check(o3 != null and o3.takeover_info().is_empty() and String(off3.get("title", "")) == ScreenWords.w("quest.wilkin.card.title") and String(off3.get("told", "")) == ScreenWords.w("quest.wilkin.card.act"),
		"Y4: a made character gets the stranger's card (%s)" % String(off3.get("title", "")))
	await _free_launcher(b3.launcher)

	# Y5: a chosen way to begin opens with a card that says who you are, why, and where to go first; read once
	var l4 := _make_launcher("w")
	await _frames(3)
	var m4 := l4.menu_node
	m4.ensure_initialized()
	m4.set_world_seed(9)
	m4.select_experience("ruler")
	m4.prepare_spawn_picker()
	m4.launch_new_world()
	await _frames(6)
	for _i in 20:
		await physics_frame
	var v4 := l4.active_world as LivingValley
	var o4 := ValleyOrientation.of(v4)
	var w4 := o4.way_words()
	u.check(String(w4.get("title", "")) == "Your Place" and String(w4.get("told", "")) == "Take up my life"
			and String(w4.get("told_hint", "")).contains("War Council Table") and not (String(w4.get("body", "")) + String(w4.get("told_hint", ""))).contains("{"),
		"Y5: Rule a Realm opens with your place in it", w4)
	await _free_launcher(l4)
	l4 = _make_launcher("x")
	await _frames(3)
	m4 = l4.menu_node
	m4.ensure_initialized()
	m4.set_world_seed(9)
	m4.select_experience("war")                # a way to begin that takes over nobody
	m4.prepare_spawn_picker()
	m4.launch_new_world()
	await _frames(6)
	for _i in 20:
		await physics_frame
	v4 = l4.active_world as LivingValley
	o4 = ValleyOrientation.of(v4)
	# A card open at that second does not lose the arrival's own (cloud PR): it waits, and is asked once the card is gone.
	v4.hud_orchestrator._card_open = true
	var lost := o4.ask_road_choice()
	u.check(not lost and o4.has_question(), "Y6: with another card open the arrival's card waits, unlost")
	v4.hud_orchestrator._card_open = false
	var asked4 := o4.ask_road_choice()
	await _frames(4)
	var p4 := v4.find_child("RoadChoicePanel", true, false) as RoadChoicePanel
	u.check(asked4 and p4 != null and p4.is_told() and p4.buttons.size() == 1, "Y5: the card stands until it is read, with one plaque")
	if p4 != null:
		p4.chosen.emit("told")
	await _frames(2)
	u.check(o4.way_offer().is_empty() and not ValleyOrientation.is_asking(v4) and not o4.ask_road_choice(), "Y5: once read it does not come back")
	for way2: String in ["guided", "sandbox", "war", "takeover", "takeover_guided"]:
		u.check((OrientationLine.data().get("offer_ways", {}) as Dictionary).get(way2) is Dictionary, "Y5: words for %s" % way2)
	await _free_launcher(l4)
	quit(u.finish())
