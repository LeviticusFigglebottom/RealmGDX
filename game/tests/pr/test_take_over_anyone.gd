extends SceneTree
## Cloud PR gate (spec row V15): New Journey can take over anyone who lives in the town, ruler to servant, and the town
## knows him. The Old Empire, seed 11, by keys, pad and mouse from "Where you begin" to the evening.
##   TA01 the pages hold every grown person of the town once (the Chronicle's notables and its households), and go round
##   TA02 the first page has a servant and a beggar; the kinds of folk narrow the list (the poor: one press)
##   TA03 the pages turn by Enter, by the pad and by the mouse on their buttons; focus stays under the thumb
##   TA04 the list lies inside the window at 16:9 and 21:9
##   TA05 a beggar chosen by keys is that very person in the Chronicle: id, name, age, house, and a beggar by role
##   TA06 he starts with a beggar's purse, clothes and standing, and his card and journal never call him a stranger
##   TA07 three townsfolk met by E call him by name, and nobody speaks as to a stranger; F5 and F9 change nothing
##   TA08 he comes to the evening; the Flagon's people know him too
##   TA09 (test_take_over_lord) a lord is known the same way to the evening, by name and as a lord
##   TA10 (test_take_over_servant) a servant has the house he serves and his own people at home, and gets his day's work in that house's name
##   TA11 planted faults: without the mark he is a stranger again; the same town gives the same list; a Chronicle that
##        cannot name its common people offers its notables
##
##   godot --headless --path game --script res://tests/pr/test_take_over_anyone.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const STRANGER := "(?i)stranger|new face|traveller|wanderer|outlander|don't know you|not from round|walked a long way|grandfather's|are you lost|off the road"

var u: Object
var la: RealmLauncher
var menu: MainMenu
var view: Viewport                 # where the menu is: a window of a known size for the list, the game itself for a journey
var v: LivingValley
var strange := RegEx.create_from_string(STRANGER)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		view.push_input(e)
	await _frames(3)


func _pad(btn: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = btn
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		view.push_input(e)
	await _frames(3)


func _click(c: Control) -> void:
	(menu._wizard_scroll as ScrollContainer).ensure_control_visible(c)
	await _frames(2)
	var at := c.get_global_transform_with_canvas() * (c.size * 0.5)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		view.push_input(e, true)
	await _frames(3)


func _find(nm: String) -> Control:
	return menu.find_child(nm, true, false) as Control


func _shown() -> Array:
	return _find("TakeoverList").get_children().map(func(c: Node) -> int: return int(String(c.name).trim_prefix("Takeover_")))


## New Journey at "Where you begin", the preset and seed chosen.
func _menu(tag: String) -> void:
	var tmp := OS.get_user_data_dir().path_join("pr_anyone_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	FD.rooms = RoomsSwitch.NEW_JOURNEYS		# (as a player gets it: the Flagon as the town's own hall, one word at its door)
	la = FD.make_launcher(self, tmp, tag)
	FlagonDoor.one_verb = true
	await _frames(3)
	menu = la.menu_node
	view = root
	await _origin()


## The menu alone in a window of 16:9 (a headless root window has no real size: test_ui_safe_zone).
func _menu_in_window(tag: String) -> void:
	view = SubViewport.new()
	(view as SubViewport).size = Vector2i(1600, 900)
	root.add_child(view)
	menu = (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate()
	menu.saves_root = OS.get_user_data_dir().path_join("pr_anyone_%s/saves" % tag)
	menu.prefs_dir = OS.get_user_data_dir().path_join("pr_anyone_%s/prefs" % tag)
	menu.auto_quit_on_exit = false
	view.add_child(menu)
	menu.ensure_initialized()
	await _origin()


func _origin() -> void:
	menu.start_new_game_flow(1)
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	menu.set_wizard_step(MainMenu.STEP_ORIGIN)
	await _frames(4)


func _everyone() -> Array:
	return menu.spawn_picker.takeover_everyone(menu.watch_mode.ch, int(menu.spawn_picker.get_slot_state(0)["settlement_id"]), 0)


func _first(station: String) -> Dictionary:
	for c: Dictionary in _everyone().slice(0, TownFolk.page_size()):
		if String(c["station"]) == station:
			return c
	return {}


## Moves the focus with the arrow keys to `c`: down the page, across a row. False when they cannot reach it.
func _arrow_to(c: Control) -> bool:
	for _i in 90:
		var f := view.gui_get_focus_owner()
		if f == c:
			return true
		if f == null:
			await _key(KEY_DOWN)
			continue
		var a := f.get_global_rect().get_center()
		var b := c.get_global_rect().get_center()
		if absf(a.y - b.y) > 14.0:
			await _key(KEY_DOWN if b.y > a.y else KEY_UP)
		else:
			await _key(KEY_RIGHT if b.x > a.x else KEY_LEFT)
		if view.gui_get_focus_owner() == f:           # the way is shut here: step sideways and go on
			await _key(KEY_RIGHT if b.x > a.x else KEY_LEFT)
	return false


## Chooses `who` on the first page by the arrows and Enter, walks to Begin Journey and presses it.
func _begin_as(who: Dictionary) -> bool:
	var card := _find("Takeover_%d" % int(who["id"]))
	if card == null or not await _arrow_to(card.get_node("Choose") as Control):
		print("  the arrows did not reach ", who["name"], "; focus on ", view.gui_get_focus_owner())
		return false
	await _key(KEY_ENTER)
	if int(menu.spawn_picker.get_selected_background(0).get("adopt_person", 0)) != int(who["id"]):
		return false
	print("card: ", (menu.spawn_picker.get_selected_background(0)["summary"]))
	if not await _arrow_to(menu._wizard_next_btn):
		print("  the arrows did not reach Begin Journey; focus on ", view.gui_get_focus_owner())
		return false
	await _key(KEY_ENTER)
	for _i in 600:
		if la.active_world is LivingValley:
			break
		await process_frame
	await _frames(40)
	v = la.active_world as LivingValley
	return v != null


func _person(pid: int) -> Dictionary:
	for n: Dictionary in v.session.chronicle.call(&"get_notables", 0):
		if int(n["id"]) == pid:
			return n
	return {}


## Walks up to `n` townsfolk one after another and presses E: what each said first. {key: [first line, all lines]}
func _meet(n: int, skip: Array = []) -> Dictionary:
	var talk := ValleyTalk.of(v)
	var out := {}
	for _round in 14:
		for c: Dictionary in talk._candidates():
			if out.size() >= n:
				return out
			var key := String(c["key"])
			if out.has(key) or key in skip or (TownDuty._residents(v) as ValleyResidents).agent(key) == null:
				continue                                         # a story's figure stands where the story put him: no townsman to walk up to
			for off: Vector3 in [Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2)]:
				var a := (TownDuty._residents(v) as ValleyResidents).agent(key)
				LJ.stand(v, a.pos + off, a.pos)
				await _frames(2)
				LJ.face(v, a.pos)
				await LJ.press(self, v, &"interact")
				var met := talk.is_open() and talk.talking_key == key
				if met:
					var lines: Array = talk.last_response.get("lines", [])
					out[key] = [String(lines[0]["text"]), " / ".join(PackedStringArray(lines.map(func(l: Dictionary) -> String: return String(l["text"]))))]
				if talk.is_open():
					talk.close()
					await _frames(2)
				if met:
					break
		ValleyLawLife.pass_minutes(v, 15)
		await _frames(4)
	return out


func _to_hour(h: float) -> void:
	ValleyLawLife.pass_minutes(v, posmod(roundi((h - TownLife.hour_of(v)) * 60.0), 1440))
	await _frames(20)


func _card_words() -> String:
	var o := ValleyOrientation.of(v)
	var l := o.line()
	return "%s | %s | %s" % [str(o.way_offer()), str(l.beat(v.local_slot)), str(o.way_words())]


func _leave() -> void:
	la.return_to_menu()
	await _frames(3)
	root.remove_child(la)
	la.free()
	await _frames(3)


func _go() -> void:
	await process_frame
	u = U.new("take_over_anyone")
	await _part()
	quit(u.finish())


## One journey a process (a walked valley takes 2 to 3 GB): the lord's and the servant's are suites of their own.
func _part() -> void:
	(InputBinder.new(true) as InputBinder).apply_slot_to_input_map(0)
	await _menu_in_window("list")
	var ch: Object = menu.watch_mode.ch
	var sid := int(menu.spawn_picker.get_slot_state(0)["settlement_id"])

	# TA01 to TA03: the list
	var named := 0
	for n: Dictionary in ch.call(&"get_notables", 0):
		if int(n["residence"]) == sid and int(n["age"]) >= 16 and String(n["role"]) != "child":
			named += 1
	var common: Array = ch.call(&"commoners", sid)
	var before := String(ch.call(&"state_hash"))
	var town := _everyone()
	var pages := ceili(float(town.size()) / TownFolk.page_size())
	var seen := {}
	var twice := 0
	var first := _shown()
	(_find("TakeoverPager").get_node("Next") as Button).grab_focus()
	for _p in pages:
		for id: int in _shown():
			twice += 1 if seen.has(id) else 0
			seen[id] = true
		await _key(KEY_ENTER)
	print("%d people of %d named and %d common, %d pages; %s" % [town.size(), named, common.size(), pages, (_find("TakeoverCount") as Label).text])
	u.check(common.size() > 40 and town.size() == named + common.size() and seen.size() == town.size() and twice == 0 and _shown() == first and String(ch.call(&"state_hash")) == before,
		"TA01 the pages hold the whole town once and go round; looking changes nothing", [town.size(), named, common.size(), seen.size(), twice])
	var roles := town.slice(0, first.size()).map(func(c: Dictionary) -> String: return String(c["role_word"]))
	print("first page: ", roles)
	var poor := _find("Folk_poor") as Button
	await _click(poor)
	var all_poor := _shown().all(func(id: int) -> bool: return town.any(func(c: Dictionary) -> bool: return int(c["id"]) == id and String(c["role"]) in ["beggar", "criminal", "gravedigger", "executioner"]))
	var n_poor := _shown().size()
	await _click(_find("Folk_all"))
	u.check(int(_first("servant").get("id", 0)) in first and int(_first("beggar").get("id", 0)) in first and String(_first("servant").get("master", "")) != "" and n_poor > 0 and all_poor and _shown() == first,
		"TA02 a servant and a beggar on the first page; the poor by one press", [roles, n_poor])

	(_find("TakeoverPager").get_node("Next") as Button).grab_focus()
	await _pad(JOY_BUTTON_A)
	var by_pad := _shown()
	var held := view.gui_get_focus_owner() != null and view.gui_get_focus_owner().name == &"Next"
	await _click(_find("TakeoverPager").get_node("Next") as Control)
	var by_mouse := _shown()
	await _arrow_to(_find("TakeoverPager").get_node("Previous") as Control)
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	u.check(by_pad != first and by_mouse != by_pad and by_mouse != first and _shown() == first and held,
		"TA03 pad, mouse and keys turn the page", [first.slice(0, 2), by_pad.slice(0, 2), by_mouse.slice(0, 2), held])

	var out: Array = []
	for sz: Vector2i in [Vector2i(1600, 900), Vector2i(2133, 900)]:
		(view as SubViewport).size = sz
		await _frames(4)
		var room := (menu._wizard_scroll as ScrollContainer).get_global_rect()
		for nm: String in ["TakeoverList", "TakeoverGroups", "TakeoverPager"]:
			var r := _find(nm).get_global_rect()
			if r.size.x < 200.0 or r.position.x < room.position.x - 1.0 or r.end.x > room.end.x + 1.0:
				out.append([sz, nm, r, room])
	u.check(out.is_empty(), "TA04 inside the window at 16:9 and 21:9", out)
	var again := menu.spawn_picker
	again._folk = {}
	var same := str(_everyone()) == str(town)
	u.check(KnownHere.station_of({"title": "Noble of Elmere"}) == "rule" and KnownHere.station_of({"title": "Priest of Elmere"}) == KnownHere.HOME
		and not KnownHere.taken_over({"background": {"archetype": "market_craft"}}), "TA06b a journey saved before stations were kept is known by its title")
	u.check(same and TownFolk.commoners(RefCounted.new(), sid, []).is_empty(), "TA11a the same town, the same list; an older Chronicle offers its notables", same)

	view.queue_free()
	await _frames(3)

	# TA05 to TA08: the beggar
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await _menu("beggar")
	ch = menu.watch_mode.ch
	var who := _first("beggar")
	var house: Array = ch.call(&"household_people", int(who["common"]["household"]))
	var ok := await _begin_as(who)
	u.check(ok, "TA05a a beggar is chosen and begun by keys", who)
	if not ok:
		return
	var me := _person(int(who["id"]))
	var row: Dictionary = (v.session.chronicle.call(&"players") as Array)[0]
	u.check(int(row["person"]) == int(who["id"]) and String(me.get("role", "")) == "beggar" and String(me["name"]) == String(who["name"]) and absi(int(me["age"]) - int(who["age"])) <= 1 and bool(me["promoted"])
		and house.any(func(p: Dictionary) -> bool: return int(p["id"]) == int(who["id"])) and int(me["residence"]) == sid,
		"TA05 he is that very person, and a beggar in the Chronicle", [me, row["person"]])
	var led: ItemLedger = v.session.m9_world.item_ledger
	var things: Array = led.list_items(0).map(func(it: Variant) -> String: return String(it.base_id) if it is ItemModel else String((it as Dictionary).get("base_id", "")))
	var words := _card_words()
	print("things: ", things, " | purse ", v.session.surfaces.coin_of(0), "\ncard and journal: ", words)
	u.check(int(v.session.surfaces.coin_of(0)) == 10 and "clo.rags" in things and not things.any(func(b: String) -> bool: return b.begins_with("wpn.")) and String(KnownHere.of(v.session.deeds.ensure(), v.session.deeds.person_of(0)).get("station", "")) == "beggar"
		and words.contains(String(who["name"])) and strange.search(words) == null, "TA06 a beggar's purse, rags and words", [v.session.surfaces.coin_of(0), things, strange.search(words)])
	ValleyOrientation.of(v).choose("skip")
	ValleyOrientation.of(v).set_process(false)
	var given := String(who["name"]).get_slice(" ", 0)
	var met := await _meet(3)
	for k: String in met:
		print("  ", k, ": ", met[k][1])
	u.check(met.size() == 3 and met.values().all(func(s: Array) -> bool: return String(s[0]).contains(given) and strange.search(String(s[1])) == null), "TA07 three of the town call him by name", met)
	await LJ.press(self, v, &"quick_save")
	await _frames(10)
	await LJ.press(self, v, &"quick_load")
	await _frames(40)
	ValleyOrientation.of(v).set_process(false)
	var later := await _meet(2, met.keys())
	print("after F9: ", later)
	u.check(later.size() == 2 and later.values().all(func(s: Array) -> bool: return String(s[0]).contains(given) and strange.search(String(s[1])) == null) and String(_person(int(who["id"])).get("role", "")) == "beggar",
		"TA07b and after F5 and F9", later)
	await _to_hour(20.0)
	var eve := await _meet(1, met.keys() + later.keys())
	var j := {"background": v.session.journey["background"], "adopt_person": v.session.journey["adopt_person"]}
	var inn: Object = load("res://people/inn_seed.gd").call(&"build", 11)
	var pid: int = inn.call(&"player_join", 0, String(who["name"]), {})
	KnownHere.apply(inn, pid, j)
	var svc := DialogueService.new(inn)
	var marta := String((svc.choose(pid, int(inn.call(&"person_by_key", &"marta")), "open")["lines"] as Array)[0]["text"])
	print("evening: ", eve, " | Marta at the Flagon: ", marta)
	u.check(eve.size() == 1 and String((eve.values()[0] as Array)[0]).contains(given) and TownLife.hour_of(v) >= 20.0 and marta.contains(given) and strange.search(marta) == null, "TA08 the evening, and the Flagon", [eve, marta])
	# planted: the mark taken off, as before this change
	var st: Object = v.session.deeds.ensure()
	(st.extra[v.session.deeds.person_of(0)] as Dictionary).erase("known_here")
	var plain := {}
	for id: int in st.persons.keys():
		if not st.is_player(id) and not String(st.extra.get(id, {}).get("key", "")) in met.keys() + later.keys() + eve.keys() and plain.size() < 4:
			plain[id] = String(((v.session.deeds.dialogue as DialogueService).choose(v.session.deeds.person_of(0), id, "open")["lines"] as Array)[0]["text"])
	print("planted: ", plain)
	u.check(plain.values().any(func(t: String) -> bool: return not t.contains(given)), "TA11 planted: without the mark nobody knows his name", plain)
	await _leave()
