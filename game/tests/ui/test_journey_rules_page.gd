extends SceneTree
## The rules a journey was begun with can be read in it (SPEC_LEDGER P106): the last chapter of the Chronicle's book, made
## from the schema. The real launcher, New Journey, the Continue plaque; the book by the pad and by the key.
##   JR1  five rules changed on New Journey stand first in the chapter, each with its value and what the realm had
##   JR2  every rule New Journey offers is in the chapter once, under its subject, and nothing else is called changed
##   JR3  saved, back at the title, Continue: the same five, the same words
##   JR4  every leaf of it at text 1.75 on the smallest screen: no cut words
##   JR5  PLANTED FAULTS: a rule left out of the save is missed by JR3's own look; a page of a realm with nothing changed says so
##   godot --headless --path game --script res://tests/ui/test_journey_rules_page.gd   (exit = failures)

const ZJ := preload("res://tests/z/z_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Host := preload("res://tests/ui/text_fit_host.gd")

## key -> [value, the words it reads as]
const FIVE := {
	"sim.dynamism": ["calm", "Calm"], "combat.difficulty": ["hard", "Hard"], "quests.density": [1.6, "1.6"],
	"dialogue.verbosity": ["terse", "Terse"], "player.needs": ["full", "Full"]}

var _p := 0
var _f := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _pad(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		root.push_input(e)
		await _frames(2)


func _book() -> ChronicleBook:
	return v.hud._book_ctrl


## The open leaf's own words, in order.
func _leaf(book: ChronicleBook) -> PackedStringArray:
	var out := PackedStringArray()
	for n: Node in book._body_box.find_children("*", "Label", true, false):
		if not n.is_queued_for_deletion() and not n.get_parent().is_queued_for_deletion():
			out.append((n as Label).text)
	return out


## Opens the book (by the key, or the pad's Back then X), turns to its last chapter and reads the changed rules off the
## leaves: name -> sentence.
func _read_changed(by_pad: bool) -> Dictionary:
	if by_pad:
		await _pad(JOY_BUTTON_BACK)
		await _pad(JOY_BUTTON_X)
	else:
		for ev: InputEvent in InputMap.action_get_events(&"open_chronicle_book"):
			if ev is InputEventKey:
				for down: bool in [true, false]:
					var k := ev.duplicate() as InputEventKey
					k.pressed = down
					root.push_input(k)
					await _frames(2)
				break
	if v.hud._book_modal == null or not v.hud._book_modal.visible:
		return {"(no book)": ""}
	for _i in 8:
		if ChronicleBook.CHAPTER_KEYS[_book().current_chapter] == "rules":
			break
		if by_pad:
			await _pad(JOY_BUTTON_RIGHT_SHOULDER)
		else:
			_book()._tab_buttons[ChronicleBook.CHAPTER_KEYS.find("rules")].pressed.emit()
			await _frames(2)
	_book().set_page(0)
	await _frames(2)
	var out := {}
	var mark := String(ChronicleBook._ScreenWords.w("screen.rules.mark")) + " · "
	for page in 3:
		var words := _leaf(_book())
		for i in words.size() - 1:
			if words[i].begins_with(mark):
				out[words[i].trim_prefix(mark)] = words[i + 1]
		_book().next_page()
		await _frames(2)
	await _pad(JOY_BUTTON_B)
	return out


func _wanted() -> Dictionary:
	var out := {}
	for k: String in FIVE:
		out[JourneyRules.schema().rule_label(k)] = String(FIVE[k][1])
	return out


## Whether `read` is exactly the five, with their values.
func _is_the_five(read: Dictionary) -> bool:
	var want := _wanted()
	return read.size() == want.size() and want.keys().all(func(n: String) -> bool: return String(read.get(n, "")).begins_with(String(want[n]) + ". "))


func _run() -> void:
	root.size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var knobs := {}
	for k: String in FIVE:
		knobs[k] = FIVE[k][0]
	var j := await ZJ.begin(self, "journey_rules", "old_empire", 11, "market_craft", knobs)
	_ok("boot", bool(j.ok), "New Journey with five rules changed", String(j.get("error", "")))
	if not bool(j.ok):
		quit(1)
		return
	v = j.v
	var orient := ValleyOrientation.of(v)
	orient.choose("skip")
	orient.choose("hide")
	await _frames(40)
	var first := await _read_changed(true)
	_ok("JR1", _is_the_five(first), "the five stand first, by the pad", str(first))
	var rows := JourneyRules.of_session(v.session)
	var seen := {}
	var twice := 0
	for r: Dictionary in rows:
		if String(r.key) != "":
			twice += int(seen.has(r.key))
			seen[r.key] = true
	var offered := 0
	for kd: Dictionary in JourneyRules.schema().knobs_ordered:
		offered += int(JourneyRules.schema().is_offered(String(kd.key)) and String(kd.type) != "seed")
	_ok("JR2", twice == 0 and seen.size() == offered and offered > 100 and rows[0].kind == "start" and rows.slice(1, 6).all(func(r: Dictionary) -> bool: return r.kind == "changed"),
		"every rule offered is there once", "%d of %d" % [seen.size(), offered])

	var launcher: Node = j.launcher
	for down: bool in [true, false]:           # F5: the quicksave
		var k := InputEventKey.new()
		k.keycode = KEY_F5
		k.physical_keycode = KEY_F5
		k.pressed = down
		root.push_input(k)
		await _frames(3)
	await create_timer(1.0).timeout
	launcher.call("return_to_menu")
	await create_timer(1.5).timeout
	var plaque := (launcher.get("menu_node") as Node).find_child("ContinueButton", true, false) as Button
	_ok("JR3", plaque != null and plaque.visible and not plaque.disabled, "saved with F5, back at the title: Continue is offered")
	if plaque == null or plaque.disabled:
		quit(_f)
		return
	plaque.pressed.emit()
	for _i in 6000:
		await process_frame
		if launcher.get("active_world") is LivingValley and (launcher.get("active_world") as LivingValley).session != null:
			break
	await create_timer(1.5).timeout
	v = launcher.get("active_world") as LivingValley
	var again := await _read_changed(false)
	_ok("JR3", _is_the_five(again) and again == first, "after Continue, by the key: the same five in the same words", str(again))
	var ov: Dictionary = v.session.game_session.config_overrides
	var lost: Variant = ov["sim.dynamism"]
	ov["sim.dynamism"] = JourneyRules.schema().knobs_by_key["sim.dynamism"]["default"]
	var less := await _read_changed(false)
	_ok("JR5", not _is_the_five(less) and less.size() == 4, "PLANTED: a rule the save lost is missed", str(less.keys()))
	ov["sim.dynamism"] = lost
	_ok("JR5", not JourneyRules.entries("old_empire", 11, {}).any(func(r: Dictionary) -> bool: return r.kind == "changed"), "nothing changed, nothing called changed")

	# every leaf at the largest text on the smallest screen
	var h := Host.new(self)
	await h.settle(3)
	var win: Control = ChronicleBook.new()
	win.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var live: Control = v.hud._book_modal
	h.vp.add_child(win)
	win.position = Vector2(60, 60)
	win.size = Vector2(h.CANVAS) - Vector2(120, 120)
	(win as ChronicleBook).set_text_scale(1.75)
	(win as ChronicleBook).open_for_settlement(v.session.chronicle, v.session.active_settlement_id, 0, null, rows)
	(win as ChronicleBook).set_chapter(ChronicleBook.CHAPTER_KEYS.find("rules"))
	var leaves := (win as ChronicleBook).get_page_count()
	for i in leaves:
		(win as ChronicleBook).set_page(i)
		await h.fit("leaf %d" % (i + 1), win)
	_ok("JR4", h.cut == 0 and h.failed == 0 and leaves > 10 and live != null, "no cut words on any of %d leaves at 1.75" % leaves, "%d cut" % h.cut)
	await h.finish("RULES PAGE FIT")
	await LJ.finish(self, j)
	print("JOURNEY RULES: %d passed, %d failed" % [_p, _f])
	quit(_f)
