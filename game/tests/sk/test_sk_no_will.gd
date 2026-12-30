extends "res://scenes/valley/tests/test_yard_lessons_near.gd"
## Cloud SK magic: a caster whose Will is spent casts nothing. (Until 24 December the bolt left the staff before his Will was asked for:
## out of Will the key gave one at once, for nothing, without the gesture, and `test_yard_lessons_near` ran dry and went red by it.)
## The yard, the practice staff, his own key, the crosshair on the straw man four metres off, in both views.
##   NW1  with Will: the key makes the gesture, the bolt leaves some frames later, strikes, and costs him its price
##   NW2  without: no bolt leaves, nobody is struck, no Will goes, and he is told why; the same for the staff's own shot
##   NW3  forty seconds later some of his Will has come back and the key casts again
##   NW4  planted: where a spell costs nothing (magic.cost_scale 0) the same looks see the bolt that a spent man gets
##   NW5  a refusal the theme has no words for is told in the interface's (the call went to a function that is not there, and nothing came)
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/sk/test_sk_no_will.gd


## The bottom of what he may owe: from here on nothing answers (ValleySpellCaster.sk_debt_floor).
func _spent(lv: LivingValley) -> float:
	var sp := lv._valley_spells()
	return -ValleySpellCaster.sk_debt_floor(sp.sk_book(), lv.local_slot, "heat") * float(_will(lv)["max"])


func _will(lv: LivingValley) -> Dictionary:
	return lv._valley_spells().will_of(lv.player_actor.actor_id)


## One press of the cast key: {frames until a bolt left (-1 none), struck, paid, told}.
func _press(lv: LivingValley, dummy: Vector3, side: Vector3, will: float) -> Dictionary:
	await _stand(lv, dummy, side, 4.0)
	_will(lv)["cur"] = will
	hits.clear()
	lv.last_projectile_fired = {}
	var why: Array[String] = []
	var hear := func(_ps: int, _sp: Variant, w: String) -> void: why.append(w)
	lv._valley_spells().cast_refused.connect(hear)
	root.push_input(_key(&"cast_bolt"))
	var left := -1
	for i in 60:
		await _both(1)
		if not lv.last_projectile_fired.is_empty():
			left = i
			break
	var paid := will - float(_will(lv)["cur"])
	var struck := await _struck("spell_bolt")
	lv._valley_spells().cast_refused.disconnect(hear)
	await _rest(lv)
	return {"left": left, "struck": struck, "paid": snappedf(paid, 0.1), "why": why}


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var lv := (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("nw_saves")
	lv.prefs_dir = _tmp("nw_prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("nw_quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _both(20)
	lv.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append(h))
	lv._ensure_gear()
	lv.valley_gear.lend_practice_arms("Ser Aldric")
	await _both(4)
	var dummy: Vector3 = lv.combat_encounters.get_target_status("dummy_timber")["pos"]
	var side := Vector3.BACK
	for k in 12:
		var s := Vector3(sin(float(k) * TAU / 12.0), 0.0, cos(float(k) * TAU / 12.0))
		if not HitSweeper.world_blocks(lv.world.get_world_3d().direct_space_state, dummy + s * 6.5 + Vector3(0, 1.1, 0), dummy + Vector3(0, 1.17, 0), lv._player_shot_exclude()):
			side = s
			break
	var cost := SpellCraft.will_cost("heat", "bolt")
	for view: StringName in [&"tp", &"fp"]:
		if lv.player_ctrl.view != view:
			lv.toggle_camera_view()
		await _both(20)
		await _take_up(lv, "spell_staff")
		var full := float(_will(lv)["max"])
		var a := await _press(lv, dummy, side, full)
		_ok(int(a["left"]) >= 3 and bool(a["struck"]) and absf(float(a["paid"]) - cost) < 1.0, "NW1 %s: with Will the gesture, the bolt, the price (%.0f): %s" % [view, cost, a])
		var b := await _press(lv, dummy, side, _spent(lv))
		_ok(int(b["left"]) < 0 and not bool(b["struck"]) and float(b["paid"]) <= 0.0 and (b["why"] as Array).has("not enough will"), "NW2 %s: without, no bolt, no blow, and he is told: %s" % [view, b])
		await _stand(lv, dummy, side, 4.0)
		_will(lv)["cur"] = _spent(lv)
		lv.last_projectile_fired = {}
		hits.clear()
		var plain := lv.action_cast_spell_bolt()
		await _both(4)
		_ok(not bool(plain.get("ok", false)) and lv.last_projectile_fired.is_empty() and lv._active_projectiles.is_empty(), "NW2 %s: nor by the staff's own shot: %s" % [view, plain.get("ok")])
		await _rest(lv)
	_will(lv)["cur"] = _spent(lv)
	await _both(60 * 40)
	var now := float(_will(lv)["cur"])
	var c := await _press(lv, dummy, side, now)
	_ok(now > 0.0 and int(c["left"]) >= 0 and bool(c["struck"]), "NW3 his Will comes back (%.0f after forty seconds) and the key casts again: %s" % [now, c])
	var knobs: Dictionary = lv._valley_spells().knobs
	var scale: Variant = knobs["magic.cost_scale"]
	knobs["magic.cost_scale"] = 0.0
	var d := await _press(lv, dummy, side, _spent(lv))
	knobs["magic.cost_scale"] = scale
	_ok(int(d["left"]) >= 0 and bool(d["struck"]) and float(d["paid"]) <= 0.0 and (d["why"] as Array).is_empty(), "NW4 planted: a bolt for nothing is seen: %s" % d)
	var said := ValleyMagicLife.refusal(ValleyMagicLife.craft(lv), {"reason": "duplicate_modifier"})
	_ok(said == UiStrings.new().tr_key("error.spell.duplicate_modifier") and said.length() > 10 and not said.contains("error."), "NW5 a refusal without words of the theme's still speaks: '%s'" % said)
	await _done(lv)
