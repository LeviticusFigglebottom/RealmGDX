extends SceneTree
## Lane creatures: the inn's pen kit (VoxelCraft._hitching_rail, _water_trough) in its three styles, under a noon sun on
## grass, beside a villager-sized post for scale (needs a window):
##   godot --path game --script res://tools/creatures/pen_kit_sheet.gd -- out=<dir>
## kit_<style>_<v>_3m: one rail from 3 m at eye height, v = the hay's variant (the seed's low bits); trough_<style>_3m;
## kit_10m_<style>: the three rails of a style from 10 m.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const STYLES := ["rustic", "planked", "stone"]

var _out := "user://pen_kit"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	_run.call_deferred()


func _shot(cam: Camera3D, from: Vector3, at: Vector3, name: String) -> void:
	cam.global_position = from
	cam.look_at(at)
	for _f in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.size = Vector2i(1280, 720)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.75, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.9)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62.0, 160.0, 0.0)      # noon, a little to the south
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.36, 0.5, 0.22)
	pm.material = gm
	ground.mesh = pm
	root.add_child(ground)
	var ow := VoxelOverworld.new()
	var mat := ow.material()
	var craft := Craft.new()
	var cam := Camera3D.new()
	cam.fov = 55.0
	root.add_child(cam)
	cam.make_current()
	var scale := MeshInstance3D.new()                        # a 1.75 m figure's height, beside each rail
	var bm := BoxMesh.new()
	bm.size = Vector3(0.4, 1.75, 0.25)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.45, 0.32, 0.3)
	bm.material = sm
	scale.mesh = bm
	for st in 3:
		for v in 3:
			var x := float(v) * 9.0 + float(st) * 40.0
			_place(craft.build_prop("hitching_rail", Craft.kit_seed(st, v)), Vector3(x, 0, 0), mat)
			var fig := scale.duplicate() as MeshInstance3D
			fig.position = Vector3(x - 3.4, 0.875, 0.6)
			root.add_child(fig)
		_place(craft.build_prop("water_trough", Craft.kit_seed(st, 1)), Vector3(float(st) * 40.0 + 9.0, 0, 9.0), mat)
	for _f in 10:
		await process_frame
	for st in 3:
		for v in 3:
			var x := float(v) * 9.0 + float(st) * 40.0
			await _shot(cam, Vector3(x + 1.0, 1.7, 3.0), Vector3(x + 0.6, 0.45, 0.5), "kit_%s_%d_3m" % [STYLES[st], v])
		var tx := float(st) * 40.0 + 9.0
		await _shot(cam, Vector3(tx + 1.2, 1.7, 9.0 + 2.6), Vector3(tx, 0.3, 9.0), "trough_%s_3m" % STYLES[st])
		await _shot(cam, Vector3(float(st) * 40.0 + 9.0, 1.7, 10.5), Vector3(float(st) * 40.0 + 9.0, 0.6, 0.0), "kit_10m_%s" % STYLES[st])
	print("PEN_KIT done")
	quit()


func _place(pf: Dictionary, at: Vector3, mat: Material) -> void:
	if pf.is_empty() or not pf.has("mesh"):
		print("pen_kit: EMPTY")
		return
	var mi := MeshInstance3D.new()
	mi.mesh = pf["mesh"]
	for si in (pf["mesh"] as ArrayMesh).get_surface_count():
		mi.set_surface_override_material(si, mat)
	mi.position = at
	root.add_child(mi)
	print("pen_kit: at %s aabb %s" % [str(at), str((pf["mesh"] as ArrayMesh).get_aabb())])
