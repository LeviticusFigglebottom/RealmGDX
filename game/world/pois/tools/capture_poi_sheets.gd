extends SceneTree
## Pictures of the places of interest (docs/cloud/l/pois/): per kind a sheet of six builds side by side (seeds,
## layouts, states, lands differ), rendered as real frames. Run under a display (xvfb on the cloud box):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##     --script res://world/pois/tools/capture_poi_sheets.gd
## REALM_POI_KINDS=watchtower,shipwreck limits the kinds; REALM_POI_OUT sets the folder (default docs/cloud/l/pois).

const G := preload("res://world/pois/setpieces/poi_setpiece_grammar.gd")
const TILE := Vector2i(520, 330)
const LANDS := [["temperate_meadow", "hearthfolk"], ["taiga", "fjordfolk"], ["desert_dunes", "wellfolk"],
	["highland_moor", "clanfolk"], ["fen", "fenfolk"], ["blighted_land", "goblin_warren"], ["steppe", "steppe_riders"],
	["mixed_forest", "imperial"]]
const STATES := ["ruined", "intact", "occupied", "abandoned", "ruined", "occupied"]

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _queue: Array = []
var _cur: Dictionary = {}
var _wait := 0
var _sheet: Image
var _stage: Node3D
var _cam: Camera3D
var _out := ""
var _log: Array = []


func _initialize() -> void:
	_out = OS.get_environment("REALM_POI_OUT")
	if _out == "":
		_out = ProjectSettings.globalize_path("res://").path_join("../docs/cloud/l/pois")
	DirAccess.make_dir_recursive_absolute(_out)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/voxel.gdshader")
	_mat.set_shader_parameter(&"conditions", 0.0)
	_mat.set_shader_parameter(&"sky_floor", 0.48)
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/voxel_glow.gdshader")
	var only := OS.get_environment("REALM_POI_KINDS")
	var kinds: Array = G.index()
	for kind: String in kinds:
		if only != "" and kind not in only.split(","):
			continue
		var layouts: Array = G.layout_ids(kind)
		for n in 6:
			var land: Array = LANDS[(n + kinds.find(kind)) % LANDS.size()]
			_queue.append({"kind": kind, "tile": n, "spec": {"kind": kind, "layout": layouts[n % layouts.size()],
				"state": STATES[n], "seed": 4100 + n * 97 + kinds.find(kind) * 13, "biome": land[0], "culture": land[1],
				"gore": "low", "era": "old_kingdom", "cause": "",
				"extras": {"span_half": 10.0, "deck_m": 0.5, "drop_m": 2.5}}})
	var root3 := Node3D.new()
	root.add_child(root3)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	root3.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.72)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	root3.add_child(we)
	_cam = Camera3D.new()
	root3.add_child(_cam)
	_cam.current = true
	_stage = Node3D.new()
	root3.add_child(_stage)
	root.get_viewport().size = Vector2i(1120, 720)


func _process(_dt: float) -> bool:
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			_grab()
		return false
	if _queue.is_empty():
		print("capture_poi_sheets: done")
		for l: String in _log:
			print(l)
		return true
	_cur = _queue.pop_front()
	if int(_cur["tile"]) == 0:
		_sheet = Image.create(TILE.x * 3, TILE.y * 2, false, Image.FORMAT_RGB8)
	_build(_cur["spec"])
	_wait = 6
	return false


func _build(spec: Dictionary) -> void:
	for ch in _stage.get_children():
		ch.queue_free()
	var pf := G.prefab(spec)
	var bj := PoiStyle.biome_json(String(spec["biome"]))
	var top := String(((bj.get("palette", {}) as Dictionary).get("roles", {}) as Dictionary).get("top", "grass"))
	var hx: Array = PoiStyle.group_hexes(top, bj)
	var gc := (Color.html(String(hx[0])) if not hx.is_empty() else Color(0.35, 0.45, 0.25)).lerp(Color(0.42, 0.42, 0.38), 0.35)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = gc
	gm.roughness = 1.0
	if String(spec["kind"]) == "old_bridge":
		# Two banks and the river between them, as the bridge stands in the region.
		var span := float((spec["extras"] as Dictionary)["span_half"]) - 4.0
		for side: float in [-1.0, 1.0]:
			var bank := MeshInstance3D.new()
			var bm := PlaneMesh.new()
			bm.size = Vector2(30, 60)
			bank.mesh = bm
			bank.position = Vector3(side * (span + 15.0), 0.0, 0.0)
			bank.material_override = gm
			_stage.add_child(bank)
		var water := MeshInstance3D.new()
		var wm := PlaneMesh.new()
		wm.size = Vector2(span * 2.0 + 2.0, 60)
		water.mesh = wm
		water.position = Vector3(0, -1.6, 0)
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(0.16, 0.32, 0.38)
		wmat.roughness = 0.2
		water.material_override = wmat
		_stage.add_child(water)
		var bed := MeshInstance3D.new()
		var bdm := BoxMesh.new()
		bdm.size = Vector3(span * 2.0 + 2.0, 0.2, 60)
		bed.mesh = bdm
		bed.position = Vector3(0, -3.2, 0)
		bed.material_override = gm
		_stage.add_child(bed)
	else:
		var ground := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(60, 60)
		ground.mesh = pm
		ground.material_override = gm
		_stage.add_child(ground)
	var mi := MeshInstance3D.new()
	var msh: ArrayMesh = pf["mesh"]
	mi.mesh = msh
	for si in msh.get_surface_count():
		mi.set_surface_override_material(si, _glow if msh.surface_get_name(si) == "glow" else _mat)
	_stage.add_child(mi)
	var size: Vector3 = pf["size"]
	var r := maxf(maxf(size.x, size.z) * 0.55, size.y * 0.7) + 1.5
	var target := Vector3(0, size.y * 0.18, 0)
	_cam.fov = 50.0
	_cam.look_at_from_position(target + Vector3(r * 0.85, r * 0.75, r * 1.05), target, Vector3.UP)
	_log.append("%s tile %d: %s/%s/%s %s+%s seed %d  grow %.0f ms  palette %d  %s" % [spec["kind"], _cur["tile"], spec["kind"],
		spec["layout"], spec["state"], spec["biome"], spec["culture"], spec["seed"], pf["grow_ms"], pf["palette_ids"], JSON.stringify(pf["counts"])])


func _grab() -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
	var n := int(_cur["tile"])
	_sheet.blit_rect(img, Rect2i(Vector2i.ZERO, TILE), Vector2i((n % 3) * TILE.x, (n / 3) * TILE.y))
	if n == 5:
		var p := _out.path_join("sheet_%s.png" % String(_cur["kind"]))
		var ok := _sheet.save_png(p)
		print("saved %s (%s)" % [p, error_string(ok)])
