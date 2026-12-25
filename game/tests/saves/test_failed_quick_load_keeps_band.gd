extends SceneTree
## QA audit 1, round 2 #1: a failed F9 used to delete the whole war band, silently. ValleySession.load_valley emptied
## the band (and the siege, the court, the homestead and needs caches) before the file was opened, and the rollback
## of a refused file never put them back. Now load_valley takes GameSession.snapshot_subsystems() before the
## begin_load calls and restores it on every failed return (lane W's WarBandSave.snapshot/restore folds into it).
##
## As a player: New Journey (LifeJourney.begin, the wizard as QA's drivers boot it), walk to the training yard's
## rail, E (a key event through Input.parse_input_event), hire two swords on the muster card's buttons, F5 (key
## event), hire a third, then break the quick save on disk the way a real failure does and press F9:
##   FQ1-FQ4  a truncated quick save (and .bak): F9 says it could not be opened; the band of three, and every save
##            subsystem the load touches, are as they were.
##   FQ5-FQ6  a quick save with a flipped byte in a chunk (its CRC refuses it): the same.
##   FQ7-FQ8  the good file put back: F9 restores the saved band of two.
##
## Run: godot --headless --path game --script res://tests/saves/test_failed_quick_load_keeps_band.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## One key press and release, as the keyboard sends it (the whole viewport sees it).
func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(3 if pressed else 4)


func _band_json(v: LivingValley) -> String:
	return JSON.stringify(WarBandSave.band_of(v.session).slot_to_dict(v.local_slot), "", true)


## Every registered save subsystem as GameSession would snapshot it (the state a load touches).
func _subsystems_json(v: LivingValley) -> Dictionary:
	var out := {}
	var snaps: Dictionary = v.session.game_session._snapshot_subsystems()
	for k: String in snaps.keys():
		out[k] = JSON.stringify(snaps[k], "", true)
	return out


func _changed(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k: String in a.keys():
		if String(b.get(k, "")) != String(a[k]):
			out.append(k)
	for k: String in b.keys():
		if not a.has(k):
			out.append(k)
	return out


func _hire(v: LivingValley, n: int) -> int:
	var wb := ValleyWarBand.of(v)
	var got := 0
	for _k in n:
		var id := ""
		for c: Dictionary in wb.muster_choices(v.local_slot):
			if String(c.get("id", "")).begins_with("hire:") and bool(c.get("enabled", false)):
				id = String(c["id"])
				break
		if id != "" and LJ.press_card(v, id):
			got += 1
		await _frames(3)
	return got


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "failed_quick_load")
	var v: LivingValley = j.get("v")
	_gate("FQ0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	v.enable_autosave = false
	await _frames(30)
	var slot := v.local_slot
	var wb := ValleyWarBand.of(v)
	# ---- walk to the yard's rail, E, hire two on the card's buttons
	var yard := wb._yard_pos()
	await LJ.walk_to(self, v, yard, 0.8)
	for _i in 120:
		await _frames(1)
		if wb.last_prompt != "":
			break
	await _key(KEY_E)
	var opened := wb._card_open()
	var coin := int(v.session.surfaces.coin_of(slot))
	var hired := await _hire(v, 2)
	var band := WarBandSave.band_of(v.session)
	print("INFO muster prompt '%s', card %s, purse %d, hired %d, band %d" % [wb.last_prompt, str(opened), coin, hired, band.living(slot).size()])
	_gate("FQ1", opened and band.living(slot).size() == 2, "at the rail E opens the muster card and two swords are hired on its buttons",
		"card %s, band %d, purse %d" % [str(opened), band.living(slot).size(), coin])
	LJ.press_card(v, "leave")
	await _frames(4)
	# ---- F5, then E at the rail again and a third sword
	var qpath := v.quick_save_path()
	await _key(KEY_F5)
	await _frames(10)
	AutosaveManager.settle_all()
	_gate("FQ2", FileAccess.file_exists(qpath), "F5 writes the quick save", qpath)
	var good := FileAccess.get_file_as_bytes(qpath)
	var saved_band := _band_json(v)
	await _key(KEY_E)
	await _hire(v, 1)
	LJ.press_card(v, "leave")
	await _frames(4)
	_gate("FQ3", band.living(slot).size() == 3 and not wb._card_open(), "a third sword hired after the quick save, the card left", "%d" % band.living(slot).size())

	# ---- a truncated quick save (a crash mid-write; the .bak gone the same way)
	_write(qpath, good.slice(0, good.size() / 2))
	if FileAccess.file_exists(qpath + SaveGame.BAK_SUFFIX):
		_write(qpath + SaveGame.BAK_SUFFIX, good.slice(0, 40))
	await _check_failed_f9(v, "FQ4", "a truncated quick save")

	# ---- a byte flipped inside the file (the chunk's CRC refuses it)
	var flipped := good.duplicate()
	flipped[flipped.size() - 64] = flipped[flipped.size() - 64] ^ 0x5A
	_write(qpath, flipped)
	if FileAccess.file_exists(qpath + SaveGame.BAK_SUFFIX):
		_write(qpath + SaveGame.BAK_SUFFIX, flipped)
	await _check_failed_f9(v, "FQ5", "a quick save with a damaged chunk")

	# ---- the good file back: F9 restores the band as saved
	_write(qpath, good)
	await _key(KEY_F9)
	await _frames(20)
	band = WarBandSave.band_of(v.session)
	_gate("FQ7", band.living(slot).size() == 2, "with the good file back F9 restores the band of two", "band %d" % band.living(slot).size())
	_gate("FQ8", _band_json(v) == saved_band, "the band restored is the band saved (members, order, morale)",
		"saved %s\n  now %s" % [saved_band.left(300), _band_json(v).left(300)])
	await _end(j)


func _check_failed_f9(v: LivingValley, id: String, what: String) -> void:
	var slot := v.local_slot
	# The world's clocks held (Engine.time_scale 0: every frame's delta is 0) so that what differs after F9 is what
	# the load did, not barks and patrols ticking on; input is still read.
	Engine.time_scale = 0.0
	await _frames(3)
	var band_before := _band_json(v)
	var subs_before := _subsystems_json(v)
	var coin_before := int(v.session.surfaces.coin_of(slot))
	var n_before := WarBandSave.band_of(v.session).living(slot).size()
	var res := SaveGame.validate_file(v.quick_save_path())
	var toasts0 := int(v.hud.toasts_shown) if v.hud != null else 0
	await _key(KEY_F9)
	await _frames(10)
	var band := WarBandSave.band_of(v.session)
	var said := String(v.hud._status_toast_lbl.text) if v.hud != null and v.hud._status_toast_lbl != null else ""
	var subs_after := _subsystems_json(v)
	Engine.time_scale = 1.0
	var changed := _changed(subs_before, subs_after)
	for k: String in changed:
		var a := String(subs_before.get(k, ""))
		var b := String(subs_after.get(k, ""))
		var i := 0
		while i < mini(a.length(), b.length()) and a[i] == b[i]:
			i += 1
		print("DBG %s at %d:\n  before %s\n  after  %s" % [k, i, a.substr(maxi(0, i - 200), 400), b.substr(maxi(0, i - 200), 400)])
	print("INFO %s: file valid %s; subsystems that differ after F9: %s" % [what, str(res.get("ok", false)), str(changed)])
	_gate(id, not bool(res.get("ok", true)) and said.begins_with("The saved journey could not be opened.") and int(v.hud.toasts_shown) > toasts0 and n_before == 3 and band.living(slot).size() == n_before and _band_json(v) == band_before,
		"F9 on %s fails, says so, and the war band of %d is as it was" % [what, n_before],
		"toast '%s', band %d -> %d" % [said.replace("\n", " / "), n_before, band.living(slot).size()])
	_gate(id + "b", changed.is_empty() and int(v.session.surfaces.coin_of(slot)) == coin_before,
		"after F9 on %s every save subsystem the load touches is as it was" % what, "changed %s" % str(changed))


func _write(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("FAILED QUICK LOAD: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
