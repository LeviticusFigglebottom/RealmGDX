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
					var d := _apart(a._put[i], b._put.get(i, b._fb.call(&"last_set", i)))      # (some the script sets on both)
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
	await _glide(style)
	print("FIGURE BONES: %d checks, %d failed, worst apart %.6f" % [_checks, _failed, worst])
	quit(_failed)


## Somebody posed sixteen or twenty times a second and gliding from pose to pose is drawn moving in every frame, no more
## unevenly than one posed in each, and never far from him. Not gliding he stands and jumps: that must be found.
func _glide(style: RigStyle) -> void:
	var look := NpcAssembler.look_for({person_seed = 12, role = &"commoner", sex = &"m"}, {culture = &"hearthfolk"})
	var rd := NpcAssembler.build_rig_desc(look)
	rd["figure_model"] = FigureModel.make(rd, false)
	for speed: float in [1.3, 0.0]:
		var rigs: Array[CrowdRig] = []
		var ans: Array[RigAnimator] = []
		for k in 3:                                  # posed every frame; gliding; posed seldom and not gliding
			var r := CrowdRig.from_desc(rd, null, null)
			root.add_child(r)
			r.set_process(false)
			rigs.append(r)
			var an := RigAnimator.new(style)
			an.on_floor = true
			an.speed = speed
			an.local_vel = Vector3(0, 0, speed)
			ans.append(an)
		var every := ValleyResidents.pose_step_gliding(15.0, speed > 0.0)
		var acc := [0.0, 0.0, 0.0]
		var last := [[], [], []]
		var most := [0.0, 0.0, 0.0]
		var stood := [0, 0, 0]
		var off := 0.0
		var feet := 0.0
		for f in 300:
			var now := [[], [], []]
			for k in 3:
				acc[k] += 1.0 / 60.0
				if k == 0 or acc[k] >= every:
					var pose := ans[k].evaluate(acc[k])
					if speed == 0.0:
						IdleManners.apply(pose, look, f / 60.0)
					if k == 1:
						rigs[k].glide(every + 1.0 / 60.0)
					rigs[k].set_pose(pose)
					acc[k] = 0.0
				elif k == 1 and speed > 0.0:
					ans[k].legs_on(rigs[k], 1.0 / 60.0)
				rigs[k].sync_skin(1.0 / 60.0)
				for b: int in [2, 5, 8, 11, 14]:
					now[k].append(rigs[k].drawn_bone(b).origin)
			if f > 60:
				for k in 3:
					var step := 0.0
					for i in 5:
						step = maxf(step, (now[k][i] as Vector3).distance_to(last[k][i]))
						if k == 1:
							var by := (now[1][i] as Vector3).distance_to(now[0][i])
							off = maxf(off, by)
							feet = maxf(feet, by if i >= 3 else 0.0)
					most[k] = maxf(most[k], step)
					stood[k] += int(step < 1e-6)
			last = now
		var who := "walking" if speed > 0.0 else "standing"
		print("  glide, %s: longest step of head, hands and feet %.1f mm posed always, %.1f gliding, %.1f neither; frames stood still %s; at most %.0f mm from the one posed always, the feet %.1f" % [who, most[0] * 1000.0, most[1] * 1000.0, most[2] * 1000.0, stood, off * 1000.0, feet * 1000.0])
		check(rigs[1].glides, "%s: one who carries nothing glides" % who)
		check(most[1] <= most[0] * 1.5 + 0.002, "%s: gliding, no frame is a jump" % who)
		check(stood[1] <= stood[0] + 6, "%s: gliding, no frame is a stand" % who)
		check(off < (0.1 if speed > 0.0 else 0.05), "%s: gliding stays near the pose of the moment (a hand swings a twentieth of a second behind)" % who)
		check(feet < 0.02, "%s: the feet are where the gait has them now" % who)
		if speed > 0.0:
			check(most[2] > most[0] * 1.5 + 0.002 and stood[2] > stood[0] + 6, "posed seldom and not gliding is found out")
		for r in rigs:
			r.free()


static func _apart(a: Transform3D, b: Transform3D) -> float:
	return maxf(a.origin.distance_to(b.origin), maxf(a.basis.x.distance_to(b.basis.x), maxf(a.basis.y.distance_to(b.basis.y), a.basis.z.distance_to(b.basis.z))))
