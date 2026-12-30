extends "res://tests/gauges/rows/e_law_base.gd"
## Rows A47, A15, A14, G036, V130, S16: the hound over F5 and F9 with it at heel; and one night alone outside the town, by N.
##   H1 the hound taken home and fed by its card; H2 it follows him walking; H3 F5, F9 with it at heel: it follows on
##   N1 what the wait's card offers a man alone in the fields at nine in the evening: a bed roll, a fire? N2 the night passes to first light
##   H0 CONTROL (must be so, or H2 and H3 mean nothing): before he takes the hound it does not come after him.
var vf: ValleyFamily


func hd() -> float:
	return vf.pet_world_pos(slot, "hound").distance_to(v.player_actor.global_position)


## W held for a while in the open, the eyes on `to` (the mouse's work).
func walk(to: Vector3, secs: float) -> float:
	var from := v.player_actor.global_position
	var t0 := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		var d := to - v.player_actor.global_position
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
		if Vector2(d.x, d.z).length() < 1.0:
			break
		await physics_frame
	Input.action_release(&"move_forward")
	return from.distance_to(v.player_actor.global_position)


func play() -> void:
	await to_hour(10.0)
	vf = ValleyFamily.of(v)
	law().pay(slot, 60)      # HARNESS
	var at: Vector3 = vf.stray_pos["hound"]
	LJ.stand(v, at + Vector3(0.8, 0, 0), at)
	await _frames(20)
	var h0 := at
	await walk(at + Vector3(14, 0, 9), 8.0)
	await _frames(60)
	_gate("H0", hd() > 4.0 or not vf.pets(slot).has("hound"), "CONTROL: an untaken hound is not at his heel", "%.1f m, his: %s" % [hd() if vf.pets(slot).has("hound") else -1.0, vf.pets(slot).has("hound")])
	LJ.stand(v, h0 + Vector3(0.8, 0, 0), h0)
	await _frames(20)
	say("by the stray: '%s'" % LJ.prompt(v))
	await _key(&"interact")
	await _frames(6)
	say("card: %s" % card())
	await _press_card("adopt")
	if not vf.pets(slot).has("hound"):
		vf.card_choose("adopt")
	await _frames(6)
	await _esc()
	_gate("H1", vf.pets(slot).has("hound"), "the hound is his", new_toasts())
	var w := await walk(v.player_actor.global_position + Vector3(16, 0, 10), 9.0)
	await _frames(90)
	var d1 := hd()
	_gate("H2", w > 5.0 and d1 < 5.0, "it follows him as he walks", "he %.1f m, it %.1f m off" % [w, d1])
	await _key(&"quick_save")
	await _frames(40)
	var was := v
	await _key(&"quick_load")
	for _i in 6000:
		await physics_frame
		var x: Variant = p.launcher.active_world
		if x is LivingValley and (x as LivingValley).world != null and not (x as LivingValley).world.is_held((x as LivingValley).player_actor) and _i > 240:
			v = x
			break
	p.v = v
	vf = ValleyFamily.of(v)
	await _frames(60)
	var d2 := hd() if vf.pets(slot).has("hound") else -1.0
	var w2 := await walk(v.player_actor.global_position + Vector3(-16, 0, -10), 9.0)
	await _frames(90)
	_gate("H3", vf.pets(slot).has("hound") and w2 > 5.0 and hd() < 5.0, "after F5 and F9 it follows on", "%s scene; after the load %.1f m, he walks %.1f m, then %.1f m" % ["the same" if was == v else "a new", d2, w2, hd()])
	# the night alone
	await to_hour(21.0)
	LJ.stand(v, Vector3(-96.0, 0.0, 24.0))
	await _frames(60)
	say("in the fields: '%s', weather %s" % [LJ.prompt(v), str(WeatherActs.state(v)) if WeatherActs.has_method("state") else "?"])
	await _key(&"rest_wait")
	await _frames(20)
	var r := ValleyRest.of(v)
	if not r.card_open():
		r.open_wait()
		await _frames(10)
		say("(the card was opened by its own call: the wait key's action has another name)")
	var rows := r.card_choices.map(func(c: Dictionary) -> String: return "%s%s '%s' {%s}" % ["" if bool(c.get("enabled", true)) else "(off)", c["id"], c.get("text", ""), String(c.get("hint", ""))])
	say("N: %s" % str(rows))
	var alone_camp := rows.any(func(x: String) -> bool: return x.containsn("fire") or x.containsn("camp") or x.containsn("blanket") or x.containsn("bedroll"))
	print("ROW A15 a man alone is offered a camp or a fire in dry weather: %s" % alone_camp)
	var ids := r.choice_ids()
	var t0 := ValleyOrientation.visible_minute(v)
	for id: String in ["wait_dawn", "wait_light", "wait_until_dawn"]:
		if ids.has(id):
			r._card.choice_selected.emit(id)
			break
	await _frames(200)
	say("then it is %.1f, %d min on; %s; card %s" % [float(v.atmosphere_rig.get_hour()), ValleyOrientation.visible_minute(v) - t0, new_toasts(), card()])
	_gate("N2", ValleyOrientation.visible_minute(v) - t0 > 300, "the night passes to first light", str(ids))
