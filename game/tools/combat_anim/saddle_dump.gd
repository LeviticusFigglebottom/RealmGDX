extends "res://tools/combat_anim/pose_dump.gd"
## pose_dump.gd for a rider: horse, rider and the foe he strikes, as triangles for tools/combat_anim/pose_view.py.
##   godot --headless --fixed-fps 60 --path game --script res://tools/combat_anim/saddle_dump.gd -- out=<file> acts=lance,right,left,jab,guard,shoot:0,shoot:90 [kit=arming_sword]

const Stage := preload("res://mounts/tests/saddle_stage.gd")
var _tv := PackedVector3Array()
var _tb := PackedInt32Array()
var _tc := PackedColorArray()


func _run() -> void:
	var out := "user://saddle_dump.bin"
	var acts: PackedStringArray = ["ride"]
	var kit := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("acts="):
			acts = a.substr(5).split(",")
		elif a.begins_with("kit="):
			kit = a.substr(4)
	FigureModel.enabled = true
	_f = FileAccess.open(out, FileAccess.WRITE)
	for act: String in acts:
		var what := act.get_slice(":", 0)
		var arg := float(act.get_slice(":", 1)) if act.contains(":") else 0.0
		var st := Stage.new()
		var w: String = kit if kit != "" else {"lance": "ash_spear", "jab": "ash_spear", "shoot": "recurve_bow"}.get(what, "arming_sword")
		st.build(root, w, "heater_shield" if what == "guard" else "")
		await process_frame
		var snap := func(tag: String) -> void: _shot("%s %s %s" % [w, act, tag], st)
		match what:
			"ride":
				snap.call("halt")
				for g: Array in [["trot", false], ["gallop", true]]:
					st.go(Vector3(0, 0, 1), g[1])
					st.run(3.5)
					snap.call(g[0])
			"lance":
				st.gallop(3.75)
				for i in 4:
					st.run(0.13)
					snap.call("down %d" % i)
				st.run(0.3)
				st.foe(st.hb.global_position + Vector3(arg if act.contains(":") else -0.9, 0, 9.0))
				st.run(0.3)
				snap.call("couched")
				st.rider.command(&"attack_press", {"dir": &"auto"})
				st.run(0.2)
				snap.call("braced")
				st.run(1.5, func() -> bool: return not st.told.is_empty())
				snap.call("struck %s" % (str(st.told[0][1].hit) if not st.told.is_empty() else "-"))
				for i in 3:
					st.run(0.18)
					snap.call("after %d" % i)
			"right", "left", "jab":
				var sx := 1.0 if what == "left" else -1.0
				st.go(Vector3(0, 0, 1))
				st.run(2.0)
				st.foe(st.hb.global_position + Vector3(1.25 * sx, 0, 4.6))
				st.rider.command(&"attack_press", {"dir": &"auto"})
				st.run(0.05)
				st.rider.command(&"attack_release")
				for i in 12:
					st.run(0.1)
					snap.call("%d %s%s" % [i, ActionFSM.State.keys()[st.rider.fsm.state], " HIT" if not st.told.is_empty() and st.told[0][1].hit else ""])
			"guard":
				st.go(Vector3(0, 0, 1))
				st.run(1.5)
				st.rider.saddle.look(st.hb.heading + deg_to_rad(arg), 0.0)
				st.rider.command(&"block", {"on": true, "dir": &""})
				st.run(0.5)
				snap.call("up")
			"shoot":
				st.go(Vector3(0, 0, 1))
				st.run(1.5)
				st.rider.saddle.look(st.hb.heading + deg_to_rad(arg), 0.0)
				st.rider.fsm.begin_attack(&"right", true)
				for i in 50:
					st.rider.anim.bow_draw_weight = minf(i / 34.0, 1.0)
					st.step()
				snap.call("drawn")
				st.rider.fsm.release_attack()
				for i in 6:
					if st.rider.fsm.state != ActionFSM.State.WINDUP:
						st.rider.anim.bow_draw_weight = 0.0
					st.step()
				snap.call("loosed")
		st.free_all()
		await process_frame
	_f.close()
	print("POSE_DUMP %d frames -> %s" % [_n, out])
	quit()


func _shot(label: String, st: Object) -> void:
	_n += 1
	var tris := PackedVector3Array()
	var cols := PackedColorArray()
	# (everything about her own place, so the preview's cameras find it)
	var inv: Transform3D = Transform3D(Basis(Vector3.UP, st.hb.heading), st.hb.global_position).affine_inverse()
	_body(st.rider, tris, cols)
	for m: RigActor in st.host.foes.men:
		_body(m, tris, cols)
	_horse(st.hb, tris, cols)
	tris = inv * tris
	_f.store_pascal_string(label)
	_f.store_8(0)
	for v: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3.ZERO]:
		for k in 3:
			_f.store_float(v[k])
	_f.store_32(cols.size())
	_f.store_buffer(tris.to_byte_array())
	_f.store_buffer(cols.to_byte_array())


func _horse(hb: HorseBody, tris: PackedVector3Array, cols: PackedColorArray) -> void:
	var rig := hb.rig
	if _tv.is_empty():
		var arr: Array = CreatureMesh.new(CreatureLibrary.spec_of(hb.species, hb.tack)).arrays({})
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var cl: Variant = arr[Mesh.ARRAY_COLOR]
		for i: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
			_tv.append(vs[i])
			_tb.append(bi[i * 4])
			_tc.append((cl as PackedColorArray)[i] if cl is PackedColorArray and (cl as PackedColorArray).size() > i else Color(0.45, 0.28, 0.16))
	for t in range(0, _tv.size(), 3):
		for e in 3:
			tris.append(rig.global_transform * (rig.motion.xf[_tb[t + e]] * _tv[t + e]))
		cols.append(_tc[t])
