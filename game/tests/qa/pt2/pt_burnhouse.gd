extends SceneTree
## QA, SP's V111: can he set a HOUSE alight, not the granary? A staff and Flame (HARNESS) at arm's length and from five
## metres at the walls and thatch of the house for sale and two others; then a torch's nearest thing: every prompt near.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	p = PT.new(self, "burnhouse")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	p.v.valley_gear.lend_practice_arms("Ser Aldric")
	await p.idle(1.0)
	for _q in 10:
		if p.v._active_archetype() == "spell_staff":
			break
		await p.key("Q")
		await p.idle(0.8)
	for spot: Array in [["Eastgate Cottage", Vector3(29, 0, -12)], ["Orchard End", Vector3(37, 0, 28)], ["the bakery", Vector3(23, 0, -22)]]:
		for d: float in [1.2, 5.0]:
			var at: Vector3 = spot[1]
			await p.teleport(at + Vector3(d, 0, d * 0.3))
			for up: float in [1.2, 3.2]:
				var n0 := p.toasts.size()
				p.look_at(at + Vector3(0, up, 0))
				p.v.player_ctrl.cam_pitch = 0.1 if up < 2.0 else 0.35
				await p.frames(5)
				await p.key("G")
				await p.idle(3.0)
				var burning := 0
				var ms: Object = p.v.world.matter_sim
				for m: StringName in [&"burning_count", &"get_burning_count", &"count_burning"]:
					if ms != null and ms.has_method(m):
						burning = int(ms.call(m))
				print("[burn] %s from %.1f m, aimed %.1f m up: bolt %s, burning %d, told %s" % [spot[0], d, up, str(p.v.last_projectile_fired.get("projectile", "none")).left(40), burning, str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))])
	await p.idle(20.0)
	print("[burn] twenty seconds later: told %s, bounty %s" % [str(p.toasts.slice(-4).map(func(x: Dictionary) -> String: return String(x.text))), str(p.v.session.surfaces.player_state(0).get("bounty", 0))])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(300)])
	quit(0)
