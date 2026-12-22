extends SceneTree
## Hands at large size in the game's own material, holding the game's own gear, from several sides.
## godot --path game --script res://rig/figure/tools/hand_stage.gd -- out=<png> [kit=man_at_arms] [rows=sword,haft,bow,draw,open] [cell=480]
##   a row may name its own kit: open@ranger (bare hands), sword@knight (gauntlets); or a creator preset: fist@drover

const ROWS := {"sword": ["grip", "arming_sword", true], "haft": ["haft", "halberd", true], "bow": ["bow", "recurve_bow", false],
	"draw": ["draw", "", true], "open": ["open", "", true], "cast": ["cast", "", false], "thin": ["thin", "", false],
	"axe": ["grip", "battle_axe", true], "staff": ["haft", "spell_staff", true], "dagger": ["grip", "rondel_dagger", true], "fist": ["grip", "", true],
	"sword_thrust": ["grip_thrust", "arming_sword", true], "haft_thrust": ["haft_thrust", "ash_spear", true]}
## Where the camera stands, in the hand's frame: from the back of the hand, from the thumb's side, from the palm.
const SIDES := [Vector3(1.0, 0.15, 0.35), Vector3(0.15, 0.25, 1.0), Vector3(-1.0, -0.1, 0.45)]


var _sun: DirectionalLight3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var o := {"out": "user://hands.png", "kit": "man_at_arms", "rows": "sword,haft,bow,draw,open", "cell": "480"}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
	var cell := int(o.cell)
	var vp := SubViewport.new()
	vp.size = Vector2i(cell, cell)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var stage := Node3D.new()
	vp.add_child(stage)
	_light(stage)
	var cam := Camera3D.new()
	cam.fov = 30.0
	stage.add_child(cam)
	cam.make_current()
	var rows: PackedStringArray = String(o.rows).split(",")
	var all := Image.create(cell * SIDES.size(), cell * rows.size(), false, Image.FORMAT_RGB8)
	for r in rows.size():
		var what := rows[r].split("@")
		var row: Array = ROWS[what[0]]
		var kit := what[1] if what.size() > 1 else String(o.kit)
		var rd := GearLayers.hero_desc(StringName(kit)) if GearLayers.KITS.has(StringName(kit)) else {}
		var ps := HeroLook.presets()
		for i in ps.size():
			if String(ps[i].id) == kit:             # a creator preset, in the dress test_figure_sculpt gives him
				rd = HeroLook.rig_desc(ps[i].appearance, HeroLook.DRESSES[i % 5])
		var model := FigureModel.new()
		model.sculpt.plan(rd)
		model.ok = true
		var right: bool = row[2]
		var sfx := "_r" if right else "_l"
		var side := -1.0 if right else 1.0
		var pivot := Node3D.new()
		stage.add_child(pivot)
		var wear := HandMesh.wear_of(model.sculpt)
		var h := HandMesh.build(StringName(row[0]), right, 1.0, wear.kind)
		var mi := MeshInstance3D.new()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, h.arrays(wear))
		m.surface_set_material(0, RigBake.material())
		mi.mesh = m
		pivot.add_child(mi)
		print(r, " triangles ", h.idx.size() / 3)
		if wear.kind != &"skin":
			var cuff := MeshInstance3D.new()
			var cm := ArrayMesh.new()
			cm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, HandMesh.build(&"cuff", right, 1.0, wear.kind).arrays(wear))
			cm.surface_set_material(0, RigBake.material())
			cuff.mesh = cm
			pivot.add_child(cuff)
		var fore := MeshInstance3D.new()
		fore.mesh = model.bone_mesh(StringName("lower_arm" + sfx))
		var hj: Vector3 = rd.joints[StringName("hand" + sfx)]
		fore.position = ((rd.joints[StringName("lower_arm" + sfx)] as Vector3) - hj) / 16.0
		pivot.add_child(fore)
		if row[1] != "":
			var item: Node3D = VoxelGear.build_weapon(row[1])
			var thrust := 1.0 if String(row[0]).ends_with("_thrust") else 0.0
			item.transform = Transform3D(VoxelGear.grip_frame(thrust), Vector3(0, -HandMesh.FIST, 0))
			pivot.add_child(item)
		for s in SIDES.size():
			var dir: Vector3 = SIDES[s]
			dir.x *= -side * -1.0
			var at := Vector3(0, -0.065, 0)
			cam.look_at_from_position(at + dir.normalized() * 0.62, at)
			_sun.global_basis = cam.global_basis * Basis.from_euler(Vector3(deg_to_rad(-38), deg_to_rad(32), 0))
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			all.blit_rect(im, Rect2i(0, 0, cell, cell), Vector2i(s * cell, r * cell))
		pivot.free()
	all.save_png(o.out)
	vp.queue_free()
	await process_frame
	print("hands: ", o.out)
	quit()


func _light(stage: Node3D) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.46, 0.50)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9b4c8")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	stage.add_child(sun)
	_sun = sun
