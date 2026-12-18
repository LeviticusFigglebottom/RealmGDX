extends SceneTree
## First person: the swing ribbon lies on the blade, the war hammer leads with the right face, the spear leads with a thrust.
##   ribbon  through every live frame of every cut the ribbon's newest edge is where the blade's point is DRAWN, within
##           RIBBON_CM of the weapon's own measure. The view model has a field of view of its own (ViewModel.VM_FOV), so
##           this is judged on the screen, in each one's own projection, with world cameras of 62, 75 and 100 degrees
##           and an eye that turns during the cut.
##   face    the war hammer's light cuts land hammer first, its heavy ones beak first
##   chain   a simple attack with the spear is a thrust; with the Dane axe it is a cut
## Planted faults (each must be seen): a ribbon without its lens, a ribbon laid out one frame late, a hammer turned over.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_fp_ribbon.gd

const DT := 1.0 / 60.0
const RIBBON_CM := 2.0
const FACE_DEG := 30.0

var _n := 0
var _fail := 0
var _planting := false
var _seen := 0
var _worst := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if _planting:
		_seen += 0 if ok else 1
		return
	_n += 1
	if not ok:
		_fail += 1
		print("  FAILED ", what)


func _arm(actor: RigActor, arch: String) -> void:
	var mv := WeaponLoadoutController.get_moveset_profile(arch, "", false, "steel")
	var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
	actor.family = fam
	actor.fsm.family = fam
	actor.anim.family = fam
	actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
	var item := WeaponKit.make_archetype(arch)
	actor.rig.hold(&"weapon_r", item)
	actor.weapon = item
	actor.anim.ready = true
	actor.vitals.stamina = actor.vitals.max_stamina


## Where a point is on the screen (x and y in half-heights, y up) for a camera of `fov` at `cam`.
static func _on_screen(cam: Camera3D, p: Vector3, fov: float) -> Vector2:
	var l := cam.global_transform.affine_inverse() * p
	return Vector2(l.x, l.y) / (-l.z * tan(deg_to_rad(fov) * 0.5))


func _run() -> void:
	FigureModel.enabled = true
	var stage := Node3D.new()
	root.add_child(stage)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.make_current()
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3(0, 0, 40), 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	var trail := WeaponTrailVfx.new()
	stage.add_child(trail)
	trail.set_process(false)             # stepped here, after the hands, as its process priority has it in play
	for arch: String in ["arming_sword", "great_dane_axe", "lucerne_warhammer", "ash_spear", "rondel_dagger"]:
		_arm(actor, arch)
		var vm := ViewModel.new(actor, actor.rig.desc, null, null)
		stage.add_child(vm)
		vm.attach_to_camera(cam, true)
		var item := WeaponKit.make_archetype(arch)
		vm.set_weapon(item, item.get_meta(&"family", &"blade"))
		await process_frame
		for fov: float in [62.0, 75.0, 100.0]:
			cam.fov = fov
			for heavy: bool in [false, true]:
				for dir: StringName in [&"right", &"left", &"overhead"]:
					var label := "%s %s %s at %d deg" % [arch, "heavy" if heavy else "light", dir, int(fov)]
					var got := await _cut(actor, vm, cam, trail, item, dir, heavy, &"")
					_check(got.frames >= 3, "ribbon %s: %d live frames with a ribbon" % [label, got.frames])
					_check(got.gap <= RIBBON_CM, "ribbon %s: %.1f cm from the blade's point (limit %.0f)" % [label, got.gap, RIBBON_CM])
					_worst = maxf(_worst, got.gap)
					if arch == "lucerne_warhammer" and fov == 62.0:
						_check(got.face <= FACE_DEG, "face %s: the %s is %.0f deg off the motion (limit %.0f)" % [label, "beak" if heavy else "hammer", got.face, FACE_DEG])
		if arch == "arming_sword":
			cam.fov = 75.0
			for fault: StringName in [&"no_lens", &"late"]:
				_planting = true
				_seen = 0
				var bad := await _cut(actor, vm, cam, trail, item, &"right", false, fault)
				_check(bad.gap <= RIBBON_CM, "planted")
				_planting = false
				_check(_seen > 0, "planted fault not seen: ribbon %s (%.1f cm)" % [fault, bad.gap])
		if arch == "lucerne_warhammer":
			cam.fov = 62.0
			_planting = true
			_seen = 0
			var over := await _cut(actor, vm, cam, trail, item, &"right", false, &"")
			_check(180.0 - over.face <= FACE_DEG, "planted")       # judged as if the beak had to lead a light cut
			_planting = false
			_check(_seen > 0, "planted fault not seen: the hammer turned over")
		vm.queue_free()
		await process_frame
	# third person: the same faces on the body's own hammer (the poses are combat-anim's, the rule is the weapon's)
	_arm(actor, "lucerne_warhammer")
	for heavy: bool in [false, true]:
		for dir: StringName in [&"right", &"left", &"overhead"]:
			var deg := _face_3p(actor, dir, heavy)
			_check(deg <= FACE_DEG, "face 3p lucerne_warhammer %s %s: the %s is %.0f deg off the motion (limit %.0f)" % ["heavy" if heavy else "light", dir, "beak" if heavy else "hammer", deg, FACE_DEG])
	# the chain of simple blows
	for e: Array in [["ash_spear", &"thrust"], ["great_dane_axe", &"right"]]:
		_arm(actor, e[0])
		for i in 120:
			actor.fsm.tick(DT)
		actor._last_attack_clock = -100.0
		actor.command(&"attack_press", {"dir": &"auto"})
		_check(actor.fsm.is_attack() and actor.fsm.dir == e[1], "chain %s: the first simple blow is %s (wanted %s)" % [e[0], actor.fsm.dir, e[1]])
		actor.command(&"attack_release", {})
		for i in 240:
			actor.fsm.tick(DT)
	trail.queue_free()
	stage.queue_free()
	await process_frame
	print("FP RIBBON: %d checks, %d failed, worst %.2f cm" % [_n, _fail, _worst])
	quit(1 if _fail > 0 else 0)


## Third person: degrees between the leading face (hammer on a light blow, beak on a heavy one) and the motion of the
## body's own weapon at its fastest live tick.
func _face_3p(actor: RigActor, dir: StringName, heavy: bool) -> float:
	for i in 90:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))
	actor.vitals.stamina = actor.vitals.max_stamina
	actor.fsm.begin_attack(dir, false, heavy)
	var item: Node3D = actor.weapon
	var tip := item.get_node("Tip") as Node3D
	var was := tip.global_position
	var fastest := 0.0
	var face := 180.0
	for i in 300:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))
		var now := tip.global_position
		var v := (now - was) / DT
		was = now
		if actor.fsm.state == ActionFSM.State.ACTIVE and v.length() > fastest:
			fastest = v.length()
			var b := item.global_transform.basis.orthonormalized()
			face = rad_to_deg((b.z * (-1.0 if heavy else 1.0)).angle_to(v - b.y * v.dot(b.y)))
		if actor.fsm.state == ActionFSM.State.IDLE:
			break
	return face


## Plays one cut. {gap: the worst distance (cm, the weapon's own measure) between the ribbon's newest edge and the drawn
## point, frames, face: degrees between the hammer (the item's +Z, light) or the beak (-Z, heavy) and the cutting motion at the fastest frame}.
func _cut(actor: RigActor, vm: ViewModel, cam: Camera3D, trail: WeaponTrailVfx, item: Node3D, dir: StringName, heavy: bool, fault: StringName) -> Dictionary:
	cam.rotation = Vector3.ZERO
	for i in 90:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))
		vm.update_pose(DT)
	actor.vitals.stamina = actor.vitals.max_stamina
	actor.fsm.begin_attack(dir, false, heavy)
	trail.reset()
	trail.attach_to_weapon(item)
	trail.near_fade = WeaponTrailVfx.NEAR_FADE_HAND
	trail.lens = null if fault == &"no_lens" else cam
	var tip := item.get_node("Tip") as Node3D
	var was := tip.global_position
	var out := {gap = 0.0, frames = 0, face = 180.0}
	var fastest := 0.0
	var begun := false
	for i in 300:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))
		cam.rotation.y += 0.02                      # the eye turns through the cut, as a player's does
		if fault == &"late":
			trail.step_trail(DT)                    # before the hands have moved: a frame behind
		vm.update_pose(DT)
		var live := actor.fsm.state == ActionFSM.State.ACTIVE
		if live and not begun:
			begun = true
			trail.begin_swing()
		if fault != &"late":
			trail.step_trail(DT)
		var now := tip.global_position
		var v := (now - was) / DT
		was = now
		if live and trail.get_vertex_count() >= 4:
			var verts: PackedVector3Array = trail.get_ribbon_mesh().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var edge: Vector3 = trail.global_transform * verts[verts.size() - 1]
			var seen := _on_screen(cam, now, ViewModel.VM_FOV)       # the hands' own projection
			var drawn := _on_screen(cam, edge, cam.fov)              # the world's
			var depth := -(cam.global_transform.affine_inverse() * now).z
			var gap := seen.distance_to(drawn) * depth * tan(deg_to_rad(ViewModel.VM_FOV) * 0.5) / ViewModel.VM_SCALE * 100.0
			out.gap = maxf(out.gap, gap)
			out.frames += 1
		if live and v.length() > fastest:
			fastest = v.length()
			var b := item.global_transform.basis.orthonormalized()
			var across := v - b.y * v.dot(b.y)
			out.face = rad_to_deg((b.z * (-1.0 if heavy else 1.0)).angle_to(across))    # +Z: the form's striking edge, the hammer
		if begun and not live and trail.emitting:
			trail.end_swing()
		if actor.fsm.state == ActionFSM.State.IDLE:
			break
	return out
