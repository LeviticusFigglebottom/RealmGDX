extends SceneTree
## Soles on the ground (owner's direction 2026-12-17; people measured a halberd soldier's boots 10 cm in the floor on
## guard). For every weapon kit: carried, standing ready, on guard, and every light and heavy blow from start to
## settled, on every tick, each foot's sole stands on flat ground: its lowest corner within TOL_M of it (a heel may
## rise, the back foot on its toes in a lunge; the front foot of a blow's step may be in the air on its way). Feet meant to be in the
## air (walking, rolling, jumping, riding) are not asked here.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_soles.gd [-- only=<archetype> verbose=1]

const DT := 1.0 / 60.0
const TOL_M := 0.01

var _n := 0
var _bad := 0
var _only := ""
var _verbose := false
var _corners := {}
var _worst := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.substr(5)
		elif a == "verbose=1":
			_verbose = true
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	await process_frame
	var kits: Array = []
	for arch: String in WeaponKit.list_archetypes():
		kits.append([arch, ""])
	kits.append(["arming_sword", "heater_shield"])
	for e: Array in kits:
		var arch: String = e[0]
		if _only != "" and _only != arch:
			continue
		var mv := WeaponLoadoutController.get_moveset_profile(arch, "", e[1] != "", "steel")
		var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
		actor.fsm.set_block(false)
		actor.family = fam
		actor.fsm.family = fam
		actor.anim.family = fam
		actor.anim.bow_draw_weight = 0.0
		actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
		var item := WeaponKit.make_archetype(arch)
		actor.rig.hold(&"weapon_r", item)
		actor.weapon = item
		actor.rig.hold(&"weapon_l", WeaponKit.make_shield(e[1]) if e[1] != "" else null)
		var name: String = arch + (" + " + String(e[1]) if e[1] != "" else "")
		for pose: String in ["carry", "ready", "guard"]:
			actor.anim.ready = pose != "carry"
			actor.anim.speed = 0.0
			actor.fsm.set_block(pose == "guard" and arch != "recurve_bow")
			_tick(actor, 50, null)
			var m := {worst = 0.0, at = ""}
			_tick(actor, 30, m)
			_report("%s %s" % [name, pose], m)
		actor.fsm.set_block(false)
		actor.anim.ready = true
		if arch == "recurve_bow":
			var m := {worst = 0.0, at = ""}
			for i in 60:
				actor.anim.bow_draw_weight = minf(i / 30.0, 1.0)
				_tick(actor, 1, m)
			_report(name + " draw", m)
			actor.anim.bow_draw_weight = 0.0
			continue
		for heavy: bool in [false, true]:
			for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
				_tick(actor, 40, null)
				actor.vitals.stamina = actor.vitals.max_stamina
				actor.fsm.begin_attack(dir, heavy, false)
				var m := {worst = 0.0, at = ""}
				for i in 240:
					_tick(actor, 1, m)
					if actor.fsm.state == ActionFSM.State.IDLE:
						break
				_tick(actor, 20, m)                 # and settled back on guard
				_report("%s %s %s" % [name, "heavy" if heavy else "light", dir], m)
	# Cost per figure (Player-Deep, NPC-Cheap): the leg solve alone, on a posed figure.
	var t0 := Time.get_ticks_usec()
	for i in 2000:
		actor.rig.plant_feet(1.0, Vector3(1.6, 5.0, 40.0))
	var each := float(Time.get_ticks_usec() - t0) / 2000.0
	print("SOLES cost: plant_feet %.1f us per figure per tick" % each)
	actor.queue_free()
	stage.queue_free()
	await process_frame
	print("SOLES: %d checks, %d failed, worst %.3f m (limit %.2f)" % [_n, _bad, _worst, TOL_M])
	quit(1 if _bad > 0 else 0)


func _tick(actor: RigActor, n: int, m: Variant) -> void:
	for i in n:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))
		if m == null:
			continue
		var d := m as Dictionary
		for sd: String in ["_r", "_l"]:
			# The lowest corner on the ground and none under it; a heel may rise (the back foot on its toes in a lunge).
			var lo := INF
			for c: Vector3 in _sole(actor, sd):
				lo = minf(lo, c.y)
			var h := absf(lo)
			# The front foot of a blow's step is in the air on its way out and back (RigAnimator.step_w): it may be up to
			# the step's lift off the ground, never under it.
			if sd == "_l" and actor.anim.step_w > 0.0 and actor.anim.step_w < 1.0 and lo > -TOL_M and lo < RigAnimator.STEP_LIFT_M + TOL_M:
				h = 0.0
			if h > float(d.worst):
				d.worst = h
				d.at = "%s foot%s %s %.2f y %.3f" % ["", sd, ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t, lo]


## The four corners of a sole, in the actor's own frame (metres; the ground is y = 0).
func _sole(actor: RigActor, sd: String) -> Array[Vector3]:
	var rig := actor.rig
	var foot := rig.bones[StringName("foot" + sd)] as Node3D
	var key := StringName("foot" + sd)
	if not _corners.has(key):
		# At rest the ankle stands over the sole: the corners, in the foot's own frame, a foot wide and long.
		var rest_ft: Transform3D = rig._rest_in_body(key)
		var s := VoxelRig.S
		var out: Array[Vector3] = []
		for c: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 2.5), Vector3(1, 0, 2.5)]:
			var body_pt := Vector3(rest_ft.origin.x + c.x * s, 0.0, rest_ft.origin.z + c.z * s)
			out.append(rest_ft.affine_inverse() * body_pt)
		_corners[key] = out
	var to_actor := actor.global_transform.affine_inverse() * foot.global_transform
	var pts: Array[Vector3] = []
	for c: Vector3 in (_corners[key] as Array):
		pts.append(to_actor * c)
	return pts


func _report(label: String, m: Dictionary) -> void:
	_n += 1
	_worst = maxf(_worst, float(m.worst))
	if float(m.worst) > TOL_M:
		_bad += 1
		print("  FAILED %s: a sole corner %.3f m off the ground at%s" % [label, m.worst, m.at])
	elif _verbose:
		print("  ok     %s: %.3f m" % [label, m.worst])
