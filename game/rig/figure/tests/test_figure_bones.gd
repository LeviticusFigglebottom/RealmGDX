extends SceneTree
## The library's way of setting the skin's bones (FigureBones) against the script's own (VoxelRig._sync_script): the same
## person twice, posed alike, walked, turned, seated, near and far, armed and with empty hands; every bone the renderer was
## given must be the same, hair, beard, cloak, skirt and face too. The sway's wind comes from the clock, so the clock is
## held for both. A planted fault: one bone turned by half a degree must be found.
##   godot --headless --path game --script res://rig/figure/tests/test_figure_bones.gd

const NEAR_ENOUGH := 0.0006        # metres and direction: the two sum in float and in double

var _checks := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		print("  x ", what)


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	check(ClassDB.class_exists(&"FigureBones"), "the library has FigureBones")
	var who := [{role = &"commoner", sex = &"f"}, {role = &"ruler", wealth = &"noble", culture = &"fjordfolk"}, {role = &"smith", age_band = &"elder"},
		{role = &"priest", culture = &"wellfolk"}, {role = &"commoner", age_band = &"child", sex = &"f"}, {role = &"guard"}]
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var worst := 0.0
	for w in who.size():
		var p: Dictionary = (who[w] as Dictionary).merged({person_seed = 77 + w * 13, sex = &"m", culture = &"hearthfolk"})
		var look := NpcAssembler.look_for(p, {culture = p.culture})
		var rd := NpcAssembler.build_rig_desc(look)
		rd["figure_model"] = FigureModel.make(rd, true)
		VoxelRig.use_bones = false
		var a := CrowdRig.from_desc(rd, null, null)
		VoxelRig.use_bones = true
		var b := CrowdRig.from_desc(rd, null, null)
		check(a._fb == null and b._fb != null, "%s: one each way" % p.role)
		for r: CrowdRig in [a, b]:
			root.add_child(r)
			r.set_process(false)
			if w == 5:
				r.hold(&"weapon_r", WeaponKit.make_archetype("sword", "iron"))
		var an := RigAnimator.new(style)
		an.on_floor = true
		if w == 5:
			an.ready = true                    # on guard: the stance sets the feet
			an.set_weapon_stance(&"blade_1h")
		for near: bool in [true, false, true]:
			var off := {}
			for f in 90:
				an.speed = 1.4 if f < 50 else 0.0
				an.local_vel = Vector3(0, 0, an.speed)
				an.sit = &"sit" if f > 70 else &""
				var pose := an.evaluate(1.0 / 60.0)
				pose = NpcAssembler.apply_posture(pose, look, f > 70, 7.0)
				if w == 5 and f % 9 == 4:
					pose[&"step"] = Vector3(0.3, 0.06, 0.12)      # and a blow's step, with little room
				if w == 1 and f % 11 == 5:
					pose[&"shoulder_r"] = Vector3(0.02, 0.01, 0.03)
					pose[&"root_rot"] = Vector3(0.2, 0.0, 0.1)
				for r: CrowdRig in [a, b]:
					r.step_room = 0.15 if w == 5 else 9.0
					r._use_full(near)
					r.rotation.y = f * 0.03
					r.position = Vector3(sin(f * 0.03), 0, cos(f * 0.03)) * f * 0.02
					r.set_pose(pose, w == 3 and not near)
					r._hands_step()
					if near:
						r._face_of = r.figure
						r.face.setup(r.figure.sculpt.spec.face, r.figure.face.rig, 1.0, 7)
						r.face.freeze(FacePlay.MOODS.keys()[f / 5 % 20], -1.0, Vector2(0.1, 0.05))
						r._face_new = true
				a.now_s = f / 60.0
				b.now_s = f / 60.0
				a.sync_skin(1.0 / 60.0)
				b.sync_skin(1.0 / 60.0)
				if w == 0 and f == 30 and near:
					var bone := FigureOps.bone_index(&"hair_back")
					check(_apart(a._put.get(bone, Transform3D.IDENTITY), (b._fb.call(&"last_set", bone) as Transform3D).rotated_local(Vector3.UP, deg_to_rad(0.5))) > NEAR_ENOUGH, "a bone half a degree off is found")
				for i: int in a._put:
					var d := _apart(a._put[i], b._fb.call(&"last_set", i))
					worst = maxf(worst, d)
					if d > NEAR_ENOUGH and not off.has(i):
						off[i] = [f, snappedf(d, 0.0001)]
				if a._cloth != null:
					var pa: Array = a._cloth.call(&"panels")
					var pb: Array = b._cloth.call(&"panels")
					for i in pa.size():
						if _apart(pa[i], pb[i]) > NEAR_ENOUGH and not off.has(-1 - i):
							off[-1 - i] = [f, "panel"]
			check(off.is_empty(), "%s %s: bones apart {bone: [frame, by]}: %s" % [p.role, "near" if near else "far", off])
			check(a._put.size() >= 15, "%s: bones were set" % p.role)
		a.free()
		b.free()
	print("FIGURE BONES: %d checks, %d failed, worst apart %.6f" % [_checks, _failed, worst])
	quit(_failed)


static func _apart(a: Transform3D, b: Transform3D) -> float:
	return maxf(a.origin.distance_to(b.origin), maxf(a.basis.x.distance_to(b.basis.x), maxf(a.basis.y.distance_to(b.basis.y), a.basis.z.distance_to(b.basis.z))))
