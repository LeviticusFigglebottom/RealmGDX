extends SceneTree
## QA AUDIT_6: Ser Aldric's last lesson is the staff. When it is done he takes his practice arms back, and the pupil who still
## holds the staff stands there with BARE HANDS, his own sword in the pack, without a word. The next step sends him to three
## outlaws. Played by keys (pq_day.gd): 84 seconds of fists at the crag, 100 to 33 health, and bare-handed into the barrow.
##   QL1  the staff lent and in his hand (the set-up holds)
##   QL2  the lesson over, the loan taken back: his own blade is in his hand again (or at his side: it is what he would draw)
##   QL3  the control: a pupil who has gone back to his sword before the end keeps it
## Was red on pc-playtest3 85539dd18: QL2. Mended in ValleyGear.return_loans.   godot --headless --path game --script res://tests/qa/pt6/test_q6_lent_arms.gd
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
var fails := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, d: Variant = "") -> void:
	fails += int(not ok)
	print("%s %s %s -- %s" % ["PASS" if ok else "FAIL", id, what, str(d).left(500)])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _key(kc: Key) -> void:
	for on: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = on
		Input.parse_input_event(ev)
		await _frames(3)


func _to(want: String) -> String:
	for _q in 8:
		if String(v._active_archetype()) == want:
			break
		await _key(KEY_Q)
		await _frames(90)
	return String(v._active_archetype())


func _hand() -> String:
	var w: Variant = v.player_actor.weapon
	return String((w as Node3D).get_meta(&"archetype", "?")) if w != null and is_instance_valid(w) else "nothing"


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("q6_arms")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la := FD.make_launcher(self, tmp, "q6a")
	await _frames(3)
	FD.wizard_journey(la, "old_empire", 1, 0, "market_craft")
	await _frames(60)
	v = la.active_world as LivingValley
	var ori := ValleyOrientation.of(v)
	if ori.line().offer_pending(0):
		ori.choose("begin")
	await _frames(30)
	var own := _hand()
	ori._yard_arms(true)
	await _frames(20)
	var staff := await _to("spell_staff")
	_ok("QL1", own == "arming_sword" and staff == "spell_staff" and _hand() == "spell_staff", "his sword first, then the lent staff in his hand", [own, staff, _hand()])
	ori._yard_arms(false)                      # what the end of the yard does (_on_step, the step after it)
	await _frames(120)
	_ok("QL2", _hand() == own, "the staff taken back, his own sword is in his hand again", ["in hand", _hand(), "active", v._active_archetype(), "HUD's words", v.hud.get(&"_status_toast_lbl").text])
	await _to("arming_sword")
	ori._yard_arms(true)
	await _frames(20)
	var back := await _to("arming_sword")
	ori._yard_arms(false)
	await _frames(120)
	_ok("QL3", back == "arming_sword" and _hand() == "arming_sword", "who holds his own sword keeps it", [back, _hand()])
	la.queue_free()
	await _frames(4)
	print("Q6 LENT ARMS: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)
