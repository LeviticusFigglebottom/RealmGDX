class_name WeaponTrailVfx
extends Node3D
## Swept Steel Ribbon Trail & Pooled Metallic Clash Spark VFX for RealmGDX (Phase 6A).
##
## Features:
##   1. Dynamic Catmull-Rom smoothed ArrayMesh ribbon tracking a weapon's `BaseSocket` ->
##      `TipSocket` positions across the last `MAX_SAMPLES` (14) active swing frames.
##      Uses a sleek unshaded additive alpha-fade material (`cull_disabled`, `no_depth_write`)
##      for gleaming steel-glint, warm-fire, frost-blue, or arcane swing arcs without particle spam.
##   2. Single-draw-call pooled MultiMeshInstance3D steel-clash / parry spark burst
##      (`spawn_clash_sparks(world_pos, normal, color)`) launching short 0.25 s curved metallic
##      streaks with deterministic SplitMix64 trajectories and automatic fade-out.
##
## Zero orphan leaks: child MeshInstance3D / MultiMeshInstance3D live cleanly inside this Node3D.

const MAX_SAMPLES := 14
const CATMULL_SUBSTEPS := 3
const DEFAULT_FADE_SEC := 0.11
## P3 round four: the ribbon was the whole blade wide, so a cut close to the lens drew a sheet over half the screen.
## It is now the path of the blade's point: the outer part of the edge, narrowing to nothing at the tail, dim, and
## gone where it passes near the eye (near_fade: distance from the camera at which it starts and is fully drawn).
const INNER_HEAD := 0.66                  # where along the blade the ribbon begins, at the steel ...
const INNER_TAIL := 0.97                  # ... and at its tail
const ALPHA := 0.55
const NEAR_FADE_WORLD := Vector2(1.2, 2.6)
const NEAR_FADE_HAND := Vector2(0.15, 0.45)      # the first-person weapon's own trail
const SPARK_POOL_SIZE := 48
const SPARK_LIFETIME_SEC := 0.25
const SPARK_GRAVITY := 14.0

const TRAIL_PRESETS := {
	"steel": Color(0.84, 0.90, 0.98, 0.84),
	"fire": Color(1.0, 0.58, 0.18, 0.90),
	"frost": Color(0.45, 0.84, 1.0, 0.88),
	"arcane": Color(0.96, 0.78, 0.32, 0.90),
	"poison": Color(0.46, 0.88, 0.34, 0.84),
	"blood_iron": Color(0.86, 0.28, 0.24, 0.82),
}

var base_socket: Node3D = null
var tip_socket: Node3D = null
var emitting: bool = false
var trail_color: Color = TRAIL_PRESETS["steel"]
var fade_duration: float = DEFAULT_FADE_SEC
var min_sample_dist: float = 0.008
var near_fade := NEAR_FADE_WORLD
## The eye a first-person weapon is drawn for, or null. That weapon has a field of view of its own (ViewModel.VM_FOV), so
## its sockets' world places are not where it is seen; and it moves with the eye. With a lens the samples are kept
## in the eye's own frame and laid out where the weapon is seen (ViewModel.seen_at).
var lens: Camera3D = null

var _ribbon_mi: MeshInstance3D = null
var _ribbon_mesh: ArrayMesh = null
var _ribbon_mat: StandardMaterial3D = null

## Ring buffer storing {base: Vector3, tip: Vector3, age: float} newest at back, oldest at front.
var _samples: Array[Dictionary] = []
var _last_vertex_count: int = 0
var _last_triangle_count: int = 0

## Single-draw-call MultiMeshInstance3D metallic clash spark pool.
var _spark_mmi: MultiMeshInstance3D = null
var _spark_mm: MultiMesh = null
var _spark_mat: StandardMaterial3D = null
var _sparks: Array[Dictionary] = []
var _spark_cursor: int = 0
var _spark_burst_seq: int = 0
var _built: bool = false


func _init() -> void:
	name = "WeaponTrailVfx"
	top_level = true
	process_priority = 100        # after the hands: the ribbon ends at the steel as it is drawn this frame
	_ensure_built()


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	# Ribbon MeshInstance3D
	_ribbon_mesh = ArrayMesh.new()
	_ribbon_mat = StandardMaterial3D.new()
	_ribbon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ribbon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ribbon_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ribbon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ribbon_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_ribbon_mat.vertex_color_use_as_albedo = true
	_ribbon_mat.albedo_color = Color.WHITE

	_ribbon_mi = MeshInstance3D.new()
	_ribbon_mi.name = "RibbonMesh"
	_ribbon_mi.mesh = _ribbon_mesh
	_ribbon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ribbon_mi.extra_cull_margin = 6.0
	add_child(_ribbon_mi)

	# Pooled Metallic Clash Spark MultiMeshInstance3D (1 draw call for all 48 steel streaks)
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_spark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_spark_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_spark_mat.vertex_color_use_as_albedo = true
	_spark_mat.albedo_color = Color.WHITE

	_spark_mm = MultiMesh.new()
	_spark_mm.transform_format = MultiMesh.TRANSFORM_3D
	_spark_mm.use_colors = true
	_spark_mm.mesh = _build_spark_streak_mesh()
	_spark_mm.instance_count = SPARK_POOL_SIZE

	_sparks.clear()
	var hidden_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	for i in SPARK_POOL_SIZE:
		_sparks.append({
			"active": false,
			"pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"age": 0.0,
			"life": SPARK_LIFETIME_SEC,
			"color": Color(1.0, 0.85, 0.45, 1.0),
			"width": 0.012,
		})
		_spark_mm.set_instance_transform(i, hidden_xf)
		_spark_mm.set_instance_color(i, Color(0.0, 0.0, 0.0, 0.0))

	_spark_mmi = MultiMeshInstance3D.new()
	_spark_mmi.name = "ClashSparks"
	_spark_mmi.multimesh = _spark_mm
	_spark_mmi.material_override = _spark_mat
	_spark_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spark_mmi.extra_cull_margin = 12.0
	add_child(_spark_mmi)


## Auto-discovers BaseSocket/Base and TipSocket/Tip Marker3D sockets on a weapon Node3D.
func attach_to_weapon(weapon_root: Node3D) -> bool:
	_ensure_built()
	if weapon_root == null:
		base_socket = null
		tip_socket = null
		return false
	base_socket = weapon_root.get_node_or_null("BaseSocket") as Node3D
	if base_socket == null:
		base_socket = weapon_root.get_node_or_null("Base") as Node3D
	tip_socket = weapon_root.get_node_or_null("TipSocket") as Node3D
	if tip_socket == null:
		tip_socket = weapon_root.get_node_or_null("Tip") as Node3D
	return base_socket != null and tip_socket != null


func set_trail_preset(preset_name: String) -> void:
	var key := preset_name.strip_edges().to_lower()
	trail_color = TRAIL_PRESETS.get(key, TRAIL_PRESETS["steel"]) as Color


func set_trail_color(color: Color) -> void:
	trail_color = color


## Starts emitting a new swing ribbon (optionally setting a custom swing color).
func begin_swing(color: Color = Color(-1.0, -1.0, -1.0, -1.0)) -> void:
	_ensure_built()
	if color.r >= 0.0:
		trail_color = color
	_samples.clear()
	emitting = true
	if base_socket != null and tip_socket != null and base_socket.is_inside_tree() and tip_socket.is_inside_tree():
		sample_points(base_socket.global_position, tip_socket.global_position)


## Ends active swing sampling; existing trail gracefully fades out over `fade_duration`.
func end_swing() -> void:
	emitting = false


## Immediately clears ribbon history, geometry surfaces, and active sparks.
func reset() -> void:
	_ensure_built()
	emitting = false
	_samples.clear()
	_last_vertex_count = 0
	_last_triangle_count = 0
	if _ribbon_mesh != null:
		_ribbon_mesh.clear_surfaces()
	var hidden_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	for i in _sparks.size():
		_sparks[i]["active"] = false
		_sparks[i]["age"] = 0.0
		if _spark_mm != null:
			_spark_mm.set_instance_transform(i, hidden_xf)
			_spark_mm.set_instance_color(i, Color(0.0, 0.0, 0.0, 0.0))


func clear() -> void:
	reset()


## Records one world-space (base, tip) sample into the 14-slot ring buffer and rebuilds the ribbon.
func sample_points(base_world: Vector3, tip_world: Vector3) -> void:
	_ensure_built()
	if _through_lens():
		var to_eye := lens.global_transform.affine_inverse()
		base_world = to_eye * base_world
		tip_world = to_eye * tip_world
	if not _samples.is_empty():
		var last: Dictionary = _samples[_samples.size() - 1]
		var db := (last["base"] as Vector3).distance_to(base_world)
		var dt := (last["tip"] as Vector3).distance_to(tip_world)
		if maxf(db, dt) < min_sample_dist:
			return
	_samples.append({
		"base": base_world,
		"tip": tip_world,
		"age": 0.0,
	})
	while _samples.size() > MAX_SAMPLES:
		_samples.pop_front()
	_rebuild_ribbon_mesh()


## Launches a crisp pooled metallic parry / steel-clash spark burst (1 MultiMesh draw call).
## Deterministic via RealmRng (SplitMix64) so repeated runs match bit-for-bit.
func spawn_clash_sparks(
	world_pos: Vector3,
	normal: Vector3,
	color: Color = Color(1.0, 0.86, 0.50, 1.0),
	count: int = 12,
	seed_val: int = 0
) -> int:
	_ensure_built()
	var n_dir := normal.normalized() if normal.length_squared() > 1e-8 else Vector3.UP
	var ref_ax := Vector3.UP if absf(n_dir.y) < 0.92 else Vector3.RIGHT
	var t1 := ref_ax.cross(n_dir).normalized()
	var t2 := n_dir.cross(t1).normalized()

	var spawn_n := clampi(count, 1, SPARK_POOL_SIZE)
	_spark_burst_seq += 1
	var eff_seed := seed_val if seed_val != 0 else (0x53504B00 ^ _spark_burst_seq)

	for k in spawn_n:
		var idx := _spark_cursor
		_spark_cursor = (_spark_cursor + 1) % SPARK_POOL_SIZE
		var u0 := RealmRng.draw_f01(eff_seed, _spark_burst_seq, RealmRng.STREAM_SYS_DIAG, 101, k * 4 + 0)
		var u1 := RealmRng.draw_f01(eff_seed, _spark_burst_seq, RealmRng.STREAM_SYS_DIAG, 101, k * 4 + 1)
		var u2 := RealmRng.draw_f01(eff_seed, _spark_burst_seq, RealmRng.STREAM_SYS_DIAG, 101, k * 4 + 2)
		var u3 := RealmRng.draw_f01(eff_seed, _spark_burst_seq, RealmRng.STREAM_SYS_DIAG, 101, k * 4 + 3)

		var az := u0 * TAU
		var cone_spread := lerpf(0.20, 0.88, u1)
		var dir := (n_dir * (1.0 - cone_spread * 0.55) + (t1 * cos(az) + t2 * sin(az)) * cone_spread).normalized()
		var speed := lerpf(3.4, 7.8, u2)
		var life := lerpf(SPARK_LIFETIME_SEC * 0.72, SPARK_LIFETIME_SEC * 1.12, u3)

		var sp: Dictionary = _sparks[idx]
		sp["active"] = true
		sp["pos"] = world_pos + n_dir * 0.012
		sp["vel"] = dir * speed
		sp["age"] = 0.0
		sp["life"] = life
		sp["color"] = color
		sp["width"] = lerpf(0.008, 0.015, u1)

	_sync_sparks_multimesh()
	return spawn_n


func _through_lens() -> bool:
	return lens != null and is_instance_valid(lens) and lens.is_inside_tree()


func _process(delta: float) -> void:
	step_trail(delta)


## Deterministic frame advance (called by `_process` and directly by headless tests).
func step_trail(dt: float) -> void:
	_ensure_built()
	var safe_dt := maxf(dt, 0.0)

	# Age and prune ribbon samples
	if not _samples.is_empty():
		var keep: Array[Dictionary] = []
		for s: Dictionary in _samples:
			var next_age := float(s["age"]) + safe_dt
			if next_age < fade_duration:
				s["age"] = next_age
				keep.append(s)
		_samples = keep

	# Sample live attached weapon sockets while emitting
	if emitting and base_socket != null and tip_socket != null:
		var bp := base_socket.global_position if base_socket.is_inside_tree() else base_socket.position
		var tp := tip_socket.global_position if tip_socket.is_inside_tree() else tip_socket.position
		sample_points(bp, tp)
	else:
		_rebuild_ribbon_mesh()

	# Step pooled clash sparks
	var any_spark_changed := false
	for sp: Dictionary in _sparks:
		if not bool(sp["active"]):
			continue
		any_spark_changed = true
		var age := float(sp["age"]) + safe_dt
		var life := float(sp["life"])
		if age >= life:
			sp["active"] = false
			sp["age"] = life
		else:
			var vel: Vector3 = sp["vel"]
			vel.y -= SPARK_GRAVITY * safe_dt
			vel *= maxf(0.0, 1.0 - 2.4 * safe_dt)
			sp["vel"] = vel
			sp["pos"] = (sp["pos"] as Vector3) + vel * safe_dt
			sp["age"] = age
	if any_spark_changed:
		_sync_sparks_multimesh()


func get_sample_count() -> int:
	return _samples.size()


func get_vertex_count() -> int:
	return _last_vertex_count


func get_triangle_count() -> int:
	return _last_triangle_count


func get_ribbon_mesh() -> ArrayMesh:
	return _ribbon_mesh


func get_sparks_multimesh() -> MultiMeshInstance3D:
	return _spark_mmi


func get_active_spark_count() -> int:
	var n := 0
	for sp: Dictionary in _sparks:
		if bool(sp["active"]):
			n += 1
	return n


# ==============================================================================
# Catmull-Rom Ribbon Mesh Builder & MultiMesh Spark Sync
# ==============================================================================

static func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _rebuild_ribbon_mesh() -> void:
	if _ribbon_mesh == null:
		return
	_ribbon_mesh.clear_surfaces()
	_last_vertex_count = 0
	_last_triangle_count = 0

	var n := _samples.size()
	if n < 2:
		return

	# Build Catmull-Rom smoothed spine arrays (from oldest tail -> newest leading blade edge)
	var smooth_base := PackedVector3Array()
	var smooth_tip := PackedVector3Array()
	var smooth_alpha := PackedFloat32Array()

	for i in range(n - 1):
		var i0 := maxi(i - 1, 0)
		var i1 := i
		var i2 := i + 1
		var i3 := mini(i + 2, n - 1)
		var b0: Vector3 = _samples[i0]["base"]
		var b1: Vector3 = _samples[i1]["base"]
		var b2: Vector3 = _samples[i2]["base"]
		var b3: Vector3 = _samples[i3]["base"]
		var t0: Vector3 = _samples[i0]["tip"]
		var t1: Vector3 = _samples[i1]["tip"]
		var t2: Vector3 = _samples[i2]["tip"]
		var t3: Vector3 = _samples[i3]["tip"]
		var a1 := 1.0 - clampf(float(_samples[i1]["age"]) / maxf(fade_duration, 0.001), 0.0, 1.0)
		var a2 := 1.0 - clampf(float(_samples[i2]["age"]) / maxf(fade_duration, 0.001), 0.0, 1.0)

		var sub_count := CATMULL_SUBSTEPS
		for s in sub_count:
			var u := float(s) / float(sub_count)
			smooth_base.append(_catmull_rom(b0, b1, b2, b3, u))
			smooth_tip.append(_catmull_rom(t0, t1, t2, t3, u))
			smooth_alpha.append(lerpf(a1, a2, u))

	# Append final newest leading blade position
	var last_s: Dictionary = _samples[n - 1]
	smooth_base.append(last_s["base"] as Vector3)
	smooth_tip.append(last_s["tip"] as Vector3)
	smooth_alpha.append(1.0 - clampf(float(last_s["age"]) / maxf(fade_duration, 0.001), 0.0, 1.0))

	var m := smooth_base.size()
	if m < 2:
		return
	if _through_lens():
		var from_eye := lens.global_transform
		for i in m:
			smooth_base[i] = ViewModel.seen_at(lens, from_eye * smooth_base[i])
			smooth_tip[i] = ViewModel.seen_at(lens, from_eye * smooth_tip[i])

	var inv_xf := global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := cam.global_position if cam != null else Vector3.ZERO
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	verts.resize(m * 2)
	colors.resize(m * 2)
	uvs.resize(m * 2)

	for i in m:
		var frac := float(i) / float(m - 1)   # 0 = oldest tail, 1 = newest blade edge
		var env := frac * frac * smooth_alpha[i]
		var inner := lerpf(INNER_TAIL, INNER_HEAD, frac)
		if cam != null:
			env *= smoothstep(near_fade.x, near_fade.y, eye.distance_to(smooth_tip[i]))
		env *= ALPHA
		var pb := inv_xf * smooth_base[i].lerp(smooth_tip[i], inner)
		var pt := inv_xf * smooth_tip[i]

		# Base of blade is softer/more translucent; keen tip edge carries crisp specular glint
		var col_base := Color(trail_color.r * 0.72, trail_color.g * 0.76, trail_color.b * 0.84, trail_color.a * env * 0.34)
		var col_tip := Color(
			minf(trail_color.r * 1.18, 1.0),
			minf(trail_color.g * 1.18, 1.0),
			minf(trail_color.b * 1.18, 1.0),
			trail_color.a * env
		)
		verts[i * 2] = pb
		verts[i * 2 + 1] = pt
		colors[i * 2] = col_base
		colors[i * 2 + 1] = col_tip
		uvs[i * 2] = Vector2(frac, 0.0)
		uvs[i * 2 + 1] = Vector2(frac, 1.0)

	indices.resize((m - 1) * 6)
	for i in range(m - 1):
		var v0 := i * 2
		var v1 := v0 + 1
		var v2 := v0 + 2
		var v3 := v0 + 3
		var k := i * 6
		indices[k + 0] = v0
		indices[k + 1] = v2
		indices[k + 2] = v3
		indices[k + 3] = v0
		indices[k + 4] = v3
		indices[k + 5] = v1

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	_ribbon_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_ribbon_mesh.surface_set_name(0, "weapon_trail")
	_ribbon_mesh.surface_set_material(0, _ribbon_mat)

	_last_vertex_count = verts.size()
	_last_triangle_count = indices.size() / 3


func _sync_sparks_multimesh() -> void:
	if _spark_mm == null:
		return
	var inv_xf := global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY
	var hidden_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)

	for i in SPARK_POOL_SIZE:
		var sp: Dictionary = _sparks[i]
		if not bool(sp["active"]):
			_spark_mm.set_instance_transform(i, hidden_xf)
			_spark_mm.set_instance_color(i, Color(0.0, 0.0, 0.0, 0.0))
			continue
		var frac := 1.0 - clampf(float(sp["age"]) / maxf(float(sp["life"]), 0.001), 0.0, 1.0)
		var vel: Vector3 = sp["vel"]
		var speed := vel.length()
		var fwd := vel / speed if speed > 1e-4 else Vector3.UP
		var ref_up := Vector3.UP if absf(fwd.y) < 0.94 else Vector3.RIGHT
		var rx := ref_up.cross(fwd).normalized()
		var ry := fwd.cross(rx).normalized()
		var streak_len := clampf(speed * 0.032 * (0.4 + 0.6 * frac), 0.035, 0.24)
		var width := float(sp["width"]) * (0.35 + 0.65 * frac)
		var bas := Basis(rx * width, ry * width, fwd * streak_len)
		var pos_local := inv_xf * (sp["pos"] as Vector3)
		_spark_mm.set_instance_transform(i, Transform3D(bas, pos_local))
		var base_c: Color = sp["color"]
		var hot := Color(1.0, 0.97, 0.88).lerp(base_c, 1.0 - frac * 0.6)
		_spark_mm.set_instance_color(i, Color(hot.r, hot.g, hot.b, frac * frac))


## Builds a slim 2-crossed-quad diamond steel streak mesh (unit length along +Z) for MultiMesh sparks.
static func _build_spark_streak_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tail := Vector3(0.0, 0.0, -0.5)
	var head := Vector3(0.0, 0.0, 0.5)
	var mid_z := 0.12
	var c_head := Color(1.0, 1.0, 1.0, 1.0)
	var c_tail := Color(1.0, 0.72, 0.35, 0.15)
	# Horizontal diamond quad + vertical diamond quad so streaks read cleanly from any camera angle
	for axes: Array in [[Vector3(0.5, 0.0, mid_z), Vector3(-0.5, 0.0, mid_z)], [Vector3(0.0, 0.5, mid_z), Vector3(0.0, -0.5, mid_z)]]:
		var p_pos: Vector3 = axes[0]
		var p_neg: Vector3 = axes[1]
		st.set_color(c_tail); st.add_vertex(tail)
		st.set_color(c_head); st.add_vertex(p_pos)
		st.set_color(c_head); st.add_vertex(head)
		st.set_color(c_tail); st.add_vertex(tail)
		st.set_color(c_head); st.add_vertex(head)
		st.set_color(c_head); st.add_vertex(p_neg)
	st.index()
	return st.commit()
