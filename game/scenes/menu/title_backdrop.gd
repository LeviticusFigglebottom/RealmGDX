extends Control
## The title screen's backdrop (docs/UI_GODOT_AUDIT_SPEC.md S01): the Belorgard village green, live.
##
## The voxels are a crop of the real stamped hamlet (`backdrop/title_backdrop.res`, written by
## `tools/bake_title_backdrop.gd`), meshed here by the same `VoxelVolume.build_mesh` the hamlet scene uses and lit at
## a late-afternoon hour. The camera is placed from the settlement's own anchors (road spawn, green centre) and its
## heightmap, and every pose it can drift through is checked against the voxels before it is accepted: eye above
## the ground, nothing solid near the lens, a clear line across the green. If the crop cannot be loaded or no pose
## passes, the painted dusk valley still is shown instead (it is always drawn underneath), never an empty frame.
##
## Per-instance; no singletons; no input.

const CraftT := preload("res://world/grammar/voxel_craft.gd")
const BakeT := preload("res://scenes/menu/backdrop/title_backdrop_bake.gd")
const BAKE_PATH := "res://scenes/menu/backdrop/title_backdrop.res"
const S := 1.0 / 16.0
const CHUNK := 256
## Eye heights above the local ground that are tried, metres (first that passes with the best view wins).
const EYE_HEIGHTS: Array[float] = [2.3, 2.7, 3.2, 1.9]
## Half-width of the side-to-side drift, metres (halved, then dropped, if the full sweep does not pass).
const SWAY_M := 1.3
## No voxel may sit inside this radius of the lens, metres.
const LENS_CLEAR_M := 0.7
## The line toward the green must be empty for at least this far, metres.
const VIEW_CLEAR_M := 5.0
const SWAY_PERIOD_S := 46.0
## The frame budget (docs/visual-audit/BASELINE.md section 5). A mesh surface costs one draw call, plus one for
## each sun-shadow split it falls in, so the backdrop is a few large meshes and only the near ones cast.
const DRAW_CALL_BUDGET := 350
const SHADOW_SPLITS := 2
const SHADOW_DISTANCE_M := 48.0
## A chunk farther than the shadow distance plus this cannot throw a shadow into the shadowed range
## (the tallest roof is about 12 m and the sun stands 31 degrees up: a 20 m shadow).
const SHADOW_CASTER_MARGIN_M := 24.0

## Set before the node enters the tree. False keeps the painted still (headless runs, `enable_backdrop` off).
var want_live: bool = true
## Tests only: built without a window too, as a player has it (test_title_as_seen.gd).
static var live_without_window := false
## 0 stops the drift (reduced motion).
var motion_scale: float = 1.0

var live: bool = false
var status: String = "still"
## What the placement found: eye, target, sway, clear distance, candidates tried.
var camera_report: Dictionary = {}
## The most draw calls the 3D backdrop can cost in a frame, counted from what was built: every surface once, every
## shadow-casting surface once more per sun split, the meadow, the two hill rings and the sky. Kept at or under
## DRAW_CALL_BUDGET by turning casters off, farthest first.
var draw_call_bound: int = 0
var mesh_surfaces: int = 0
var shadow_caster_surfaces: int = 0

var _svc: SubViewportContainer = null
var _svp: SubViewport = null
var _world_root: Node3D = null
var _cam: Camera3D = null
var _eye := Vector3.ZERO
var _target := Vector3.ZERO
var _right := Vector3.RIGHT
var _sway := 0.0
var _anim_t := 0.0
var _torn_down := false

# Placement scratch (released once the camera is placed).
var _vol: VoxelVolume = null
var _size := Vector3i.ZERO
var _ground := PackedInt32Array()
var _anchor := Vector3.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if want_live and _seen():
		build_live()


func _exit_tree() -> void:
	teardown()


## Frees the 3D world at once (zero orphans); the still stays.
func teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	_let_go()


## Behind a journey the title is hidden, and its settlement is 220 MB on the card that nobody sees: it goes a few seconds after the
## title does and is built again when the title comes back.
const HIDDEN_KEEP_S := 5.0

func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or _torn_down or not is_inside_tree():
		return
	if not is_visible_in_tree():
		if live:
			get_tree().create_timer(HIDDEN_KEEP_S, true, false, true).timeout.connect(func() -> void:
				if live and is_inside_tree() and not is_visible_in_tree():
					_let_go()
					status = "still: let go behind a journey"
					queue_redraw())
	elif want_live and not live and _seen():
		build_live()


static func _seen() -> bool:
	return live_without_window or DisplayServer.get_name() != "headless"


func _let_go() -> void:
	live = false
	_vol = null
	_cam = null
	for n: Node in [_world_root, _svp, _svc]:
		if n != null and is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_world_root = null
	_svp = null
	_svc = null


## Builds the live settlement. Returns true when a checked camera pose was found and the viewport is showing.
## Safe to call headless (the meshes and the placement are built; nothing is rendered).
func build_live() -> bool:
	if live or _torn_down:
		return live
	if not ResourceLoader.exists(BAKE_PATH):
		status = "still: no baked crop at %s" % BAKE_PATH
		return false
	var bake := ResourceLoader.load(BAKE_PATH) as BakeT
	if bake == null or bake.size.x <= 0 or bake.voxels_zstd.is_empty():
		status = "still: baked crop unreadable"
		return false
	if not ClassDB.class_exists(&"VoxelVolume"):
		status = "still: VoxelVolume extension missing"
		return false
	var pal := HamletPalette.new()
	if (pal.get("_entries") as Array).size() != bake.palette_entries:
		status = "still: palette changed since the crop was baked (re-run tools/bake_title_backdrop.gd)"
		return false
	var raw := bake.voxels_zstd.decompress(bake.raw_size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != bake.size.x * bake.size.y * bake.size.z:
		status = "still: baked crop has the wrong size"
		return false
	_size = bake.size
	_ground = bake.ground
	_vol = VoxelVolume.new()
	_vol.create(_size)
	pal.apply_to(_vol)
	_vol.set_data(raw)
	raw = PackedByteArray()
	var gc := bake.green_centre
	_anchor = Vector3(float(gc.x), float(_gh(gc.x, gc.z) + 1), float(gc.z))

	if not _place_camera(bake):
		status = "still: no camera pose passed the clearance checks"
		_vol = null
		return false

	_build_viewport()
	_build_meshes()
	_build_surroundings(bake)
	_build_light(bake)
	_cam = Camera3D.new()
	_cam.name = "TitleBackdropCamera"
	_cam.fov = 50.0
	_cam.near = 0.12
	_cam.far = 260.0
	_cam.current = true
	_world_root.add_child(_cam)
	_vol = null
	live = true
	status = "live: %s" % bake.source
	_pose_camera(0.0)
	queue_redraw()
	return true


# ------------------------------------------------------------------ voxel probes (crop-local voxel units)

func _gh(x: int, z: int) -> int:
	return _ground[clampi(z, 0, _size.z - 1) * _size.x + clampi(x, 0, _size.x - 1)]


func _to_world(v: Vector3) -> Vector3:
	return (v - _anchor) * S


func _filled(v: Vector3) -> bool:
	var x := floori(v.x)
	var y := floori(v.y)
	var z := floori(v.z)
	if x < 0 or y < 0 or z < 0 or x >= _size.x or y >= _size.y or z >= _size.z:
		return false
	return _vol.get_voxel(x, y, z) != 0


## Highest ground within `r` voxels of a column (so the eye clears a bank beside it, not only the cell under it).
func _ground_near(x: float, z: float, r: int) -> int:
	var hi := -1
	for dz in range(-r, r + 1, 4):
		for dx in range(-r, r + 1, 4):
			hi = maxi(hi, _gh(floori(x) + dx, floori(z) + dz))
	return hi


func _lens_clear(eye: Vector3) -> bool:
	var r := int(ceil(LENS_CLEAR_M / S))
	for dy in range(-r, r + 1, 2):
		for dz in range(-r, r + 1, 2):
			for dx in range(-r, r + 1, 2):
				if _filled(eye + Vector3(dx, dy, dz)):
					return false
	return true


## Voxels of empty space from `eye` toward `target` (stops at the first filled voxel or at `target`).
func _clear_run(eye: Vector3, target: Vector3) -> float:
	var d := target - eye
	var n := int(d.length())
	if n <= 0:
		return 0.0
	var step := d / float(n)
	var p := eye
	for i in n:
		p += step
		if _filled(p):
			return float(i)
	return float(n)


## One pose passes when the eye is inside the crop, at least 1.5 m above the ground around it, with nothing in
## the lens radius and an empty line toward the green. Returns the clear distance in voxels, or -1.
func _pose_score(eye: Vector3, target: Vector3) -> float:
	if eye.x < 8.0 or eye.z < 8.0 or eye.x > float(_size.x - 8) or eye.z > float(_size.z - 8) or eye.y > float(_size.y - 2):
		return -1.0
	if eye.y < float(_ground_near(eye.x, eye.z, 12) + 1) + 1.5 / S:
		return -1.0
	if not _lens_clear(eye):
		return -1.0
	var run := _clear_run(eye, target)
	if run < VIEW_CLEAR_M / S:
		return -1.0
	return run


func _place_camera(bake: BakeT) -> bool:
	var sp := Vector3(bake.spawn_road)
	var gc := Vector3(bake.green_centre)
	var fwd := Vector3(gc.x - sp.x, 0.0, gc.z - sp.z)
	if fwd.length() < 1.0:
		fwd = Vector3(0.0, 0.0, 1.0)
	fwd = fwd.normalized()
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	# Look across the green to the houses behind it, a little below eye level.
	var tgt_xz := gc + fwd * (5.0 / S)
	var target := Vector3(tgt_xz.x, float(_gh(int(gc.x), int(gc.z)) + 1) + 1.5 / S, tgt_xz.z)
	var best := -1.0
	var best_eye := Vector3.ZERO
	var best_sway := 0.0
	var tried := 0
	for sway_m: float in [SWAY_M, SWAY_M * 0.5, 0.0]:
		var sway_v := sway_m / S
		for back: float in [0.0, 1.5, 3.0, -1.5, -3.0, 4.5]:
			for side: float in [0.0, 1.5, -1.5, 3.0, -3.0]:
				var base := sp - fwd * (back / S) + right * (side / S)
				for h: float in EYE_HEIGHTS:
					tried += 1
					var gy := float(_ground_near(base.x, base.z, int(sway_v) + 12) + 1)
					var eye := Vector3(base.x, gy + h / S, base.z)
					var worst := INF
					for k: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
						var sc := _pose_score(eye + right * (sway_v * k), target)
						worst = minf(worst, sc)
						if sc < 0.0:
							break
					if worst < 0.0:
						continue
					# Prefer the long view; among equals, the pose nearest the road anchor at the first height.
					var score := worst - (absf(back) + absf(side)) * 2.0 - absf(h - EYE_HEIGHTS[0]) * 6.0
					if score > best:
						best = score
						best_eye = eye
						best_sway = sway_v
		if best >= 0.0:
			break
	if best < 0.0:
		# Last resort: a still overlook above everything near the road anchor.
		var top := 0
		for dz in range(-40, 41, 4):
			for dx in range(-40, 41, 4):
				top = maxi(top, int(_vol.get_column_top(clampi(int(sp.x) + dx, 0, _size.x - 1), clampi(int(sp.z) + dz, 0, _size.z - 1))))
		var eye := Vector3(sp.x, float(top) + 3.0 / S, sp.z)
		tried += 1
		if eye.y > float(_size.y - 2) and not _filled(eye):
			eye.y = float(_size.y) + 1.0 / S
		if _lens_clear(eye):
			best = 0.0
			best_eye = eye
			best_sway = 0.0
	if best < 0.0:
		camera_report = {ok = false, tried = tried}
		return false
	_eye = _to_world(best_eye)
	_target = _to_world(target)
	_right = right
	_sway = best_sway * S
	camera_report = {
		ok = true, tried = tried, eye = _eye, target = _target, sway_m = _sway,
		eye_above_ground_m = (best_eye.y - float(_gh(int(best_eye.x), int(best_eye.z)) + 1)) * S,
		clear_view_m = _clear_run(best_eye, target) * S,
		forward = fwd,
	}
	return true


# ------------------------------------------------------------------ the world

func _build_viewport() -> void:
	_svc = SubViewportContainer.new()
	_svc.name = "TitleBackdropViewportContainer"
	_svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: the title backdrop's 3D viewport
	_svc.stretch = true
	_svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_svc)
	_svp = SubViewport.new()
	_svp.name = "TitleBackdropViewport"
	_svp.own_world_3d = true
	_svp.transparent_bg = false
	_svp.msaa_3d = Viewport.MSAA_2X
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_svc.add_child(_svp)
	_world_root = Node3D.new()
	_world_root.name = "TitleBackdropWorld"
	_svp.add_child(_world_root)


func _build_meshes() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.96
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var chunks: Array[Rect2i] = []
	for z in range(0, _size.z, CHUNK):
		for x in range(0, _size.x, CHUNK):
			chunks.append(Rect2i(x, z, mini(CHUNK, _size.x - x), mini(CHUNK, _size.z - z)))
	var meshes: Array = []
	meshes.resize(chunks.size())
	var vol := _vol
	var off := -_anchor
	CraftT.mark_cover(vol)            # once, here: the tasks share the volume and only read it
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var cr := chunks[i]
		meshes[i] = CraftT.mesh_of(vol, cr.position, cr.end, S, off),       # runs of equal faces as one: the same picture
		chunks.size(), -1, true, "title backdrop meshes")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var holder := Node3D.new()
	holder.name = "TitleBackdropVoxels"
	_world_root.add_child(holder)
	mesh_surfaces = 0
	var casters: Array = []   # [distance from the eye in metres, MeshInstance3D, surfaces]
	var reach := SHADOW_DISTANCE_M + SHADOW_CASTER_MARGIN_M + _sway
	for i in meshes.size():
		var m: ArrayMesh = meshes[i]
		if m == null or m.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		for si in m.get_surface_count():
			mi.set_surface_override_material(si, glow if m.surface_get_name(si) == "glow" else mat)
		holder.add_child(mi)
		mesh_surfaces += m.get_surface_count()
		# Distance on the ground plane from the eye to this chunk's footprint.
		var cr := chunks[i]
		var x0 := (float(cr.position.x) - _anchor.x) * S
		var z0 := (float(cr.position.y) - _anchor.z) * S
		var x1 := (float(cr.end.x) - _anchor.x) * S
		var z1 := (float(cr.end.y) - _anchor.z) * S
		var dx := maxf(maxf(x0 - _eye.x, _eye.x - x1), 0.0)
		var dz := maxf(maxf(z0 - _eye.z, _eye.z - z1), 0.0)
		var dist := Vector2(dx, dz).length()
		if dist <= reach:
			casters.append([dist, mi, m.get_surface_count()])
		else:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Fixed costs: the meadow, two hill rings and the sky.
	var fixed := 4
	casters.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	shadow_caster_surfaces = 0
	for c: Array in casters:
		shadow_caster_surfaces += int(c[2])
	while not casters.is_empty() and mesh_surfaces + fixed + SHADOW_SPLITS * shadow_caster_surfaces > DRAW_CALL_BUDGET:
		var far: Array = casters.pop_back()
		(far[1] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shadow_caster_surfaces -= int(far[2])
	draw_call_bound = mesh_surfaces + fixed + SHADOW_SPLITS * shadow_caster_surfaces
	camera_report["draw_call_bound"] = draw_call_bound
	camera_report["mesh_surfaces"] = mesh_surfaces
	camera_report["shadow_caster_surfaces"] = shadow_caster_surfaces


## Meadow beyond the crop and a ring of far hills, so the crop's edge is never a cliff against the sky.
func _build_surroundings(_bake: BakeT) -> void:
	var lo := 1 << 30
	for x in range(0, _size.x, 16):
		for z: int in [0, _size.z - 1]:
			lo = mini(lo, _gh(x, z))
	for z in range(0, _size.z, 16):
		for x: int in [0, _size.x - 1]:
			lo = mini(lo, _gh(x, z))
	var meadow := MeshInstance3D.new()
	meadow.name = "TitleBackdropMeadow"
	var plane := PlaneMesh.new()
	plane.size = Vector2(900.0, 900.0)
	meadow.mesh = plane
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.33, 0.43, 0.19)
	mm.roughness = 1.0
	meadow.material_override = mm
	meadow.position = Vector3(0.0, (float(lo) - _anchor.y) * S, 0.0)
	meadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(meadow)

	# Far wooded hills: two rings of narrow stepped columns (one MultiMesh each), heights from fixed sines, so
	# the horizon reads as rolling voxel ridges and never as a wall.
	for ring in 2:
		var count := 240 + 80 * ring
		var radius := 105.0 + 75.0 * float(ring)
		var width := TAU * radius / float(count) * 1.08
		var box := BoxMesh.new()
		box.size = Vector3(width, 1.0, 26.0)
		var mm_h := MultiMesh.new()
		mm_h.transform_format = MultiMesh.TRANSFORM_3D
		mm_h.mesh = box
		mm_h.instance_count = count
		for i in count:
			var a := TAU * float(i) / float(count)
			var hh := 7.0 + 4.5 * sin(a * 3.0 + 1.0 + float(ring)) + 2.6 * sin(a * 7.0 + 0.4) + 1.7 * sin(a * 13.0 + 2.0 * float(ring)) + 1.1 * sin(a * 29.0)
			hh = maxf(2.0, snappedf(hh * (1.0 + 0.9 * float(ring)), 0.5))
			var xf := Transform3D(Basis(Vector3.UP, -a + PI * 0.5).scaled(Vector3(1.0, hh, 1.0)),
				Vector3(cos(a) * radius, meadow.position.y + hh * 0.5 - 0.5, sin(a) * radius))
			mm_h.set_instance_transform(i, xf)
		var hill_mat := StandardMaterial3D.new()
		hill_mat.albedo_color = Color(0.20, 0.31, 0.17) if ring == 0 else Color(0.23, 0.32, 0.27)
		hill_mat.roughness = 1.0
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "TitleBackdropHills%d" % ring
		mmi.multimesh = mm_h
		mmi.material_override = hill_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world_root.add_child(mmi)


func _build_light(bake: BakeT) -> void:
	var fwd: Vector3 = camera_report.get("forward", Vector3(0, 0, 1))
	var env_n := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.27, 0.46, 0.78)
	sky_mat.sky_horizon_color = Color(0.96, 0.85, 0.68)
	sky_mat.ground_bottom_color = Color(0.22, 0.27, 0.18)
	sky_mat.ground_horizon_color = Color(0.80, 0.70, 0.52)
	sky_mat.sun_angle_max = 20.0
	sky_mat.sun_curve = 0.1
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.75
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.86, 0.82, 0.74)
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0026
	env.fog_sky_affect = 0.3
	env.fog_aerial_perspective = 0.4
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	env_n.environment = env
	_world_root.add_child(env_n)

	# Late afternoon: a low warm sun from behind the camera's shoulder, so the fronts across the green are lit.
	var sun := DirectionalLight3D.new()
	sun.name = "TitleBackdropSun"
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var travel := (fwd * 0.72 + right * 0.69).normalized() * cos(deg_to_rad(31.0)) + Vector3.DOWN * sin(deg_to_rad(31.0))
	sun.basis = Basis.looking_at(travel.normalized(), Vector3.UP)
	sun.light_color = Color(1.0, 0.90, 0.72)
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS   # SHADOW_SPLITS
	sun.directional_shadow_max_distance = SHADOW_DISTANCE_M
	sun.shadow_bias = 0.04
	_world_root.add_child(sun)

	for lp: Vector3 in bake.lamps:
		var l := OmniLight3D.new()
		l.position = _to_world(lp)
		l.light_color = Color(1.0, 0.80, 0.50)
		l.light_energy = 1.2
		l.omni_range = 5.0
		l.omni_attenuation = 1.45
		l.shadow_enabled = false
		_world_root.add_child(l)


func _pose_camera(t: float) -> void:
	if _cam == null or not is_instance_valid(_cam):
		return
	var k := sin(t * TAU / SWAY_PERIOD_S) * motion_scale
	# The whole sweep (k in -1..1) was checked at placement.
	_cam.look_at_from_position(_eye + _right * (_sway * k), _target - _right * (_sway * k * 0.35), Vector3.UP)


func _process(dt: float) -> void:
	if _torn_down or not is_visible_in_tree():
		return
	_anim_t += clampf(dt, 0.0, 0.1)
	if live:
		_pose_camera(_anim_t)
	elif DisplayServer.get_name() != "headless":
		queue_redraw()


# ------------------------------------------------------------------ the painted still (always underneath)

func _draw() -> void:
	if live:
		return
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return
	var sky_bands: Array[Color] = [Color("#0b101b"), Color("#101726"), Color("#162033"), Color("#1e273c"), Color("#2a2f43"),
		Color("#3c3544"), Color("#513d3f"), Color("#694a3c"), Color("#7c573f")]
	var horizon_y := h * 0.64
	var band_h := horizon_y / float(sky_bands.size())
	for i in range(sky_bands.size()):
		draw_rect(Rect2(0.0, float(i) * band_h, w, band_h + 2.0), sky_bands[i])
	var glow_c := Vector2(w * 0.68, horizon_y - 6.0)
	for gi in range(4):
		var gr := (150.0 + float(gi) * 78.0) * clampf(w / 1280.0, 0.75, 1.4)
		draw_circle(glow_c, gr, Color(0.88, 0.56, 0.30, 0.045 - float(gi) * 0.008))
	for si in range(56):
		var sx := float(MenuFormat.pick_index("menu:star:x:%d" % si, 1000)) / 1000.0 * w
		var sy := float(MenuFormat.pick_index("menu:star:y:%d" % si, 1000)) / 1000.0 * (horizon_y * 0.66)
		var twinkle := 0.72 + 0.28 * sin(_anim_t * 1.15 + float(si) * 0.73)
		draw_rect(Rect2(sx, sy, 2.0, 2.0), Color(0.96, 0.92, 0.82, (0.58 if (si % 3 == 0) else 0.34) * twinkle))
	var moon := Vector2(w * 0.72, h * 0.18)
	draw_circle(moon, 42.0, Color(0.92, 0.86, 0.70, 0.06))
	draw_circle(moon, 23.0, Color("#f2e5c2"))
	draw_circle(moon + Vector2(8.5, -4.0), 19.5, Color("#151e30"))
	var step_w := 24.0
	var cols := int(ceil(w / step_w)) + 1
	for ci in range(cols):
		var hh := 46.0 + float(MenuFormat.pick_index("menu:far:%d" % ci, 74))
		draw_rect(Rect2(float(ci) * step_w, horizon_y - hh, step_w + 1.0, h - horizon_y + hh), Color("#1c2231"))
	draw_rect(Rect2(0.0, horizon_y - 16.0, w, 46.0), Color(0.72, 0.62, 0.52, 0.055))
	for ci in range(cols):
		var dip := 42.0 * (1.0 - absf((float(ci) / float(maxi(1, cols - 1))) * 2.0 - 1.35))
		var hh := 60.0 - dip + float(MenuFormat.pick_index("menu:mid:%d" % ci, 34))
		draw_rect(Rect2(float(ci) * step_w, horizon_y + 20.0 - hh, step_w + 1.0, h - horizon_y + hh), Color("#16201e"))
	# A lit inn and a cottage on the valley floor.
	var inn := Vector2(w * 0.66, horizon_y + 20.0)
	var flick := 0.92 + 0.08 * sin(_anim_t * 3.2)
	draw_circle(inn + Vector2(0.0, -8.0), 54.0, Color(0.95, 0.68, 0.28, 0.075 * flick))
	draw_rect(Rect2(inn.x - 36.0, inn.y - 24.0, 72.0, 34.0), Color("#14100d"))
	for r in range(6):
		var rw := 80.0 - float(r) * 10.0
		draw_rect(Rect2(inn.x - rw * 0.5, inn.y - 28.0 - float(r) * 4.0, rw, 5.0), Color("#241812"))
	draw_rect(Rect2(inn.x + 15.0, inn.y - 54.0, 8.0, 22.0), Color("#191411"))
	for wi in 3:
		draw_rect(Rect2(inn.x - 21.0 + 17.0 * float(wi), inn.y - 14.0, 9.0, 10.0), Color(0.95 * flick, 0.72 * flick, 0.34 * flick))
	var cot := Vector2(w * 0.54, horizon_y + 24.0)
	draw_rect(Rect2(cot.x - 16.0, cot.y - 14.0, 32.0, 18.0), Color("#14110e"))
	draw_rect(Rect2(cot.x - 20.0, cot.y - 20.0, 40.0, 7.0), Color("#211712"))
	draw_rect(Rect2(cot.x - 4.0, cot.y - 8.0, 6.0, 6.0), Color(0.92 * flick, 0.67 * flick, 0.30 * flick, 0.92))
	draw_rect(Rect2(0.0, horizon_y + 38.0, w, h - (horizon_y + 38.0)), Color("#101511"))
	draw_rect(Rect2(0.0, horizon_y + 84.0, w, h - (horizon_y + 84.0)), Color("#0b0f0c"))
