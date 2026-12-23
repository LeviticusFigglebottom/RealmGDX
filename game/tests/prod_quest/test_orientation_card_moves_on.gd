extends SceneTree
## QA AUDIT_PLAYTEST_2, row 4, in the walked valley (New Journey by the wizard's buttons, headless):
##   OM1  a night taken with E before the Flagon was ever entered: the next morning the card asks for the market, not for Marta's cup
##   OM2  Ser Aldric's lesson struck while the card is still at the market counts, and is there when the yard comes
##   OM3  the save QA made on b0ed02156 (that night slept, the card on "A Cup at the Sunken Flagon", none of the new fields)
##        moves on by itself after loading
##   OM4  no night at all: the evening's card stays through the evening and is gone the next forenoon
##   godot --headless --path game --script res://tests/prod_quest/test_orientation_card_moves_on.gd

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

var _checks := 0
var _failed := 0


func _initialize() -> void:
	_run()


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("  %s %s %s  %s" % ["PASS" if cond else "FAIL", gid, title, "" if cond else str(detail)])


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await _frames(2)
	var tmp := OS.get_user_data_dir().path_join("orientation_moves_on")
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher := DoorTest.make_launcher(self, tmp, "om")
	await _frames(3)
	var j: Dictionary = DoorTest.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(4)
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null or v.session == null:
		_gate("OM0", false, "New Journey boots the valley", j.get("error", ""))
		quit(1)
		return
	var slot := v.local_slot
	var l := LineT.of(v.session)
	if l.offer_pending(slot):
		l.begin(slot)
	await _frames(60)
	var fresh := l.to_dict(slot)
	var first := l.current_step_id(slot)
	# He comes at three in the afternoon, and beds are let from evening (ValleyOrientation.SLEEP_FROM_HOUR): a rest at three
	# ended at eleven at night, which no player can have.
	ValleyOrientation.pass_minutes(v, maxi(0, 20 * 60 - ValleyOrientation.visible_minute(v) % 1440))
	await _frames(10)
	v.action_rest_tavern()
	await _frames(60)
	var card := String(v.hud_orchestrator.onboarding_overlay.get_current_beat(slot).get("title", ""))
	_gate("OM1", first == "arrival" and l.current_step_id(slot) == "errand" and card == String(LineT.step_text("errand", "title", l.flavour(slot))),
		"a night taken before the Flagon was entered: in the morning the card asks for the market", [first, l.current_step_id(slot), card])

	var o := ValleyOrientation.of(v)
	o._on_combat_hit({"target_kind": "dummy", "hit": true, "source": "melee"})
	var early := 0
	for c: String in LineT.requirements("yard", l.flavour(slot)):
		early += l.count(slot, "yard", c)
	print("      lessons counted ahead of the yard: %d (current: %s)" % [early, l.current_step_id(slot)])
	_gate("OM2", early > 0 and l.current_step_id(slot) == "errand", "a lesson struck before the yard's card counts", [early, l.to_dict(slot)])

	# the state QA's save holds: card on the second step, slept, the next day
	var old := fresh.duplicate(true)
	for nf: String in ["ahead", "rest_base", "bought_base", "night_over"]:
		old.erase(nf)
	old["step"] = 1
	old["progress"] = {}
	old["done"] = ["arrival"]
	old["arrival_tick"] = old["offered_tick"]
	l.from_dict(slot, old)
	var was := l.current_step_id(slot)
	await _frames(60)
	_gate("OM3", was == "welcome" and l.current_step_id(slot) == "errand", "an old save with the card stuck moves on by itself", [was, l.current_step_id(slot)])

	# no night: the calendar alone
	var ch: Object = v.session.chronicle
	var now := int(ch.call(&"get_tick"))
	var rests := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	var late := fresh.duplicate(true)
	late["rest_base"] = rests
	late["offered_tick"] = now - posmod(now, 1440) + 1080 - 1440 * int(posmod(now, 1440) < 1080)
	late["started_tick"] = late["offered_tick"]
	l.from_dict(slot, late)
	await _frames(60)
	var at_seven := [posmod(now, 1440), l.current_step_id(slot)]
	v.living_clock.advance_minutes(180)
	v.living_clock.flush_jobs()
	await _frames(60)
	_gate("OM4", at_seven[1] == "arrival" and l.current_step_id(slot) == "errand", "no night at all: gone in the forenoon, not before", [at_seven, l.current_step_id(slot)])

	launcher.queue_free()
	await _frames(4)
	print("ORIENTATION MOVES ON: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)
