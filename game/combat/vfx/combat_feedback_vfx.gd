class_name CombatFeedbackVfx
extends Node3D
## Voxel-cohesive combat feedback (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 6.1): everything is cubes on the
## 1/16 m grid, unlit, shadowless, in two MultiMeshes (one draw call each).
##
##   - Telegraph: while an enemy winds up, a ring of ember cubes closes on its weapon shoulder and a bar of
##     cubes over its head fills; amber for a light attack, red for a heavy one, white on the last frames.
##     It is driven every frame from the enemy's own windup timer, so it lasts exactly as long as the windup
##     (never under the 0.40 s floor in feedback.json).
##   - Block spark: 4 pale gold cubes (2 voxels each; a timber shield adds 2 wood chips) plus one white
##     contact flash cube.
##   - Parry spark: 6 bright cubes in a 60 degree cone plus the contact flash.
##   - Hit: 3 cubes of the target's material colour plus a 0.09 s white overlay on the target's meshes.
##   - Guard break: 8 cubes in a ring.
##
## Budget: at most 8 cubes per event, at most 48 live burst cubes, at most 3 spark events per source per
## second (extra events are dropped here; their sound still plays). No GPUParticles and no RNG: burst
## directions come from a fixed golden-angle fan, so a replay draws the same sparks.

const VOXEL := 1.0 / 16.0
const MAX_BURST_CUBES := 48
const MAX_TELEGRAPH_CUBES := 120
const MAX_PER_EVENT := 8
const MAX_EVENTS_PER_SEC := 3
const RING_CUBES := 12
const BAR_CUBES := 8
const GOLDEN_ANGLE := 2.39996323

const COLOR_TELEGRAPH_LIGHT := Color(1.0, 0.66, 0.18)
const COLOR_TELEGRAPH_HEAVY := Color(1.0, 0.22, 0.12)
const COLOR_TELEGRAPH_STRIKE := Color(1.0, 0.96, 0.86)
const COLOR_BLOCK_METAL := Color(1.0, 0.84, 0.46)
const COLOR_BLOCK_TIMBER := Color(0.62, 0.42, 0.22)
const COLOR_PARRY := Color(1.0, 0.95, 0.70)
const COLOR_FLASH := Color(1.0, 1.0, 0.94)
const COLOR_GUARD_BREAK := Color(1.0, 0.42, 0.16)
const MATERIAL_COLORS := {
	"flesh": Color(0.62, 0.12, 0.10),
	"cloth": Color(0.72, 0.66, 0.52),
	"leather": Color(0.50, 0.33, 0.18),
	"plate": Color(0.78, 0.80, 0.84),
	"metal": Color(0.78, 0.80, 0.84),
	"mail": Color(0.66, 0.68, 0.72),
	"bone": Color(0.86, 0.82, 0.70),
	"wood": Color(0.62, 0.42, 0.22),
	"fur": Color(0.44, 0.36, 0.28),
}

var _burst_mmi: MultiMeshInstance3D
var _tele_mmi: MultiMeshInstance3D
var _cubes: Array[Dictionary] = []          # {pos, vel, life, max_life, size, color, hang}
var _telegraphs: Dictionary = {}            # id -> {at, progress, heavy, seen}
var _event_times: Dictionary = {}           # source id -> Array[float] of recent event clock times
var _flashes: Array[Dictionary] = []        # {nodes: Array, t: float}
var _clock := 0.0
var _overlay_mat: StandardMaterial3D
var events_spawned := 0
var events_dropped := 0


func _init() -> void:
	name = "CombatFeedbackVfx"
	_burst_mmi = _make_mmi("BurstCubes", MAX_BURST_CUBES)
	_tele_mmi = _make_mmi("TelegraphCubes", MAX_TELEGRAPH_CUBES)
	add_child(_burst_mmi)
	add_child(_tele_mmi)
	_overlay_mat = StandardMaterial3D.new()
	_overlay_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay_mat.albedo_color = Color(1.0, 1.0, 0.94, 0.62)
	_overlay_mat.disable_receive_shadows = true


static func _make_mmi(node_name: String, count: int) -> MultiMeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.disable_receive_shadows = true
	box.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.top_level = true
	mmi.custom_aabb = AABB(Vector3(-4096, -512, -4096), Vector3(8192, 1024, 8192))
	mmi.visible = false
	return mmi


static func snap(p: Vector3) -> Vector3:
	return (p / VOXEL).round() * VOXEL


func live_cube_count() -> int:
	return _cubes.size()


func telegraph_count() -> int:
	return _telegraphs.size()


func telegraph_cube_count() -> int:
	return _tele_mmi.multimesh.visible_instance_count


func has_telegraph(id: String) -> bool:
	return _telegraphs.has(id)


func _event_allowed(source: String) -> bool:
	var times: Array = _event_times.get(source, [])
	var kept: Array = []
	for t_v: Variant in times:
		if _clock - float(t_v) < 1.0:
			kept.append(t_v)
	if kept.size() >= MAX_EVENTS_PER_SEC:
		_event_times[source] = kept
		events_dropped += 1
		return false
	kept.append(_clock)
	_event_times[source] = kept
	events_spawned += 1
	return true


## `count` cubes from `at` in a cone of `cone_deg` about `normal`. Returns how many were spawned.
func _burst(at: Vector3, normal: Vector3, color: Color, count: int, cone_deg: float, speed: float,
		life: float, size_vox := 1.0, hang := 0.05) -> int:
	var n := normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var tangent := n.cross(Vector3.UP)
	if tangent.length_squared() < 0.001:
		tangent = n.cross(Vector3.RIGHT)
	tangent = tangent.normalized()
	var bitangent := n.cross(tangent).normalized()
	var want := mini(count, MAX_PER_EVENT)
	var made := 0
	for i in want:
		if _cubes.size() >= MAX_BURST_CUBES:
			break
		var ang := GOLDEN_ANGLE * float(i + 1)
		var spread := deg_to_rad(cone_deg * 0.5) * sqrt((float(i) + 0.5) / float(want))
		var dir := (n * cos(spread) + (tangent * cos(ang) + bitangent * sin(ang)) * sin(spread)).normalized()
		_cubes.append({
			"pos": at, "vel": dir * speed * (0.75 + 0.5 * float((i * 7) % 5) / 4.0),
			"life": life, "max_life": life, "size": size_vox * VOXEL, "color": color, "hang": hang,
		})
		made += 1
	return made


func _flash_cube(at: Vector3) -> void:
	if _cubes.size() >= MAX_BURST_CUBES:
		return
	_cubes.append({"pos": at, "vel": Vector3.ZERO, "life": 0.10, "max_life": 0.10, "size": 4.0 * VOXEL,
		"color": COLOR_FLASH, "hang": 1.0})


## A blocked hit: 4 cubes off the shield or blade and a contact flash.
func spawn_block_spark(at: Vector3, normal: Vector3, timber := false, source := "player") -> int:
	if not _event_allowed(source):
		return 0
	_flash_cube(at)
	# Pale gold reads against timber, cloth and grass alike; a timber shield throws two wood chips with it.
	var n := 1 + _burst(at, normal, COLOR_BLOCK_METAL, 4, 110.0, 2.4, 0.34, 2.0, 0.08)
	if timber:
		n += _burst(at, -normal + Vector3.UP, COLOR_BLOCK_TIMBER, 2, 60.0, 1.6, 0.34, 1.0, 0.04)
	return n


## A parry: 6 bright cubes in a 60 degree cone and a contact flash.
func spawn_parry_spark(at: Vector3, normal: Vector3, source := "player") -> int:
	if not _event_allowed(source):
		return 0
	_flash_cube(at)
	return 1 + _burst(at, normal, COLOR_PARRY, 6, 60.0, 3.2, 0.30, 2.0, 0.06)


## A landed hit: 3 cubes in the target's material colour and a contact flash.
func spawn_hit(at: Vector3, normal: Vector3, material := "flesh", source := "player") -> int:
	if not _event_allowed(source):
		return 0
	_flash_cube(at)
	return 1 + _burst(at, normal, MATERIAL_COLORS.get(material, MATERIAL_COLORS["cloth"]) as Color, 3, 70.0, 2.2, 0.28, 1.5)


## A guard break: 8 cubes in a ring.
func spawn_guard_break(at: Vector3, source := "player") -> int:
	if not _event_allowed(source):
		return 0
	return _burst(at, Vector3.UP, COLOR_GUARD_BREAK, 8, 180.0, 2.8, 0.36, 2.0, 0.06)


## A short white flash over every mesh under `root` (the hit-confirm on the target).
func flash_target(root: Node, seconds := 0.09) -> int:
	if root == null or not is_instance_valid(root):
		return 0
	var nodes: Array = []
	_collect_meshes(root, nodes)
	if nodes.is_empty():
		return 0
	for n: GeometryInstance3D in nodes:
		n.material_overlay = _overlay_mat
	_flashes.append({"nodes": nodes, "t": seconds})
	return nodes.size()


static func _collect_meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(n)
	for c: Node in n.get_children():
		_collect_meshes(c, out)


## Call every frame an enemy is winding up. `progress` 0..1 through the windup; `at` its feet.
func set_telegraph(id: String, at: Vector3, progress: float, heavy := false, height := 1.7) -> void:
	_telegraphs[id] = {"at": at, "progress": clampf(progress, 0.0, 1.0), "heavy": heavy, "height": height, "seen": true}


func clear_telegraph(id: String) -> void:
	_telegraphs.erase(id)


func clear_all() -> void:
	_telegraphs.clear()
	_cubes.clear()
	for f: Dictionary in _flashes:
		_end_flash(f)
	_flashes.clear()
	_burst_mmi.multimesh.visible_instance_count = 0
	_tele_mmi.multimesh.visible_instance_count = 0
	_burst_mmi.visible = false
	_tele_mmi.visible = false


func _end_flash(f: Dictionary) -> void:
	for n_v: Variant in (f["nodes"] as Array):
		if is_instance_valid(n_v) and (n_v as GeometryInstance3D).material_overlay == _overlay_mat:
			(n_v as GeometryInstance3D).material_overlay = null


func _exit_tree() -> void:
	for f: Dictionary in _flashes:
		_end_flash(f)
	_flashes.clear()


## Advances bursts and flashes and rebuilds both MultiMeshes. Telegraphs not refreshed since the last step
## are dropped, so an enemy that stops winding up loses its tell at once.
func step(dt: float) -> void:
	_clock += dt
	# Flashes
	var kept_f: Array[Dictionary] = []
	for f: Dictionary in _flashes:
		f["t"] = float(f["t"]) - dt
		if float(f["t"]) <= 0.0:
			_end_flash(f)
		else:
			kept_f.append(f)
	_flashes = kept_f

	# Burst cubes
	var mm := _burst_mmi.multimesh
	var kept: Array[Dictionary] = []
	for c: Dictionary in _cubes:
		c["life"] = float(c["life"]) - dt
		if float(c["life"]) <= 0.0:
			continue
		var age := float(c["max_life"]) - float(c["life"])
		var vel: Vector3 = c["vel"]
		if age > float(c["hang"]):
			vel.y -= 9.8 * dt
			c["vel"] = vel
		c["pos"] = (c["pos"] as Vector3) + vel * dt
		kept.append(c)
	_cubes = kept
	for i in _cubes.size():
		var c: Dictionary = _cubes[i]
		var frac := float(c["life"]) / maxf(float(c["max_life"]), 0.001)
		# Fade in 3 steps, not smoothly: the cube keeps its size and steps down in brightness.
		var step_f := ceilf(frac * 3.0) / 3.0
		var col: Color = c["color"]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(c["size"])), snap(c["pos"] as Vector3)))
		mm.set_instance_color(i, Color(col.r * step_f, col.g * step_f, col.b * step_f, 1.0))
	mm.visible_instance_count = _cubes.size()
	_burst_mmi.visible = not _cubes.is_empty()

	# Telegraphs
	var tm := _tele_mmi.multimesh
	var n := 0
	var stale: Array = []
	for id: Variant in _telegraphs.keys():
		var t: Dictionary = _telegraphs[id]
		if not bool(t["seen"]):
			stale.append(id)
			continue
		t["seen"] = false
		var p := float(t["progress"])
		var at: Vector3 = t["at"]
		var h := float(t["height"])
		var base_col: Color = COLOR_TELEGRAPH_HEAVY if bool(t["heavy"]) else COLOR_TELEGRAPH_LIGHT
		var col: Color = COLOR_TELEGRAPH_STRIKE if p >= 0.85 else base_col
		# The ring closes from 0.95 m to 0.35 m around the weapon shoulder and turns a quarter as it does.
		var radius := lerpf(0.95, 0.35, p)
		var ring_y := h * 0.72
		for i in RING_CUBES:
			if n >= MAX_TELEGRAPH_CUBES:
				break
			var a := TAU * float(i) / float(RING_CUBES) + p * PI * 0.5
			var pos := at + Vector3(cos(a) * radius, ring_y, sin(a) * radius)
			tm.set_instance_transform(n, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (2.0 * VOXEL)), snap(pos)))
			tm.set_instance_color(n, col)
			n += 1
		# The bar over the head fills left to right in whole cubes.
		var lit := int(ceilf(p * float(BAR_CUBES)))
		for i in BAR_CUBES:
			if n >= MAX_TELEGRAPH_CUBES:
				break
			var on := i < lit
			var bpos := at + Vector3(0.0, h + 0.38, 0.0)
			# The bar faces the camera: a billboard would smear the grid, so it is laid along the view's right.
			var right := _view_right()
			bpos += right * ((float(i) - float(BAR_CUBES - 1) * 0.5) * 2.0 * VOXEL)
			tm.set_instance_transform(n, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (2.0 * VOXEL if on else VOXEL)), bpos))
			tm.set_instance_color(n, col if on else Color(0.16, 0.12, 0.10))
			n += 1
	for id: Variant in stale:
		_telegraphs.erase(id)
	tm.visible_instance_count = n
	_tele_mmi.visible = n > 0


func _view_right() -> Vector3:
	var vp := get_viewport() if is_inside_tree() else null
	var cam3 := vp.get_camera_3d() if vp != null else null
	if cam3 == null:
		return Vector3.RIGHT
	var r := cam3.global_basis.x
	r.y = 0.0
	return r.normalized() if r.length_squared() > 0.0001 else Vector3.RIGHT
