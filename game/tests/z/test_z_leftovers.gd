extends SceneTree
## Cloud Z, QA audit 3 (docs/cloud/STATUS_QA.md, the gate on e779bc2c): small things a player meets on the first two days.
## New Journey by its buttons, the valley shown (guided), seed 11.
##   ZL0  the journey boots
##   ZL1  F5 with wounds, healed, F9: the wounds are as they were saved, not a whole man; a record without them (every
##        older journey) gives a whole man and says so. PLANTED: the field taken out of the record, the wounds are lost
##   ZL2  a night paid for at the Flagon by E and the card counts as Marta's welcome and as the night: the next goal is
##        the morning's errand. PLANTED: a bed that is not the Flagon's leaves "Go into the Flagon ..." open
##   ZL3  no script error
## What the watch keeps of stolen goods is in tests/w_ledger/test_w_ledger_law.gd (WL7).
##
##   godot --headless --path game --script res://tests/z/test_z_leftovers.gd      (about 1 min)

const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const QL := preload("res://tests/qa/qa_play_lib.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

var checks := 0
var fails := 0
var p: QP
var trap := QL.ErrorTrap.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "0")
	OS.add_logger(trap)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + str(detail).left(700) + "]") if str(detail) != "" else ""])
	return ok


func _step() -> String:
	var l := LineT.of(p.v.session)
	return l.current_step_id(p.v.local_slot) if l != null else ""


func _health() -> float:
	var vit: Object = p.v.player_actor.vitals
	return float(vit.get(&"hp")) / float(vit.get(&"max_hp"))


func _run() -> void:
	p = QP.new(self, "z_leftovers")
	var b := await p.boot("guided")
	if _gate("ZL0", bool(b.get("ok", false)), "New Journey, guided, by its buttons reaches the valley"):
		await p.frames(40)
		await p.close_all()
		await p.frames(30)
		await _wounds()
		await _night()
	_gate("ZL3", trap.count == 0, "no script error", "\n".join(trap.lines))
	if p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	for _i in 6:
		await process_frame
	print("Z LEFTOVERS: %d/%d passed" % [checks - fails, checks])
	OS.remove_logger(trap)
	quit(1 if fails > 0 else 0)


func _wounds() -> void:
	var vit: Object = p.v.player_actor.vitals
	vit.set(&"hp", float(vit.get(&"max_hp")) * 0.4)
	var hurt := _health()
	await p.press(&"quick_save")
	await p.frames(6)
	vit.set(&"hp", vit.get(&"max_hp"))
	await p.press(&"quick_load")
	await p.frames(20)
	var after := _health()
	var rec: Dictionary = p.v.session.player_save.to_dict(p.v.local_slot)
	_gate("ZL1", absf(after - 0.4) < 0.05 and rec.has("hp_permille"), "F5 and F9 give back the wounds that were saved",
		"%.2f saved, %.2f after the load, record %s" % [hurt, after, str(rec.get("hp_permille", "none"))])
	var old := rec.duplicate(true)
	old.erase("hp_permille")
	var body: Object = p.v.player_actor.vitals
	body.set(&"hp", body.get(&"max_hp"))
	_gate("ZL1", not ValleyEconomySave.take_health(old, body) and _health() == 1.0 and ValleyEconomySave.validate_player_slot(old) == "",
		"an older journey without wounds loads a whole man (planted: this is what every load did)")
	old["hp_permille"] = 5000
	_gate("ZL1", ValleyEconomySave.validate_player_slot(old) != "", "a record with impossible health is refused", ValleyEconomySave.validate_player_slot(old))


func _night() -> void:
	var v := p.v
	var stood: bool = await LJ.stand_for_rest(self, v)
	await p.frames(40)
	var at_door := _step()
	# Planted: the same night in another bed. The step before the paid night must still be open after it.
	var sl := v.local_slot
	var o := ValleyOrientation.of(v)
	o._event("rested")
	_gate("ZL2", _step() == at_door and at_door == "welcome", "planted: a bed that is not the Flagon's leaves the Flagon's goal open", "%s -> %s" % [at_door, _step()])
	var rests := int(v.session.surfaces.player_state(sl).get("rest_count", 0))
	stood = await LJ.stand_for_rest(self, v) and stood
	await LJ.press(self, v, &"interact")
	await p.frames(3)
	var slept: bool = await LJ.answer_inn(self, v)
	await p.frames(30)
	var rests1 := int(v.session.surfaces.player_state(sl).get("rest_count", 0))
	_gate("ZL2", stood and slept and rests1 == rests + 1 and _step() == "errand", "a night paid for at the Flagon is Marta's welcome and the first night",
		"stood %s slept %s rests %d -> %d, step '%s', goal '%s'" % [str(stood), str(slept), rests, rests1, _step(), v.hud.goal_text()])
