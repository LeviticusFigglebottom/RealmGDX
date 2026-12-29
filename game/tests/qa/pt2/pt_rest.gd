extends SceneTree
## QA playtest 2, what the first round did not prove: F5/F9 in mid-spar and in the saddle, a blow from the saddle, the
## river on horseback, and the road's card past "Bread, Nails and Notices". Run: ... pt_rest.gd -- part=ride|road
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func say(what: String, res := "") -> void:
	print("  [%s] %s => %s" % [p.clock_str(), what, res])


func heard(n0: int) -> String:
	return str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))


func step() -> String:
	return ValleyOrientation.of(p.v).current_step_id()


func night() -> void:
	var e := FlagonDoor.of(p.v).entry()
	await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 4.0, 0.8)
	await p.key("E")
	await p.idle(3.0)


func hold_w(to: Vector3, s: float) -> String:
	var a := p.v.player_actor
	var from := a.global_position
	var t := Time.get_ticks_msec()
	var wet := false
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while Time.get_ticks_msec() - t < int(s * 1000.0) and Vector2(to.x - a.global_position.x, to.z - a.global_position.z).length() > 3.0:
		p.look_at(to)
		await physics_frame
		p.observe()
		wet = wet or p.v.world.query_water_y(a.global_position) > a.global_position.y
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await p.idle(1.0)
	return "%.0f m in %.0f s, now %s, water on the way %s, mounted %s" % [from.distance_to(a.global_position), (Time.get_ticks_msec() - t) / 1000.0, str(a.global_position), str(wet), str(ValleyMounts.of(p.v).is_mounted(0))]


func up() -> bool:
	for _k in 12:
		if p.hud_prompt().contains("Mount"):
			await p.key("E")
			await p.idle(2.0)
			return ValleyMounts.of(p.v).is_mounted(0)
		await p.idle(1.5)
	return false


func ride_part() -> void:
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")          # HARNESS: hers by gift, saddled at the rail
	m.saddle_horse(0)
	await p.teleport(Vector3(-36, 0, 34))           # HARNESS: the open meadow by the millpond
	await p.key("H")
	say("H from the meadow", "mounted %s" % str(await up()))
	if not m.is_mounted(0):
		await p.teleport(m.body(0).global_position + Vector3(1.5, 0, 0))
		say("set beside her", "mounted %s" % str(await up()))
	var n0 := p.toasts.size()
	await p.click_left(3)
	await p.idle(1.0)
	say("left mouse in the saddle", heard(n0))
	var s0 := p.body_state()
	var sv: String = await p.save_key()
	var ld: String = await p.load_key()
	await p.idle(2.0)
	m = ValleyMounts.of(p.v)
	say("F5, F9 in the saddle", "%s %s | mounted %s, owns her %s, %s -> %s, she is %.1f m off" % [sv, ld, str(m.is_mounted(0)), str(m.owns_horse(0)), s0.pos, str(p.body_state().pos), m.body(0).global_position.distance_to(p.v.player_actor.global_position)])
	if not m.is_mounted(0):
		await p.key("H")
		say("H again", "mounted %s" % str(await up()))
	var here := p.v.player_actor.global_position
	say("into the river from %s" % str(here), await hold_w(Vector3(-80, 0, 34), 20.0))
	say("on, for the far bank", await hold_w(Vector3(-115, 0, 40), 20.0))
	say("and back", await hold_w(Vector3(-40, 0, 34), 25.0))


## Does a load leave her standing? The same spot and line before F9, after it, after getting down and up, after a second F9.
func stand_part() -> void:
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	var spot := Vector3(-30, 0, 60) if OS.get_cmdline_user_args().has("spot=2") else Vector3(-36, 0, 34)
	await p.teleport(m.body(0).global_position + Vector3(1.5, 0, 0))
	await p.idle(1.0)
	await p.go(p.v.player_actor.global_position + Vector3(4, 0, -7), 1.0)
	await p.key("H")
	say("mounted by the stable", str(await up()))
	say("ride to the spot", await hold_w(spot, 40.0))
	var from := p.v.player_actor.global_position
	var out := from + Vector3(14, 0, 14)
	say("BEFORE the load: 14 m out", await hold_w(out, 8.0))
	say("and back", await hold_w(from, 8.0))
	print("   ", await p.save_key(), await p.load_key())
	await p.idle(2.0)
	m = ValleyMounts.of(p.v)
	var hb := m.body(0)
	say("after F9", "mounted %s, mode %s, HUD '%s', carrier %s" % [str(m.is_mounted(0)), str(hb.mode), p.hud_prompt(), str(p.v.player_actor.carrier == hb)])
	say("AFTER the load: 14 m out", await hold_w(out, 8.0))
	say("the other way", await hold_w(from + Vector3(-14, 0, -14), 8.0))
	await p.key("E")
	await p.idle(2.0)
	say("E: down", "mounted %s; on foot: %s" % [str(m.is_mounted(0)), await hold_w(p.v.player_actor.global_position + Vector3(3, 0, 3), 3.0)])
	await p.key("H")
	say("H and up again", str(await up()))
	say("AFTER getting down and up: 14 m out", await hold_w(out, 8.0))


func road_part() -> void:
	await night()
	say("the morning", "step '%s'" % step())
	var al: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
	await p.idle(45.0)
	al = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
	await p.go(al.get("pos", Vector3.ZERO), 1.8)
	say("at Ser Aldric", p.hud_prompt())
	await p.key("E")
	await p.idle(1.2)
	var before: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
	var s0 := p.body_state()
	var sv: String = await p.save_key()
	await p.idle(1.0)
	var ld: String = await p.load_key()
	await p.idle(1.5)
	al = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
	say("F5, F9 in mid-spar", "%s %s | he was '%s' spar %s, is '%s' spar %s | %s -> %s | HUD '%s'" % [sv, ld, str(before.get("state")), str(before.get("spar_active")), str(al.get("state")), str(al.get("spar_active")), str(s0.pos), str(p.body_state().pos), p.hud_prompt()])
	var r := await p.duel("guard", 60.0, "Ser Aldric (start)", 14.0)
	say("a bout after the load", "down %s hp %d, step '%s'" % [str(r.downed), r.hp1, step()])
	if step() in ["welcome", "rest"]:
		say("the card still asks for the inn", str(ValleyOrientation.of(p.v).card_beat().get("objective", "")))
	var stalls := 0
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) != 0:
			stalls += 1
			await p.go(o.pos, 1.8)
			if p.hud_prompt().containsn("trade"):
				await p.key("E")
				await p.idle(0.7)
				await p.press_card("buy_grain")
				await p.close_all()
				break
	var bd := ValleyDeeds.NOTICE_BOARD_POS
	await p.go(Vector3(bd.x, 0, bd.z), 1.6)
	await p.key("E")
	await p.idle(1.0)
	await p.close_all()
	say("grain and board (%d keepers)" % stalls, "step '%s'" % step())


func _run() -> void:
	p = PT.new(self, "rest")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	if OS.get_cmdline_user_args().has("part=ride"):
		await ride_part()
	elif OS.get_cmdline_user_args().has("part=stand"):
		await stand_part()
	else:
		await road_part()
	print("errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
