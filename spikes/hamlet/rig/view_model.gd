class_name ViewModel
extends Node
## The 1st-person weapon presentation (a "viewmodel"): the player's own sword arm and weapon drawn by a
## second camera with its own field of view, held low and to the right like Barony or Minecraft, and
## composited over the world view. The world-space body keeps swinging its real weapon for hit detection
## and for the 3rd-person view; in 1st person the main camera does not draw that body's head, chest, arms
## or weapon, only this.
##
## How it is drawn: a SubViewport shares the game's World3D. Its camera copies the main camera's
## transform every frame, uses VM_FOV, and only draws render layer VM_LAYER, where the viewmodel's meshes
## live. The viewport is transparent and shown full-screen on a CanvasLayer under the HUD. Because it is a
## separate pass, the viewmodel never clips into walls, and the world's lights and shadows still fall on it
## (it sits at the eye). Its meshes cast no shadows.
##
## Motion: a pose is {grip: Vector3, blade: Vector3, forearm: Vector3} in the anchor's space (camera space
## scaled by VM_SCALE; -z ahead, +x right, +y up). The fist sits at `grip`, the blade (weapon +z) points
## along `blade`, and the forearm comes from `forearm` (the direction from the fist back to the elbow).
## Attack clips are sampled on the ActionFSM's own clock with the same keys as the body's clip, so the
## viewmodel swing and the hit sweep are in step; everything else eases toward its target.

const S := 1.0 / 16.0
const VM_LAYER := 1 << 11          # render layer 12: only the viewmodel camera draws it
const VM_FOV := 62.0
const VM_SCALE := 0.42             # the arm and weapon at 0.42 scale = the same picture at 1/0.42 the distance
const SHOULDER_R := Vector3(0.95, -1.1, 0.25)   # where the right arm comes from (off-screen, low right)
const SHOULDER_L := Vector3(-0.95, -1.1, 0.25)

## Viewmodel poses (anchor space). Blade family; the heavy family uses the same keys moved down (HEAVY_OFF).
## Cuts cross the middle of the screen only around their mid key (the hit), then leave it.
const POSES := {
	&"ready": {grip = Vector3(0.74, -0.70, -1.05), blade = Vector3(0.02, 0.80, -0.60)},
	&"block": {grip = Vector3(0.38, -0.30, -1.0), blade = Vector3(-0.98, 0.12, -0.15)},
	&"lowered": {grip = Vector3(0.7, -0.95, -0.9), blade = Vector3(-0.2, 0.5, -0.85)},
	&"right_wind": {grip = Vector3(0.95, -0.10, -1.0), blade = Vector3(0.50, 0.80, 0.25)},
	&"right_mid": {grip = Vector3(0.15, -0.40, -1.15), blade = Vector3(-0.80, 0.05, -0.60)},
	&"right_end": {grip = Vector3(-0.80, -0.70, -0.85), blade = Vector3(-0.75, -0.30, 0.55)},
	&"left_wind": {grip = Vector3(-0.35, -0.10, -1.0), blade = Vector3(-0.55, 0.80, 0.20)},
	&"left_mid": {grip = Vector3(0.20, -0.40, -1.15), blade = Vector3(0.80, 0.05, -0.60)},
	&"left_end": {grip = Vector3(1.05, -0.75, -0.80), blade = Vector3(0.80, -0.30, 0.50)},
	&"overhead_wind": {grip = Vector3(0.55, 0.30, -0.55), blade = Vector3(-0.05, 0.55, 0.85)},
	&"overhead_mid": {grip = Vector3(0.20, -0.05, -1.15), blade = Vector3(-0.08, 0.30, -0.95)},
	&"overhead_end": {grip = Vector3(0.15, -0.85, -0.95), blade = Vector3(-0.10, -0.85, -0.50)},
	&"thrust_wind": {grip = Vector3(0.75, -0.62, -0.55), blade = Vector3(-0.20, 0.12, -0.97)},
	&"thrust_mid": {grip = Vector3(0.30, -0.35, -1.25), blade = Vector3(-0.22, 0.10, -0.97)},
	&"thrust_end": {grip = Vector3(0.18, -0.30, -1.55), blade = Vector3(-0.15, 0.08, -0.98)},
	&"shove_wind": {grip = Vector3(0.75, -0.75, -0.7), blade = Vector3(-0.1, 0.7, -0.7)},
	&"shove_hit": {grip = Vector3(0.55, -0.55, -1.4), blade = Vector3(-0.1, 0.8, -0.6)},
}
const HEAVY_OFF := Vector3(0.0, -0.22, 0.1)

var player: Node                   # the PlayerController
var viewport: SubViewport
var camera: Camera3D
var anchor: Node3D
var arm_r: Node3D                  # origin = the right fist's wrist joint; -y along the forearm to the fist
var arm_l: Node3D
var weapon: Node3D
var family := &""
var enabled := true
var _layer: CanvasLayer
var _rect: TextureRect
var _sock_local := Vector3.ZERO    # weapon socket in hand-bone space
var _cur := {}                     # current (smoothed) pose
var _desc: Dictionary
var _mat: Material
var _glow: Material


func _init(p: Node, desc: Dictionary, mat: Material, glow: Material) -> void:
	player = p
	_desc = desc
	_mat = mat
	_glow = glow
	name = "ViewModel"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	viewport = SubViewport.new()
	viewport.name = "VMViewport"
	viewport.transparent_bg = true
	viewport.handle_input_locally = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = _screen_size()
	add_child(viewport)
	camera = Camera3D.new()
	camera.name = "VMCamera"
	camera.fov = VM_FOV
	camera.near = 0.02
	camera.far = 4.0
	camera.cull_mask = VM_LAYER
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	viewport.add_child(camera)
	camera.current = true
	anchor = Node3D.new()
	anchor.name = "Anchor"
	anchor.scale = Vector3.ONE * VM_SCALE
	camera.add_child(anchor)
	arm_r = _make_arm(&"_r")
	arm_l = _make_arm(&"_l")
	arm_l.visible = false
	_layer = CanvasLayer.new()
	_layer.name = "VMLayer"
	_layer.layer = 0
	add_child(_layer)
	_rect = TextureRect.new()
	_rect.name = "VMView"
	_rect.texture = viewport.get_texture()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_layer.add_child(_rect)
	_cur = (POSES[&"ready"] as Dictionary).duplicate()
	_setup_env.call_deferred()


## The viewmodel camera sees the world's lights but not its sky, fog or screen-space effects (they belong to
## the world pass); it keeps the tonemap and ambient light so the arm matches the world's colours.
func _setup_env() -> void:
	var w := viewport.find_world_3d()
	var src: Environment = w.environment if w and w.environment else (w.fallback_environment if w else null)
	var env: Environment = src.duplicate() if src else Environment.new()
	var amb_from_bg := env.ambient_light_source == Environment.AMBIENT_SOURCE_BG
	env.background_mode = Environment.BG_CLEAR_COLOR
	if amb_from_bg:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if env.sky else Environment.AMBIENT_SOURCE_COLOR
	if env.ambient_light_source == Environment.AMBIENT_SOURCE_SKY:
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = false
	env.volumetric_fog_enabled = false
	env.ssao_enabled = false
	env.ssil_enabled = false
	env.ssr_enabled = false
	env.sdfgi_enabled = false
	env.glow_enabled = false
	camera.environment = env


func _make_arm(side: StringName) -> Node3D:
	var arm := Node3D.new()
	arm.name = "Arm" + String(side)
	anchor.add_child(arm)
	var joints: Dictionary = _desc.joints
	var hand_j: Vector3 = joints[StringName("hand" + side)]
	# The arm is one straight stick: hand, forearm and upper arm at their joints above the wrist, plus a
	# second upper-arm sleeve so the arm runs off the edge of the screen.
	var parts := [[&"hand", 0.0], [&"lower_arm", 0.0], [&"upper_arm", 0.0], [&"upper_arm", 3.0]]
	for e: Array in parts:
		var b := StringName(String(e[0]) + side)
		var part: Dictionary = (_desc.parts as Dictionary).get(b, {})
		if part.is_empty():
			continue
		var v: VoxelVolume = part.volume
		var sz := v.get_size()
		var mi := MeshInstance3D.new()
		mi.mesh = v.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, part.offset)
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, _glow if mi.mesh.surface_get_name(i) == "glow" else _mat)
		mi.position = ((joints[b] as Vector3) - hand_j + Vector3(0, float(e[1]), 0)) * S
		arm.add_child(mi)
	var sock := Node3D.new()
	sock.name = "Socket"
	var sd: Array = _desc.sockets[StringName("weapon" + side)]
	sock.position = ((sd[1] as Vector3) - hand_j) * S
	_sock_local = sock.position
	arm.add_child(sock)
	_set_layers(arm)
	return arm


func _set_layers(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).layers = VM_LAYER
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_set_layers(c)


func set_family(f: StringName) -> void:
	family = f
	if weapon:
		weapon.queue_free()
		weapon = null
	if f != &"":
		weapon = WeaponKit.make(f, _mat, _glow)
		arm_r.get_node("Socket").add_child(weapon)
		_set_layers(weapon)
	arm_l.visible = f == &"heavy"


func set_shown(on: bool) -> void:
	enabled = on
	if _layer:
		_layer.visible = on
	if viewport:
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


static func _screen_size() -> Vector2i:
	var ml := Engine.get_main_loop() as SceneTree
	var s := ml.root.size if ml and ml.root else Vector2i(1600, 900)
	return Vector2i(maxi(s.x, 16), maxi(s.y, 16))


## Places the viewmodel for this frame: follows `main_cam`, poses the arm from the FSM / animator state.
func update(main_cam: Camera3D, dt: float) -> void:
	if camera == null or not enabled:
		return
	var sz := _screen_size()
	if viewport.size != sz:
		viewport.size = sz
	camera.global_transform = main_cam.global_transform
	var target := _target()
	var fsm: ActionFSM = player.fsm
	var exact := fsm.is_attack() or fsm.state == ActionFSM.State.SHOVE
	var k := 1.0 if exact else 1.0 - exp(-16.0 * dt)
	for key in [&"grip", &"blade"]:
		var a: Vector3 = _cur[key]
		var b: Vector3 = target[key]
		_cur[key] = b if k >= 1.0 else (a.lerp(b, k) if key == &"grip" else a.slerp(b.normalized(), k).normalized())
	var grip: Vector3 = _cur.grip
	# Walking: a small figure-eight bob, like Minecraft's hand.
	var anim: RigAnimator = player.anim
	var bob := anim.gait_w * (0.5 + 0.5 * anim.run_w)
	grip += Vector3(sin(anim.phase) * 0.035, -absf(cos(anim.phase)) * 0.045, 0.0) * bob
	grip += Vector3(0, sin(anim.t * 1.6) * 0.006, 0)
	_place(arm_r, grip, _cur.blade, SHOULDER_R)
	if family == &"heavy" and weapon:
		var gl := (weapon.get_node("GripL") as Node3D)
		var gl_anchor := anchor.global_transform.affine_inverse() * gl.global_position
		_place(arm_l, gl_anchor, _cur.blade, SHOULDER_L, false)


## The pose the FSM asks for (anchor space).
func _target() -> Dictionary:
	var fsm: ActionFSM = player.fsm
	var out: Dictionary
	if fsm.clip != &"" and (fsm.is_attack() or fsm.state == ActionFSM.State.SHOVE):
		out = _sample(fsm)
	elif fsm.state == ActionFSM.State.BLOCK:
		out = POSES[&"block"]
	elif fsm.state in [ActionFSM.State.DODGE, ActionFSM.State.STAGGER, ActionFSM.State.HITSTUN]:
		out = POSES[&"lowered"]
	else:
		out = POSES[&"ready"]
	out = out.duplicate()
	if family == &"heavy":
		out.grip = (out.grip as Vector3) + HEAVY_OFF
	return out


## Samples the clip the body is playing on the same keys and clock (smoothstep between keys, as the
## animator does). A charged swing winds a little deeper.
func _sample(fsm: ActionFSM) -> Dictionary:
	var c: Dictionary = player.style.clip(fsm.clip)
	var keys: Array = c.get("keys", [])
	if keys.is_empty():
		return POSES[&"ready"]
	var ct := fsm.clip_t
	var a: Dictionary = _pose_for(keys[0][1])
	var b: Dictionary = a
	var f := 0.0
	if ct > float(keys[0][0]):
		a = _pose_for(keys[-1][1])
		b = a
		for i in range(keys.size() - 1):
			if ct <= float(keys[i + 1][0]):
				a = _pose_for(keys[i][1])
				b = _pose_for(keys[i + 1][1])
				f = (ct - float(keys[i][0])) / maxf(float(keys[i + 1][0]) - float(keys[i][0]), 0.0001)
				f = f * f * (3.0 - 2.0 * f)
				break
	var grip := (a.grip as Vector3).lerp(b.grip, f)
	var fb := f
	if b == POSES[&"ready"] and a != b:
		# The recovery comes back low, under the target, and the blade only rises once the hand is home,
		# so the cut crosses the middle of the screen once (at the hit) and not again on the way back.
		grip.y -= sin(f * PI) * 0.45
		fb = f * f * f
	var blade := (a.blade as Vector3).normalized().slerp((b.blade as Vector3).normalized(), fb).normalized()
	if fsm.state == ActionFSM.State.WINDUP and fsm.charge() > 0.0:
		var deep := fsm.charge() * 0.15
		grip += (grip - (POSES[&"ready"].grip as Vector3)) * deep
	return {grip = grip, blade = blade}


## A key pose name from the style (e.g. &"blade_right_wind") -> a viewmodel pose.
func _pose_for(style_pose: StringName) -> Dictionary:
	var s := String(style_pose)
	var cut := s.find("_")
	var tail := StringName(s.substr(cut + 1)) if cut >= 0 else style_pose
	return POSES.get(tail, POSES[&"ready"])


## Puts an arm so its fist is at `grip` with the weapon's +z along `blade` and the forearm reaching back
## toward `shoulder`.
func _place(arm: Node3D, grip: Vector3, blade: Vector3, shoulder: Vector3, holds := true) -> void:
	var z := blade.normalized()
	var back := (shoulder - grip).normalized()       # fist -> elbow: the hand's +y
	var y := back - z * back.dot(z)
	if y.length_squared() < 0.01:
		y = Vector3.UP - z * z.y
	y = y.normalized()
	var x := y.cross(z).normalized()
	var bas := Basis(x, y, z)
	if not holds:
		# The off hand only grips: its forearm comes straight from its own shoulder.
		y = back
		z = (bas.z - y * bas.z.dot(y)).normalized()
		x = y.cross(z).normalized()
		bas = Basis(x, y, z)
	arm.transform = Transform3D(bas, grip - bas * _sock_local)


## Screen coverage of the viewmodel (fraction of the screen, 0..1) rasterised on a coarse grid from the
## real mesh triangles: the test of "the weapon at rest does not fill the view".
func coverage(grid := Vector2i(160, 90), aspect := 16.0 / 9.0) -> Dictionary:
	var cells := PackedByteArray()
	cells.resize(grid.x * grid.y)
	var inv := camera.global_transform.affine_inverse()
	var ty := tan(deg_to_rad(camera.fov) * 0.5)
	var tx := ty * aspect
	var tris := _triangles(anchor)
	for tri: Array in tris:
		var pts := PackedVector2Array()
		var behind := false
		for wp: Vector3 in tri:
			var c := inv * wp
			if c.z > -0.001:
				behind = true
				break
			pts.append(Vector2(c.x / -c.z / tx, c.y / -c.z / ty))
		if behind:
			continue
		var lo := Vector2(minf(pts[0].x, minf(pts[1].x, pts[2].x)), minf(pts[0].y, minf(pts[1].y, pts[2].y)))
		var hi := Vector2(maxf(pts[0].x, maxf(pts[1].x, pts[2].x)), maxf(pts[0].y, maxf(pts[1].y, pts[2].y)))
		var x0 := clampi(int(floor((lo.x + 1.0) * 0.5 * grid.x)), 0, grid.x - 1)
		var x1 := clampi(int(ceil((hi.x + 1.0) * 0.5 * grid.x)), 0, grid.x - 1)
		var y0 := clampi(int(floor((lo.y + 1.0) * 0.5 * grid.y)), 0, grid.y - 1)
		var y1 := clampi(int(ceil((hi.y + 1.0) * 0.5 * grid.y)), 0, grid.y - 1)
		for gy in range(y0, y1 + 1):
			for gx in range(x0, x1 + 1):
				var q := Vector2((gx + 0.5) / grid.x * 2.0 - 1.0, (gy + 0.5) / grid.y * 2.0 - 1.0)
				if Geometry2D.point_is_inside_triangle(q, pts[0], pts[1], pts[2]):
					cells[gy * grid.x + gx] = 1
	var n := 0
	for v in cells:
		n += v
	return {fraction = float(n) / cells.size(), cells = cells, grid = grid}


## Whether a screen point (NDC, y up) is covered, given a coverage() result.
static func covered(cov: Dictionary, ndc: Vector2) -> bool:
	var g: Vector2i = cov.grid
	var gx := int((ndc.x + 1.0) * 0.5 * g.x)
	var gy := int((ndc.y + 1.0) * 0.5 * g.y)
	if gx < 0 or gy < 0 or gx >= g.x or gy >= g.y:
		return false
	return (cov.cells as PackedByteArray)[gy * g.x + gx] == 1


func _triangles(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).is_visible_in_tree():
			var mi := c as MeshInstance3D
			var f := mi.mesh.get_faces()
			var xf := mi.global_transform
			for i in range(0, f.size(), 3):
				out.append([xf * f[i], xf * f[i + 1], xf * f[i + 2]])
		out.append_array(_triangles(c))
	return out
