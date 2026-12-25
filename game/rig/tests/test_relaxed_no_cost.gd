extends SceneTree
## combat-anim 12-17 (the lead's ruling on the relaxed carry): being relaxed never costs time. For every archetype
## two heroes stand side by side, one on guard (RigAnimator.ready) and one relaxed (the carry out of a fight, held
## until it has settled). Both press the same thing on the same tick: a light cut, a thrust, a heavy cut, a block
## and a dodge. Every tick after, the action state and clock must be the same, the blow must go live on the same
## tick, and through the live frames the weapon's tip must be at the same place (actor space, within 2 mm), so the
## hit lands at the same time and reach.
## Run: godot --headless --path game --script res://rig/tests/test_relaxed_no_cost.gd [-- only=<item>]   (exit = failed checks)

const DT := 1.0 / 60.0
const TIP_TOL_M := 0.002

var fails := 0
var checks := 0
var _only := ""


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.substr(5)
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("  FAILED relaxed: " + msg)


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var desc := GearLayers.hero_desc(&"soldier")
	var a: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, StandardMaterial3D.new(), StandardMaterial3D.new(), desc)
	var b: RigActor = RigWorld.spawn_actor(stage, Vector3(4, 0, 0), 0.0, StandardMaterial3D.new(), StandardMaterial3D.new(), desc)
	for x: RigActor in [a, b]:
		x.standalone = false
	for arch: String in WeaponKit.list_archetypes():
		if _only != "" and arch != _only:
			continue
		var hands := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1))
		var spec: Dictionary = WeaponLoadoutController._archetype_spec(arch)
		var fam := &"heavy" if hands >= 2 else &"blade"
		for x: RigActor in [a, b]:
			var item := WeaponKit.make_archetype(arch)
			x.family = fam
			x.fsm.family = fam
			x.anim.family = fam
			x.anim.set_weapon_stance(StringName(String(spec.get("stance_id", "blade_1h"))))
			x.rig.hold(&"weapon_r", item)
			x.rig.hold(&"weapon_l", null)
			x.weapon = item
		var acts: Array = [["light right", &"right", false], ["light thrust", &"thrust", false], ["heavy right", &"right", true],
			["block", &"", false], ["dodge", &"", false]]
		if arch in ["recurve_bow", "spell_staff"]:
			acts = [["light thrust", &"thrust", false], ["block", &"", false], ["dodge", &"", false]]
		for act: Array in acts:
			_compare(a, b, arch, act)
	stage.free()
	print("RELAXED NO COST: %d checks, %d failed" % [checks, fails])
	quit(fails)


func _settle(a: RigActor, b: RigActor) -> void:
	a.anim.ready = true
	b.anim.ready = false
	for x: RigActor in [a, b]:
		x.fsm.set_block(false)
		x.vitals.stamina = x.vitals.max_stamina
	for i in 90:
		for x: RigActor in [a, b]:
			x.fsm.tick(DT)
			x._pose(x.anim.evaluate(DT))


func _compare(a: RigActor, b: RigActor, arch: String, act: Array) -> void:
	_settle(a, b)
	var label := "%s %s" % [arch, act[0]]
	check(b.anim.ready_w < 0.01 and a.anim.ready_w > 0.99, "%s: the relaxed hero is relaxed (ready_w %.2f) and the other on guard (%.2f)" % [label, b.anim.ready_w, a.anim.ready_w])
	for x: RigActor in [a, b]:
		match String(act[0]):
			"block":
				x.fsm.set_block(true)
			"dodge":
				x.fsm.dodge()
			_:
				x.fsm.begin_attack(act[1], act[2], act[2])
	var same := true
	var first_diff := ""
	var live_a := -1
	var live_b := -1
	var worst := 0.0
	var worst_at := -1
	for i in 120:
		for x: RigActor in [a, b]:
			x.fsm.tick(DT)
			x._pose(x.anim.evaluate(DT))
		if a.fsm.state != b.fsm.state or absf(a.fsm.clip_t - b.fsm.clip_t) > 1e-6:
			if same:
				first_diff = "tick %d: %s %.3f vs %s %.3f" % [i, a.fsm.state, a.fsm.clip_t, b.fsm.state, b.fsm.clip_t]
			same = false
		if live_a < 0 and a.fsm.state == ActionFSM.State.ACTIVE:
			live_a = i
		if live_b < 0 and b.fsm.state == ActionFSM.State.ACTIVE:
			live_b = i
		if a.fsm.state == ActionFSM.State.ACTIVE:
			var d := _tip(a).distance_to(_tip(b))
			if d > worst:
				worst = d
				worst_at = i
	check(same, "%s: the same action state and clock every tick (%s)" % [label, first_diff if not same else "ok"])
	if act[1] != &"":
		check(live_a >= 0 and live_a == live_b, "%s: the blow goes live on the same tick (on guard %d, relaxed %d)" % [label, live_a, live_b])
		check(worst <= TIP_TOL_M, "%s: through the live frames the tip is where it is from guard (worst %.4f m at tick %d)" % [label, worst, worst_at])
	for x: RigActor in [a, b]:
		x.fsm.set_block(false)


func _tip(x: RigActor) -> Vector3:
	var t := x.weapon.get_node_or_null("Tip") as Node3D if x.weapon != null else null
	return x.global_transform.affine_inverse() * (t.global_position if t != null else x.weapon.global_position)
