extends "res://tests/qa/pt9/pv_saddle.gd"
## QA AUDIT_8 section 10: when does the crossbow, held at the aim, point past it? Each case: what else he wears and carries, then the
## button held 1.6 s, the angle of the tiller as drawn (pr_arms.off_aim), and where the rig thinks it is.
##   godot --headless --fixed-fps 60 --path game --script res://tests/qa/pt9/pv_crossbow.gd -- pics=0 only=arming+shd.heater


func held(what: String) -> void:
	var a := p.v.player_actor
	for _i in 900:
		await physics_frame
		if p.v._reload_t <= 0.0:
			break
	await sim(0.5)
	p.v.player_ctrl.cam_pitch = 0.0
	p.mouse(MOUSE_BUTTON_LEFT, true)
	await sim(1.6)
	var g := p.v.valley_gear.gear
	var off := a.rig.held(&"weapon_l")
	print("[xbow] %s: %s | off hand worn %s, drawn %s | shooter %s wind %.2f draw %.2f ready %.2f | stance %s | aim %s | hands of it %s | fps view %s" % [what, off_aim(), str(g.worn("off_hand").display_name) if g.worn("off_hand") != null else "nothing",
		off != null, a.anim.shooter, a.anim.wind_w, a.anim.bow_draw_weight, a.anim.ready_w, a.anim.weapon_stance, str(a.rig._aim), str(a.anim.hands) if "hands" in a.anim else "?", p.v.player_ctrl.view])
	p.mouse(MOUSE_BUTTON_LEFT, false)
	await sim(1.0)


func put(id: String, hand := "main_hand") -> void:
	var g := p.v.valley_gear.gear
	var it := GearMaker.make(g.ledger.data, id, GearMaker.context(p.v.session, 0, "middling", 700), {"tier": "steel"})
	g.equip(int(g.ledger.add_item(0, it).get("item_id", 0)), hand)
	await sim(2.0)


## What hangs on him besides what is in his hands.
func on_him() -> String:
	var out: Array = []
	for s: Variant in p.v.player_actor.rig.sockets:
		var n := p.v.player_actor.rig.sockets[s] as Node3D
		if n != null:
			for c in n.get_children():
				if c is Node3D and (c as Node3D).visible:
					out.append("%s:%s" % [s, GearHolds.model(c)])
	return str(out)


func one(_id: String) -> void:
	var g := p.v.valley_gear.gear
	if OS.get_cmdline_user_args().has("bow=1"):        # crossbow and longbow both on the quick bar: the one not in hand hangs on his back
		await p.teleport(Vector3(-1, 0, 32))
		var ids := {}
		for k: Array in [["longbow", 2], ["crossbow", 3]]:
			var it := GearMaker.make(g.ledger.data, "wpn.ranged." + k[0], GearMaker.context(p.v.session, 0, "middling", 700), {"tier": "steel"})
			ids[k[0]] = int(g.ledger.add_item(0, it).get("item_id", 0))
			g.set_quick(k[1], {"kind": "item", "item_id": ids[k[0]]})
		p.raw_key(KEY_3, true)
		await sim(0.1)
		p.raw_key(KEY_3, false)
		await sim(2.0)
		print("[xbow] on him: %s" % on_him())
		await held("G crossbow in hand, longbow on the quick bar")
		g.set_quick(2, {})
		await sim(2.0)
		print("[xbow] on him: %s" % on_him())
		await held("H the longbow off the quick bar")
		g.ledger.remove_item(0, ids["longbow"])
		await sim(2.0)
		print("[xbow] on him: %s" % on_him())
		await held("I the longbow out of the pack")
		return
	await p.teleport(Vector3(-1, 0, 32))
	await put("wpn.ranged.crossbow")
	await held("A his starting kit on, crossbow in hand")
	if g.worn("off_hand") != null:
		g.unequip("off_hand")
		await sim(2.0)
	await held("B the shield taken off")
	await hold_it("wpn.ranged.crossbow")
	await held("C hold_it, as pr_arms does")
	await hold_it("wpn.blade.arming+shd.heater")
	await hold_it("wpn.ranged.crossbow")
	await held("D after sword and shield")
	p.v.player_ctrl.cam_yaw += PI * 0.5
	await sim(1.0)
	await held("E turned by a quarter")
	await holds([&"move_forward"], 2.0)
	await held("F after a walk")
