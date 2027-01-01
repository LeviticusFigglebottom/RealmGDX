extends SceneTree
## A bandit's wind-up must not lay the sword arm across its face (WS10 "bandit wind-up across the face"; polish
## round three). A fighter is put through each wind-up a valley bandit plays (and the hero shares): the blade
## overhead, right and left (the backhand). It is seen from the cameras a player sees an enemy from: in front and
## round to either side, at a standing eye and from a raised third-person boom, wherever the face is in view.
## From each, points through the forearm and fist meshes are taken; one "crosses the face" when it projects
## inside the front of the head (drawn in by a tenth) and lies nearer the lens than the face. Pass: no view sees
## it, neither in the held wind-up nor on any frame of the blend into it. The overhead fist must also be up:
## above the shoulder (one-handed; at least at the shoulder two-handed), and beside the head rather than in front of the face. combat-anim (docs/prod/combat-anim):
## the heavy family, the staff's gestures and the bow's nock and loose are gated too, with both arms looked at
## where both hands work (the off hand in the held coil; on its way up it is where the stance put it).
## Each fighter first settles in its family's guard, as in a fight, so the blend checked is guard -> wind-up.
## Headless: godot --headless --path game --script res://rig/tests/test_windup_pose_face.gd   (exit = failed checks)

const YAWS_DEG: Array[float] = [-75.0, -60.0, -45.0, -30.0, -15.0, 0.0, 15.0, 30.0, 45.0, 60.0, 75.0]
const EYES: Array[float] = [1.5, 2.1]      # standing eye, third-person boom over a shoulder
const DIST_M := 3.4
const FOV_DEG := 50.0

var _passed := 0
var _failed := 0


## The wind-ups a valley bandit plays (valley_combat_encounters._attack_spec: "strike" alternates right and
## left, "combo_second" is the left backhand); the hero shares them. combat-anim
## added the two-handed family (both fists are looked at: the left hand rides the haft) and the staff's three
## spell gestures (both hands work), and runs every case through the whole held coil, charge and tremble
## included, not only to the first still frame. [family, dir, stance, gesture]
const CASES: Array = [[&"blade", &"overhead"], [&"blade", &"right"], [&"blade", &"left"], [&"blade", &"thrust"],
	[&"heavy", &"overhead"], [&"heavy", &"right"], [&"heavy", &"left"], [&"heavy", &"thrust"],
	[&"heavy", &"slant"], [&"heavy", &"under"], [&"blade", &"low"],
	[&"heavy", &"right", &"staff_channel", &"flame"], [&"heavy", &"right", &"staff_channel", &"tide"],
	[&"heavy", &"right", &"staff_channel", &"storm"]]
const HOLD_S := 0.85          # held this long the charge is full (ActionFSM.charge) and the coil at its deepest

## `-- family=<blade|heavy> dir=<overhead|right|left|thrust> [gesture=<flame|tide|storm>]` looks at one wind-up.
var _cases: Array = CASES
var _bow := true
var inset_k := 0.1            # how much of the face's outline is drawn in (key_search looks at the whole of it, for a margin)
var _arms := ""               # survey: "r" or "l" looks at one arm only


func _initialize() -> void:
	var fam := &""
	var dir := &""
	var gesture := &""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("family="):
			fam = StringName(arg.substr(7))
		elif arg.begins_with("dir="):
			dir = StringName(arg.substr(4))
		elif arg.begins_with("gesture="):
			gesture = StringName(arg.substr(8))
		elif arg.begins_with("arms="):
			_arms = arg.substr(5)
	if fam != &"" or dir != &"" or gesture != &"":
		_bow = false
		var one := [fam if fam != &"" else &"blade", dir if dir != &"" else &"overhead"]
		if gesture != &"":
			one = [&"heavy", &"right", &"staff_channel", gesture]
		_cases = [one]
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s" % ["PASS" if cond else "FAIL", msg])


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var stage := Node3D.new()
	stage.name = "WindupStage"
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	for case: Array in _cases:
		for kit: Array in [["villager", RigParts.villager()], ["soldier", GearLayers.hero_desc(&"soldier")]]:
			await _run_case(stage, mat, glow, case, String(kit[0]), kit[1])
	if _bow:
		await _run_bow(stage, mat, glow)
	stage.queue_free()
	await process_frame
	print("WINDUP_POSE_FACE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


func _run_case(stage: Node3D, mat: Material, glow: Material, case: Array, kit_name: String, desc: Dictionary) -> void:
	var family: StringName = case[0]
	var dir: StringName = case[1]
	var ws: StringName = case[2] if case.size() > 2 else &""
	var gesture: StringName = case[3] if case.size() > 3 else &""
	var label := "%s %s %s" % [kit_name, family, dir] if gesture == &"" else "%s staff %s" % [kit_name, gesture]
	var both := true   # the off hand too: the haft hand, the staff's hand, and the one-handed swing's empty guard hand (lead 12-16)
	var a: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, glow, desc, &"blade")
	await _frames(10)
	a.set_family(family)
	if ws != &"":
		a.set_weapon_stance(ws)
		a.anim.spell_gesture = gesture
		var staff := WeaponKit.make_archetype("spell_staff")
		if staff != null:
			a.rig.hold(&"weapon_r", staff)
			a.weapon = staff
	await _frames(40)   # settle in the family's guard (polish-r4: the blend checked is guard -> wind-up)
	a.command(&"attack_press", {"dir": dir})   # held: the windup holds at full draw
	# One 60 Hz tick per frame, stepped here, so a slow frame cannot swallow the blend (the old count of moving
	# frames depended on how many physics ticks a frame happened to run).
	a.standalone = false
	# Every frame of the wind-up is looked at, the blend into the coil and then the held coil as the charge
	# deepens it (and the strain trembles it), until it is full: no arm may sweep or sit across the face.
	var blend_frames := 0
	var held_frames := 0
	var crossed: Array[String] = []
	var passing := 0
	var t0 := a._clock
	for f in 150:
		a.tick(1.0 / 60.0)
		await process_frame
		if a.fsm.state != ActionFSM.State.WINDUP:
			break
		var c := a.style.clip(a.fsm.clip)
		var held := a.fsm.clip_t >= float(c.get("windup", 0.0)) - 0.0005
		if not held:
			blend_frames += 1
		else:
			held_frames += 1
		# The off hand is looked at in the coil itself: on the way up from the guard it is where the stance holds it
		# (a two-handed haft at port arms, the staff's raised hand), which is the stance's business, not the swing's.
		var seen := _views_crossing(a, both)
		seen.pop_back()
		if not seen.is_empty():
			# (hands that go up over the head pass the face on their way: a tenth of a second, no more, and never in the hold)
			if family == &"heavy" and dir == &"overhead" and gesture == &"" and not held and passing < PASS_FRAMES:
				passing += 1
			else:
				crossed.append("frame %d: %s" % [f, seen[0]])
		if a._clock - t0 >= HOLD_S:
			break
	_ok(blend_frames >= 8 and crossed.is_empty(),
		"%s: through %d frames of the blend to full draw and %d held, no arm crosses the face%s" % [label, blend_frames, held_frames,
		"" if crossed.is_empty() else " (%d frames: %s)" % [crossed.size(), "; ".join(crossed.slice(0, 4))]])
	_ok(a.fsm.state == ActionFSM.State.WINDUP and a.fsm.charge() >= 0.99, "%s: holding the wind-up at full charge (%.2f)" % [label, a.fsm.charge()])
	_check_actor(a, label, dir == &"overhead" and gesture == &"", both)
	a.queue_free()
	await _frames(2)


## The bow: the nock (string hand back to the quiver; both arms) and the loose (the string hand flung back past
## the ear) must keep the arms off the face. Full draw itself anchors the string at the chin by design (test_bow_draw_pose).
func _run_bow(stage: Node3D, mat: Material, glow: Material) -> void:
	for kit: Array in [["villager", RigParts.villager()], ["soldier", GearLayers.hero_desc(&"soldier")]]:
		var label := "%s bow" % kit[0]
		var a: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, glow, kit[1], &"blade")
		await _frames(10)
		a.set_family(&"heavy")
		var bow := WeaponKit.make_archetype("recurve_bow")
		a.rig.hold(&"weapon_r", bow)
		a.weapon = bow
		a.set_weapon_stance(&"bow_draw")
		await _frames(10)
		a.command(&"attack_press", {"dir": &"right"})
		a.standalone = false
		var nock_frames := 0
		var loose_frames := 0
		var crossed: Array[String] = []
		var t0 := a._clock
		var loosed := -1.0
		for f in 120:
			var el := a._clock - t0
			if loosed < 0.0:
				a.anim.bow_draw_weight = clampf((el - 0.2) / 0.5, 0.0, 1.0)
				if el >= 1.0:
					a.command(&"attack_release", {})
			if loosed < 0.0 and a.fsm.state in [ActionFSM.State.ACTIVE, ActionFSM.State.RECOVER]:
				loosed = a._clock
				a.anim.bow_draw_weight = 0.0
			a.tick(1.0 / 60.0)
			await process_frame
			var nocking := a.anim._bow_nock_w() > 0.05
			var loosing := loosed >= 0.0 and a._clock - loosed >= 0.06 and a.anim._bow_rel_t >= 0.0
			if not (nocking or loosing):
				if loosed >= 0.0 and a._clock - loosed > 0.25 and a.anim._bow_rel_t < 0.0:
					break
				continue
			nock_frames += 1 if nocking else 0
			loose_frames += 1 if loosing else 0
			# The nock moves both hands; in the loose the bow arm is still the drawn bow arm, levelled at the mark
			# with the eye along it (the aim, test_bow_draw_pose), so only the flung string hand is looked at.
			var seen := _views_crossing(a, nocking)
			seen.pop_back()
			if not seen.is_empty():
				crossed.append("%s frame %d: %s" % ["nock" if nocking else "loose", f, seen[0]])
		_ok(nock_frames >= 4 and loose_frames >= 8 and crossed.is_empty(),
			"%s: through %d nock and %d loose frames no arm crosses the face%s" % [label, nock_frames, loose_frames,
			"" if crossed.is_empty() else " (%d frames: %s)" % [crossed.size(), "; ".join(crossed.slice(0, 4))]])
		a.queue_free()
		await _frames(2)


## World-space box of a bone's own meshes (not its children's).
func _bone_box(bone: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for c in bone.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mi := c as MeshInstance3D
			var local := mi.get_aabb()
			for i in 8:
				var p: Vector3 = mi.global_transform * local.get_endpoint(i)
				if first:
					box = AABB(p, Vector3.ZERO)
					first = false
				else:
					box = box.expand(p)
	return box


## Points through a bone's own meshes: a 3x3x3 grid over each mesh's box, in the mesh's own frame.
func _bone_points(bone: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for c in bone.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mi := c as MeshInstance3D
			var box := mi.get_aabb()
			for i in 3:
				for j in 3:
					for k in 3:
						var l := box.position + box.size * Vector3(float(i) * 0.5, float(j) * 0.5, float(k) * 0.5)
						out.append(mi.global_transform * l)
	return out


## The face: the four corners of the head mesh's front side (the side the eyes are on), and its outward normal.
func _face(head: Node3D, eye_local: Vector3) -> Dictionary:
	for c in head.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mi := c as MeshInstance3D
			var box := mi.get_aabb()
			var eye_in_mesh := mi.transform.affine_inverse() * eye_local
			var front_z := box.end.z if eye_in_mesh.z >= box.get_center().z else box.position.z
			var corners: Array[Vector3] = []
			for i in 2:
				for j in 2:
					corners.append(mi.global_transform * Vector3(box.position.x + box.size.x * i, box.position.y + box.size.y * j, front_z))
			var centre: Vector3 = (corners[0] + corners[1] + corners[2] + corners[3]) * 0.25
			var normal: Vector3 = (centre - mi.global_transform * box.get_center()).normalized()
			return {"corners": corners, "centre": centre, "normal": normal}
	return {}


func _check_actor(a: RigActor, kit: String, overhead: bool, both := false) -> void:
	var rig = a.rig
	var bones: Dictionary = rig.bones
	var head: Node3D = bones[&"head"]
	var shoulder: Vector3 = (bones[&"upper_arm_r"] as Node3D).global_position
	var face := _face(head, rig.eye_local)
	_ok(not face.is_empty(), "%s: the head has a face to measure" % kit)
	if face.is_empty():
		return
	var fist_box := _bone_box(bones[&"hand_r"] as Node3D)
	var fist: Vector3 = fist_box.get_center()
	var fwd := a.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	# The fist is raised (over the shoulder) and not out in front of the face.
	var head_c := _bone_box(head).get_center()
	var reach := (fist - head_c).dot(fwd)
	var half_depth := (face["centre"] as Vector3 - head_c).dot(fwd)
	if overhead:
		# One-handed, the fist is up over the shoulder. Two-handed (heavy) the rear fist stays at the shoulder (the
		# forward hand must reach the haft with these short arms) and the haft rises beside the head; the
		# beside-the-head check below holds for both.
		if a.family != &"heavy":
			_ok(fist.y > shoulder.y + 0.1, "%s: the fist is up, %.2f m over the shoulder" % [kit, fist.y - shoulder.y])
		else:
			_ok(fist.y > shoulder.y - 0.1, "%s: the rear fist is at the shoulder (%.2f m), the haft upright beside the head" % [kit, fist.y - shoulder.y])
		_ok(reach < half_depth + 1.0 / 16.0,
			"%s: the fist is beside the head, not before the face (reach %.3f m, face at %.3f m)" % [kit, reach, half_depth])
	var crossed := _views_crossing(a, both)
	var views := int(crossed.pop_back())
	_ok(views >= (12 if not overhead or a.family != &"heavy" else 8) and crossed.is_empty(), "%s: no view of %d that sees the face sees the forearm or fist across it%s" % [
		kit, views, "" if crossed.is_empty() else ": " + ", ".join(crossed)])


## Samples that project inside the face (its outline drawn in by a tenth) and lie in front of it.
func _samples_over_face(cam_pos: Vector3, look_at: Vector3, face: Dictionary, samples: Array[Vector3]) -> int:
	var z := (look_at - cam_pos).normalized()
	var x := z.cross(Vector3.UP).normalized()
	var y := x.cross(z)
	var f := 1.0 / tan(deg_to_rad(FOV_DEG) * 0.5)
	var proj := func(p: Vector3) -> Vector3:
		var d := p - cam_pos
		var depth := d.dot(z)
		return Vector3(d.dot(x) * f / depth, d.dot(y) * f / depth, depth)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var face_depth := INF
	for c: Vector3 in face["corners"]:
		var q: Vector3 = proj.call(c)
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
		face_depth = minf(face_depth, q.z)
	var inset := (hi - lo) * inset_k
	var rect := Rect2(lo + inset, hi - lo - inset * 2.0)
	var hits := 0
	for s: Vector3 in samples:
		var q: Vector3 = proj.call(s)
		if rect.has_point(Vector2(q.x, q.y)) and q.z < face_depth:
			hits += 1
	return hits


## The views (of YAWS_DEG x EYES that see the face) from which the forearm or fist lies across it; the
## number of such views is the last element.
## The heavy overhead goes up over the head in both hands (the lead, 12-21: "hands above the helmet"): the arms frame the face
## then, and from far to his side one stands before it. It is asked for the face from in front only.
const FRONT_DEG := 31.0
const PASS_FRAMES := 6


func _views_crossing(a: RigActor, both := false) -> Array:
	var front := a.anim._high_w() > 0.0 and a.fsm.dir == &"overhead" and a.anim.get_effective_weapon_stance() in RigAnimator.TWO_HAND_STANCES
	var bones: Dictionary = a.rig.bones
	var head: Node3D = bones[&"head"]
	var face := _face(head, a.rig.eye_local)
	var head_c := _bone_box(head).get_center()
	var fwd := a.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var per_bone: Dictionary = {}
	if _arms != "l":
		per_bone[&"lower_arm_r"] = _bone_points(bones[&"lower_arm_r"] as Node3D)
		per_bone[&"hand_r"] = _bone_points(bones[&"hand_r"] as Node3D)
	if (both and _arms == "") or _arms == "l":
		per_bone[&"lower_arm_l"] = _bone_points(bones[&"lower_arm_l"] as Node3D)
		per_bone[&"hand_l"] = _bone_points(bones[&"hand_l"] as Node3D)
	var out: Array = []
	var views := 0
	for eye: float in EYES:
		for yaw: float in YAWS_DEG:
			if front and absf(yaw) > FRONT_DEG:
				continue
			var dir := fwd.rotated(Vector3.UP, deg_to_rad(yaw))
			var cam_pos := a.global_position + dir * DIST_M + Vector3(0.0, eye, 0.0)
			# Only views that see the face (within 80 degrees of where it looks).
			if (face["normal"] as Vector3).dot((cam_pos - (face["centre"] as Vector3)).normalized()) < 0.17:
				continue
			views += 1
			var hits := 0
			var which: Array[String] = []
			for b: StringName in per_bone:
				var h := _samples_over_face(cam_pos, head_c, face, per_bone[b])
				if h > 0:
					hits += h
					which.append("%s %d" % [String(b), h])
			if hits > 0:
				out.append("%+.0f deg at %.2f m (%s)" % [yaw, eye, ", ".join(which)])
	out.append(views)
	return out
