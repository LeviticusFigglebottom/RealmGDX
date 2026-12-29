extends SceneTree
## QA playtest 2: the yard's lesson "Now put your shoulders in it (Mouse 5)": the heavy blow by the thumb button and by
## the left button held, at the straw man and at Ser Aldric; what each press became and whether the lesson counts it.
## Run: ... --script res://tests/qa/pt2/pt_heavy.gd -- seed=1
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func progress() -> String:
	return JSON.stringify(ValleyOrientation.of(p.v).line().state(0).get("progress", {}))


func blow(where: String, how: String, at: Callable, hold: float) -> void:
	var a := p.v.player_actor
	p.look_at(at.call())
	await p.frames(6)
	var d := a.global_position.distance_to(at.call())
	var hits: Array = []
	var cb := func(h: Dictionary) -> void: hits.append("%s heavy=%s dmg %.0f" % [h.get("target_id", "?"), str(h.get("heavy", "?")), float(h.get("damage", 0))])
	p.v.combat_encounters.combat_hit.connect(cb)
	var btn := MOUSE_BUTTON_LEFT if how == "left held" else MOUSE_BUTTON_XBUTTON2
	p.mouse(btn, true)
	var heavy := false
	var t0 := Time.get_ticks_msec()
	var frames := 0
	while Time.get_ticks_msec() - t0 < int(hold * 1000.0):
		await p.frames(1)
		frames += 1
		heavy = heavy or a.fsm.heavy or a.fsm.charging
	p.mouse(btn, false)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		await p.frames(1)
		heavy = heavy or a.fsm.heavy
	p.v.combat_encounters.combat_hit.disconnect(cb)
	print("[heavy] %s, %s %.1f s (%d frames), %.2f m off: a heavy began %s, stamina %.0f, hits %s, lesson %s" % [where, how, hold, frames, d, str(heavy), a.vitals.stamina, str(hits), progress()])


func _run() -> void:
	p = PT.new(self, "heavy")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	ValleyOrientation.sleep_until_morning(p.v)
	await p.idle(3.0)
	var o := ValleyOrientation.of(p.v)
	for ev: String in ["at_flagon", "welcomed", "rested", "morning", "bought", "board_read"]:      # HARNESS: the road up to the yard
		o._event(ev)
		o._fact(ev, 1)
		await p.idle(0.3)
	while p.v.atmosphere_rig.get_hour() < 9.0:
		await p.idle(2.0)
	print("[heavy] step '%s', key says %s, in hand '%s'" % [o.current_step_id(), str(InputMap.action_get_events(&"heavy_attack").map(func(e: InputEvent) -> String: return e.as_text())), p.v._active_archetype()])
	var post := func() -> Vector3: return Vector3(31.4, 0, 13.3)
	await p.go(Vector3(29.9, 0, 13.3), 0.3, false)
	for k in 3:
		await blow("straw man", "left held", post, 0.8)
	for k in 3:
		await blow("straw man", "Mouse 5", post, 0.1)
	var ald := func() -> Vector3: return p.v.combat_encounters.get_target_status("duelist_ser_aldric").get("pos", Vector3.ZERO)
	await p.go(ald.call(), 1.8)
	await p.key("E")
	await p.idle(0.5)
	await p.close_all()
	for k in 4:
		if p.v.player_actor.global_position.distance_to(ald.call()) > 1.8:
			await p.walk_keys(ald.call(), 1.6, 2.0)
		await blow("Ser Aldric", "left held" if k % 2 == 0 else "Mouse 5", ald, 0.8 if k % 2 == 0 else 0.1)
	print("errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
