extends Node3D
## Contact sheets for the content generators (GAME_PLAN §4.11, STYLE_RULES §12 "new content is guarded
## by contact sheets"). Capture with tools/capture.gd:
##   godot --path game --fixed-fps 30 --resolution 3000x1700 --script res://tools/capture.gd -- \
##       res://scenes/test/contact_sheet.tscn <out.png> 3 cottages [view=back] [seed=1000]
## Modes: `cottages` = 24 lots (8 x 3) (cell 0 the reference plan, then BuildingPlan.generate(seed + i) on the town
##        palette, culture picked by seed), seen from the street at a steep three-quarter angle with a
##        row gap wide enough that no house hides the one behind; `view=back` looks from the north.
##        `villagers` = 36 villagers (cell 0 the reference look, then NpcLook.generate(seed + i)), each
##        shown from the front and from a three-quarter back view, labelled by seed.

const S := 1.0 / 16.0                 # metres per voxel (Barony scale)
const COLS := 8
const ROWS := 3
const CELL := Vector2i(140, 192)      # cottage lot, voxels (x along the street, z deep)
const FRONT := 100                    # z of the main front wall's line inside a lot (wings/porches go south)
const GROUND := 8                      # top of the lot's ground slab (voxels)
const HEIGHT := 184
const ELEV := 1.0                      # camera elevation (rad, ~57 deg): roofs and facades both read
const AZIM := 0.0                     # camera azimuth off the street axis: one gable shows
const VCOLS := 9
const VROWS := 4

var mode := &"cottages"
var view := &"front"
var seed_base := 1000
var focus := -1                        # focus=<cell>: a close look at one cell (inspection)
var _mat: ShaderMaterial
var _glow: ShaderMaterial
var plans: Array = []                  # what was built, for the report (seed + summary per cell)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "cottages" or a == "villagers":
			mode = StringName(a)
		elif a.begins_with("seed="):
			seed_base = int(a.substr(5))
		elif a.begins_with("focus="):
			focus = int(a.substr(6))
		elif a.begins_with("view="):
			view = StringName(a.substr(5))
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/voxel.gdshader")
	_mat.set_shader_parameter(&"conditions", 0.0)
	_mat.set_shader_parameter(&"sky_occlusion", 0.0)
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_environment()
	if mode == &"villagers":
		_villagers()
	else:
		_cottages()


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#a9c3d6") if mode == &"cottages" else Color("#2c2f36")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b8c4d4")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	# Afternoon sun from the camera's side, so the faces we look at are lit (front or back sheet).
	var back := view == &"back"
	sun.rotation = Vector3(-0.95, (0.55 if not back else 0.55 + PI) if mode == &"cottages" else 0.45, 0.0)
	sun.light_energy = 1.1
	sun.light_color = Color("#fff2dc")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	add_child(sun)


func _add_mesh(mesh: ArrayMesh, at: Vector3, yaw := 0.0) -> void:
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, _glow if mesh.surface_get_name(i) == "glow" else _mat)
	mi.position = at
	mi.rotation.y = yaw
	add_child(mi)


func _label(text: String, at: Vector3, px := 0.0016, size := 40) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = px
	l.fixed_size = true                # same on-screen size everywhere (orthographic sheet)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true             # never hidden behind a roof
	l.modulate = Color(1, 1, 1, 1)
	l.outline_size = 10
	l.outline_modulate = Color(0.08, 0.07, 0.06, 1)
	l.position = at
	add_child(l)


# ---------- cottages ----------

func _cottages() -> void:
	var pal := VoxelPalette.new(&"town")
	var vol := VoxelVolume.new()
	var size := Vector3i(COLS * CELL.x, HEIGHT, ROWS * CELL.y)
	vol.create(size)
	pal.apply_to(vol)
	# Lots: a grass slab with a dirt margin so the cells read as a grid.
	for r in ROWS:
		for c in COLS:
			var x0 := c * CELL.x
			var z0 := r * CELL.y
			vol.fill_box(Vector3i(x0, 0, z0), Vector3i(x0 + CELL.x - 1, GROUND - 1, z0 + CELL.y - 1), pal.groups[&"dirt"][1])
			for z in range(z0 + 2, z0 + CELL.y - 2):
				for x in range(x0 + 2, x0 + CELL.x - 2):
					vol.set_voxel(x, GROUND, z, pal.ppick(&"grass", x, GROUND, z, 9.0))
	var t := Time.get_ticks_msec()
	var back := view == &"back"
	for i in COLS * ROWS:
		var plan := BuildingPlan.from_reference_cottage() if i == 0 else BuildingPlan.generate(seed_base + i, {}, pal)
		var c := i % COLS
		var r := i / COLS
		var ox := c * CELL.x + (CELL.x - plan.length_x()) / 2
		var oz := r * CELL.y + FRONT - plan.length_z()
		var origin := Vector3i(ox, GROUND + 1, oz)
		CottageBuilder.new(vol, pal, plan, origin).build()
		plans.append({cell = i, seed = plan.seed, plan = plan.to_dict()})
		var tag := "reference" if i == 0 else "%d %s
%s" % [plan.seed, plan.culture, _storey_tag(plan)]
		var lz := r * CELL.y + (CELL.y - 14 if not back else 10)
		_label(tag, Vector3(c * CELL.x + CELL.x / 2.0, GROUND + 3, lz) * S, 0.0011, 28)
	print("SHEET cottages built %d in %d ms" % [COLS * ROWS, Time.get_ticks_msec() - t])
	for cz in range(0, size.z, 128):
		for cx in range(0, size.x, 128):
			_add_mesh(vol.build_mesh(Vector2i(cx, cz), Vector2i(mini(cx + 128, size.x), mini(cz + 128, size.z)), S, Vector3.ZERO), Vector3.ZERO)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 41.0
	cam.far = 600.0
	var centre := Vector3(size.x / 2.0, 40, size.z / 2.0) * S
	if focus >= 0:
		cam.size = 13.0
		centre = Vector3((focus % COLS + 0.5) * CELL.x, 50, (focus / COLS) * CELL.y + FRONT - 30) * S
	var az := AZIM + (PI if back else 0.0)
	var dir := Vector3(sin(az) * cos(ELEV), sin(ELEV), cos(az) * cos(ELEV))
	cam.position = centre + dir * 200.0
	add_child(cam)
	cam.look_at(centre)


static func _storey_tag(p: BuildingPlan) -> String:
	var s := "1st" if p.storeys == 1.0 else ("1.5st" if p.storeys == 1.5 else "2st")
	var extra: PackedStringArray = []
	if p.jetty_s() > 0:
		extra.append("jetty")
	if not p.wing.is_empty():
		extra.append("wing")
	if not p.lean_to.is_empty():
		extra.append("lean-to")
	if not p.porch.is_empty():
		extra.append("porch")
	if not p.dormers.is_empty():
		extra.append("dormer")
	return s + (" " + "/".join(extra) if not extra.is_empty() else "")


# ---------- villagers ----------

func _villagers() -> void:
	# Rows are stacked vertically (each on its own thin shelf) rather than receding in depth, so no figure
	# hides another at any camera elevation.
	var pal := VoxelPalette.new(&"people")
	var pitch := Vector2(1.6, 2.75)          # metres between pairs (x) and shelves (y)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("#5a5348")
	for r in VROWS:
		var slab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(VCOLS * pitch.x + 0.2, 0.06, 1.2)
		slab.mesh = bm
		slab.material_override = sm
		slab.position = Vector3(0, -0.03 - r * pitch.y, 0)
		add_child(slab)
	var t := Time.get_ticks_msec()
	for i in VCOLS * VROWS:
		var look := NpcLook.from_reference_villager() if i == 0 else NpcLook.generate(seed_base + i, pal)
		var v := VillagerBuilder.new(pal, look).build()
		var s := v.get_size()
		var c := i % VCOLS
		var r := i / VCOLS
		var at := Vector3((c - (VCOLS - 1) / 2.0) * pitch.x, -r * pitch.y, 0.0)
		var mesh := v.build_mesh(Vector2i.ZERO, Vector2i(s.x, s.z), S, -Vector3(s.x / 2.0, 0, s.z / 2.0))
		_add_mesh(mesh, at + Vector3(-0.38, 0, 0))                 # front
		_add_mesh(mesh, at + Vector3(0.38, 0, 0), PI - 0.7)        # three-quarter back
		_label("ref" if i == 0 else str(look.seed), at + Vector3(0, -0.28, 0.6), 0.0016, 30)
		plans.append({cell = i, seed = look.seed, look = look.to_dict()})
	print("SHEET villagers built %d in %d ms" % [VCOLS * VROWS, Time.get_ticks_msec() - t])
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 11.6
	cam.far = 100.0
	var centre := Vector3(0, -(VROWS - 1) * pitch.y / 2.0 + 0.55, 0)
	cam.position = centre + Vector3(0.0, 3.0, 12.0)
	add_child(cam)
	cam.look_at(centre)
