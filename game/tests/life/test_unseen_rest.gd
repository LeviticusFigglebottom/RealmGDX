extends SceneTree
## Whoever is behind every camera, and his shadow with him, is not posed in every frame (VoxelRig.nobody_sees); whoever comes into the
## picture stands in his first frame there as if he had been watched all along.
##   UR1  FigureModel.unseen against the picture itself, for many eyes, suns, slopes and places: never "unseen" while any of the body or
##        of its shadow is in the picture; and it does say so of most who are behind. Planted: the shadow forgotten
##   UR2  a stand-in behind the eye is posed seldom, before it in every frame
##   UR3  the eye turns round: in that frame he stands as his twin who was posed all the time. Planted: he sleeps on
##   UR4  a town's body that fights nobody may rest, and not once it fights (EncounterActor)
##
## Run: godot --headless --path game --script res://tests/life/test_unseen_rest.gd

const DT := 1.0 / 60.0

var _fails := 0
var _cam: Camera3D
var _sun: DirectionalLight3D


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## {said, wrong, behind}: `n` throws of an eye, a sun, a slope and a place.
func _throws(n: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var r := {"said": 0, "wrong": 0, "behind": 0, "first": ""}
	for i in n:
		_cam.position = Vector3(0, rng.randf_range(1.4, 3.5), 0)
		_cam.rotation = Vector3(rng.randf_range(-0.9, 0.5), rng.randf_range(-PI, PI), 0)
		_cam.fov = rng.randf_range(50.0, 85.0)
		_sun.rotation = Vector3(-rng.randf_range(0.05, 1.5), rng.randf_range(-PI, PI), 0)
		var slope := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, FigureModel.SHADOW_SLOPE)
		var flat := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 60.0)
		var at := Vector3(flat.x, flat.dot(slope), flat.y)
		_cam.force_update_transform()
		_sun.force_update_transform()
		FigureModel._eyes_frame = -1
		FigureModel._shades_frame = -1
		var seen := false
		var d := -_sun.global_basis.z
		for k in 11:
			var p := at + Vector3.UP * FigureModel.SHADOW_OF_M * k / 10.0
			var fall := d.y - Vector2(d.x, d.z).dot(slope)          # where the ray from there comes to the ground
			var t := (Vector2(p.x, p.z).dot(slope) - p.y) / fall if fall < -0.0001 else 1000.0
			seen = seen or _cam.is_position_in_frustum(p) or (t < 160.0 and _cam.is_position_in_frustum(p + d * t))
		var says := FigureModel.unseen(self, at, true)
		r.behind += int(not seen)
		r.said += int(says)
		if says and seen:
			r.wrong += 1
			r.first = "at %s, eye %s, sun %s" % [at, _cam.rotation, _sun.rotation]
	return r


func _stand(host: Node, kind: StringName) -> Array:
	var si := StandIns.make(host, "S" + String(kind) + str(host.get_child_count()))
	si.set_process(false)
	si.person("one", {role = &"commoner", person_seed = 5, lineage_seed = 3, culture = &"hearthfolk", sex = &"m"}, Vector3(0, 0, -20), 0.3, kind)
	var w: Dictionary = si._people["one"]
	var look := NpcAssembler.look_for(w["person"])
	var rd := NpcAssembler.build_rig_desc(look)
	rd["figure_model"] = FigureModel.make(rd, false)
	var rig := CrowdRig.from_desc(rd, null, null)
	si.add_child(rig)
	rig.global_position = w["pos"]
	rig.rotation.y = float(w["yaw"])
	rig.set_process(false)
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle).fit(rig)
	an.on_floor = true
	w["rig"] = rig
	w["look"] = look
	w["anim"] = an
	return [si, w, rig]


func _bones(rig: CrowdRig) -> Array[Vector3]:
	var out: Array[Vector3] = []
	rig.sync_skin(DT)
	for b: StringName in [&"torso", &"head", &"lower_arm_r", &"lower_arm_l", &"hand_r", &"hand_l", &"lower_leg_r", &"foot_l"]:
		if FigureOps.bone_index(b) >= 0:
			out.append(rig.drawn_bone(FigureOps.bone_index(b)).origin)
	return out


static func _off(a: Array[Vector3], b: Array[Vector3]) -> float:
	var m := 0.0
	for i in a.size():
		m = maxf(m, a[i].distance_to(b[i]))
	return m


func _run() -> void:
	VoxelRig.by_hand = true                  # (no renderer keeps the skin in a headless run)
	_cam = Camera3D.new()
	root.add_child(_cam)
	_cam.current = true
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.add_to_group(FigureModel.SUNS)
	root.add_child(_sun)
	await process_frame
	var t := _throws(40000)
	FigureModel.planted_no_shadow = true
	var tp := _throws(40000)
	FigureModel.planted_no_shadow = false
	_ok("UR1", t.wrong == 0 and t.said > 4000, "nobody whose body or shadow is in the picture is called unseen", "%d called so of %d out of it, %d wrongly %s" % [t.said, t.behind, t.wrong, t.first])
	_ok("UR1p", tp.wrong > 0, "PLANTED: with the shadow forgotten it is seen", "%d wrongly" % tp.wrong)

	_cam.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.7, 0))
	_sun.rotation = Vector3(-1.0, 0.4, 0)
	var host := Node3D.new()
	root.add_child(host)
	await process_frame
	var worst := 0.0
	var worst_plant := 0.0
	var awake := 0
	var asleep := 0
	var frames := 0
	for kind: StringName in [&"idle_look", &"talk", &"hoe", &"crouch_fire"]:
		for plant: bool in [false, true]:
			var a := _stand(host, kind)
			var b := _stand(host, kind)
			(b[2] as CrowdRig).may_rest = false                    # the twin who is posed all the time
			b[1]["t"] = a[1]["t"]
			var was: Array[Vector3] = []
			for turn in 6:
				VoxelRig.planted_asleep = false
				for back: bool in [false, true]:
					_cam.rotation.y = PI if back else 0.0
					_cam.force_update_transform()
					for i in 70 + turn * 7:
						await process_frame
						for s: Array in [a, b]:
							(s[0] as StandIns)._draw_person("one", s[1], DT, Vector3(0, 0, 0))
						var now := _bones(a[2])
						if not plant and i > 0:
							frames += int(back)
							if back:
								asleep += int(_off(now, was) > 0.0)
							elif _off(now, was) == 0.0 and kind != &"crouch_fire":
								awake += 1
						was = now
				VoxelRig.planted_asleep = plant
				_cam.rotation.y = 0.0
				_cam.force_update_transform()
				await process_frame
				for s: Array in [a, b]:
					(s[0] as StandIns)._draw_person("one", s[1], DT, Vector3(0, 0, 0))
				var off := _off(_bones(a[2]), _bones(b[2]))
				if plant:
					worst_plant = maxf(worst_plant, off)
				else:
					worst = maxf(worst, off)
			VoxelRig.planted_asleep = false
			(a[0] as Node).free()
			(b[0] as Node).free()
	_ok("UR2", awake == 0 and asleep > 0 and asleep <= frames / 20, "before the eye posed in every frame, behind it seldom", "%d still frames before it; behind it %d poses in %d frames" % [awake, asleep, frames])
	_ok("UR3", worst < 0.002, "the frame the eye turns he stands as one who was posed all the time", "%.4f m" % worst)
	_ok("UR3p", worst_plant > 0.004, "PLANTED: sleeping on is seen", "%.4f m" % worst_plant)

	var e := EncounterActor.new()
	host.add_child(e)
	e.set_process(false)
	e.set_physics_process(false)
	e.global_position = Vector3(0, 0, 30)
	e.setup_fighter(NpcAssembler.build_rig_desc(NpcAssembler.look_for({&"role": &"guard", &"person_seed": 9, &"lineage_seed": 2, &"culture": &"hearthfolk", &"wealth": &"common", &"age_band": &"adult", &"sex": &"m"})),
		ResourceLoader.load("res://rig/styles/default.tres") as RigStyle, "guard", "regular", "", 9, "")
	var ok := e.rig != null
	if ok:
		await process_frame
		e.stand_tick(1.0)
		var stands := e.rig.may_rest and e.rig.nobody_sees()
		e.encounter_tick(DT)
		_ok("UR4", stands and not e.rig.may_rest, "one who only stands may rest, one who acts may not", "rests %s, then %s" % [stands, e.rig.may_rest])
	else:
		_ok("UR4", false, "the body has a rig")
	host.free()
	print("UNSEEN REST: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)
