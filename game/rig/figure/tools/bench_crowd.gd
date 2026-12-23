extends SceneTree
## What a drawn person costs the main thread, step by step, the way SettlementCrowd draws one: microseconds a person and
## step, for people who stand and people who walk, near (the living face, hair and skirt) and far.
##   REALM_FIGURES=1 godot --headless --path game --script res://rig/figure/tools/bench_crowd.gd -- [n=24] [frames=240] [script]
## script: as it was before round six: the skin's bones set in script, nobody glides, nobody is overlooked.
## Then a square: forty people two to thirty metres round a camera, a third of them walking, twelve near ones at the full rate
## and three with a shadow, ticked as SettlementCrowd._tick_drawn does it: all of them together, milliseconds a frame.
## Headless: what the renderer itself does with a bone is not in it.

const STEPS: Array[String] = ["evaluate", "posture", "resident pose", "manners", "set_pose", "legs_on", "figure_step", "hands", "face", "sync moved", "sync still"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var n := 24
	var frames := 240
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("n="):
			n = int(s.get_slice("=", 1))
		elif s.begins_with("frames="):
			frames = int(s.get_slice("=", 1))
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	VoxelRig.use_bones = not OS.get_cmdline_user_args().has("script")
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var rigs: Array = []
	var roles := [&"commoner", &"farmer", &"smith", &"merchant", &"guard", &"priest", &"beggar", &"noble"]
	for i in n:
		var look := NpcAssembler.look_for({person_seed = 31 + i * 77, role = roles[i % 8], sex = &"m" if i % 2 == 0 else &"f",
			culture = [&"hearthfolk", &"wellfolk", &"fenfolk"][i % 3]}, {culture = [&"hearthfolk", &"wellfolk", &"fenfolk"][i % 3], wealth = &"common", variety = 1.0, gore = "low"})
		var rd := NpcAssembler.build_rig_desc(look)
		rd["figure_model"] = FigureModel.make(rd, true)
		var rig := CrowdRig.from_desc(rd, null, null)
		root.add_child(rig)
		rig.set_process(false)
		var an := RigAnimator.new(style)
		an.on_floor = true
		rigs.append([rig, an, look])
	await process_frame
	for walking: bool in [false, true]:
		for near: bool in [true, false]:
			var us := {}
			for r: Array in rigs:
				(r[0] as VoxelRig)._use_full(near)
				(r[0] as VoxelRig)._face_of = null
			for f in frames + 30:
				if f == 30:
					us.clear()                 # the first ones settle
				for w: String in STEPS:
					if w == "legs_on" and not walking or w == "face" and not near:
						continue
					var t := Time.get_ticks_usec()
					for r: Array in rigs:
						var rig: CrowdRig = r[0]
						match w:
							"evaluate":
								r[1].speed = 1.3 if walking else 0.0
								r[1].local_vel = Vector3(0, 0, r[1].speed)
								r.resize(4)
								r[3] = r[1].evaluate(1.0 / 60.0)
							"posture": r[3] = NpcAssembler.apply_posture(r[3], r[2], false, 7.0, rig.bearing_of(r[2]) if VoxelRig.use_bones else null)
							"resident pose": ResidentPoses.apply(r[3], &"", f / 60.0, rig.leg_drop_m)
							"manners":
								if not walking:
									IdleManners.apply(r[3], r[2], f / 60.0, true, true)
							"set_pose": rig.set_pose(r[3])
							"legs_on": r[1].legs_on(rig, 1.0 / 60.0)
							"figure_step": rig._figure_step()
							"hands": rig._hands_step()
							"face": rig._face_step()
							"sync moved": rig.sync_skin(1.0 / 60.0)
							"sync still": rig.sync_skin(0.0)
					us[w] = int(us.get(w, 0)) + Time.get_ticks_usec() - t
				if f % 20 == 0:
					await process_frame
			var line := PackedStringArray()
			var all := 0.0
			for w: String in us:
				var each := float(us[w]) / frames / n
				line.append("%s %.1f" % [w, each])
				if w not in ["sync still", "legs_on"]:
					all += each
			print("CROWD %s %s: %.0f us a person a posed frame | %s" % ["walking" if walking else "standing", "near" if near else "far", all, ", ".join(line)])
	await _square(rigs.map(func(e: Array) -> NpcLook: return e[2]), style)
	quit()


func _square(looks: Array, style: RigStyle) -> void:
	for c: Node in root.get_children():
		if c is CrowdRig:
			c.free()
	var old := not VoxelRig.use_bones
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0, 1.6, 0)
	cam.make_current()
	var people: Array = []
	for i in 40:
		var look: NpcLook = looks[i % looks.size()]
		var rd := NpcAssembler.build_rig_desc(look)
		var far := 2.0 + 28.0 * pow((i + 0.5) / 40.0, 0.8)
		rd["figure_model"] = FigureModel.make(rd, far < FigureModel.NEAR_M)
		var rig := CrowdRig.from_desc(rd, null, null)
		root.add_child(rig)
		rig.set_process(false)
		var a := i * 2.39996
		rig.position = Vector3(sin(a), 0, cos(a)) * far
		rig.set_casts_shadow(i < 3)
		var an := RigAnimator.new(style)
		an.on_floor = true
		people.append({rig = rig, anim = an, look = look, d = far, walk = i % 3 == 2, acc = fmod(float(i) * 0.618034, 1.0) * 0.05, t = float(i)})
	var dt := 1.0 / 60.0
	var tick := PackedFloat32Array()
	var body := PackedFloat32Array()
	var posed := 0
	for f in 420:
		cam.rotation.y = f * 0.004                   # looks slowly round, as one does
		await process_frame
		var t0 := Time.get_ticks_usec()
		for p: Dictionary in people:
			var rig: CrowdRig = p.rig
			var an: RigAnimator = p.anim
			p.t += dt
			p.acc += dt
			var speed := 1.2 if p.walk else 0.0
			var wait := ValleyResidents.pose_step_gliding(p.d, p.walk) if rig.glides else ValleyResidents.pose_step(p.d, p.walk)
			var unseen := rig.overlooked and not old
			if unseen:
				wait = ValleyResidents.OVERLOOKED_S
			if p.acc < wait and (unseen or not an.setting_off(speed)):
				if not unseen and p.walk and wait < (ValleyResidents.GLIDE_LEGS_S if rig.glides else ValleyResidents.LEGS_BEYOND_S):
					an.legs_on(rig, dt)
				continue
			an.speed = speed
			an.local_vel = Vector3(0, 0, speed)
			var pose := an.evaluate(p.acc)
			p.acc = 0.0
			pose = NpcAssembler.apply_posture(pose, p.look, false, 7.0, null if old else rig.bearing_of(p.look))
			ResidentPoses.apply(pose, &"", p.t, rig.leg_drop_m)
			if not p.walk:
				IdleManners.apply(pose, p.look, p.t, true, true)
			rig.glide(wait + dt if wait > 0.0 and not unseen else 0.0)
			rig.set_pose(pose)
			posed += 1
		var t1 := Time.get_ticks_usec()
		for p: Dictionary in people:
			if old:                                     # every body's own step as it was: hands, face and skin in every frame
				var rig: CrowdRig = p.rig
				rig._figure_step()
				rig._hands_step()
				if rig._full:
					rig._face_step()
				rig.sync_skin(dt)
			else:
				(p.rig as CrowdRig)._process(dt)
		if f >= 60:
			tick.append((t1 - t0) / 1000.0)
			body.append((Time.get_ticks_usec() - t1) / 1000.0)
	var both := PackedFloat32Array()
	for i in tick.size():
		both.append(tick[i] + body[i])
	for a: PackedFloat32Array in [tick, body, both]:
		a.sort()
	print("CROWD square, 40 people: %.2f ms a frame in the middle (%.2f posing, %.2f their bodies' own step), slowest tenth %.2f; %.1f posed a frame" % [both[both.size() / 2],
		tick[tick.size() / 2], body[body.size() / 2], both[int(both.size() * 0.9)], posed / 420.0])
