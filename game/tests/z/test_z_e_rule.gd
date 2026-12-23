extends SceneTree
## Cloud Z (QA audit 1 item 3, round two item 9): E does what the HUD's words say, and nothing where it shows none.
## Played as a player: Title -> New Journey -> Begin Journey by the buttons, walking (LifeJourney's body-stepping), E as
## a real key event through Input.parse_input_event (the whole viewport: every system that reads the key, the valley's
## own handler last).
##   E1  boot: New Journey by the buttons reaches the valley;
##   E2  near the Sunken Flagon, the barrow's stair and the smithy, at a spot where the HUD shows no words (but the old
##       uses acted: the Flagon 8 m out, the stair 6 m, the forge 7 m), E does nothing: no night slept, no stair, no
##       shift paid, no card, no toast (QA: "E at the quest's door with nothing on the HUD slept 768 minutes");
##   E3  where the HUD shows an old use's words, E does that use (a shift at the forge pays; a room at the Flagon is
##       slept in; the barrow's stair takes him down);
##   E4  planted fault: the old reach back (LivingValley.planted_old_reach), E at the Flagon's wordless spot sleeps
##       again, and E2's own check catches it.
## The spots are found by standing the body on rings about each use (a survey, as test_z_belorgard_fit's grid), then
## walked to from where the journey began.
##
## Run: godot --headless --path game --script res://tests/z/test_z_e_rule.gd

const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const ZF := preload("res://tests/z/test_z_belorgard_fit.gd")

## The bands where the old uses acted with no words: {act: [from m, to m]} from the use's point (flat).
const SILENT_BANDS := {"rest": [3.6, 7.6], "barrow": [3.6, 5.6], "forge": [6.6, 6.95]}
const WORDS := {"rest": "Rest at the tavern", "forge": "Work at the smithy", "barrow": ""}   # the barrow's are its own file's (BarrowEnd)

var checks := 0
var fails := 0
var launcher: RealmLauncher = null
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Title -> New Journey -> Begin Journey, by the buttons a player clicks (QA play 2's boot, no way to begin chosen).
func _boot() -> bool:
	var tmp := OS.get_user_data_dir().path_join("z_e_rule")
	DirAccess.make_dir_recursive_absolute(tmp)
	launcher = FD.make_launcher(self, tmp, "z_e_rule")
	await _frames(4)
	var menu := launcher.menu_node
	var ng := menu.find_child("NewGameButton", true, false) as Button
	if ng == null:
		return false
	ng.pressed.emit()
	await _frames(3)
	var spin := menu.find_child("SeedSpin", true, false)
	if spin is SpinBox:
		(spin as SpinBox).value = 11          # the player types a seed (a run that repeats)
	await _frames(2)
	var qb := menu.find_child("WizardQuickBeginButton", true, false) as Button
	if qb == null or not qb.visible:
		return false
	qb.pressed.emit()
	await _frames(8)
	for _i in 30:
		await physics_frame
	v = launcher.active_world as LivingValley
	return v != null and v.session != null


## One press and release of the E key through the whole viewport (QA play 1's hands).
func _key_e() -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_E
		ev.physical_keycode = KEY_E
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(1 if pressed else 3)
	await _frames(20)


## What a press could have changed.
func _state() -> Dictionary:
	if launcher.active_world != v or not is_instance_valid(v):
		return {"scene": "left the valley"}
	var ps: Dictionary = v.session.surfaces.player_state(v.local_slot) if v.session.surfaces.has_player(v.local_slot) else {}
	return {"scene": "valley", "minute": int(v.session._current_chronicle_tick()), "rests": int(ps.get("rest_count", 0)),
		"purse": int(v.session.surfaces.coin_of(v.local_slot)), "below": v._in_dungeon, "modal": v._is_any_modal_open(),
		"toasts": int(v.hud.toasts_shown), "talk": ValleyTalk.of(v).is_open()}


static func _changed(a: Dictionary, b: Dictionary) -> String:
	var out: Array = []
	for k: String in b:
		if str(a.get(k)) != str(b[k]):
			out.append("%s %s->%s" % [k, str(a.get(k)), str(b[k])])
	return ", ".join(out)


## Each old use's point on the ground: the Flagon's door (its rest), the barrow's stair, the forge.
func _use_points() -> Dictionary:
	var w := v.world
	var rest := FlagonDoor.of(v).rest_point(w.world_pos(Vector3(w.anchors.tavern_door)))
	var forge: Vector3 = w.smithy_pos if w.smithy_pos != Vector3.ZERO else w.world_pos(Vector3(w.anchors.smithy_yard))
	return {"rest": rest, "barrow": w.world_pos(Vector3(w.anchors.dungeon_portal)), "forge": forge}


## Spots in `act`'s old silent band where nothing is picked, no words would show and no system reading the key
## itself would answer (the survey: the body stood on rings about the use, then put back).
func _silent_spots(act: String, at: Vector3) -> Array:
	var keep := v.player_actor.global_position
	var band: Array = SILENT_BANDS[act]
	var out: Array = []
	var r := float(band[0])
	while r <= float(band[1]) + 0.001:
		for i in 24:
			var ang := TAU * float(i) / 24.0
			var p := Vector3(at.x + sin(ang) * r, 0.0, at.z + cos(ang) * r)
			LJ.stand(v, p, at)
			var here := v.player_actor.global_position
			if v.interact_target().is_empty() and String(v.hud._resolve_parent_proximity_prompt(v, here)) == "" \
					and ZF.side_answers(v).is_empty() and absf(here.y - at.y) < 2.0:
				out.append(here)
		r += 0.5
	LJ.stand(v, keep)
	return out


static func _words(act: String) -> String:
	return String((BarrowEnd.text()["prompts"] as Dictionary)["mouth"]) if act == "barrow" else String(WORDS[act])


## Spots where the HUD would name `act`'s words (the old use in reach of its prompt) and nothing else is picked.
func _worded_spots(act: String, at: Vector3) -> Array:
	var keep := v.player_actor.global_position
	var out: Array = []
	var rings: Array = [5.5, 4.5, 6.0, 3.5] if act == "forge" else [2.0, 1.2, 2.6, 0.6]
	for r: float in rings:
		for i in 16:
			var ang := TAU * float(i) / 16.0
			LJ.stand(v, Vector3(at.x + sin(ang) * r, 0.0, at.z + cos(ang) * r), at)
			var here := v.player_actor.global_position
			if String(v.hud._resolve_parent_proximity_prompt(v, here)).contains(_words(act)) and ZF.side_answers(v).is_empty():
				out.append(here)
	LJ.stand(v, keep)
	return out


## Walks to `p` (LifeJourney: the body stepped along the ground at walking pace) and lets the HUD catch up.
func _go(p: Vector3, face_to: Vector3) -> void:
	await LJ.walk_to(self, v, p, 0.0)
	LJ.face(v, face_to)
	await _frames(12)


## At a wordless spot of `act`, E must change nothing. Tries the surveyed spots until one shows no words when stood on
## (a resident may walk by). Returns {tried, prompt, changed, at}.
func _press_silent(act: String, at: Vector3, spots: Array) -> Dictionary:
	for p: Vector3 in spots.slice(0, 8):
		await _go(p, at)
		if v.hud.prompt_text() != "" or not v.interact_target().is_empty():
			continue
		var before := _state()
		await _key_e()
		var after := _state()
		return {"tried": true, "prompt": v.hud.prompt_text(), "changed": _changed(before, after),
			"at": "(%.1f,%.1f) %.1f m from the %s" % [p.x, p.z, Vector2(p.x - at.x, p.z - at.z).length(), act]}
	return {"tried": false}


func _run() -> void:
	var booted := await _boot()
	if not _gate("E1", booted, "New Journey by the buttons reaches the valley"):
		await _end()
		return
	await _frames(90)
	var start := v.player_actor.global_position
	var pts := _use_points()
	# E2: no words, no act.
	var found := {}
	for act: String in ["rest", "barrow", "forge"]:
		var spots := _silent_spots(act, pts[act])
		var res: Dictionary = await _press_silent(act, pts[act], spots)
		found[act] = spots
		_gate("E2", bool(res.get("tried", false)) and String(res.get("changed", "?")) == "",
			"E with no words on the HUD near the %s does nothing" % act,
			"%d spots surveyed; %s; changed: %s" % [spots.size(), String(res.get("at", "no wordless spot stood on")), String(res.get("changed", "-"))])
		await _go(start, pts[act])
	# E4 (planted): the old reach back, E at the Flagon's wordless spot sleeps again, and E2's check sees it.
	v.set(&"planted_old_reach", true)
	var pr: Dictionary = await _press_silent("rest", pts["rest"], found["rest"])
	v.set(&"planted_old_reach", false)
	var rq := ValleyRest.of(v)                # the planted press opened the Flagon's question: a player leaves it
	if rq.card_open():
		rq._card.choice_selected.emit("leave")
		await _frames(3)
	_gate("E4", bool(pr.get("tried", false)) and String(pr.get("changed", "")) != "",
		"planted fault: with the old reach back, E with no words near the Flagon acts again (E2's check catches it)",
		"%s; changed: %s" % [String(pr.get("at", "-")), String(pr.get("changed", "-"))])
	# E3: where the HUD shows the words, E does that. The barrow is gone into at the archway on the hill since 22 December (the
	# stair in the smith's yard is dead: E2 above holds that nothing happens there).
	pts["barrow"] = v.world.barrow_way_up()["pos"]
	for act: String in ["forge", "rest", "barrow"]:
		var spots := _worded_spots(act, pts[act])
		var said := ""
		var did := ""
		for p: Vector3 in spots.slice(0, 6):
			await _go(p, pts[act])
			said = v.hud.prompt_text()
			if not said.contains(_words(act)):
				continue
			var before := _state()
			await _key_e()
			if act == "rest":
				await LJ.answer_inn(self, v)   # lane N time: the words' act is the Flagon's question; a player answers it
			if act == "forge" and LJ.take_shift(v):      # the smith asks first
				for _i in 4:
					await physics_frame
			did = _changed(before, _state())
			break
		var ok := false
		match act:
			"forge":
				ok = did.contains("purse")
			"rest":
				ok = did.contains("rests") and did.contains("minute")
			"barrow":
				ok = did.contains("below false->true")
		_gate("E3", ok, "where the HUD says '%s', E does it" % _words(act), "said '%s'; changed: %s" % [said, did])
		if act != "barrow":         # the stair is last: he is below now, and the run ends there
			await _go(start, pts[act])
	await _end()


func _end() -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.queue_free()
	await _frames(3)
	print("Z E RULE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
