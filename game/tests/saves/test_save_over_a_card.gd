extends SceneTree
## F5 while a card stands open is never lost without a word (the lead, 1 January; found by GT4: "no quick save was written, the card held F5").
## With the real keys, in a journey as a player begins it.
##   SC1  the card of the first line (RoadChoicePanel): the save is on the disk, the screen says so, and the card still stands
##   SC2  F9 over it: nothing is loaded, and he is told what to do first
##   SC3  a talk open: the same as SC1
##   SC4  PLANTED (RoadChoicePanel.planted_holds_save), as it was: nothing is written and nothing is said
##   godot --headless --path game --script res://tests/saves/test_save_over_a_card.gd

const LJ := preload("res://tests/life/life_journey.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
var _n := 0
var _fails := 0
var v: LivingValley


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_n += 1
	_fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(400)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _said() -> String:
	return "" if v._over_page == null or not is_instance_valid(v._over_page) or not v._over_page.visible else v._over_page.words.text


## Presses the key and waits for the file. [written, what stood over the page]
func _press(action: StringName) -> Array:
	var path := v.quick_save_path()
	if action == &"quick_save" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	if v._over_page != null and is_instance_valid(v._over_page):
		v._over_page.free()
		v._over_page = null
	for down: bool in [true, false]:
		var ev := InputEventKey.new()                # the key itself: the card held keys, not actions
		ev.keycode = KEY_F5 if action == &"quick_save" else KEY_F9
		ev.physical_keycode = ev.keycode
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)
	var words := []
	for _i in 300:
		var w := _said()
		if w != "" and not words.has(w):
			words.append(w)
		if FileAccess.file_exists(path) and words.has(ScreenWords.w("valley.living.journey_saved")):
			break
		await process_frame
	return [FileAccess.file_exists(path), words]


func _go() -> void:
	var shared: Variant = LJ
	shared.set(&"reads_on", false)                   # (where the shared journeys read such cards by themselves) the card stays until this test sends it away
	var j: Dictionary = await LJ.begin(self, "save_over_card")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_ok("SC0", false, "New Journey", j.get("error", ""))
		quit(1)
		return
	await _frames(60)
	if not ValleyOrientation.is_asking(v):
		ValleyOrientation.of(v).ask_road_choice()          # (the arrival calls it, once he stands before the town; these journeys have no arrival)
		await _frames(30)
	var saved: String = ScreenWords.w("valley.living.journey_saved")
	_ok("SC0", ValleyOrientation.is_asking(v), "the first line's card stands open")
	RoadChoicePanel.planted_holds_save = true
	var was := await _press(&"quick_save")
	RoadChoicePanel.planted_holds_save = false
	_ok("SC4", not bool(was[0]) and (was[1] as Array).is_empty(), "PLANTED, as it was: nothing written, nothing said", was)
	var r := await _press(&"quick_save")
	_ok("SC1", bool(r[0]) and (r[1] as Array).has(saved) and ValleyOrientation.is_asking(v), "F5 over the card: written, said, and the card still stands", r)
	var sess := v.session
	var b := await _press(&"quick_load")
	_ok("SC2", v.session == sess and ValleyOrientation.is_asking(v) and not (b[1] as Array).is_empty(), "F9 over the card: nothing is loaded, and he is told why", b[1])
	ValleyOrientation.of(v).choose("begin")
	await _frames(30)
	var t := ValleyTalk.of(v)
	t.talk_to(v.session.deeds.person_by_key("odile_vane"))
	await _frames(20)
	var k := await _press(&"quick_save")
	_ok("SC3", t.is_open() and bool(k[0]) and (k[1] as Array).has(saved), "F5 over a talk: written and said", k)
	t.close()
	await LJ.finish(self, j)
	print("SAVE OVER A CARD: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)
