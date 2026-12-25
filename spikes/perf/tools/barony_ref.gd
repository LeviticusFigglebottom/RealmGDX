extends SceneTree
## Study-only viewer for Barony's voxel models (style reference; never shipped or copied into the game).
## Run: godot --path game --script res://tools/barony_ref.gd -- <out.png> <models_dir> <head> [<head> ...]
## Assembles a human figure per head (legs, torso, head, arms) in a row and saves a 3/4 view.

const S := 1.0 / 16.0


static func load_vox(path: String) -> VoxelVolume:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("cannot open " + path)
		return null
	var sx := f.get_32()
	var sy := f.get_32()
	var sz := f.get_32()
	var data := f.get_buffer(sx * sy * sz)
	var pal := f.get_buffer(768)
	var v := VoxelVolume.new()
	v.create(Vector3i(sx, sz, sy))  # Barony: x forward, y side, z height pointing down
	for i in 255:
		var c := Color(pal[i * 3] / 63.0, pal[i * 3 + 1] / 63.0, pal[i * 3 + 2] / 63.0)
		v.set_palette_entry(i + 1, c.srgb_to_linear(), 0.0, false)
	for x in sx:
		for y in sy:
			for z in sz:
				var p := data[z + y * sz + x * sy * sz]
				if p != 255:
					v.set_voxel(x, sz - 1 - z, y, p + 1)
	return v


func _part(dir: String, file: String, parent: Node3D, mat: Material, bottom: float, side: float) -> Vector3i:
	var v := load_vox(dir.path_join(file))
	var size := v.get_size()
	var mi := MeshInstance3D.new()
	mi.mesh = v.build_mesh(Vector2i(0, 0), Vector2i(size.x, size.z), S, Vector3(-size.x / 2.0, 0, -size.z / 2.0))
	mi.material_override = mat
	mi.position = Vector3(0, bottom * S, side * S)
	parent.add_child(mi)
	return size


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var dir: String = args[1]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.19)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 60, 0)
	sun.light_energy = 0.8
	root.add_child(sun)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0

	var count := args.size() - 2
	for i in count:
		var fig := Node3D.new()
		fig.position = Vector3(0, 0, (i - (count - 1) / 2.0) * 1.0)
		root.add_child(fig)
		var leg := _part(dir, "MaleLegRight.vox", fig, mat, 0, 1.6)
		_part(dir, "MaleLegLeft.vox", fig, mat, 0, -1.6)
		var torso := _part(dir, "MaleTorso.vox", fig, mat, leg.y - 1, 0)
		var top := leg.y - 1 + torso.y
		_part(dir, args[i + 2] + ".vox", fig, mat, top - 1, 0)
		var arm_v := load_vox(dir.path_join("MaleArmRight.vox"))
		var arm_h: int = arm_v.get_size().y
		_part(dir, "MaleArmRight.vox", fig, mat, top - arm_h - 1, torso.z / 2.0 - 0.5)
		_part(dir, "MaleArmLeft.vox", fig, mat, top - arm_h - 1, -torso.z / 2.0 + 0.5)

	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	var mid := Vector3(0, 0.9, 0)
	cam.position = mid + Vector3(3.2, 0.9, 1.4 + count * 0.25)
	cam.transform = Transform3D(Basis.looking_at(mid - cam.position), cam.position)
	cam.current = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("REF done")
	quit()
