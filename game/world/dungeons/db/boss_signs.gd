class_name BossSigns
extends Node3D
## What is seen of a stone that is on its way down, and of ground that burns, in a boss's room (DbBossLive.hazards) and under the roof of
## a lord's hall (LordPieces.falls): the player reads the floor, not a line of words. A dark spot as wide as the harm, grit that runs out of
## the roof over it thicker and thicker, in the last moment the stone itself; fire smoulders on its spot for as long as it warns, then it
## burns. Stand-ins in plain cubes; the harm is not decided here.

const S := 0.0625
const STONE_S := 0.55                      # so long one sees the stone itself come
const GRIT := 260                          # for a floor of eight metres square; less for less
const FLAMES := 22
const FLAME_HZ := 10.0

var kind := ""
var radius := 1.0
var burns := false
var _q: MeshInstance3D
var _stone: MeshInstance3D
var _flames: MultiMesh
var _at := 0.0
var _n := 0


## `at`: the floor under it (world); `wide` m; `high` m over it the roof; `secs` until it lands. Round, or as a square of roof.
static func stone(parent: Node, at: Vector3, wide: Vector2, high: float, secs: float, rock: Color, seed_v: int, round_spot := false) -> BossSigns:
	var n := BossSigns.new()
	n.kind = "stone"
	n.radius = minf(wide.x, wide.y) * 0.5
	n._spot(wide, round_spot, 0.32)
	parent.add_child(n)
	n.global_position = at + Vector3(0.0, 0.03, 0.0)
	var m := n._q.material_override as StandardMaterial3D
	n.create_tween().tween_property(m, "albedo_color:a", 0.72, secs)
	# grit runs out of the roof over all of it, thicker and thicker, and lies pale on the floor: that is seen in the dark as well
	var many := clampi(int(GRIT * wide.x * wide.y / 62.0), 50, GRIT)
	var mm := _cubes(n, many, 0.1, Color(0.72, 0.68, 0.6), Color(0.3, 0.28, 0.24))      # theme-lint: ok (dust, with a little light of its own: a warning no lamp decides about)
	var way_s := sqrt(high / 4.9)             # (the first of it is on the floor as the shadow is, and all of it when the stone is)
	var falls_at := func(k: float) -> void:
		var t := k * secs
		for i in many:
			var born := secs * pow(VoxelVolume.hash3(i, 1, seed_v), 0.75) - way_s
			var x := (VoxelVolume.hash3(i, 2, seed_v) - 0.5) * wide.x
			var z := (VoxelVolume.hash3(i, 3, seed_v) - 0.5) * wide.y
			var y := high - 4.9 * maxf(0.0, t - born) * maxf(0.0, t - born)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.001 if t < born else 1.0)), Vector3(x, maxf(y, 0.02), z)))
	falls_at.call(0.0)
	n._stone = MeshInstance3D.new()
	var lump := BoxMesh.new()
	var big := minf(n.radius * 2.0, 2.0)
	lump.size = Vector3(big * 0.8, big * 0.55, big * 0.7)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = rock
	lump.material = sm
	n._stone.mesh = lump
	n._stone.rotation = Vector3(0.3, float(seed_v % 7), 0.2)
	n._stone.position.y = high
	n._stone.visible = false                  # (it is in the roof yet)
	n.add_child(n._stone)
	n.create_tween().tween_method(falls_at, 0.0, 1.0, secs)
	var down := n.create_tween()
	down.tween_interval(maxf(0.01, secs - STONE_S))
	down.tween_callback(func() -> void: n._stone.visible = true)
	down.tween_property(n._stone, "position:y", lump.size.y * 0.4, minf(secs, STONE_S)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	return n


## Ground that will burn in `radius` m about `at`: it smoulders until `burn()`.
static func fire(parent: Node, at: Vector3, radius_m: float, seed_v: int) -> BossSigns:
	var n := BossSigns.new()
	n.kind = "fire"
	n.radius = radius_m
	n._n = seed_v
	n._spot(Vector2.ONE * radius_m * 2.0, true, 0.45)
	parent.add_child(n)
	n.global_position = at + Vector3(0.0, 0.03, 0.0)
	n._flames = _cubes(n, FLAMES, 0.14, Color(0.95, 0.42, 0.1), Color(1.0, 0.36, 0.06), 1.6)      # theme-lint: ok (fire)
	n._flicker()
	return n


## A blow that comes along the floor, which no guard holds: grit runs out from under him over all the ground it will sweep, slowly at first,
## and lies in a rim at the end of its reach. Who stands inside the rim must go; who stands outside it need not. Turn it with him.
static func low(parent: Node, at: Vector3, far_m: float, cone_deg: float, yaw: float, secs: float, seed_v: int) -> BossSigns:
	cone_deg = cone_deg if cone_deg > 0.0 else 360.0      # (no cone: it goes all round him)
	var n := BossSigns.new()
	n.kind = "low"
	n.radius = far_m
	parent.add_child(n)
	n.global_position = at + Vector3(0.0, 0.03, 0.0)
	n.global_rotation.y = yaw
	var many := clampi(int(far_m * deg_to_rad(cone_deg) * 16.0), 60, GRIT)
	var mm := _cubes(n, many, 0.085, Color(0.72, 0.68, 0.6), Color(0.34, 0.31, 0.26))      # theme-lint: ok (the grit of `stone`)
	var half := deg_to_rad(cone_deg) * 0.5
	var runs := func(k: float) -> void:
		for i in many:
			var a := (VoxelVolume.hash3(i, 2, seed_v) * 2.0 - 1.0) * half
			var h := VoxelVolume.hash3(i, 3, seed_v)
			var goal := far_m * (0.94 + 0.06 * h if i % 3 != 0 else 0.3 + 0.6 * h)      # two of three run to the rim
			var t := clampf((k - 0.25 * VoxelVolume.hash3(i, 1, seed_v)) / 0.5, 0.0, 1.0)
			var r := lerpf(0.5, goal, t * t * (3.0 - 2.0 * t))
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.001 if t <= 0.0 else 1.0)),
				Vector3(sin(a) * r, 0.03 + 0.16 * sin(t * PI) * VoxelVolume.hash3(i, 4, seed_v), cos(a) * r)))
	runs.call(0.0)
	var tw := n.create_tween()
	tw.tween_method(runs, 0.0, 1.0, maxf(0.1, secs))
	tw.tween_interval(0.35)
	tw.tween_callback(n.queue_free)
	return n


func burn() -> void:
	if burns:
		return
	burns = true
	(_q.material_override as StandardMaterial3D).albedo_color = Color(0.35, 0.08, 0.02, 0.6)      # theme-lint: ok (glowing ground)
	_flicker()


## The stone is down: its shadow goes, the grit lies.
func lies() -> void:
	if _stone != null:
		_stone.queue_free()
		_stone = null
	_q.visible = false


func _process(dt: float) -> void:
	if _flames == null:
		return
	_at += dt
	if _at >= 1.0 / FLAME_HZ:
		_at = 0.0
		_n += 1
		_flicker()


## Before it burns a few low embers; then flames as high as a knee, in steps like everything here.
func _flicker() -> void:
	for i in FLAMES:
		var a := TAU * VoxelVolume.hash3(i, 4, 1)
		var r := radius * sqrt(VoxelVolume.hash3(i, 5, 1)) * 0.92
		var h := VoxelVolume.hash3(i, 6, _n) if burns else 0.0
		var tall := 1.0 + h * 4.5 * (1.15 - r / maxf(radius, 0.1)) if burns else (0.55 if VoxelVolume.hash3(i, 7, _n / 3) > 0.45 else 0.001)
		_flames.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, tall, 1.0)), Vector3(sin(a) * r, 0.07 * tall, cos(a) * r)))


func _spot(wide: Vector2, round_spot: bool, dark: float) -> void:
	_q = MeshInstance3D.new()
	if round_spot:
		var c := CylinderMesh.new()
		c.top_radius = wide.x * 0.5
		c.bottom_radius = wide.x * 0.5
		c.height = 0.01
		c.radial_segments = 12
		c.rings = 1
		_q.mesh = c
	else:
		var pm := PlaneMesh.new()
		pm.size = wide
		_q.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.02, 0.02, 0.03, dark)          # theme-lint: ok (a shadow)
	_q.material_override = m
	_q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_q)


static func _cubes(n: BossSigns, many: int, size_m: float, colour: Color, glow: Color, glow_k := 1.0) -> MultiMesh:
	var inst := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * size_m
	var gm := StandardMaterial3D.new()
	gm.albedo_color = colour
	gm.emission_enabled = true
	gm.emission = glow
	gm.emission_energy_multiplier = glow_k
	cube.material = gm
	mm.mesh = cube
	mm.instance_count = many
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(inst)
	return mm
