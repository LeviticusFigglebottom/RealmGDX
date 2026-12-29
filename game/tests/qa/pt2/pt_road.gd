extends SceneTree
## QA, SP's V25 and A16: on Bramble's back along the valley road from the west gate to the east end by keys: whom he
## passes within 25 m, minute by minute; then through the river, a jump, a wolf, and a night in the stable.
## HARNESS: the horse; set down at the road's west end, at the bank and near the wolves.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT
var seen := {}
var beasts := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func look() -> void:
	var rl: Object = ValleyLife.of(p.v)._providers.get("roadlife")
	if rl != null:
		for q: Dictionary in rl.parties_near(p.v, p.v.player_actor.global_position, 25.0):
			if not seen.has(String(q.get("sid", q.id))):
				seen[String(q.get("sid", q.id))] = "%s %s, %s people, %s, from %s to %s" % [p.clock_str(), q.get("kind", "?"), str(q.get("people", "?")), str(q.get("state", "?")), str(q.get("from", "?")), str(q.get("to", "?"))]
	var h := p.hud_prompt()
	if h != "" and not h.contains("ismount") and not beasts.has(h):
		beasts[h] = p.clock_str()


func ride(to: Vector3, s: float) -> String:
	var a := p.v.player_actor
	var from := a.global_position
	var t := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var n := 0
	var best := INF
	var bt := t
	var off := 0.0
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		var left := Vector2(to.x - a.global_position.x, to.z - a.global_position.z).length()
		if left < 6.0:
			break
		if left < best - 0.5:
			best = left
			bt = Time.get_ticks_msec()
			off = 0.0
		elif Time.get_ticks_msec() - bt > 1500:                 # up against something: round it
			off = 60.0 if off <= 0.0 else -60.0
			best = left + 2.0
			bt = Time.get_ticks_msec()
		p.look_at(a.global_position + (to - a.global_position).rotated(Vector3.UP, deg_to_rad(off)))
		await physics_frame
		n += 1
		if n % 30 == 0:
			look()
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	return "%.0f m in %.0f s, %.0f m short, mounted %s" % [from.distance_to(a.global_position), (Time.get_ticks_msec() - t) / 1000.0, Vector2(to.x - a.global_position.x, to.z - a.global_position.z).length(), str(ValleyMounts.of(p.v).is_mounted(0))]


func up(at: Vector3) -> bool:
	var m := ValleyMounts.of(p.v)
	await p.teleport(at)
	m.body(0).place(p.v.player_actor.global_position + Vector3(1.5, 0, 0), 0.0)
	await p.idle(1.5)
	await p.key("E")
	await p.idle(2.0)
	await p.close_all()
	return m.is_mounted(0)


func _run() -> void:
	p = PT.new(self, "road")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await p.idle(1.0)
	if OS.get_cmdline_user_args().has("part=bridge"):
		await bridge()
		quit(0)
		return
	print("[road] up %s at the west end, %s" % [str(await up(Vector3(-200, 0, 48))), p.clock_str()])
	var rds: Dictionary = ValleyLife.of(p.v)._providers["roadlife"].roads(p.v)
	var legs: Array = []
	for id: String in rds:
		var pts: PackedVector2Array = rds[id].get("pts", PackedVector2Array())
		print("[road] road %s: %d points, %s ... %s" % [id, pts.size(), str(pts[0]) if pts.size() > 0 else "", str(pts[-1]) if pts.size() > 0 else ""])
		for q: Vector2 in pts:
			if absf(q.x) < 260.0 and absf(q.y) < 80.0 and (id in ["west_bridge_mill", "east_caravan_highroad"]):
				legs.append(Vector3(q.x, 0, q.y))
	legs.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.x < y.x)
	var thin: Array = []
	for l: Vector3 in legs:
		if thin.is_empty() or l.distance_to(thin[-1]) > 14.0:
			thin.append(l)
	if m.is_mounted(0):
		m.dismount(0, true)
		await p.idle(1.0)
	if not thin.is_empty():
		print("[road] up at the road's end: %s" % str(await up(thin[0])))
	for leg: Vector3 in thin:
		print("[road] to (%.0f,%.0f): %s; %s; met so far %d" % [leg.x, leg.z, await ride(leg, 14.0), p.clock_str(), seen.size()])
	for k: String in seen:
		print("[road]    met %s" % seen[k])
	print("[road]    words by the way %s" % str(beasts))
	print("[road] THE ROAD: %d parties met; told %s" % [seen.size(), str(p.toasts.map(func(x: Dictionary) -> String: return String(x.text)).slice(-10))])
	if OS.get_cmdline_user_args().has("only=road"):
		quit(0)
		return
	if not m.is_mounted(0):
		await up(Vector3(-40, 0, 12))
	else:
		await p.teleport(Vector3(-40, 0, 12))
	print("[road] the river: %s" % await ride(Vector3(-90, 0, 14), 40.0))
	var a := p.v.player_actor
	print("[road] at %s in water %s mounted %s" % [str(a.global_position), str(a.in_water), str(m.is_mounted(0))])
	if m.is_mounted(0):
		m.dismount(0, true)
		await p.idle(1.0)
	print("[road] up %s in the meadow, for the jump" % str(await up(Vector3(-30, 0, 60))))
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await p.idle(2.0)
	var y0 := a.global_position.y
	var top := y0
	await p.key("SPACE")
	for _i in 60:
		await physics_frame
		top = maxf(top, a.global_position.y - float(p.v.world.landscape.ground_y_at(a.global_position.x, a.global_position.z)))
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	print("[road] SPACE at the gallop: highest %.2f m over the ground, mounted %s" % [top if top < 6.0 else top - y0, str(m.is_mounted(0))])
	if m.is_mounted(0):
		m.dismount(0, true)
		await p.idle(1.0)
	var w := p.foes().filter(func(r: Dictionary) -> bool: return String(r.kind) == "wolf")
	if not w.is_empty():
		print("[road] up %s by the wolves" % str(await up((w[0]["pos"] as Vector3) + Vector3(9, 0, 0))))
		var hp := a.hp
		var hh := str(m.horse_state(0)).left(200)
		await p.idle(15.0)
		print("[road] stood 15 s in the saddle among wolves: hp %.0f -> %.0f, mounted %s, horse %s -> %s" % [hp, a.hp, str(m.is_mounted(0)), hh, str(m.horse_state(0)).left(200)])
		print("[road] rides off: %s, hp %.0f" % [await ride(Vector3(30, 0, 40), 30.0), a.hp])
	if m.is_mounted(0):
		m.dismount(0, true)
		await p.idle(1.0)
	await p.go(m.stable_anchor(), 1.5)
	m.body(0).place(m.stable_anchor() + Vector3(1.5, 0, 0), 0.0)
	await p.key("E")
	await p.idle(1.0)
	print("[road] the stable at %s: %s %s" % [p.clock_str(), p.card_text(), str(p.card_ids())])
	await p.press_card("stable")
	await p.idle(1.0)
	await p.close_all()
	print("[road] she is %s, told %s" % [str(m.horse_state(0)).left(160), str(p.toasts.slice(-2).map(func(x: Dictionary) -> String: return String(x.text)))])
	ValleyOrientation.sleep_until_morning(p.v)
	await p.idle(3.0)
	await p.go(m.stable_anchor(), 1.5)
	await p.key("E")
	await p.idle(1.0)
	print("[road] next morning %s: %s %s, she is %s" % [p.clock_str(), p.card_text(), str(p.card_ids()), str(m.horse_state(0)).left(160)])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)


## The west bridge, ridden from both ends and walked: where she stops, against what, and whether any way leads off.
func bridge() -> void:
	var a := p.v.player_actor
	var m := ValleyMounts.of(p.v)
	for way: Array in [["from the west", Vector3(-95, 0, 15), Vector3(-52, 0, 2)], ["from the east", Vector3(-40, 0, 2), Vector3(-95, 0, 15)], ["from the west, straight on the road", Vector3(-88, 0, 13), Vector3(-60, 0, 5)]]:
		if m.is_mounted(0):
			m.dismount(0, true)
			await p.idle(1.0)
		print("[bridge] %s: up %s at %s" % [way[0], str(await up(way[1])), str(a.global_position)])
		print("[bridge]    %s; she stands at %s" % [await ride(way[2], 25.0), str(a.global_position)])
		if Vector2((way[2] as Vector3).x - a.global_position.x, (way[2] as Vector3).z - a.global_position.z).length() > 8.0:
			print("[bridge]    in the way: %s" % p._what_blocks(way[2]))
			for deg in range(0, 360, 45):
				var from := a.global_position
				var to := from + Vector3(sin(deg_to_rad(deg)), 0, cos(deg_to_rad(deg))) * 20.0
				Input.action_press(&"move_forward")
				var t := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t < 3000:
					p.look_at(to)
					await physics_frame
				Input.action_release(&"move_forward")
				print("[bridge]    W toward %d degrees for 3 s: %.1f m" % [deg, from.distance_to(a.global_position)])
			await p.key("E")
			await p.idle(1.5)
			print("[bridge]    E: mounted %s, told %s" % [str(m.is_mounted(0)), str(p.toasts.slice(-1).map(func(x: Dictionary) -> String: return String(x.text)))])
	if m.is_mounted(0):
		m.dismount(0, true)
		await p.idle(1.0)
	await p.teleport(Vector3(-95, 0, 15))
	print("[bridge] on foot from the west: %.1f m short" % await p.walk_keys(Vector3(-52, 0, 2), 2.0, 25.0, true))
	print("errors %d" % p.trap.count)
