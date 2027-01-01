extends SceneTree
## Lane creatures: writes a creature as posed triangles for tools/creatures/preview.py (a look without a window):
##   godot --headless --path game --script res://tools/creatures/creature_dump.gd -- out=<dir> jobs=<json>
## jobs: [{"id", "species", "outfits": [], "coat", "poses": [[clip, phase], ...]}]. Writes <id>.json and <id>.png.

func _initialize() -> void:
	quit(1)                                # what fails below ends the run, red; without this Godot would idle on for ever
	var out := ""
	var jobs: Array = []
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.substr(4)
		elif s.begins_with("jobs="):
			jobs = JSON.parse_string(FileAccess.get_file_as_string(s.substr(5))) as Array
	CreatureLibrary.use_baked = false
	for j: Dictionary in jobs:
		var outfits: Array = j.get("outfits", []) as Array
		var spec := CreatureLibrary.spec_of(String(j["species"]), outfits)
		var t0 := Time.get_ticks_msec()
		var cm := CreatureMesh.new(spec)
		var arr := cm.arrays(CreatureLibrary.KINDS)
		CreaturePainter.paint(cm, String(j.get("coat", ""))).save_png(out.path_join(String(j["id"]) + ".png"))
		var t1 := Time.get_ticks_msec()
		var mo := CreatureMotion.new(spec)
		var poses: Array = []
		var slide := 0.0
		for p: Array in (j["poses"] as Array):
			mo.begin()
			if mo.clips.has(String(p[0])):
				mo.add(mo.clips[String(p[0])], float(p[1]))
			mo.solve()
			var rows: Array = []
			for x in mo.xf:
				rows.append([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y, x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z])
			poses.append(rows)
		var pos: Array = []
		for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			pos.append_array([v.x, v.y, v.z])
		var nor: Array = []
		for v in (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array):
			nor.append_array([v.x, v.y, v.z])
		var uv: Array = []
		for v in (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array):
			uv.append_array([v.x, v.y])
		var bk: Array = []
		for v in (arr[Mesh.ARRAY_TEX_UV2] as PackedVector2Array):
			bk.append_array([v.x, v.y])
		var f := FileAccess.open(out.path_join(String(j["id"]) + ".json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"v": pos, "n": nor, "uv": uv, "bk": bk, "i": Array(arr[Mesh.ARRAY_INDEX] as PackedInt32Array), "poses": poses, "labels": j["poses"]}))
		f.close()
		print("%s: %d tris, %d bones, atlas %d, %d ms" % [j["id"], (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, mo.xf.size(), cm.size, t1 - t0])
	quit(0)
