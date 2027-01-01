extends "res://tests/qa/pt9/pv_cloak.gd"
## QA AUDIT_8 section 10, what pv_cloak.gd left open: (1) sword, longbow and crossbow really drawn from the saddle: he buys the war
## saddle first (a riding saddle bears no fight, and the game says so); (2) the crossbow on foot, with how long it is still being
## wound; (3) a leg behind the cloak while he walks with sword and shield on: photographed in the very frame it is measured.
## With a window, as pr_arms.gd: out=<dir>. HARNESS: horse, 500 coppers, cloak and arms given.
var caught := 0


func watch() -> void:
	var n: int = rec().n if now_does != "" else 0
	super()
	if now_does.begins_with("walk") and pics and caught < 6 and n % 5 == 0:
		var a := p.v.player_actor
		var th := through(a.rig)
		if th > 3.0:
			caught += 1
			var at := a.global_position + Vector3(0, 0.7, 0)
			var f := Basis(Vector3.UP, a.rig.global_rotation.y).z
			var imgs: Array = []
			for d: Vector3 in [-f, f.cross(Vector3.UP), f, -f.cross(Vector3.UP), (-f + f.cross(Vector3.UP)).normalized()]:
				var eye := at + d * 2.0 + Vector3(0, 0.1, 0)
				imgs.append(grab(Transform3D(Basis.looking_at(at - eye), eye), 45.0))
			cells.append(["walking, a leg %.0f cm behind the cloak" % th, imgs])
			print("[cloak]    caught: frame %d, %.1f cm" % [n, th])


func state(what: String) -> void:
	var a := p.v.player_actor
	print("[saddle] %s: %s, still winding %.1f s, drawn %.2f, stowed %s, bears %s, %s, says %s" % [what, ActionFSM.State.keys()[a.fsm.state], p.v._reload_t, p.v._bow_draw_t, a.rig.stowed,
		str(a.saddle.bears()) if a.saddle != null else "on foot", off_aim(), str(p.toasts.slice(-1).map(func(x: Dictionary) -> String: return String(x.text)))])


## Waits till it is wound, holds the button, looks, looses.
func shoots(what: String) -> void:
	var pc := p.v.player_ctrl
	for k: Array in [["level", 0.0], ["up", 0.35]]:
		for _i in 900:
			await physics_frame
			if p.v._reload_t <= 0.0:
				break
		await sim(0.5)
		pc.cam_pitch = k[1]
		p.mouse(MOUSE_BUTTON_LEFT, true)
		await sim(1.6)
		p.observe()
		state("%s, held, %s" % [what, k[0]])
		await look("%s, drawn %s" % [what, k[0]])
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await sim(1.0)
	pc.cam_pitch = -0.1


func one(_id: String) -> void:
	process_frame.connect(watch)
	var a := p.v.player_actor
	var pc := p.v.player_ctrl
	var g := p.v.valley_gear.gear
	var ck := GearMaker.make(g.ledger.data, "clo.cloak", GearMaker.context(p.v.session, 0, "middling", 700))
	g.equip(int(g.ledger.add_item(0, ck).get("item_id", 0)))
	for _i in 1800:
		await process_frame
		if a.rig._full and a.rig._job == null and a.rig._sway.has(VoxelRig.CLOAK_LOW):
			break
	while ValleyOrientation.is_asking(p.v):
		await p.key("ENTER")
		await sim(0.5)
	await p.close_all()
	if not OS.get_cmdline_user_args().has("ride=1"):
		pc.cam_yaw = -PI * 0.5
		begins("walks with sword and shield on")
		await holds([&"move_forward"], 6.0, 1.0)
		var b := rec()
		print("[saddle] he walked: %d frames, a leg behind the cloak in %d of %d looks, %.1f cm; caught %d" % [b.n, b.get("out_n", 0), b.get("looked", 0), b.get("out_cm", 0.0), caught])
		begins("")
		await p.teleport(Vector3(-1, 0, 32))
		await hold_it("wpn.ranged.crossbow")
		await p.click_left()
		await sim(0.3)
		state("the first bolt gone")
		begins("crossbow, on foot")
		await shoots("crossbow, on foot")
		begins("")
		tell()
		return
	var m := ValleyMounts.of(p.v)
	m.grant_horse(0, "bramble", "earned")
	var vs: Variant = ValleySaddle.find(p.v)               # HARNESS: the war saddle of Harrow's Stable, bought and put on
	vs.owned[0] = ["war_saddle"]
	print("[saddle] the war saddle put on: %s" % str(vs.fit(0, "war_saddle")))
	m.saddle_horse(0)
	await p.teleport(Vector3(-1, 0, 32))
	m.body(0).place(a.global_position + Vector3(1.5, 0, 0), 0.0)
	await sim(1.0)
	await p.key("E")
	await sim(3.0)
	if not m.is_mounted(0):
		print("[saddle] the key did not take him up ('%s'): HARNESS %s" % [p.hud_prompt(), str(m.mount(0))])
		await sim(3.0)
	print("[saddle] mounted %s" % m.is_mounted(0))
	for w: String in ["wpn.blade.arming+shd.heater", "wpn.ranged.longbow", "wpn.ranged.crossbow"]:
		begins("")
		await hold_it(w)
		var nm := w.get_slice("+", 0).get_slice(".", 2) + ", in the saddle"
		begins(nm)
		await p.click_left()
		await sim(1.0)
		if w.contains("ranged"):
			await shoots(nm)
			Input.action_press(&"move_forward")
			await sim(1.0)
			await shoots(nm + ", riding")
			Input.action_release(&"move_forward")
		else:
			p.mouse(MOUSE_BUTTON_LEFT, true)
			await sim(0.8)
			state(nm + ", the blow held back")
			await look(nm + ", held back")
			p.mouse(MOUSE_BUTTON_LEFT, false)
			await sim(1.5)
	tell()
