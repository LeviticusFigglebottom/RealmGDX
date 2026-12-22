extends SceneTree
## QA playtest 2: a horse, by keys: Maud's rail, her card, buying Bramble (the purse filled by the harness when it is
## short, and said so), mounting, a gallop on the road, into the river, into a wall, the sword from the saddle, F5/F9
## in the saddle, getting down, calling her. Run: ... --script res://tests/qa/pt2/pt_ride.gd
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func card_of(m: ValleyMounts) -> PackedStringArray:
	return PackedStringArray(m.card_choices(p.v.local_slot).map(func(c: Dictionary) -> String: return "%s%s" % [c.id, "" if bool(c.enabled) else " (off: %s)" % c.hint]))


func ride(to: Vector3, s: float, sprint := true) -> String:
	var a := p.v.player_actor
	var from := a.global_position
	var t := Time.get_ticks_msec()
	var top := 0.0
	var last := from
	var lt := t
	Input.action_press(&"move_forward")
	if sprint:
		Input.action_press(&"sprint")
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		p.look_at(to)
		await physics_frame
		p.observe()
		var now := Time.get_ticks_msec()
		if now - lt >= 500:
			top = maxf(top, last.distance_to(a.global_position) / ((now - lt) / 1000.0))
			last = a.global_position
			lt = now
		if Vector2(to.x - a.global_position.x, to.z - a.global_position.z).length() < 3.0:
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await p.idle(1.0)
	return "%.0f m in %.1f s, top %.1f m/s, still %.0f m to go, mounted %s, in water %s, y %.1f ground %.1f" % [from.distance_to(a.global_position), (Time.get_ticks_msec() - t) / 1000.0, top,
		Vector2(to.x - a.global_position.x, to.z - a.global_position.z).length(), str(ValleyMounts.of(p.v).is_mounted(0)), str(a.in_water), a.global_position.y, float(p.v.world.landscape.ground_y_at(a.global_position.x, a.global_position.z))]


func _run() -> void:
	p = PT.new(self, "ride")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	var rail := m.stable_anchor()
	var via := await p.go(rail, 1.5)
	p.log_row("at Harrow's Stable", "HUD '%s' purse %d, a horse costs %d, card would offer %s" % [p.hud_prompt(), p.purse(), ValleyMounts.price_cp(), str(card_of(m))], via)
	await p.key("E")
	await p.frames(10)
	p.log_row("E", "panel '%s' %s %s" % [p.panel(), p.card_text(), str(p.card_ids())], "key")
	var ids := p.card_ids()
	if ids.has("buy"):
		await p.press_card("buy")
		await p.frames(6)
	await p.close_all()
	if not m.owns_horse(0):
		p.log_row("cannot afford her", "HARNESS gives the horse (a player would clear the crag first, or save up)")
		m.grant_horse(0, "bramble", "earned")
		p.how["code"] += 1
	await p.key("E")
	await p.frames(10)
	p.log_row("E at the rail again: she is his, and in the stall", "%s %s" % [p.card_text(), str(p.card_ids())], "key")
	if p.card_ids().has("saddle"):
		await p.press_card("saddle")
	await p.close_all()
	await p.idle(3.0)
	await p.go(m.body(0).global_position, 1.8)
	p.log_row("beside Bramble", "HUD '%s' state %s" % [p.hud_prompt(), str(m.horse_state(0)).left(200)])
	await p.key("E")
	await p.idle(2.0)
	p.log_row("E to mount", "mounted %s HUD '%s'" % [str(m.is_mounted(0)), p.hud_prompt()], "key")
	if not m.is_mounted(0):
		await p.key("E")
		await p.idle(2.0)
		p.log_row("E again", "mounted %s panel '%s'" % [str(m.is_mounted(0)), p.panel()], "key")
		await p.close_all()
	var a := p.v.player_actor
	p.log_row("gallop east on the road", await ride(Vector3(150, 0, -15), 25.0), "keys")
	p.log_row("and back", await ride(Vector3(40, 0, 0), 25.0), "keys")
	await p.click_left(3)
	await p.frames(20)
	p.log_row("left mouse in the saddle", "toasts %s" % str(p.toasts.slice(maxi(0, p.toasts.size() - 2))))
	var s0 := p.body_state()
	var sv := await p.save_key()
	await p.idle(1.0)
	var ld := await p.load_key()
	await p.idle(2.0)
	m = ValleyMounts.of(p.v)
	a = p.v.player_actor
	p.log_row("F5 and F9 in the saddle", "%s / %s | before %s | after %s | mounted %s, owns %s" % [sv, ld, str(s0), str(p.body_state()), str(m.is_mounted(0)), str(m.owns_horse(0))], "key")
	if not m.is_mounted(0):
		await p.key("H")
		await p.idle(8.0)
		p.log_row("H calls her", "she is %.0f m off" % m.body(0).global_position.distance_to(a.global_position), "key")
		await p.go(m.body(0).global_position, 1.6)
		await p.key("E")
		await p.idle(2.0)
		p.log_row("E to mount after loading", "mounted %s" % str(m.is_mounted(0)), "key")
	p.log_row("into the river", await ride(Vector3(-66, 0, 6), 40.0), "keys")
	p.log_row("on, to the far bank", await ride(Vector3(-100, 0, 6), 25.0), "keys")
	var door: Vector3 = FlagonDoor.of(p.v).entry()["door"]
	p.log_row("at a gallop into the Flagon's front", await ride(door, 40.0), "keys")
	await p.key("E")
	await p.idle(2.0)
	p.log_row("E to get down by the door", "mounted %s, %s" % [str(m.is_mounted(0)), str(p.body_state())], "key")
	await p.walk_keys(a.global_position + Vector3(25, 0, 10), 1.0, 12.0)
	await p.key("H")
	await p.idle(10.0)
	p.log_row("H from 25 m", "she is %.1f m off" % m.body(0).global_position.distance_to(a.global_position), "key")
	print("errors %d warnings %d %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	p.write_json()
	await p.finish()
	quit(0)
