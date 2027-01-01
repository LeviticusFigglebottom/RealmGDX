extends SceneTree
## QA playtest 2: the chaos-maker. By keys and card clicks: lifts something at every open stall, sets the granary
## alight, strikes a villager, and meets the watch: resists, then pays or goes quietly; Esc on the arrest card; F5 and F9
## while wanted. Asks at each step: what is he told, what does it cost, can he always go on?
## Run: ... --script res://tests/qa/pt2/pt_chaos.gd
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func say(what: String, n0: int) -> void:
	var ps: Dictionary = p.v.session.surfaces.player_state(p.v.local_slot)
	var g: Dictionary = p.v.session.deeds.arrest_goal(p.v.local_slot)
	print("[chaos] %s | %s | purse %d hp %.0f wanted %s bounty %s, after him '%s' | HUD '%s' panel '%s' | told %s" % [p.clock_str(), what, p.purse(), p.v.player_actor.hp, str(ps.get("wanted", false)), str(ps.get("bounty", 0)), str(g.get("guard_name", "")),
		p.hud_prompt(), p.panel(), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))])


func watch_comes(max_s: float) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(max_s * 1000.0):
		await p.frames(10)
		if Array(p.card_ids()).any(func(i: String) -> bool: return i.begins_with("arrest:")):
			print("[chaos] the watch after %.0f s: %s %s" % [(Time.get_ticks_msec() - t) / 1000.0, p.card_text(), str(p.card_ids())])
			return true
	print("[chaos] nobody came in %.0f s" % max_s)
	return false


func steal(o: Dictionary) -> void:
	var n0 := p.toasts.size()
	var via := await p.go(o.pos, 1.8)
	var h := p.hud_prompt()
	await p.key("E")
	await p.frames(15)
	if Array(p.card_ids()).has("steal"):
		await p.press_card("steal")
		await p.frames(20)
	await say("steal at '%s' (%s)" % [h, via], n0)
	if not Array(p.card_ids()).any(func(i: String) -> bool: return i.begins_with("arrest:")):
		await p.close_all()


func answer(id: String) -> void:
	var n0 := p.toasts.size()
	var before := p.v.player_actor.global_position
	var ok := await p.press_card(id)
	await p.idle(2.0)
	say("click %s (ok %s), moved %.0f m" % [id, str(ok), before.distance_to(p.v.player_actor.global_position)], n0)
	await p.close_all()


func _run() -> void:
	p = PT.new(self, "chaos")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var stalls: Array = p.v._deeds_presenter().observers().filter(func(o: Dictionary) -> bool: return ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) != 0)
	print("[chaos] open stalls: %d" % stalls.size())
	for o: Dictionary in stalls:
		await steal(o)
	if await watch_comes(90.0):
		var n0 := p.toasts.size()
		await p.key("ESC")
		await p.idle(1.0)
		say("Esc on the arrest card", n0)
		if await watch_comes(30.0):
			await answer("arrest:resist")
	var n1 := p.toasts.size()
	print("[chaos] F5 while wanted: %s" % await p.save_key())
	print("[chaos] F9: %s" % await p.load_key())
	await p.idle(2.0)
	say("after F5, F9", n1)
	if await watch_comes(60.0):
		await answer("arrest:pay")
		if Array(p.card_ids()).any(func(i: String) -> bool: return i.begins_with("arrest:")) or bool(p.v.session.surfaces.player_state(p.v.local_slot).get("wanted", false)):
			if await watch_comes(30.0):
				await answer("arrest:jail")
	n1 = p.toasts.size()
	await p.go(ValleyDeeds.GRANARY_POS, 1.6)
	var h := p.hud_prompt()
	await p.key("E")
	await p.frames(15)
	print("[chaos] granary '%s': %s %s" % [h, p.card_text(), str(p.card_ids())])
	var lit := await p.press_card("burn")
	await p.idle(2.0)
	var after := p.card_text()
	await p.close_all()
	await p.key("E")
	await p.frames(15)
	say("burn (ok %s, the card then: %s); looked again: %s %s" % [str(lit), after, p.card_text(), str(p.card_ids())], n1)
	await p.close_all()
	if await watch_comes(120.0):
		await answer("arrest:jail")
	var from := p.v.player_actor.global_position
	Input.action_press(&"move_forward")
	await p.idle(4.0)
	Input.action_release(&"move_forward")
	n1 = p.toasts.size()
	say("after the cells: W for 4 s moved %.1f m" % from.distance_to(p.v.player_actor.global_position), n1)
	var who: Dictionary = {}
	for o: Dictionary in p.v._deeds_presenter().observers():     # blows at a villager with the left button
		who = o
		break
	if not who.is_empty():
		await p.go(who.pos, 1.2)
		p.look_at(who.pos)
		for _k in 6:
			await p.click_left()
			await p.idle(0.7)
		say("six blows at a villager", n1)
		await p.close_all()
		if await watch_comes(60.0):
			await answer("arrest:pay")
	n1 = p.toasts.size()
	await p.idle(10.0)
	say("ten seconds later", n1)
	# The night at the Flagon, and the morning after: does the watch know by then?
	var e := FlagonDoor.of(p.v).entry()
	n1 = p.toasts.size()
	await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 2.2, 0.5)
	p.look_at(e["door"])
	await p.idle(0.5)
	h = p.hud_prompt()
	await p.key("E")
	await p.frames(20)
	var slept := await p.press_card("sleep")
	await p.idle(3.0)
	say("the night at the Flagon ('%s', sleep %s)" % [h, str(slept)], n1)
	await p.close_all()
	if await watch_comes(120.0):
		await answer("arrest:pay")
	n1 = p.toasts.size()
	say("the morning after", n1)
	print("errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
