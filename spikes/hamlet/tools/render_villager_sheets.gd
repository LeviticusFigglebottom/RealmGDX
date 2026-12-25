extends SceneTree
## Windowed PNG contact sheet renderer for M3 Track VILLAGERS.
## Spawns every figure through the real NpcAssembler.look_for() + NpcAssembler.spawn() API.
## Writes under spikes/villagers/results/:
##   - sheet_48_villagers.png   (8 x 6 grid: 48 villagers, front + 3/4 back views)
##   - sheet_family_row.png     (2 x 8 grid: 2 families of 6 sharing lineage_seed vs 2 same-culture strangers)
##   - sheet_walk_sit_poses.png (8 rigs x 3 poses: age/wound posture, mid-walk stride, seated on bench)
##
## Run (windowed, NOT headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --path spikes/villagers --script res://tools/render_sheets.gd

const S := 1.0 / 16.0
const OUT_DIR := "res://results"

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _style: RigStyle


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.unfocusable = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/voxel.gdshader")
	_mat.set_shader_parameter(&"conditions", 0.0)
	_mat.set_shader_parameter(&"sky_occlusion", 0.0)
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_style = load("res://rig/styles/default.tres")

	await _render_sheet_48()
	await _render_sheet_family()
	await _render_sheet_poses()
	print("RENDER SHEETS COMPLETE -> ", ProjectSettings.globalize_path(OUT_DIR))
	quit(0)


func _make_stage(bg_hex: String, sun_rot: Vector3) -> Node3D:
	var stage := Node3D.new()
	stage.name = "Stage"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(bg_hex)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#cfd8e6")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation = sun_rot
	sun.light_energy = 1.15
	sun.light_color = Color("#fff3df")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	stage.add_child(sun)

	# Soft rim/fill light from the opposite front side so dark skin tones & back details stay crisp.
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.35, -0.75, 0.0)
	fill.light_energy = 0.35
	fill.light_color = Color("#d8e4f5")
	fill.shadow_enabled = false
	stage.add_child(fill)
	return stage


func _add_shelf(stage: Node3D, w: float, y: float, d: float = 1.25, col_hex: String = "#554e44") -> void:
	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, 0.06, d)
	slab.mesh = bm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(col_hex)
	sm.roughness = 0.92
	slab.material_override = sm
	slab.position = Vector3(0.0, y - 0.03, 0.0)
	stage.add_child(slab)


func _add_divider(stage: Node3D, x: float, y: float, h: float) -> void:
	var post := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, h, 0.12)
	post.mesh = bm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("#d4a84a")
	sm.roughness = 0.6
	post.material_override = sm
	post.position = Vector3(x, y + h * 0.5, 0.25)
	stage.add_child(post)


func _add_label(stage: Node3D, text: String, at: Vector3, px := 0.0014, size := 30, col := Color(1, 1, 1, 1)) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = px
	l.fixed_size = true
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = col
	l.outline_size = 9
	l.outline_modulate = Color(0.07, 0.06, 0.06, 1.0)
	l.position = at
	stage.add_child(l)


func _capture(stage: Node3D, cam: Camera3D, res: Vector2i, filename: String) -> void:
	stage.add_child(cam)
	root.add_child(stage)
	cam.current = true
	DisplayServer.window_set_size(res)
	root.size = res
	# Let viewport resize and render cleanly over several frames.
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var abs_path := ProjectSettings.globalize_path(OUT_DIR.path_join(filename))
	img.save_png(abs_path)
	print("SAVED %s (%dx%d)" % [abs_path, img.get_width(), img.get_height()])
	root.remove_child(stage)
	stage.queue_free()
	await process_frame


# ------------------------------------------------------------------ Sheet 1: 48 Villagers (8 x 6)

func _render_sheet_48() -> void:
	var stage := _make_stage("#292d35", Vector3(-0.62, 0.48, 0.0))
	var roster := VillagerRosters.roster_48()
	const COLS := 8
	const ROWS := 6
	var pitch := Vector2(2.08, 2.65)
	var shelf_w := COLS * pitch.x + 0.5
	for r in ROWS:
		_add_shelf(stage, shelf_w, -r * pitch.y, 1.2)

	for i in roster.size():
		var p: Dictionary = roster[i]
		var look := NpcAssembler.look_for(p)
		var c := i % COLS
		var r := i / COLS
		var at := Vector3((c - (COLS - 1) * 0.5) * pitch.x, -r * pitch.y, 0.0)

		# Left: Front view (slight 9 deg yaw so nose/depth/props read crisply).
		var rig_f: VoxelRig = NpcAssembler.spawn(look, stage, {mat = _mat, glow = _glow, name = "V48_%d_F" % i})
		rig_f.position = at + Vector3(-0.44, 0.0, 0.0)
		rig_f.rotation.y = 0.16

		# Right: 3/4 back view (135 deg yaw so cloaks, back items, hair, hoods, and posture all read).
		var rig_b: VoxelRig = NpcAssembler.spawn(look, stage, {mat = _mat, glow = _glow, name = "V48_%d_B" % i})
		rig_b.position = at + Vector3(0.44, 0.0, 0.0)
		rig_b.rotation.y = 2.38

		var sub := "%s\n%s · %s" % [p.label, look.recipe.age_band, look.recipe.wealth]
		_add_label(stage, sub, at + Vector3(0.0, -0.32, 0.65), 0.00072, 26)

	var top_y := 2.30
	_add_label(stage, "M3 VILLAGERS — 48 DETERMINISTIC NPCs (10 CULTURES, 4 AGES, 4 WEALTH TIERS, 22 ROLES, WOUNDS*) — FRONT + 3/4 BACK",
			Vector3(0.0, top_y, 0.7), 0.00110, 34, Color("#f4e2b8"))

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var centre := Vector3(0.0, -(ROWS - 1) * pitch.y * 0.5 + 0.88, 0.0)
	cam.size = 17.5
	cam.far = 100.0
	cam.look_at_from_position(centre + Vector3(0.0, 1.3, 18.0), centre)
	await _capture(stage, cam, Vector2i(2400, 1800), "sheet_48_villagers.png")


# ------------------------------------------------------------------ Sheet 2: Family Row vs Strangers (2 x 8)

func _render_sheet_family() -> void:
	var stage := _make_stage("#2b303a", Vector3(-0.55, 0.42, 0.0))
	var families := VillagerRosters.roster_families()
	const COLS := 8
	var pitch := Vector2(1.85, 3.15)
	var shelf_w := COLS * pitch.x + 0.7

	for r in families.size():
		var fam: Dictionary = families[r]
		var y0 := -r * pitch.y
		_add_shelf(stage, shelf_w, y0, 1.3, "#5a5248")

		# Compute honest family distances to display right on the sheet header.
		var fam_looks: Array[NpcLook] = []
		for fp: Dictionary in fam.family:
			fam_looks.append(NpcAssembler.look_for(fp))
		var str_looks: Array[NpcLook] = []
		for sp: Dictionary in fam.strangers:
			str_looks.append(NpcAssembler.look_for(sp))
		var in_s := 0.0
		var in_n := 0
		for a in fam_looks.size():
			for b in range(a + 1, fam_looks.size()):
				in_s += NpcAssembler.family_distance(fam_looks[a], fam_looks[b])
				in_n += 1
		var out_s := 0.0
		var out_n := 0
		for fl in fam_looks:
			for sl in str_looks:
				out_s += NpcAssembler.family_distance(fl, sl)
				out_n += 1
		var hdr := "%s   [within-family dist %.3f vs strangers %.3f]" % [fam.title, in_s / float(in_n), out_s / float(out_n)]
		_add_label(stage, hdr, Vector3(0.0, y0 + 2.28, 0.7), 0.0014, 34, Color("#f4e2b8"))

		var row_specs: Array = []
		row_specs.append_array(fam.family)
		row_specs.append_array(fam.strangers)

		for c in row_specs.size():
			var p: Dictionary = row_specs[c]
			var look := NpcAssembler.look_for(p)
			var gap := 0.35 if c >= 6 else 0.0
			var x := (c - (COLS - 1) * 0.5) * pitch.x - 0.18 + gap
			var at := Vector3(x, y0, 0.0)

			# Front view + Front-3/4 view so faces, noses, jaws, freckles, hair, eyes all compare cleanly!
			var rig_f: VoxelRig = NpcAssembler.spawn(look, stage, {mat = _mat, glow = _glow, name = "Fam_%d_%d_F" % [r, c]})
			rig_f.position = at + Vector3(-0.38, 0.0, 0.0)
			rig_f.rotation.y = 0.0

			var rig_q: VoxelRig = NpcAssembler.spawn(look, stage, {mat = _mat, glow = _glow, name = "Fam_%d_%d_Q" % [r, c]})
			rig_q.position = at + Vector3(0.38, 0.0, 0.0)
			rig_q.rotation.y = -0.62

			var lbl_col := Color("#ffd27a") if c >= 6 else Color("#e8f4ff")
			var detail := "%s\n%s/%s/%s %s" % [p.label, look.slot(&"skin"), look.slot(&"hair"), look.feature(&"nose", &""), look.feature(&"jaw", &"")]
			_add_label(stage, detail, at + Vector3(0.0, -0.34, 0.68), 0.00105, 26, lbl_col)

		# Gold divider separating the 6 kin from the 2 unrelated same-culture strangers.
		var div_x := (5.5 - (COLS - 1) * 0.5) * pitch.x
		_add_divider(stage, div_x, y0, 2.05)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var centre := Vector3(0.0, -pitch.y * 0.5 + 0.95, 0.0)
	cam.size = 7.4
	cam.far = 100.0
	cam.look_at_from_position(centre + Vector3(0.0, 0.75, 16.0), centre)
	await _capture(stage, cam, Vector2i(2400, 1120), "sheet_family_row.png")


# ------------------------------------------------------------------ Sheet 3: Walk, Sit & Age Posture Verification

func _render_sheet_poses() -> void:
	var stage := _make_stage("#282c34", Vector3(-0.58, 0.55, 0.0))
	var roster := VillagerRosters.roster_48()
	# 8 representative figures: child, baker (dress+apron), elder innkeep (stoop+belly),
	# clan bard (kilt+plaid+lute), fen noble (collar), steppe guard (tabard+sling), well scholar (robe+cloak), forge smith (leather apron).
	var picks := [3, 1, 2, 16, 24, 27, 31, 44]
	var pitch := Vector2(2.85, 2.85)
	const COLS := 4
	const ROWS := 2
	for r in ROWS:
		_add_shelf(stage, COLS * pitch.x + 0.5, -r * pitch.y, 1.5, "#544c42")

	var bench_mat := StandardMaterial3D.new()
	bench_mat.albedo_color = Color("#7a5534")
	bench_mat.roughness = 0.9

	for i in picks.size():
		var p: Dictionary = roster[picks[i]]
		var look := NpcAssembler.look_for(p)
		var c := i % COLS
		var r := i / COLS
		var at := Vector3((c - (COLS - 1) * 0.5) * pitch.x, -r * pitch.y, 0.0)

		# 1) Rest posture (side-3/4 view so elder stoop / child upright / sling show clearly).
		var r_rest: VoxelRig = NpcAssembler.spawn(look, stage, {mat = _mat, glow = _glow, name = "Pose_%d_Rest" % i})
		r_rest.position = at + Vector3(-0.85, 0.0, 0.0)
		r_rest.rotation.y = 0.78

		# 2) Mid-walk stride (full leg swing + opposite arm swing).
		var r_walk: VoxelRig = NpcAssembler.spawn(look, stage, {mat = _mat, glow = _glow, name = "Pose_%d_Walk" % i})
		r_walk.position = at + Vector3(0.0, 0.0, 0.0)
		r_walk.rotation.y = 0.85
		var wanim := RigAnimator.new(_style)
		wanim.speed = 1.7
		var wpose := {}
		for _k in 9:
			wpose = NpcAssembler.apply_posture(wanim.evaluate(0.11), look, false)
		r_walk.set_pose(wpose)

		# 3) Seated pose on an exact SCALE.md §6 7-voxel tall x 4-voxel deep wooden bench.
		var r_sit: VoxelRig = NpcAssembler.spawn(look, stage, {mat = _mat, glow = _glow, name = "Pose_%d_Sit" % i})
		r_sit.position = at + Vector3(0.85, 0.0, 0.0)
		r_sit.rotation.y = 0.78
		var sanim := RigAnimator.new(_style)
		sanim.sit = &"sit"
		var spose := {}
		for _k in 20:
			spose = NpcAssembler.apply_posture(sanim.evaluate(0.1), look, true, 7.0)
		r_sit.set_pose(spose)
		# Place a true SCALE.md 7-voxel tall x 4-voxel deep wooden bench (top at y = 7v, z in [-6.5v, -2.5v] local).
		var bench_root := Node3D.new()
		bench_root.position = at + Vector3(0.85, 0.0, 0.0) - Vector3(sin(0.78), 0.0, cos(0.78)) * (4.5 * S)
		bench_root.rotation.y = 0.78
		var top_slab := MeshInstance3D.new()
		var tmesh := BoxMesh.new()
		tmesh.size = Vector3(11.0 * S, 1.0 * S, 4.0 * S)
		top_slab.mesh = tmesh
		top_slab.material_override = bench_mat
		top_slab.position = Vector3(0.0, 6.5 * S, 0.0)
		bench_root.add_child(top_slab)
		for lx: float in [-4.0 * S, 4.0 * S]:
			var leg := MeshInstance3D.new()
			var lmesh := BoxMesh.new()
			lmesh.size = Vector3(1.4 * S, 6.0 * S, 3.6 * S)
			leg.mesh = lmesh
			leg.material_override = bench_mat
			leg.position = Vector3(lx, 3.0 * S, 0.0)
			bench_root.add_child(leg)
		stage.add_child(bench_root)

		var lbl := "%s (%s) — rest / walk / sit" % [p.label, look.recipe.posture]
		_add_label(stage, lbl, at + Vector3(0.0, -0.28, 0.75), 0.0011, 28)

	_add_label(stage, "M3 VILLAGERS — GAME/RIG COMPATIBILITY: REST POSTURE / MID-WALK / SEATED ON BENCH",
			Vector3(0.0, 2.25, 0.8), 0.0013, 34, Color("#f4e2b8"))

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var centre := Vector3(0.0, -pitch.y * 0.5 + 0.9, 0.0)
	cam.size = 6.9
	cam.far = 100.0
	cam.look_at_from_position(centre + Vector3(0.0, 0.9, 16.0), centre)
	await _capture(stage, cam, Vector2i(2200, 1200), "sheet_walk_sit_poses.png")
