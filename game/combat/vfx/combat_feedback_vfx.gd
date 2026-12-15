class_name CombatFeedbackVfx
extends Node3D
## Voxel-cohesive combat feedback (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 6.1): everything is cubes on the
## 1/16 m grid, unlit, shadowless, in two MultiMeshes (one draw call each).
##
##   - Telegraph: while an enemy winds up, an ember ring closes on it and a tell plaque over its head fills;
##     amber for a light attack, red for a heavy one, white on the last frames.
##       The ring, seen from a boom's length, is 12 ember cubes round the weapon shoulder, each on a soot cube
##       so it reads on sunlit grass, sky and stone alike. As the eye comes close (first person) it sinks to
##       the ground and flattens into 12 ember tiles on soot tiles: a circle drawn round the enemy's feet,
##       not cubes hanging between the player and the face he has to read.
##       The plaque is one soot slab facing the camera with a cold-iron track, an ember fill that grows in
##       whole voxels and a notch under its middle that points at its owner: four boxes, one marker.
##     It is driven every frame from the enemy's own windup timer, so it lasts exactly as long as the windup
##     (never under the 0.40 s floor in feedback.json).
##   - Block spark: 6 hot gold cubes (3 voxels each; a timber shield adds 2 wood chips) thrown wide, plus
##     one white contact flash cube 4 voxels across: it has to read at arm's length in a fight.
##   - Near the eye a burst cube is never larger than the lens can take: its edge is one voxel per
##     NEAR_VOXEL_STEP_M of distance (1 voxel inside 1.8 m, 2 inside 2.7 m, ...), and nothing is drawn inside
##     NEAR_CULL_M. Unshaded 19 cm cubes a metre from a first-person lens were flat tan rectangles a seventh
##     of the screen tall (measured by tools/visual_audit/fp_combat_frames.gd).
##   - A dying cube keeps its heat: it shrinks a voxel and cools from its colour to ember red in three steps.
##     (Stepping the brightness down turned hot gold into flat brown.)
##   - Parry spark: 6 bright cubes in a 60 degree cone plus the contact flash.
##   - Hit: 3 cubes of the target's material colour plus a 0.09 s white overlay on the target's meshes.
##   - Guard break: 8 cubes in a ring.
##
## Budget: at most 8 cubes per event, at most 48 live burst cubes, at most 3 spark events per source per
## second (extra events are dropped here; their sound still plays). No GPUParticles and no RNG: burst
## directions come from a fixed golden-angle fan, so a replay draws the same sparks.

const VOXEL := 1.0 / 16.0
const MAX_BURST_CUBES := 48
const MAX_TELEGRAPH_CUBES := 192
const MAX_PER_EVENT := 8
const MAX_EVENTS_PER_SEC := 3
const RING_CUBES := 12
const BAR_STEPS := 8                      # the plaque's fill grows in this many whole-voxel steps
const PLAQUE_PARTS := 4                   # slab, track, fill, notch
const TELEGRAPH_CUBES := RING_CUBES * 2 + PLAQUE_PARTS   # per enemy: the ring, its soot backing, the plaque
const BLOCK_SPARK_CUBES := 6
const NEAR_CULL_M := 0.9
const NEAR_VOXEL_STEP_M := 0.9            # a burst cube's edge is at most one voxel per this much distance
const RING_LIFT_M := 1.0 * VOXEL          # the ember tile's centre above the enemy's feet when the eye is close
const RING_DROP_NEAR_M := 2.6            # eye to enemy: the ring is on the ground inside this
const RING_DROP_FAR_M := 3.8             # ... and round the weapon shoulder beyond this
const GOLDEN_ANGLE := 2.39996323

## Colours are sRGB as written (the cube material reads vertex colour as sRGB; before, these were taken as
## linear light and the amber came out pale yellow).
const COLOR_TELEGRAPH_LIGHT := Color(1.0, 0.52, 0.04)
const COLOR_TELEGRAPH_HEAVY := Color(0.92, 0.12, 0.06)
const COLOR_TELEGRAPH_STRIKE := Color(1.0, 0.94, 0.78)
const COLOR_TELEGRAPH_SOOT := Color(0.10, 0.06, 0.04)
const COLOR_TELEGRAPH_TRACK := Color(0.24, 0.21, 0.20)   # cold iron: the unfilled part of the plaque
const COLOR_EMBER := Color(0.78, 0.20, 0.05)             # what every burst cube cools to
const COLOR_BLOCK_METAL := Color(1.0, 0.78, 0.30)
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
var _drawn_kind := PackedByteArray()      # what the last step drew (see debug_drawn_cubes)
var _drawn_pos := PackedVector3Array()
var _drawn_scale := PackedVector3Array()
var _drawn_col := PackedColorArray()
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
	mat.vertex_color_is_srgb = true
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


## Every box drawn by the last step(): [{kind: "burst"|"telegraph", pos, size, scale, color}] (size is the
## longest edge in metres). Kept beside the MultiMeshes because a headless renderer stores no instance data.
## For audits and tests; nothing in play reads it.
func debug_drawn_cubes() -> Array:
	var out: Array = []
	for i in _drawn_pos.size():
		var sc := _drawn_scale[i]
		out.append({"kind": "burst" if _drawn_kind[i] == 0 else "telegraph", "pos": _drawn_pos[i],
			"size": maxf(sc.x, maxf(sc.y, sc.z)), "scale": sc, "color": _drawn_col[i]})
	return out


func _put(mm: MultiMesh, index: int, kind: int, basis: Basis, scale: Vector3, pos: Vector3, col: Color) -> void:
	mm.set_instance_transform(index, Transform3D(basis.scaled_local(scale), pos))
	mm.set_instance_color(index, col)
	_drawn_kind.append(kind)
	_drawn_pos.append(pos)
	_drawn_scale.append(scale)
	_drawn_col.append(col)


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
	_cubes.append({"pos": at, "vel": Vector3.ZERO, "life": 0.12, "max_life": 0.12, "size": 4.0 * VOXEL,
		"color": COLOR_FLASH, "hang": 1.0})


## A blocked hit: 6 cubes off the shield or blade and a contact flash.
func spawn_block_spark(at: Vector3, normal: Vector3, timber := false, source := "player") -> int:
	if not _event_allowed(source):
		return 0
	_flash_cube(at)
	# Hot gold reads against timber, cloth and grass alike; a timber shield throws two wood chips with it.
	var n := 1 + _burst(at, normal, COLOR_BLOCK_METAL, BLOCK_SPARK_CUBES, 130.0, 3.0, 0.45, 3.0, 0.10)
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
	# A cube closer to the eye than NEAR_CULL_M is not drawn: in first person a hit on the player throws its
	# cubes from his own chest, and a 9 cm cube 20 cm from the lens fills a tenth of the screen.
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	_drawn_kind.resize(0)
	_drawn_pos.resize(0)
	_drawn_scale.resize(0)
	_drawn_col.resize(0)
	for i in _cubes.size():
		var c: Dictionary = _cubes[i]
		if cam != null and cam.global_position.distance_to(c["pos"] as Vector3) < NEAR_CULL_M:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3(0.0, -4000.0, 0.0)))
			continue
		var frac := float(c["life"]) / maxf(float(c["max_life"]), 0.001)
		# Three steps, not a smooth fade: full size and colour, then a voxel smaller and half way to ember,
		# then one voxel of ember. It stays a glowing thing to the end.
		var stage := clampi(int(ceilf(frac * 3.0)), 1, 3)
		var edge_vox := maxf(1.0, roundf(float(c["size"]) / VOXEL) - float(3 - stage))
		if stage == 1:
			edge_vox = 1.0
		if cam != null:
			edge_vox = minf(edge_vox, maxf(1.0, floorf(cam.global_position.distance_to(c["pos"] as Vector3) / NEAR_VOXEL_STEP_M)))
		var col: Color = (c["color"] as Color).lerp(COLOR_EMBER, float(3 - stage) * 0.5)
		_put(mm, i, 0, Basis.IDENTITY, Vector3.ONE * (edge_vox * VOXEL), snap(c["pos"] as Vector3), Color(col.r, col.g, col.b, 1.0))
	mm.visible_instance_count = _cubes.size()
	_burst_mmi.visible = not _cubes.is_empty()

	# Telegraphs
	var tm := _tele_mmi.multimesh
	var tele_cam := cam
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
		# The ring closes from 0.95 m to 0.35 m and turns a quarter as it does. Seen from a boom's length it
		# is round the weapon shoulder, where it reads over cover and other bodies; as the eye comes inside
		# RING_DROP_FAR_M (first person, or a camera pushed in by a wall) it sinks to the enemy's feet, because
		# at shoulder height it stood between the player and the face and weapon he has to read.
		var radius := lerpf(0.95, 0.35, p)
		var near := 1.0
		if tele_cam != null:
			near = smoothstep(RING_DROP_NEAR_M, RING_DROP_FAR_M, tele_cam.global_position.distance_to(at + Vector3(0.0, h * 0.72, 0.0)))
		var ring_y := lerpf(RING_LIFT_M, h * 0.72, near)
		# Far: 2-voxel cubes on soot cubes. Near: 2 x 0.5 x 2 voxel ember tiles on 3 x 0.5 x 3 soot tiles.
		var tile_h := lerpf(0.5, 2.0, near) * VOXEL
		var soot_w := lerpf(3.0, 2.0, near) * VOXEL
		var soot_h := lerpf(0.5, 2.0, near) * VOXEL
		for i in RING_CUBES:
			if n + 1 >= MAX_TELEGRAPH_CUBES:
				break
			var a := TAU * float(i) / float(RING_CUBES) + p * PI * 0.5
			var pos := snap(at + Vector3(cos(a) * radius, ring_y, sin(a) * radius))
			_put(tm, n, 1, Basis.IDENTITY, Vector3(2.0 * VOXEL, tile_h, 2.0 * VOXEL), pos, col)
			n += 1
			_put(tm, n, 1, Basis.IDENTITY, Vector3(soot_w, soot_h, soot_w), pos - Vector3(0.0, (tile_h + soot_h) * 0.5, 0.0), COLOR_TELEGRAPH_SOOT)
			n += 1
		# The tell plaque over the head: a slab that faces the camera (turned about the vertical only, so
		# its voxels stay upright), 10 x 4 x 1 voxels, with an 8 x 2 track, a fill that grows from the
		# left in whole voxels, and a notch under the middle.
		if n + PLAQUE_PARTS > MAX_TELEGRAPH_CUBES:
			continue
		var right := _view_right()
		var facing := Basis(right, Vector3.UP, right.cross(Vector3.UP))   # z points at the viewer
		var centre := at + Vector3(0.0, h + 0.44, 0.0)
		var lit := int(ceilf(p * float(BAR_STEPS)))
		_put(tm, n, 1, facing, Vector3(10.0, 4.0, 1.0) * VOXEL, centre, COLOR_TELEGRAPH_SOOT)
		n += 1
		_put(tm, n, 1, facing, Vector3(float(BAR_STEPS), 2.0, 0.5) * VOXEL, centre + facing.z * (0.5 * VOXEL), COLOR_TELEGRAPH_TRACK)
		n += 1
		var fill_w := maxf(float(lit), 0.01)
		var fill_at := centre + facing.x * ((fill_w - float(BAR_STEPS)) * 0.5 * VOXEL) + facing.z * (0.75 * VOXEL)
		_put(tm, n, 1, facing, Vector3(fill_w, 2.0, 0.5) * VOXEL, fill_at, col)
		n += 1
		_put(tm, n, 1, facing, Vector3(2.0, 1.0, 1.0) * VOXEL, centre - Vector3(0.0, 2.5 * VOXEL, 0.0), col if p >= 0.85 else COLOR_TELEGRAPH_SOOT)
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
