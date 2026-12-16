extends SceneTree
## A bandit's wind-up must not lay the sword arm across its face (WS10 "bandit wind-up across the face"; polish
## round three). A fighter is put through each wind-up a valley bandit plays (and the hero shares): the blade
## overhead, right and left (the backhand). It is seen from the cameras a player sees an enemy from: in front and
## round to either side, at a standing eye and from a raised third-person boom, wherever the face is in view.
## From each, points through the forearm and fist meshes are taken; one "crosses the face" when it projects
## inside the front of the head (drawn in by a tenth) and lies nearer the lens than the face. Pass: no view sees
## it, neither in the held wind-up nor on any frame of the blend into it. The overhead fist must also be up:
## above the shoulder (one-handed; at the shoulder two-handed), and beside the head rather than in front of the face.
## Each fighter first settles in its family's guard, as in a fight, so the blend checked is guard -> wind-up.
## Headless: godot --headless --path game --script res://rig/tests/test_windup_pose_face.gd   (exit = failed checks)

const YAWS_DEG: Array[float] = [-75.0, -60.0, -45.0, -30.0, -15.0, 0.0, 15.0, 30.0, 45.0, 60.0, 75.0]
const EYES: Array[float] = [1.25, 2.1]      # standing eye, third-person boom over a shoulder
const DIST_M := 3.4
const FOV_DEG := 50.0

var _passed := 0
var _failed := 0


## The wind-ups a valley bandit plays (valley_combat_encounters._attack_spec: "strike" alternates right and
## left, "combo_second" is the left backhand, "overhead_chop" the overhead); the hero shares them.
## The heavy family's overhead and backhand wind-ups too (polish-r4): two-handed, so both forearms and fists are
## looked at there (ARM_BONES_2H).
const CASES: Array = [[&"blade", &"overhead"], [&"blade", &"right"], [&"blade", &"left"],
	[&"heavy", &"overhead"], [&"heavy", &"left"]]
## The weapon arm's forearm and fist; on a two-handed haft (the heavy family) the left (forward) hand rides up with
## the right, so both forearms and fists are looked at there.
const ARM_BONES_1H: Array[StringName] = [&"lower_arm_r", &"hand_r"]
const ARM_BONES_2H: Array[StringName] = [&"lower_arm_r", &"hand_r", &"lower_arm_l", &"hand_l"]

## `-- family=<blade|heavy> dir=<overhead|right|left|thrust>` looks at one other wind-up (a survey, not the gate).
var _cases: Array = CASES


func _initialize() -> void:
	var fam := &""
	var dir := &""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("family="):
			fam = StringName(arg.substr(7))
		elif arg.begins_with("dir="):
			dir = StringName(arg.substr(4))
	if fam != &"" or dir != &"":
		_cases = [[fam if fam != &"" else &"blade", dir if dir != &"" else &"overhead"]]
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
			await _run_case(stage, mat, glow, case[0], case[1], String(kit[0]), kit[1])
	stage.queue_free()
	await process_frame
	print("WINDUP_POSE_FACE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


func _run_case(stage: Node3D, mat: Material, glow: Material, family: StringName, dir: StringName, kit_name: String, desc: Dictionary) -> void:
	var kit := [kit_name + " " + String(family) + " " + String(dir), desc]
	var a: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, glow, kit[1], &"blade")
	await _frames(10)
	a.set_family(family)
	await _frames(40)   # settle in the family's guard (a heavy fighter stands in the heavy guard before it swings)
	a.command(&"attack_press", {"dir": dir})   # held: the windup holds at full draw
	# Through the blend from guard to full draw (the wind-up eases in over ~0.6 s of physics ticks), every
	# frame is looked at, not only the held pose: the arm must not sweep across the face on its way up.
	var last := -INF
	var still := 0
	var blend_frames := 0
	var blend_crossed: Array[String] = []
	for f in 120:
		await process_frame
		var wy := (a.rig.bones[&"hand_r"] as Node3D).global_position.y
		still = still + 1 if absf(wy - last) < 0.001 else 0
		last = wy
		if still >= 6:
			break
		if still == 0:
			blend_frames += 1
			var seen := _views_crossing(a)
			seen.pop_back()
			if not seen.is_empty():
				blend_crossed.append("frame %d: %s" % [f, seen[0]])
	_ok(blend_frames >= 8 and blend_crossed.is_empty(),
		"%s: through %d frames of the blend to full draw the arm never crosses the face%s" % [String(kit[0]), blend_frames,
		"" if blend_crossed.is_empty() else " (%d frames: %s)" % [blend_crossed.size(), "; ".join(blend_crossed.slice(0, 4))]])
	_ok(a.fsm.state == ActionFSM.State.WINDUP, "%s: holding the wind-up at full draw" % String(kit[0]))
	_check_actor(a, String(kit[0]), dir == &"overhead")
	a.queue_free()
	await _frames(2)


func _arm_bones(a: RigActor) -> Array[StringName]:
	return ARM_BONES_2H if a.family == &"heavy" else ARM_BONES_1H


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


func _check_actor(a: RigActor, kit: String, overhead: bool) -> void:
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
	var crossed := _views_crossing(a)
	var views := int(crossed.pop_back())
	_ok(views >= 12 and crossed.is_empty(), "%s: no view of %d that sees the face sees the forearm or fist across it%s" % [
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
	var inset := (hi - lo) * 0.1
	var rect := Rect2(lo + inset, hi - lo - inset * 2.0)
	var hits := 0
	for s: Vector3 in samples:
		var q: Vector3 = proj.call(s)
		if rect.has_point(Vector2(q.x, q.y)) and q.z < face_depth:
			hits += 1
	return hits


## The views (of YAWS_DEG x EYES that see the face) from which the forearm or fist lies across it; the
## number of such views is the last element.
func _views_crossing(a: RigActor) -> Array:
	var bones: Dictionary = a.rig.bones
	var head: Node3D = bones[&"head"]
	var face := _face(head, a.rig.eye_local)
	var head_c := _bone_box(head).get_center()
	var fwd := a.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var per_bone: Dictionary = {}
	for b: StringName in _arm_bones(a):
		if bones.has(b):
			per_bone[b] = _bone_points(bones[b] as Node3D)
	var out: Array = []
	var views := 0
	for eye: float in EYES:
		for yaw: float in YAWS_DEG:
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
