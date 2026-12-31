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
	if not m.is_mounted(0):
		await p.close_all()
		await p.walk_keys(a.global_position + Vector3(4, 0, -6), 0.8, 5.0)
		await p.key("H")
		await p.idle(6.0)
		await p.key("E")
		await p.idle(1.5)
		p.log_row("away from the rail, H, E", "mounted %s" % str(m.is_mounted(0)), "key")
	# The spot where she stuck, by the same line; then W every way round, then out by getting down.
	p.log_row("from the stable toward the river", await ride(Vector3(-66, 0, 6), 15.0), "keys")
	var stuck := a.global_position
	for deg in range(0, 360, 45):
		var dv := Vector3(sin(deg_to_rad(deg)), 0, cos(deg_to_rad(deg))) * 12.0
		var from := a.global_position
		await ride(from + dv, 3.0, false)
		print("    W toward %d degrees for 3 s: moved %.2f m" % [deg, from.distance_to(a.global_position)])
		if a.global_position.distance_to(stuck) > 3.0:
			break
	var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0, 0.3, 0), a.global_position + Vector3(0, -4, 0))
	var skip: Array[RID] = [a.get_rid()]
	for co: Node in m.body(0).find_children("*", "CollisionObject3D", true, false):
		skip.append((co as CollisionObject3D).get_rid())
	q.exclude = skip
	var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
	p.log_row("where she stands", "%s under her: %s/%s at y %.2f; ground %.2f" % [str(a.global_position), str((hit.get("collider") as Node).get_parent().name) if not hit.is_empty() else "-", str((hit.get("collider") as Node).name) if not hit.is_empty() else "-", (hit.get("position", Vector3.ZERO) as Vector3).y, float(p.v.world.landscape.ground_y_at(a.global_position.x, a.global_position.z))])
	await p.key("E")
	await p.idle(1.5)
	await p.teleport(Vector3(-40, 0, 30))
	await p.key("H")
	await p.idle(8.0)
	await p.key("E")
	await p.idle(1.5)
	p.log_row("HARNESS set him down in the open west meadow; H, E", "mounted %s, HUD '%s'" % [str(m.is_mounted(0)), p.hud_prompt()])
	p.log_row("a gallop south", await ride(Vector3(-30, 0, 110), 20.0), "keys")
	p.log_row("into the river", await ride(Vector3(-98, 0, 66), 25.0), "keys")
	p.log_row("on, to the far bank", await ride(Vector3(-125, 0, 60), 20.0), "keys")
	var s0 := p.body_state()
	var sv: String = await p.save_key()
	await p.idle(1.0)
	var ld: String = await p.load_key()
	await p.idle(2.0)
	m = ValleyMounts.of(p.v)
	p.log_row("F5 and F9 in the saddle", "%s / %s | before %s | after %s | mounted %s, owns %s" % [sv, ld, str(s0), str(p.body_state()), str(m.is_mounted(0)), str(m.owns_horse(0))], "key")
	print("errors %d warnings %d %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	p.write_json()
	await p.finish()
	quit(0)
