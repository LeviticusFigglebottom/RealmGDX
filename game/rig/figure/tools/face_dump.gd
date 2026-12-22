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


func _run() -> void:
	var o := {"dump": "", "set": "types", "who": "", "mood": "rest", "open": "-1", "gaze": "0,0", "seed": "1", "n": "24", "culture": "hearthfolk", "whole": "0", "role": "commoner", "wealth": "common"}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	FigureModel.enabled = true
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
			var fb := fp.bones()
			for e in FigureOps.FACE_BONES:
				xf[15 + e] = (xf.get(2, Transform3D.IDENTITY) as Transform3D) * fb[e]
			for e in range(12, FigureOps.EXTRA.size()):
				if String(FigureOps.EXTRA[e]).begins_with("hand_") and not String(FigureOps.EXTRA[e]).ends_with("_open"):
					xf[15 + e] = FigureModel.GONE
			var tris := skin(arr, xf)
			f.store_32(tris.size())
			f.store_buffer(tris.to_byte_array())
	f.close()
	quit()
