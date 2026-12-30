extends SceneTree
## Heads with their moving faces, posed, written out as triangles for an offline look (headless, seconds):
## godot --headless --path game --script res://rig/figure/tools/face_dump.gd -- dump=<file> [set=types|presets|named|people|crowd] [who=fox,owl]
##   [mood=rest,joy,...] [open=0.6] [gaze=0.3,0.1] [seed=1] [n=24] [culture=hearthfolk] [whole=1]
## One item a head and mood: count of floats, then position, normal, linear colour of every corner (9 floats).
## whole=1: the whole person, standing as built.


func _initialize() -> void:
	_run.call_deferred()


static func person(type: String, sd: int, more := {}) -> Dictionary:
	var s := String(FigureFaces.TYPES[type].s) if FigureFaces.TYPES.has(type) else "m"
	var p := {person_seed = sd, sex = &"f" if s == "f" or (s == "c" and sd % 2 == 0) else &"m", age_band = &"child" if s == "c" else &"adult", role = &"commoner"}
	p.merge(more, true)
	var look := NpcAssembler.look_for(p)
	look.face[&"sculpt"] = {"type": type, "hat": ""}
	return NpcAssembler.build_rig_desc(look)


## Corners of skinned arrays, moved by {bone index: Transform3D} (others stand still), as triangles.
static func skin(arr: Array, xf: Dictionary) -> PackedFloat32Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var b: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	for i in v.size():
		var p := Vector3.ZERO
		var q := Vector3.ZERO
		for j in 4:
			var k := w[i * 4 + j]
			if k > 0.0:
				var t: Transform3D = xf.get(b[i * 4 + j], Transform3D.IDENTITY)
				p += t * v[i] * k
				q += t.basis * n[i] * k
		pv.append(p)
		pn.append(q.normalized())
	var out := PackedFloat32Array()
	for i: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
		out.append_array([pv[i].x, pv[i].y, pv[i].z, pn[i].x, pn[i].y, pn[i].z, c[i].r, c[i].g, c[i].b])
	return out


var _soft := false


## The body as the animator has it: anim=walk:<m/s>:<moment> or sit, idle:<seconds of manners>; the skirts as the rig hangs them.
func _played(rd: Dictionary, xf: Dictionary, what: String) -> void:
	rd = rd.duplicate()
	rd["figure_model"] = FigureModel.make(rd, false)
	var rig := VoxelRig.new()
	rig.build(rd, null, null)
	root.add_child(rig)
	await process_frame
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
	an.on_floor = true
	var kind := what.get_slice(":", 0)
	var speed := float(what.get_slice(":", 1)) if kind == "walk" else 0.0
	an.speed = speed
	an.local_vel = Vector3(0, 0, speed)
	an.sit = &"sit" if kind == "sit" else &""
	for i in 60 + int(what.get_slice(":", 2)):
		var pose := NpcAssembler.apply_posture(an.evaluate(1.0 / 60.0), rd.look, kind == "sit", 7.0)
		if kind == "idle":
			IdleManners.apply(pose, rd.look, float(what.get_slice(":", 1)))
		rig.set_pose(pose)
		rig.sync_skin(1.0 / 60.0)
	_soft = rig._soft
	for i in RigParts.BONES.size():
		xf[i] = rig.drawn_bone(i)
	for e in FigureOps.EXTRA.size():
		xf[15 + e] = xf[FigureOps.bone_index(FigureSculpt.parent_of(FigureOps.EXTRA[e]))]
	if rig._cloth != null:
		var p: Array = rig._cloth.call(&"panels")
		for i in 24:
			xf[FigureOps.bone_index(&"panel_0a") + i if i < 16 else FigureOps.bone_index(&"panel_0c") + i - 16] = (xf[0] as Transform3D) * (p[i] as Transform3D)
	rig.queue_free()


## Legs in a stride (degrees the right thigh is forward, the left as far back; over 60 both forward: he sits), and the skirts.
static func _stride(m: FigureModel, xf: Dictionary, deg: float) -> void:
	var j := m.sculpt.joints
	var ix := func(b: StringName) -> int: return FigureOps.bone_index(b)
	for side: int in [-1, 1]:
		var sd := "_r" if side < 0 else "_l"
		var a := deg if side < 0 or deg > 60.0 else -deg
		var up: int = ix.call(StringName("upper_leg" + sd))
		var lo: int = ix.call(StringName("lower_leg" + sd))
		var ft: int = ix.call(StringName("foot" + sd))
		var hip := Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(a)), j[up] / 16.0)
		var knee := hip * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(deg if deg > 60.0 else (8.0 if a > 0.0 else 26.0))), (j[lo] - j[up]) / 16.0)
		xf[up] = hip
		xf[lo] = knee
		xf[ft] = knee * Transform3D(Basis.IDENTITY, (j[ft] - j[lo]) / 16.0)
	var c := m.sculpt.cloth()
	if c.is_empty():
		return
	var cl: RefCounted = ClassDB.instantiate(&"FigureCloth")
	cl.call(&"set_shape", c.measures, c.legs)
	var hips: Transform3D = xf[0]
	var legs := PackedVector3Array()
	for sd: String in ["_r", "_l"]:
		for b: String in ["upper_leg", "lower_leg", "foot"]:
			legs.append(hips.affine_inverse() * (xf[ix.call(StringName(b + sd))] as Transform3D).origin)
	cl.call(&"step", RID(), 0, hips, legs, Vector3.ZERO, 0.0)
	var p: Array = cl.call(&"panels")
	for i in 24:
		xf[int(ix.call(&"panel_0a")) + i if i < 16 else int(ix.call(&"panel_0c")) + i - 16] = hips * (p[i] as Transform3D)


func _run() -> void:
	var o := {"dump": "", "set": "types", "who": "", "mood": "rest", "open": "-1", "gaze": "0,0", "seed": "1", "n": "24", "culture": "hearthfolk", "whole": "0", "role": "commoner", "wealth": "common"}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var sd := int(o.seed)
	var ds: Array = []
	match String(o.set):
		"types":
			for t: String in (String(o.who).split(",") if o.who != "" else FigureFaces.TYPES.keys()):
				ds.append([t, person(t, sd * 31 + ds.size() * 7)])
		"presets":
			for p: Dictionary in HeroLook.presets():
				if o.who == "" or String(p.id) in String(o.who).split(","):
					ds.append([p.id, HeroLook.rig_desc(p.appearance, HeroLook.DRESSES[0])])
		"foes":                            # the human foes of data/monsters/people.json
			var rows: Dictionary = PersonFoe.rows()
			for sp: String in rows:
				for l: String in rows[sp]:
					if o.who == "" or sp in String(o.who).split(","):
						ds.append(["%s %s" % [sp, l], PersonFoe._describe(rows[sp][l], 3 + ds.size() * 7).desc])
		"hats":                            # every hat of the peoples on the same few heads
			var hats: Array = String(o.who).split(",") if o.who != "" else FigureGarb.OPEN + FigureGarb.CLOSE + FigureGarb.RIM.keys()
			for i in hats.size():
				if String(hats[i]) == "":
					continue
				var look := NpcAssembler.look_for({person_seed = 40 + i % 7, sex = &"m" if i % 2 == 0 else &"f", role = &"commoner", age_band = &"adult"}, {culture = StringName(CultureDress.people_cultures()[i % 10])})
				look.face[&"sculpt"] = {"hat": hats[i], "hair_style": ["long", "short", "curls", "tied", "braids"][i % 5]}
				ds.append([hats[i], NpcAssembler.build_rig_desc(look)])
		"people":                          # anybody of test_body_rules' cast, by the name it prints
			for e: Array in (load("res://rig/figure/tests/test_body_rules.gd") as GDScript).call(&"people"):
				if String(e[0]).replace(" ", "_") in String(o.who).split(","):
					ds.append(e)
		"named":
			for t: String in (String(o.who).split(",") if o.who != "" else NamedFaces.keys()):
				ds.append([t, NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 7 + t.length(), named = StringName(t), role = &"commoner"}))])
		"crowd":
			var roles := String(o.role).split(",")
			var cults := String(o.culture).split(",")
			var wealths := String(o.wealth).split(",")
			for cu: String in cults:
				for r: String in roles:
					for wl: String in wealths:
						for i in int(o.n):
							var s2 := sd * 1009 + i * 37 + ds.size()
							var person_d := {person_seed = s2, lineage_seed = s2, role = StringName(r), wealth = StringName(wl)}
							if o.has("sex"):
								person_d["sex"] = StringName(o.sex) if o.sex != "mf" else (&"m" if i % 2 == 0 else &"f")
							if o.has("age"):
								person_d["age_band"] = StringName(o.age)
							ds.append(["%s %s %s %d" % [cu, r, wl, i], NpcAssembler.build_rig_desc(NpcAssembler.look_for(person_d, {culture = StringName(cu), wealth = StringName(wl)}))])
	var f := FileAccess.open(o.dump, FileAccess.WRITE)
	var gz := Vector2(float(String(o.gaze).get_slice(",", 0)), float(String(o.gaze).get_slice(",", 1)))
	for d: Array in ds:
		var t0 := Time.get_ticks_usec()
		var m := FigureModel.new()
		if not m.sculpt.plan(d[1]):
			print("no figure: ", d[0])
			continue
		var bones := PackedInt32Array(range(RigParts.BONES.size())) if o.whole == "1" else PackedInt32Array([2])
		var arr: Array = m.near_arrays(bones)
		var t1 := Time.get_ticks_usec()
		var fp := FacePlay.new()
		if m.face != null:
			fp.setup(m.sculpt.spec.face, m.face.rig, float(m.sculpt.ops.physique.get("head", 1.0)), ds.find(d))
		print("%s: %d corners (face %d), %d us, stout %.2f" % [d[0], (arr[0] as PackedVector3Array).size(), m.face._v.size() if m.face != null else 0, t1 - t0, m.sculpt.spec.stout])
		for mood: String in String(o.mood).split(","):
			fp.freeze(StringName(mood), float(o.open), gz)
			var xf := {}
			if o.whole == "1":
				for b in bones.size():
					xf[b] = Transform3D(Basis.IDENTITY, m.sculpt.joints[b] / 16.0)
				for e in FigureOps.EXTRA.size():
					xf[15 + e] = Transform3D(Basis.IDENTITY, m.sculpt.joints[15 + e] / 16.0)
				if o.has("anim"):
					await _played(d[1], xf, String(o.anim))
				if o.has("stride"):
					for e: String in String(o.stride).split(","):
						_stride(m, xf, float(e))
			var fb := fp.bones()
			for e in FigureOps.FACE_BONES:
				xf[15 + e] = (xf.get(2, Transform3D.IDENTITY) as Transform3D) * fb[e]
			for e in range(12, FigureOps.EXTRA.size()):
				if String(FigureOps.EXTRA[e]).begins_with("hand_") and not String(FigureOps.EXTRA[e]).ends_with("_bow" if _soft else "_open"):
					xf[15 + e] = FigureModel.GONE
			var tris := skin(arr, xf)
			f.store_32(tris.size())
			f.store_buffer(tris.to_byte_array())
	f.close()
	quit()
