extends "res://tools/visual_audit/hands_sheet.gd"
## The weapon racks of the country's buildings as somebody sees them who stands before them: barracks, keep, manor, watchtower, gaol and a
## watchman's house, each grown as the world grows it (VoxelCraft), the eye 1.65 m up and 1.7 m off. Before: the same building without them.
##   godot --path game --script res://tools/visual_audit/rack_sheet.gd -- out=<dir>
## Writes <dir>/racks.png.

const JOBS: Array = [["barracks", 1], ["barracks", 2], ["barracks", 3], ["watchtower", 1], ["stone_keep", 1], ["gaol", 1], ["fortified_manor", 2], ["cottage", 1], ["cottage", 3]]
const PIC := Vector2i(420, 420)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(WINDOW)
	var stage := _stage()
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.05
	stage.add_child(cam)
	cam.make_current()
	var lamp := OmniLight3D.new()
	lamp.omni_range = 7.0
	lamp.light_energy = 2.2
	lamp.light_color = Color(1.0, 0.86, 0.66)
	stage.add_child(lamp)
	var craft: RefCounted = (load("res://world/grammar/voxel_craft.gd") as GDScript).new()
	var pics: Array[Image] = []
	for job: Array in JOBS:
		var ctx := {"wealth": "common", "home": {"also": ["guard"], "household": 2}} if job[0] == "cottage" else {}
		var g: Dictionary = craft.grow_structure(job[0], job[1], ctx)
		var vol: VoxelVolume = g["vol"]
		var rows: Array = ((g["meta"] as Dictionary).get("arms", []) as Array).filter(func(r: Array) -> bool: return RackArms.stands(r, vol))
		if rows.is_empty():
			print("RACK %s %d: none stands" % job)
			continue
		var pf: Dictionary = craft.finish_structure(g)
		var mi := MeshInstance3D.new()
		mi.mesh = pf["mesh"]
		stage.add_child(mi)
		var off := mi.mesh.get_aabb().get_center()
		# from the volume to the prefab: the first row's own two places tell it
		var at := Vector3.ZERO
		var n := 0
		var face := Vector3.BACK
		for r: Array in rows:
			if Vector3(r[12] - rows[0][12], r[13] - rows[0][13], r[14] - rows[0][14]).length() < 24.0:
				at += RackArms.place(r).origin
				n += 1
		at /= float(n)
		for r: Array in rows:                     # out of the rack: from what it leans on to its foot
			if int(r[11]) != 2:
				face = Vector3(r[2] - r[12] - 0.5, 0, r[4] - r[14] - 0.5)
				face = Vector3(signf(face.x), 0, 0) if absf(Vector3(r[8], 0, r[10]).x) > 0.5 else Vector3(0, 0, signf(face.z))
				break
		at += _offset(g)
		var foot := at.y
		for r: Array in rows:
			foot = minf(foot, (RackArms.place(r).origin + _offset(g)).y)
		cam.look_at_from_position(Vector3(at.x, foot + 1.0, at.z) + face * 1.7, Vector3(at.x, foot + 0.3, at.z))
		lamp.position = cam.position + Vector3(0.3, 0.6, 0.0)
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		pics.append(im.get_region(Rect2i((im.get_size() - PIC) / 2, PIC)))
		print("RACK %s %d: %d things, off %s" % [job[0], job[1], rows.size(), str(off.snappedf(0.1))])
		mi.queue_free()
		await process_frame
	var cols := 5
	var sheet := Image.create(PIC.x * cols, PIC.y * ceili(float(pics.size()) / cols), false, Image.FORMAT_RGB8)
	for i in pics.size():
		sheet.blit_rect(pics[i], Rect2i(Vector2i.ZERO, PIC), Vector2i(i % cols * PIC.x, i / cols * PIC.y))
	sheet.save_png(_out.path_join("racks.png"))
	stage.queue_free()
	await process_frame
	quit()


## VoxelCraft.finish_structure's own shift.
static func _offset(g: Dictionary) -> Vector3:
	var m: Dictionary = g["meta"]
	if int(m["m"]) == 1:
		return Vector3(-float(int(m["lot"][0]) + 4) * 0.5, -float(m["gy"]), -float(int(m["lot"][2]) + 4) * 0.5) / 16.0
	return Vector3(-float(int(m["lo"][0]) + int(m["hi"][0]) + 1) * 0.5, -float(m["y0"]), -float(int(m["lo"][2]) + int(m["hi"][2]) + 1) * 0.5) / 16.0
