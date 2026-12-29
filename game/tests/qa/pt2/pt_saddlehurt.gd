extends SceneTree
## QA: can the wolves hurt a man in the saddle? The same spot, three wolves, 30 s each time, nobody strikes back:
## on foot; in the saddle standing; in the saddle at a walk round them. Every wind-up and blow of theirs is counted, and
## how far they stood. Then the crag's outlaws' yard: the same on foot and in the saddle. seed 11.
## HARNESS: the horse and saddle, set down 6 m from them, health full before each round.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func round_of(label: String, kind: String, ride: bool, walk: bool) -> void:
	var m := ValleyMounts.of(p.v)
	var a := p.v.player_actor
	if m.is_mounted(0):
		m.dismount(0, true)
		await p.idle(1.0)
	var fs := p.foes().filter(func(r: Dictionary) -> bool: return String(r.kind) == kind)
	if fs.is_empty():
		print("[hurt] %s: nobody there" % label)
		return
	var by: Vector3 = fs[0]["pos"]
	await p.teleport(Vector3(by.x + 6.0, 0, by.z - 2.0))
	if ride:
		m.body(0).place(a.global_position + Vector3(1.5, 0, 0), 0.0)
		await p.idle(1.0)
		await p.key("E")
		await p.idle(1.5)
	a.vitals.hp = 100.0
	a.hp = 100.0
	var hurts: Array = []
	var cb := func(info: Dictionary) -> void: hurts.append("%.0f" % float(info.get("passed", info.get("damage", 0.0))))
	a.hit_taken.connect(cb)
	var states := {}
	var near := INF
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 30000 and not a.is_down():
		for f: Dictionary in p.foes():
			if String(f.kind) != kind:
				continue
			var st := String(p.v.combat_encounters.get_target_status(String(f.id)).get("state", "?"))
			states[st] = int(states.get(st, 0)) + 1
			near = minf(near, a.global_position.distance_to(f["pos"]))
		if walk:
			p.look_at(by + Vector3(sin((Time.get_ticks_msec() - t) / 3000.0) * 5.0, 0, cos((Time.get_ticks_msec() - t) / 3000.0) * 5.0))
			Input.action_press(&"move_forward")
		await p.frames(1)
	Input.action_release(&"move_forward")
	a.hit_taken.disconnect(cb)
	print("[hurt] %s: %.0f s, mounted %s, hp %.0f, blows on him %d %s, nearest %.1f m, their states by frames %s" % [label, (Time.get_ticks_msec() - t) / 1000.0, str(m.is_mounted(0)), a.hp, hurts.size(), str(hurts), near, str(states)])
	for _w in 60:
		if not a.is_down():
			break
		await p.idle(0.5)


func _run() -> void:
	p = PT.new(self, "saddlehurt")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	m.saddle_horse(0)
	await p.idle(1.0)
	await round_of("wolves, on foot", "wolf", false, false)
	await round_of("wolves, in the saddle, standing", "wolf", true, false)
	await round_of("wolves, in the saddle, at a walk", "wolf", true, true)
	await round_of("outlaws, on foot", "bandit", false, false)
	await round_of("outlaws, in the saddle, standing", "bandit", true, false)
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)
