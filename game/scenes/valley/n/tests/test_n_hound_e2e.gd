extends "res://tests/life/test_fix_defeat.gd"
## Lane N: the hound at heel over a load (docs/cloud/n/reach/heirs.md, "The hound"; ledger A47), from New Journey by keys: E beside the stray, the
## number keys on the card, W, F5, F9, the whistle. HARNESS: he is set down four metres from the stray, and far off from it once.
##   HO1 HEEL   taken home by E and key 1 it comes along: after thirty metres by W it is at his heel
##   HO2 LOADED F5, away from there, F9: one hound, at his heel, and it follows him again over thirty metres
##   HO3 STAY   he turns to the hound at his heel, steps up to it and tells it to stay (E, key 2), F5, far away, F9: it sits where it was told to, not beside him; the whistle brings it
##   HO4 TITLE  told to stay, saved, the title, Continue: it sits there still; told to follow it comes
## Planted: N_HOUND_PLANT=circles (at heel it runs before him, out of reach, as it did): HO3 and HO4 red
## Planted: N_HOUND_PLANT=lost (whoever was told to stay is beside him after a load, as it was): HO4 red
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_hound_e2e.gd [-- seed=11]

var fam: ValleyFamily = null


func _hound() -> Vector3:
	return fam.pet_world_pos(v.local_slot, "hound")


func _off() -> float:
	return flat(_hound(), v.player_actor.global_position)


## He turns to the hound and steps up to it by W, E: its card. No one sets him down: a hound at heel was out of reach however he turned.
func _see_to() -> bool:
	for t in 8:
		if t > 0 and fam.pets(v.local_slot).has("hound"):      # the key was a horse's or a door's there: he walks some steps off, and it comes along
			await walk_keys(v.player_actor.global_position + Vector3(7, 0, 0).rotated(Vector3.UP, t * 2.0), 1.0, 6.0, false)
			await _frames(40)
		var at: Vector3 = fam.stray_pos["hound"] if not fam.pets(v.local_slot).has("hound") else _hound()
		await walk_keys(at, 1.2, 15.0, false)
		look_at(at)
		await _frames(12)
		await key(KEY_E)
		await _frames(12)
		if fam.card_open() and fam._card_kind in ["stray", "pet"]:
			return true
		print("    try %d: %.1f m off, the HUD says '%s'" % [t, flat(at, v.player_actor.global_position), v.hud.prompt_text()])
		if v._is_any_modal_open():
			await key(KEY_ESCAPE)
			await _frames(8)
	return false


## Some thirty metres by W, whichever way is free. The way walked.
func _walk() -> float:
	var from := v.player_actor.global_position
	var far := 0.0
	for k in 8:
		var to := from + Vector3(30, 0, 0).rotated(Vector3.UP, k * PI * 0.25)
		await walk_keys(to, 1.5, 12.0, false)
		far = maxf(far, flat(from, v.player_actor.global_position))
		if far > 24.0:
			break
	await _frames(90)
	return far


func _load() -> void:
	await key(KEY_F9)
	await _idle(1.0)
	for _i in 1800:
		await process_frame
		if not paused and not ValleyPassage.is_running(v) and not v.world.is_held(v.player_actor):
			break
	await _frames(90)
	fam = ValleyFamily.of(v)


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var seed_v := 11
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.trim_prefix("seed="))
	ValleyFamily.planted_circles = OS.get_environment("N_HOUND_PLANT") == "circles"
	ValleyFamily.planted_lost_spot = OS.get_environment("N_HOUND_PLANT") == "lost"
	var j: Dictionary = await ZJ.begin(self, "n_hound_%d" % OS.get_process_id(), "old_empire", seed_v, "market_craft", {})
	v = j.get("v")
	if _gate("HO0", bool(j.get("ok", false)), "a journey boots", String(j.get("error", ""))):
		fam = ValleyFamily.of(v)
		await _frames(60)
		ValleyOrientation.of(v).choose("skip")
		await _frames(30)
		await _play(j["launcher"])
	ValleyFamily.planted_lost_spot = false
	ValleyFamily.planted_circles = false
	await _end(j, base_orphans)


func _play(l: RealmLauncher) -> void:
	var slot := v.local_slot
	ValleyOrientation.pass_minutes(v, posmod(10 * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(30)
	LJ.stand(v, fam.stray_pos["hound"] + Vector3(4, 0, 0), fam.stray_pos["hound"])
	await _frames(12)
	var card := await _see_to()
	await key(KEY_1)
	await _frames(20)
	var far := await _walk()
	_gate("HO1", card and fam.pets(slot).has("hound") and far > 20.0 and _off() < 5.0, "taken home, the hound comes along", "%.0f m walked, it is %.1f m off" % [far, _off()])
	if not fam.pets(slot).has("hound"):
		return
	await key(KEY_F5)
	await _frames(120)
	var saved := v.player_actor.global_position
	var far1 := await _walk()
	await _load()
	var near := _off()
	var there := flat(v.player_actor.global_position, saved)
	var far2 := await _walk()
	_gate("HO2", far1 > 20.0 and there < 3.0 and fam.pets(slot).size() == 1 and near < 5.0 and far2 > 20.0 and _off() < 5.0, "after F5 and F9 it is at his heel, and follows on",
		"loaded %.1f m from where he saved, the hound %.1f m off; after %.0f m by W it is %.1f m off" % [there, near, far2, _off()])
	card = await _see_to()
	await key(KEY_2)
	await _frames(20)
	var told := _hound()
	var far3 := await _walk()
	var left := _off()
	await key(KEY_F5)
	await _frames(120)
	LJ.stand(v, v.player_actor.global_position + (v.player_actor.global_position - told).normalized() * 20.0)
	await _frames(30)
	await _load()
	var stays := flat(_hound(), told)
	await _frames(60)
	await key(KEY_H)
	await _frames(600)
	_gate("HO3", card and left > 15.0 and stays < 0.5 and _off() < 5.0, "told to stay it stays over F5 and F9, and the whistle brings it", "%.0f m walked, it was %.0f m off; after F9 %.2f m from its spot; whistled: %.1f m off" % [far3, left, stays, _off()])
	card = await _see_to()
	await key(KEY_2)
	await _frames(20)
	told = _hound()
	await _walk()
	var gone := _off()
	await key(KEY_F5)
	await _frames(120)
	AutosaveManager.settle_all()
	l.return_to_menu()
	for _i in 1200:
		await process_frame
		if l.active_world == null and l.menu_node != null and l.menu_node.visible:
			break
	l.menu_node.refresh_save_discovery()
	l.menu_node.trigger_continue()
	v = null
	for _i in 3000:
		await process_frame
		if l.active_world is LivingValley and (l.active_world as LivingValley).player_actor != null:
			v = l.active_world
			break
	if v == null:
		_gate("HO4", false, "Continue finds the journey")
		return
	await _frames(120)
	fam = ValleyFamily.of(v)
	stays = flat(_hound(), told)
	var after := _off()
	card = card and await _see_to()
	await key(KEY_2)
	await _frames(20)
	var far4 := await _walk()
	_gate("HO4", card and gone > 15.0 and stays < 0.5 and after > 10.0 and far4 > 20.0 and _off() < 5.0, "after the title and Continue it sits where it was told; told to follow, it comes",
		"%.2f m from its spot, %.0f m from him; after %.0f m by W %.1f m off" % [stays, after, far4, _off()])
