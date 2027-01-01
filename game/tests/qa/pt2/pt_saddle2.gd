extends SceneTree
## QA, SP's V69: one fight won from the saddle by a rider with some sense: he buys the war saddle (keys, his own card),
## mounts by E, rides at a walk to within reach, strikes only then, turns and comes again, until the wolves are down, he
## is down or thrown, or two minutes are over. arm=sword|spear (spear given by HARNESS). seed 11.
## HARNESS: the horse, 500 coppers, set down 14 m from the wolves.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	p = PT.new(self, "saddle2")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	p.v.session.surfaces.credit_coin(0, 500)
	p.v.session.purse.reconcile(0)
	await p.go(m.stable_anchor(), 1.5)
	await p.key("E")
	await p.idle(0.8)
	await p.press_card("gear")
	await p.idle(0.8)
	await p.press_card("buy:war_saddle")
	await p.idle(0.8)
	print("[saddle2] bought: %s, purse %d" % [p.card_text(), p.purse()])
	await p.close_all()
	m.saddle_horse(0)
	if OS.get_cmdline_user_args().has("arm=spear"):
		var g: ValleyGear = p.v.valley_gear
		var it := GearMaker.make(g.gear.ledger.data, "wpn.polearm.spear", GearMaker.context(p.v.session, 0, "middling", 701))
		g.gear.take_new(it, false)
		g.gear.equip(it.item_id)
		await p.idle(1.0)
	var wolves := p.foes().filter(func(r: Dictionary) -> bool: return String(r.kind) == "wolf")
	var by: Vector3 = wolves[0]["pos"]
	await p.teleport(Vector3(by.x + 14.0, 0, by.z - 4.0))
	m.body(0).place(p.v.player_actor.global_position + Vector3(1.5, 0, 0), 0.0)
	await p.idle(1.5)
	await p.key("E")
	await p.idle(2.0)
	var a := p.v.player_actor
	print("[saddle2] mounted %s, in hand '%s', wolves %d" % [str(m.is_mounted(0)), p.v._active_archetype(), wolves.size()])
	var hits: Array = []
	p.v.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append("%s>%s %.0f" % [h.get("source", "?"), String(h.get("target_id", "?")).right(9), float(h.get("damage", 0))]))
	var n0 := p.toasts.size()
	var blows := 0
	var near_t := 0
	var t := Time.get_ticks_msec()
	var next := 0
	var hp_seen: Array = []
	Input.action_press(&"move_forward")
	while Time.get_ticks_msec() - t < 120000 and not a.is_down() and m.is_mounted(0):
		var f := p.nearest_foe(45.0)
		if f.is_empty() or String(f.get("kind", "")) != "wolf":
			break
		var d := Vector2(a.global_position.x - (f["pos"] as Vector3).x, a.global_position.z - (f["pos"] as Vector3).z).length()
		p.look_at(f["pos"])
		if d < 2.3:
			near_t += 1
			Input.action_release(&"move_forward")
		elif not Input.is_action_pressed(&"move_forward"):
			Input.action_press(&"move_forward")
		if d < 2.6 and Time.get_ticks_msec() >= next:
			p.mouse(MOUSE_BUTTON_LEFT, true)
			await p.frames(3)
			p.mouse(MOUSE_BUTTON_LEFT, false)
			blows += 1
			next = Time.get_ticks_msec() + 1000
			hp_seen.append("%.0f" % a.hp)
		await p.frames(1)
	Input.action_release(&"move_forward")
	print("[saddle2] %.0f s: %s; blows %d, hits %d %s; wolves left %d of %d; hp %s, now %.0f, mounted %s; told %s" % [(Time.get_ticks_msec() - t) / 1000.0, "HE IS DOWN" if a.is_down() else ("THROWN OR OFF" if not m.is_mounted(0) else "over"), blows, hits.size(), str(hits).left(500),
		p.foes().filter(func(r: Dictionary) -> bool: return String(r.kind) == "wolf").size(), wolves.size(), str(hp_seen), a.hp, str(m.is_mounted(0)), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))).left(500)])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)
