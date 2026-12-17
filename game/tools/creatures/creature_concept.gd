extends SceneTree
## Lane creatures: the concept frames (docs/prod/creatures/concept.png), from the real Living Valley (seed 1): Bramble
## as she was (stacked voxels), as a clean box model with a painted coat, and as the same sculpt in 1/48 m voxels, in
## the same place in Belorgard, at the distances a player sees.
##   godot --path game --script res://tools/creatures/creature_concept.gd -- out=<dir> [at=x,z] [yaw=deg]

var _out := ""
var _at := Vector2(1e9, 0)
var _yaw := 0.6
var lv: LivingValley = null
var cam: Camera3D = null


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("at="):
			_at = Vector2(float(a.substr(3).split(",")[0]), float(a.substr(3).split(",")[1]))
		elif a.begins_with("yaw="):
			_yaw = deg_to_rad(float(a.substr(4)))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## The sculpt as a shell of small cubes, coloured by the painted coat.
static func fine_voxels(spec: Dictionary, coat: String, cell: float) -> ArrayMesh:
	var cm := CreatureMesh.new(spec)
	var img := CreaturePainter.paint(cm, coat)
	var cells := {}
	for st in cm.strips:
		var a: PackedVector3Array = st["a"]
		var b: PackedVector3Array = st["b"]
		var al: PackedFloat32Array = st["along"]
		for i in a.size() - 1:
			var ln := al[i + 1] - al[i]
			var nl := maxi(1, ceili(ln / cell * 2.5))
			var wd := maxf(a[i].distance_to(b[i]), a[i + 1].distance_to(b[i + 1]))
			var nw := maxi(1, ceili(wd / cell * 2.5))
			for y in nl:
				var t := (float(y) + 0.5) / nl
				for x in nw:
					var u := (float(x) + 0.5) / nw
					var p := a[i].lerp(a[i + 1], t).lerp(b[i].lerp(b[i + 1], t), u)
					var c := img.get_pixel(int(st["x"]) + mini(int(u * int(st["w"])), int(st["w"]) - 1),
						int(st["y"]) + mini(int((al[i] + ln * t) / float(st["total"]) * int(st["h"])), int(st["h"]) - 1))
					if c.a > 0.5:
						cells[Vector3i((p / cell).floor())] = c
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var k := cell * CreatureSpec.S
	for p: Vector3i in cells:
		var col := (cells[p] as Color).srgb_to_linear()
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			if cells.has(p + d):
				continue
			var n := Vector3(d)
			var u := Vector3(n.y, n.z, n.x).abs()
			var v := n.cross(u)
			var c := (Vector3(p) + Vector3.ONE * 0.5 + n * 0.5) * k
			var base := vs.size()
			for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5)]:
				vs.append(c + (u * q.x + v * q.y) * k)
				ns.append(n)
				cs.append(col)
				uv.append(Vector2.ZERO)
			ix.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, RigBake.material())
	print("fine voxels: %d cells, %d triangles" % [cells.size(), ix.size() / 3])
	return out


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.size = Vector2i(1280, 720)
	var tmp := OS.get_user_data_dir().path_join("creature_concept_valley")
	DirAccess.make_dir_recursive_absolute(tmp)
	DirAccess.make_dir_recursive_absolute(_out)
	lv = (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(240)
	lv.session.weather_sim.weather_state = "clear"
	lv.session.weather_sim.precipitation_bps = 0
	lv.ai_director.set_hour(10.5)
	lv.atmosphere_rig.set_hour(10.5, true)
	print("landmarks %s" % str(lv.world.get_landmarks().keys()))
	if _at.x > 1e8:
		_at = Vector2(0, 14)
	var g := Vector3(_at.x, lv.world.ground_y_at(_at.x, _at.y), _at.y)
	lv.world.teleport_player(lv.player_actor, g + Vector3(sin(_yaw - 2.4), 0.0, cos(_yaw - 2.4)) * 14.0)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.far = 600.0
	lv.add_child(cam)
	cam.make_current()
	var spec := CreatureLibrary.spec_of("horse", ["riding_tack"])
	var today := MeshInstance3D.new()
	today.mesh = AiVoxelModels.mesh("horse_stand")
	var rig := CreatureRig.new()
	rig.setup("horse", ["riding_tack"], "bramble")
	var fine := MeshInstance3D.new()
	fine.mesh = fine_voxels(spec, "bramble", 1.0 / 3.0)
	var list := {"0_today": today, "1_box": rig, "2_fine": fine}
	for k: String in list:
		lv.add_child(list[k])
		(list[k] as Node3D).global_position = g
		(list[k] as Node3D).rotation.y = _yaw
	var shots := {"a_front": [0.62, 4.4, 1.65, 1.15, 45.0], "b_side": [1.5, 4.8, 1.6, 1.1, 45.0], "c_head": [0.8, 2.6, 1.85, 1.72, 42.0], "d_far": [2.4, 11.0, 2.2, 1.2, 45.0]}
	await _frames(40)
	for s: String in shots:
		var v: Array = shots[s]
		var ang := _yaw + float(v[0])
		var at := g + Vector3(0, float(v[3]), 0)
		if s == "c_head":
			at += Vector3(sin(_yaw), 0, cos(_yaw)) * 1.0
		cam.fov = float(v[4])
		cam.global_position = Vector3(at.x, g.y, at.z) + Vector3(sin(ang), 0, cos(ang)) * float(v[1]) + Vector3(0, float(v[2]), 0)
		cam.look_at(at)
		for k: String in list:
			for q: String in list:
				(list[q] as Node3D).visible = q == k
			await _frames(6)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [s, k]))
	print("CREATURE_CONCEPT done")
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	quit(0)
