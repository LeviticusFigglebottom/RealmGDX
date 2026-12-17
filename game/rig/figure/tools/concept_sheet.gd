extends SceneTree
## The people lane's comparison sheet, drawn by the game itself: the same people as they were and sculpted at
## several cell sizes, at the distances a player sees them. Windowed.
##   godot --path game --script res://rig/figure/tools/concept_sheet.gd -- out=<dir>
## Writes <row>_<column>.png for tools to lay out; rows are distances, columns are versions.

const SHOTS := {                   # name: [camera distance, look-at height, fov, spacing]
	"talk": [1.7, 1.36, 32.0, 0.78],
	"third": [4.5, 0.85, 50.0, 1.05],
	"across": [11.0, 0.9, 50.0, 1.05],
}
const VERSIONS := {"today": 0, "v32": 2, "v64": 1, "c32": -2, "c64": -1}   # cells per side; c = painted cells on curves


func _initialize() -> void:
	_run.call_deferred()


static func people() -> Array:
	var ps := HeroLook.presets()
	return [
		HeroLook.rig_desc(ps[0].appearance, HeroLook.DRESSES[0]),
		NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 5, role = &"smith", age_band = &"adult"})),
		GearLayers.hero_desc(&"knight"),
		NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 11, role = &"farmer", age_band = &"elder", sex = &"f"})),
	]


static func model_at(rd: Dictionary, factor: int) -> FigureModel:
	var m := FigureModel.new()
	if not m.sculpt.plan(rd):
		return null
	m.ok = true
	m.sculpt.sculpt()
	m.sculpt.sculptor.call(&"set_relax", 1 if factor < 0 else 0)
	factor = absi(factor)
	var all := PackedInt32Array(range(RigParts.BONES.size()))
	var arr: Array = m.sculpt.sculptor.call(&"bake", FigureModel._with_extras(all, factor == 1), factor,
		PackedInt32Array() if factor == 1 else FigureModel._rest_face(), true)
	m.base[FigureModel.key(all)] = FigureModel._mesh([arr], [])
	m.release()
	return m


func _run() -> void:
	var out := "user://concept"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(960, 600))
	var arena := RigArena.new()
	arena.empty = true
	root.add_child(arena)
	var cam := Camera3D.new()
	arena.add_child(cam)
	cam.make_current()
	for v: String in VERSIONS:
		var rigs: Array[VoxelRig] = []
		FigureModel.enabled = true
		for rd: Dictionary in people():
			if VERSIONS[v] != 0:
				var m := model_at(rd, VERSIONS[v])
				if m != null:
					rd["figure_model"] = m
				else:
					print("CONCEPT: not sculpted: ", rd.get("archetype"))
			var r := VoxelRig.new()
			r.build(rd, null, null)
			arena.add_child(r)
			rigs.append(r)
		FigureModel.enabled = false      # keep exactly the mesh under test: nothing asks for a finer one
		for shot: String in SHOTS:
			var c: Array = SHOTS[shot]
			for i in rigs.size():
				rigs[i].position = Vector3((i - 1.5) * float(c[3]), 0, 0)
				rigs[i].rotation.y = deg_to_rad(18.0)
			cam.fov = c[2]
			cam.look_at_from_position(Vector3(0, float(c[1]) + 0.1, float(c[0])), Vector3(0, c[1], 0))
			for f in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [shot, v]))
			print("CONCEPT ", shot, " ", v, " skins ", rigs[0].skins.size(), " verts ",
				(rigs[0].skins[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		for r in rigs:
			r.queue_free()
	quit()
