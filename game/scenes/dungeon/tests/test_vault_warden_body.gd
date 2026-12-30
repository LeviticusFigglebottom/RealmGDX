extends SceneTree
## Lane creatures: the Vault Warden's body (VaultWardenBody), headless.
##   WB1 he stands 2.6 m, with the shield and without; every state the fight can be in is a clip of both
##   WB2 a wind-up's clock: it goes up, is held, and lands on the instant, however long the tell; never backwards
##   WB3 each stroke reaches: at the blow the halberd is out before him, and in the wind-up it is not
##   WB4 the shield falls once and lies on the floor; he takes it up again
##   WB5 his steps are felt: one contact a foot, dust with each; the kneel brings him down and puts out his light
##   WB7 a hero two metres before him can tell the stroke while the arm is still up: where the blade stands names it, on the
##       side the warning's words say, and the shield does not hang before it
##   WB6 nothing of him is left behind, and he costs at most five draw calls
## godot --headless --path game --script res://scenes/dungeon/tests/test_vault_warden_body.gd

var _pass := 0
var _fail := 0


func _ok(what: String, good: bool, more := "") -> void:
	print("%s: %s%s" % ["PASS" if good else "FAIL", what, "  (%s)" % more if more != "" else ""])
	_pass += int(good)
	_fail += int(not good)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	await process_frame
	var b := VaultWardenBody.new()
	world.add_child(b)
	b.position = Vector3(4, 1, -3)
	await process_frame
	var missing: Array = []
	for id: String in ["vault_warden", "vault_warden_bare"]:
		var c := MonsterLook.clips(id)
		for s: String in ["plinth", "step_down", "stand", "walk", "reel", "shield_falls", "kneel", "feint"] + VaultWardenBody.STROKES:
			if not c.has(s):
				missing.append(id + "." + s)
	b.show_moment("plinth", 0.0, 0.016)
	var head := b.point("head").y - 1.0
	_ok("WB1 every state, and his height", missing.is_empty() and head > 2.1 and head < 2.5 and VaultWardenBody.usable(), "head at %.2f m; missing %s" % [head, str(missing)])
	var bad := ""
	for total: float in [0.45, 0.7, 1.1, 1.8]:
		var last := -1.0
		for i in 101:
			var t := VaultWardenBody.stroke_t(total * i / 100.0, total)
			if t < last - 1e-5:
				bad = "back at %.2f of %.2f s" % [i / 100.0, total]
			last = t
		if absf(last - VaultWardenBody.LANDS) > 1e-4 or VaultWardenBody.stroke_t(0.0, total) > 0.01:
			bad = "%.2f s ends at %.3f" % [total, last]
	_ok("WB2 up, held, and down on the instant", bad == "", bad)
	var stands := {}
	for total2: float in [0.68, 0.74, 1.1]:
		for i in 1001:
			if VaultWardenBody.stroke_t(total2 * i / 1000.0, total2) >= VaultWardenBody.RAISED * 0.75:
				stands[total2] = total2 - VaultWardenBody.swing_s(total2) - total2 * i / 1000.0
				break
	_ok("WB2 a quick cut is told by the body: he stands raised 0.4 s before it falls", stands.size() == 3 and (stands.values() as Array).min() >= LordShow.CLEAR_S - 0.005, str(stands))
	var reach: Array = []
	var short: Array = []
	for two: bool in [false, true]:
		b.two_handed = two
		for s: String in VaultWardenBody.STROKES:
			b.show_moment(s, 0.5, 0.0)
			var held := (b.global_transform.affine_inverse() * b.point("halberd_tip")).z
			b.show_moment(s, VaultWardenBody.LANDS, 0.0)
			var tip := b.global_transform.affine_inverse() * b.point("halberd_tip")
			reach.append("%s %.1f" % [s, tip.z])
			if tip.z < 1.6 or tip.z < held + 0.3 or tip.y < -0.05:
				short.append("%s%s held %.2f lands %.2f, %.2f high" % [s, " bare" if two else "", held, tip.z, tip.y])
	_ok("WB3 every stroke goes out before him", short.is_empty(), "%s %s" % [str(reach.slice(0, 5)), str(short)])
	var muddled: Array = []
	for two: bool in [false, true]:
		b.two_handed = two
		for s: String in VaultWardenBody.STROKES:
			b.show_moment(s, VaultWardenBody.HELD, 0.0)
			var into := b.global_transform.affine_inverse()
			var sh := Vector3.INF if two else into * b.point("shield")
			var says := told(into * b.point("halberd_edge"), into * b.point("halberd_tip"), sh)
			if says != s:
				muddled.append("%s%s reads as %s" % [s, " bare" if two else "", says])
	_ok("WB7 each wind-up can be told by eye", muddled.is_empty(), str(muddled))
	# WB8: the false overhead is up like the true one until it turns, then it is the great sweep, wound up whole
	var wrong: Array = []
	for two: bool in [false, true]:
		b.two_handed = two
		for total: float in [1.0, 1.6]:
			b.show_false(total - 0.85, total, 0.8, 0.0)
			var before := (b.global_transform.affine_inverse() * b.point("halberd_edge")).y
			b.show_false(total - VaultWardenBody.SWING_S - 0.01, total, 0.8, 0.0)
			var inv8 := b.global_transform.affine_inverse()
			var says8 := told(inv8 * b.point("halberd_edge"), inv8 * b.point("halberd_tip"), Vector3.INF if two else inv8 * b.point("shield"))
			if (total > 1.2 and before < 2.4) or says8 != "great_sweep":
				wrong.append("%s %.1f s: %.2f high before the turn, then %s" % ["bare" if two else "shield", total, before, says8])
	_ok("WB8 the false overhead goes up, turns, and is the great sweep", wrong.is_empty() and b.light_in("feint", 0.2) == "cold" and b.light_in("feint", 0.9) == "amber" and b.light_in("overhead", 0.4) == "cold", str(wrong))
	var coats := b._bare.model.coats
	var all := true
	for l: String in VaultWardenBody.LIGHTS:
		all = all and coats.has(String(VaultWardenBody.LIGHTS[l]))
	b.two_handed = true
	b.show_moment("kneel", 1.0, 0.0)
	var seal := b.global_transform.affine_inverse() * b.point("seal")
	b.visor("out")
	_ok("WB9 four lights, and on his knee he holds the seal out", all and b.light_in("kneel", 1.0) == "out" and seal.z > 0.6 and seal.y > 0.7, "seal %.2f before him, %.2f high" % [seal.z, seal.y])
	b.visor("")
	b.two_handed = false
	b.show_moment("left_cut", VaultWardenBody.HELD, 0.0)
	var inv := b.global_transform.affine_inverse()
	var e := inv * b.point("halberd_edge")
	var tp := inv * b.point("halberd_tip")
	var m := Vector3(-1, 1, 1)
	_ok("WB7 planted: drawn back on the wrong side, or behind his shield, it is not that stroke", told(e * m, tp * m, Vector3.INF) == "right_cut" and told(e, tp, EYE.lerp(e, 0.5)) == "hidden")
	b.let_shield_fall()
	for i in 40:
		b.show_moment("shield_falls", i / 39.0, 0.05)
	var lies := b._shield.visible and b._shield_t >= 1.0 and b.two_handed
	b.take_shield_up()
	b.show_moment("stand", 0.0, 0.05)
	_ok("WB4 the shield falls and is taken up", lies and not b.two_handed and not b._shield.visible)
	var steps: Array = []
	var dusts := [0]
	b.step.connect(func(f: int, _at: Vector3) -> void: steps.append(f))
	b.dust.connect(func(_at: Vector3, _m: float) -> void: dusts[0] += 1)
	for i in 150:
		b.position.z += 0.03
		b.show_moment("walk", 0.0, 0.02)
	var turn := true
	for i in range(1, steps.size()):
		turn = turn and steps[i] != steps[i - 1]
	var walked: int = dusts[0]
	var stood := b.point("head").y
	for i in 80:
		b.show_moment("kneel", minf(1.0, i / 40.0), 0.04)
	_ok("WB5 steps are felt, and he kneels", steps.size() >= 5 and steps.size() <= 8 and turn and walked == steps.size() and b.point("head").y < stood - 0.5 and b.light_in("kneel", 1.0) == "green", "%d steps in 4.5 m, head %.2f m lower" % [steps.size(), stood - b.point("head").y])
	var draws := 0
	for c: Node in b.get_children():
		if (c as Node3D).visible and c is MultiMeshInstance3D:
			draws += (c as MultiMeshInstance3D).multimesh.mesh.get_surface_count()
	world.remove_child(b)
	b.free()
	await process_frame
	_ok("WB6 nothing left, few draws", world.get_child_count() == 0 and draws <= 5, "%d" % draws)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)


const EYE := Vector3(0.0, 1.6, 2.0)      # a hero's, in the Warden's own space: +x his left, +z before him


## The stroke a hero would name from where the blade stands, or "hidden" when the shield hangs before it.
static func told(edge: Vector3, tip: Vector3, shield: Vector3) -> String:
	if shield != Vector3.INF and shield.distance_to(EYE) < edge.distance_to(EYE) and (shield - EYE).angle_to(edge - EYE) < deg_to_rad(16.0):
		return "hidden"
	if tip.z > 0.8 and absf(tip.x) < 0.35 and tip.y > 1.0 and tip.y < 1.7:
		return "thrust"
	if edge.y > 2.7 and absf(edge.x) < 0.6:
		return "overhead"
	if edge.x < -1.2 and edge.y < 0.6:
		return "great_sweep"
	if edge.y > 1.5 and absf(edge.x) > 1.2:
		return "left_cut" if edge.x > 0.0 else "right_cut"
	return "nothing"
