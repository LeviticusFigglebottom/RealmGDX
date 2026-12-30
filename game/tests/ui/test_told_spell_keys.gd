extends SceneTree
## Every spell of the staff can be had by the keys the game tells of (QA: "6 and Tab" gave a newcomer neither Tide nor
## Storm). New Journey by its buttons, once with the staff and once with sword and staff; every key is the real key the
## player's own bindings name, sent to the window, not an action.
##   TK1 the bar holds the spells of his discipline from its fifth cell on, and the key shown on a cell readies its spell
##   TK2 the list of keys names the key for the next spell; pressed again and again it readies Flame, Tide and Storm
##   TK3 with the staff in hand and Storm ready the cast key casts Storm
##   TK4 an empty cell says what the key for the next spell is
##   godot --headless --path game --script res://tests/ui/test_told_spell_keys.gd

const U := preload("res://people/tests/t_util.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const Help := preload("res://ui/hud/controls_help.gd")

var u: Object


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## The key his bindings name for `action`, down and up, as the keyboard sends it.
func _key(action: StringName) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			for down: bool in [true, false]:
				var k := (ev as InputEventKey).duplicate() as InputEventKey
				k.pressed = down
				Input.parse_input_event(k)
				await _frames(4)
			return


func _begin(tag: String, life: String) -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("life_tmp_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, tag)
	await _frames(4)
	var menu := launcher.menu_node
	var fail := func(why: String) -> Dictionary: return {"ok": false, "launcher": launcher, "error": why}
	var ng := menu.find_child("NewGameButton", true, false) as Button
	if ng == null:
		return fail.call("no New Journey button")
	ng.pressed.emit()
	await _frames(3)
	var spin := menu.find_child("SeedSpin", true, false)
	if spin is SpinBox:
		(spin as SpinBox).value = 11
	await _frames(2)
	var eb := menu.find_child("Experience_sandbox", true, false) as Button
	if eb == null:
		return fail.call("no experience button")
	eb.pressed.emit()
	await _frames(2)
	var cv: CharacterCreator = null
	for _i in 6:
		cv = menu.find_child("CharacterCreatorView", true, false) as CharacterCreator
		if cv != null and cv.visible:
			break
		var nx := menu.find_child("WizardNextButton", true, false) as Button
		if nx == null:
			return fail.call("no wizard Next")
		nx.pressed.emit()
		await _frames(6)
	if cv == null or not cv.visible:
		return fail.call("the creator did not open")
	var cnext := cv.find_child("CreatorNextButton", true, false) as Button
	for _i in 12:
		if cv.page == "discipline":
			break
		cnext.pressed.emit()
		await _frames(3)
	var card := cv.find_child("Discipline_" + life, true, false)
	var pick := card.find_child("Choose", true, false) as Button if card != null else null
	if pick == null:
		return fail.call("no card on page %s" % cv.page)
	pick.pressed.emit()
	await _frames(3)
	for _i in 4:
		if launcher.active_world != null:
			break
		cnext = cv.find_child("CreatorNextButton", true, false) as Button
		cnext.pressed.emit()
		await _frames(6)
	for _i in 30:
		await physics_frame
	var v := launcher.active_world as LivingValley
	if v == null or v.session == null:
		return {"ok": false, "launcher": launcher, "v": v, "error": "no valley (page %s)" % cv.page}
	return {"ok": true, "launcher": launcher, "v": v, "tmp": tmp}


func _run() -> void:
	u = U.new("told_spell_keys")
	for life: Array in [["staff", ["Flame", "Tide"]], ["hybrid", ["Flame"]]]:
		var j: Dictionary = await _begin("told_" + String(life[0]), String(life[0]))
		if not u.check(bool(j["ok"]), "%s: a New Journey begins" % life[0], j.get("error", "")):
			continue
		var v: LivingValley = j["v"]
		var until := Time.get_ticks_msec() + 60000
		while not bool(v.get(&"_ready_done")) and Time.get_ticks_msec() < until:
			await process_frame
		await _frames(120)
		await _one(v, String(life[0]), life[1])
		(j["launcher"] as RealmLauncher).call(&"return_to_menu")
		await create_timer(1.0).timeout
		(j["launcher"] as Node).queue_free()
		await _frames(10)
	quit(u.finish())


func _ready_now(v: LivingValley) -> String:
	return String(v._valley_spells().spell_of(v.local_slot).name)


func _one(v: LivingValley, life: String, known: Array) -> void:
	var gear: PlayerGear = v.valley_gear.gear
	var cells := range(1, 8).map(func(c: int) -> String: return String(QuickBar.cell(gear, c)["title"]))
	print("    ", life, " ", cells)
	for i in known.size():
		u.check(cells[4 + i] == known[i], "TK1 %s: %s stands on cell %d" % [life, known[i], 5 + i], cells)
	v._valley_spells().select_spell(v.local_slot, 2)
	for i in known.size():
		await _key(QuickBar.action_of(5 + i))
		u.check(_ready_now(v) == known[i], "TK1 %s: the key %d readies %s" % [life, 5 + i, known[i]], _ready_now(v))
	u.check(Help.entries_for(&"valley").any(func(r: Array) -> bool: return (r[0] as Array).has(&"spell_radial")), "TK2 %s: the list of keys names the key for the next spell" % life)
	var seen := {}
	for _i in 3:
		await _key(&"spell_radial")
		seen[_ready_now(v)] = true
	u.check(seen.size() == 3, "TK2 %s: that key brings all three" % life, seen.keys())
	var empty := cells.find("") + 1
	if empty > 0:
		await _key(QuickBar.action_of(empty))
		var said := (v.hud.get(&"_status_toast_lbl") as Label).text
		u.check(said.contains(InputPrompt.fill("[@spell_radial]")), "TK4 %s: an empty cell tells of the next spell's key" % life, said)
	var staff := 0
	for c in range(1, 8):
		var it := gear.item(int(gear.quick(c).get("item_id", 0)))
		if it != null and GearCatalog.is_focus(it):
			staff = c
	if v._active_archetype() != "spell_staff":
		await _key(QuickBar.action_of(staff))
		await create_timer(0.8).timeout
	for _i in 3:
		if _ready_now(v) != "Storm":
			await _key(&"spell_radial")
	var cast: Array = []
	v._valley_spells().cast_submitted.connect(func(_s: int, r: Dictionary) -> void: cast.append(r))
	v.player_ctrl.cam_pitch = 0.0
	await _key(&"cast_bolt")
	await create_timer(3.0).timeout
	var storm: Dictionary = ValleySpellCaster.SPELLS[2]
	u.check(not cast.is_empty() and bool(cast[0]["ok"]) and String(cast[0]["spell"]) in [storm["bolt"], storm["touch"]], "TK3 %s: Storm is cast" % life, cast.slice(0, 1))
