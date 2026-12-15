extends Node3D
## Visual vertical slice: the approved tile at the north-west corner of a 48 x 44 m region
## (forest, lake, stream and waterfall, farm, dock, bridge, standing stones).
## Controls: left-drag orbit, right-drag pan, wheel zoom, 1-9 views, T run clock, [ ] time, G wind, R weather.

const S := 1.0 / 16.0                 # metres per voxel
const CHUNK := 80                     # voxels per mesh chunk side
const OFF := Vector3(-SliceBuilder.NX / 2.0, 0.0, -SliceBuilder.NZ / 2.0)  # voxel offset (centres the tile)
const FLAME_COLORS := [Color("#ffe070"), Color("#ffb030"), Color("#ff7a1a"), Color("#e04010")]
const _SLICE_CANONICAL_ACTIONS: Array[StringName] = [
	&"camera_zoom_in",
	&"camera_zoom_out",
	&"debug_cycle_time",
	&"debug_wind_cycle",
	&"debug_weather_cycle",
	&"debug_time_step_back",
	&"debug_time_step_forward",
]
const _SLICE_LOCAL_ACTIONS: Dictionary = {
	&"slice_camera_orbit": "MOUSE_BUTTON_LEFT",
	&"slice_camera_pan": "MOUSE_BUTTON_RIGHT",
}
const _SLICE_VIEW_BINDINGS: Array = [
	[&"slice_view_overview", "KEY_1", &"overview"],
	[&"slice_view_village", "KEY_2", &"village"],
	[&"slice_view_close", "KEY_3", &"close"],
	[&"slice_view_region", "KEY_4", &"region"],
	[&"slice_view_lake", "KEY_5", &"lake"],
	[&"slice_view_forest", "KEY_6", &"forest"],
	[&"slice_view_underwater", "KEY_U", &"underwater"],
	[&"slice_view_falls", "KEY_7", &"falls"],
	[&"slice_view_farm", "KEY_8", &"farm"],
	[&"slice_view_bridge", "KEY_9", &"bridge"],
]

var builder := RegionBuilder.new()
var atmosphere := Atmosphere.new()
var conditions: SurfaceConditions
var weather := Weather.new()
var rain_fx := RainFX.new()
var lightning := LightningFX.new()
var _water_mat: ShaderMaterial
var _fall_spot := Vector3.ZERO
var _fall_t := 0.0
var _wind_mul := 1.0   # G: calm / breeze / gale, on top of the weather's wind
var lights := LightPool.new()
var ripples: WaterRipples
var _duck: Node3D
var _duck_t := 0.0
var _flames: Array[MeshInstance3D] = []
var _flame_root: Node3D
var _mat_voxel: ShaderMaterial
var _mat_glow: ShaderMaterial
var _cam: Camera3D
var _orbit := {th = 0.55, ph = 0.48, r = 24.0, tgt = Vector3(0, 2.6, 0)}
var _views := {}
var _drag := 0  # 0 none, 1 orbit, 2 pan
var _time := 0.0
var _villager_pos := Vector3.ZERO
var _villager_yaw := 0.0
var _fall_rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_TRV_WEATHER, RealmRng.hash_string("slice_falls"))


func _ready() -> void:
	_ensure_slice_actions()
	var t0 := Time.get_ticks_msec()
	builder.build()
	var t1 := Time.get_ticks_msec()
	builder.volume.bake_sky()
	print("Slice: sky openness baked in %d ms" % (Time.get_ticks_msec() - t1))
	_make_materials()
	_build_world_meshes()
	print("Slice: generated in %d ms, meshed in %d ms" % [t1 - t0, Time.get_ticks_msec() - t1])
	add_child(atmosphere)
	for a in OS.get_cmdline_user_args():  # --tod=19.0 and --clouds=0.7 for captures
		if a.begins_with("tod="):
			atmosphere.tod = float(a.substr(4))
		elif a.begins_with("clouds="):
			atmosphere.cloud_coverage = float(a.substr(7))
	atmosphere.apply()
	atmosphere.features.register(&"sky_occlusion", func(on: bool) -> void:
		_mat_voxel.set_shader_parameter(&"sky_occlusion", 1.0 if on else 0.0))
	atmosphere.features.register(&"wetness", func(on: bool) -> void:
		_mat_voxel.set_shader_parameter(&"conditions", 1.0 if on else 0.0))
	atmosphere.features.register(&"leaf_translucency", func(on: bool) -> void:
		_mat_voxel.set_shader_parameter(&"translucency", 1.0 if on else 0.0))
	_build_water()
	_build_conditions()
	_build_wildlife()
	_build_villager()
	_build_fire()
	_build_smoke()
	_build_camera()
	_build_hud()
	_apply_lights()
	add_child(FeatureOverlay.new(atmosphere.features))


# ---------- world ----------

func vpos(v: Vector3) -> Vector3:
	return (v + OFF) * S


## World point `up` voxels above the ground at a column.
func _at(x: int, z: int, up: float) -> Vector3:
	return vpos(Vector3(x, builder.gh(x, z) + up, z))


## Surface conditions (wetness): simulated per half-metre cell; rain=1 / soak=<s> for captures.
func _build_conditions() -> void:
	conditions = SurfaceConditions.new()
	add_child(conditions)
	conditions.setup(builder.volume, builder.water, Vector2i(builder.nx, builder.nz), OFF, S, [_mat_voxel])
	add_child(weather)
	rain_fx.voxel_scale = S
	rain_fx.voxel_offset = OFF
	rain_fx.landing_source = func(from: Vector2i, size: Vector2i) -> Image:
		return builder.volume.build_height_image(from, size, builder.water, Vector2i(builder.nx, builder.nz))
	add_child(rain_fx)
	rain_fx.bind_wetness(conditions.texture(), conditions.grid_origin(), conditions.grid_extent())
	atmosphere.bind_wetness(conditions.texture(), conditions.grid_origin(), conditions.grid_extent())
	lightning.voxel_scale = S
	lightning.find_target = rain_fx.highest_near
	add_child(lightning)
	atmosphere.features.register(&"lightning", func(on: bool) -> void: lightning.visible = on)
	atmosphere.features.register(&"rain_fx", func(on: bool) -> void: rain_fx.visible = on)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("weather="):  # e.g. weather=rain: that front, already arrived, held
			weather.auto = false
			weather.set_front(StringName(a.substr(8)), true)
		elif a.begins_with("soak="):
			conditions.soak(float(a.substr(5)))
		elif a.begins_with("strike="):  # a ground strike this many seconds after load (captures)
			lightning.strike_in(float(a.substr(7)))
			lightning.hold = true


func _make_materials() -> void:
	_mat_voxel = ShaderMaterial.new()
	_mat_voxel.shader = load("res://shaders/voxel.gdshader")
	_mat_glow = ShaderMaterial.new()
	_mat_glow.shader = load("res://shaders/voxel_glow.gdshader")


func _material_for(surface_name: String) -> Material:
	return _mat_glow if surface_name == "glow" else _mat_voxel


func _add_voxel_mesh(mesh: ArrayMesh, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, _material_for(mesh.surface_get_name(i)))
	parent.add_child(mi)
	return mi


func _build_world_meshes() -> void:
	var root := Node3D.new()
	root.name = "Terrain"
	add_child(root)
	for cz in range(0, builder.nz, CHUNK):
		for cx in range(0, builder.nx, CHUNK):
			var mesh := builder.volume.build_mesh(Vector2i(cx, cz), Vector2i(cx + CHUNK, cz + CHUNK), S, OFF)
			if mesh.get_surface_count() > 0:
				_add_voxel_mesh(mesh, root)


func _build_water() -> void:
	var mesh := VoxelLiquid.build_mesh(builder.water, Vector2i(builder.nx, builder.nz), S, OFF)
	var top := WaterStyle.material(&"lake")
	_water_mat = top
	ripples = WaterRipples.new()
	ripples.water_height = water_height
	add_child(ripples)
	ripples.bind_material(top)
	var under := Underwater.new()
	under.water_height = water_height
	under.surface_material = top
	under.environment = atmosphere.environment
	under.hide_when_under.append(atmosphere.air_fx)
	add_child(under)
	var fall := ShaderMaterial.new()
	fall.shader = load("res://shaders/waterfall.gdshader")
	fall.set_shader_parameter(&"top_y", vpos(Vector3(builder.anchors[&"fall_top"])).y)
	fall.set_shader_parameter(&"base_y", vpos(Vector3(builder.anchors[&"fall_base"])).y)
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = mesh
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.get_surface_count():
		water.set_surface_override_material(i, fall if mesh.surface_get_name(i) == "fall" else top)
	add_child(water)
	# Spray where the waterfall lands.
	var base: Vector3i = builder.anchors[&"fall_base"]
	var mist := _particles(90, 2.2, 2 * S, Color(0.95, 0.97, 1.0, 0.5), Color(0.95, 0.97, 1.0, 0.0), true)
	mist.position = vpos(Vector3(base.x, base.y + 2, base.z - 3))
	var pm: ParticleProcessMaterial = mist.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.45, 0.05, 0.25)
	pm.direction = Vector3(0, 1, 0.3)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0, -0.4, 0)
	pm.scale_min = 0.8
	pm.scale_max = 1.8
	# Where it lands: churned foam on the pool, voxel spray leaping up, rings (ripple sim) and
	# spray that keeps the rocks around it wet (see _update_falls).
	_fall_spot = mist.position - Vector3(0, 2 * S, 0)
	top.set_shader_parameter(&"foam_spot", Vector4(_fall_spot.x, _fall_spot.y, _fall_spot.z, 1.3))
	var spray := GPUParticles3D.new()
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(0.4, 0.02, 0.2)
	sp.direction = Vector3(0, 1, 0.25)
	sp.spread = 35.0
	sp.initial_velocity_min = 1.0
	sp.initial_velocity_max = 2.6
	sp.gravity = Vector3(0, -9.8, 0)
	sp.scale_min = 0.6
	sp.scale_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(0.95, 0.97, 1.0, 0.9))
	fade.set_color(1, Color(0.95, 0.97, 1.0, 0.0))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	sp.color_ramp = ft
	spray.process_material = sp
	var dm := StandardMaterial3D.new()
	dm.vertex_color_use_as_albedo = true
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.roughness = 0.3
	var dbox := BoxMesh.new()
	dbox.size = Vector3.ONE * S
	dbox.material = dm
	spray.draw_pass_1 = dbox
	spray.amount = 160
	spray.lifetime = 0.7
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.position = _fall_spot + Vector3(0, 0.02, 0)
	add_child(spray)


## The plunge pool keeps churning: rings pushed into the ripple sim, and spray wetting the rocks.
func _update_falls(delta: float) -> void:
	_fall_t += delta
	if _fall_t < 0.15:
		return
	_fall_t = 0.0
	var j := Vector3(_fall_rng.next_range(-0.4, 0.4), 0.0, _fall_rng.next_range(-0.25, 0.25))
	ripples.splash(_fall_spot + j, 0.18, 0.035, 0.7)
	if conditions and _fall_rng.next_f01() < 0.2:
		conditions.splash(_fall_spot + Vector3(_fall_rng.next_range(-1.0, 1.0), 0.6, _fall_rng.next_range(-1.0, 1.0)), 1.6, 0.25)


## Water surface height (world y) at a world (x, z), or -INF where there is none.
func water_height(x: float, z: float) -> float:
	var vx := floori(x / S - OFF.x)
	var vz := floori(z / S - OFF.z)
	if vx < 0 or vz < 0 or vx >= builder.nx or vz >= builder.nz:
		return -INF
	var h: float = builder.water[vz * builder.nx + vx]
	return (h + OFF.y) * S if h >= 0.0 else -INF


# A little voxel duck paddling around the lake, to show the wakes.
func _build_wildlife() -> void:
	_duck = Node3D.new()
	add_child(_duck)
	var parts := [  # [size in voxels, offset in voxels, colour]
		[Vector3(4, 3, 6), Vector3(0, 1.5, 0), Color("#6b4a2e")],
		[Vector3(3, 1, 4), Vector3(0, 3.2, -0.5), Color("#8a6a48")],
		[Vector3(2, 2.5, 2), Vector3(0, 4.2, 2.6), Color("#1f6a3a")],
		[Vector3(1, 0.8, 1.4), Vector3(0, 4.0, 4.0), Color("#e8a020")],
		[Vector3(2, 1.5, 1.5), Vector3(0, 2.6, -3.4), Color("#4a3420")],
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = p[0] * S
		var m := StandardMaterial3D.new()
		m.albedo_color = p[2]
		m.roughness = 0.9
		box.material = m
		mi.mesh = box
		mi.position = p[1] * S
		_duck.add_child(mi)
	ripples.add_disturber(_duck, 0.22, 0.09)


func _update_wildlife(delta: float) -> void:
	if _duck == null:
		return
	_duck_t += delta * 0.11
	var c := Vector2(470, 548)
	var a := _duck_t
	var vx := c.x + cos(a) * 46.0 + sin(a * 2.3) * 6.0
	var vz := c.y + sin(a) * 28.0
	var pos := vpos(Vector3(vx, 0, vz))
	var h := water_height(pos.x, pos.z)
	if h == -INF:
		return  # never paddle onto land: hold the last good spot
	pos.y = h - 0.02 + sin(_duck_t * 30.0) * 0.005
	var ahead := vpos(Vector3(c.x + cos(a + 0.05) * 46.0 + sin((a + 0.05) * 2.3) * 6.0, 0, c.y + sin(a + 0.05) * 28.0))
	ahead.y = pos.y
	_duck.position = pos
	if ahead.distance_to(pos) > 0.001:
		_duck.look_at(ahead, Vector3.UP, true)


func _build_villager() -> void:
	var vol := builder.build_villager()
	var fire: Vector3i = builder.anchors[&"fire"]
	var spot := Vector2(fire.x + 13, fire.z + 9)
	var holder := Node3D.new()
	holder.position = vpos(Vector3(spot.x, builder.gh(spot.x, spot.y) + 1, spot.y))
	var to_fire := Vector2(fire.x, fire.z) - spot
	holder.rotation.y = atan2(to_fire.x, to_fire.y)  # model faces +z
	_villager_pos = holder.position
	_villager_yaw = holder.rotation.y
	add_child(holder)
	var size := vol.get_size()
	var mi := _add_voxel_mesh(vol.build_mesh(Vector2i(0, 0), Vector2i(size.x, size.z), S, Vector3(-size.x / 2.0, 0, -size.z / 2.0)), holder)
	mi.name = "Villager"


func _build_fire() -> void:
	var fire: Vector3i = builder.anchors[&"fire"]
	_flame_root = Node3D.new()
	_flame_root.position = vpos(Vector3(fire.x + 0.5, fire.y + 3, fire.z + 0.5))
	add_child(_flame_root)
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * S
	for i in 14:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = FLAME_COLORS[i % 4] * 2.2  # HDR so the flames bloom
		var mi := MeshInstance3D.new()
		mi.mesh = cube
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flame_root.add_child(mi)
		_flames.append(mi)

	add_child(lights)
	lights.add(LightPool.Kind.FIRE, _flame_root.position + Vector3(0, 0.35, 0))
	var lamp: Vector3i = builder.anchors[&"lamp"]
	lights.add(LightPool.Kind.LAMP, vpos(Vector3(lamp.x + 0.5, lamp.y, lamp.z + 1.5)))
	for l: Vector3i in builder.anchors[&"lamps"]:
		lights.add(LightPool.Kind.LAMP, vpos(Vector3(l.x + 0.5, l.y, l.z + 0.5)))
	for w: Array in builder.anchors.get(&"windows", []):
		lights.add(LightPool.Kind.WINDOW, vpos(Vector3(w[0]) + Vector3(0.5, 0.5, 0.5)))
	atmosphere.features.register(&"light_pool", lights.set_enabled)


func _particles(amount: int, lifetime: float, cube: float, color_a: Color, color_b: Color, lit: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	var pm := ParticleProcessMaterial.new()
	var ramp := Gradient.new()
	ramp.set_color(0, color_a)
	ramp.set_color(1, color_b)
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * cube
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	if not lit:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _build_smoke() -> void:
	var chimney: Vector3i = builder.anchors[&"chimney"]
	var smoke := _particles(70, 7.0, 3 * S, Color(0.72, 0.7, 0.68, 0.55), Color(0.8, 0.79, 0.77, 0.0), true)
	smoke.position = vpos(Vector3(chimney.x + 0.5, chimney.y, chimney.z + 0.5))
	var pm: ParticleProcessMaterial = smoke.process_material
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.45
	pm.gravity = Vector3(0.09, 0.03, 0.0)
	pm.scale_min = 0.8
	pm.scale_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 2.6))
	var gt := CurveTexture.new()
	gt.curve = grow
	pm.scale_curve = gt
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	smoke.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 10, 8))

	var embers := _particles(36, 1.6, 0.04, Color(1.6, 0.8, 0.25, 1.0), Color(1.2, 0.3, 0.05, 0.0), false)
	embers.position = _flame_root.position
	var em: ParticleProcessMaterial = embers.process_material
	em.direction = Vector3(0, 1, 0)
	em.spread = 22.0
	em.initial_velocity_min = 0.5
	em.initial_velocity_max = 1.1
	em.gravity = Vector3(0.05, 0.15, 0.0)
	em.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	em.emission_sphere_radius = 0.08


# ---------- lights that follow the time of day ----------

func _apply_lights() -> void:
	var night := maxf(1.0 - atmosphere.daylight, atmosphere.overcast * 0.7)   # lamps and windows come on in rain
	_mat_glow.set_shader_parameter("energy", lerpf(0.45, 2.6, night))
	lights.night = night


# ---------- camera ----------

func _build_camera() -> void:
	# The cottage views follow the builder's house_plan / house_lot (reference: x 140..205, z 118..167).
	var hb := builder.house_box()
	var hx: int = (hb.x0 + hb.x1) / 2
	var hz: int = (hb.z0 + hb.z1) / 2
	_views = {
		&"overview": {th = 0.55, ph = 0.48, r = 24.0, tgt = Vector3(0, 2.6, 0)},
		&"village": {th = 0.25, ph = 0.28, r = 9.0, tgt = Vector3(-0.6, (builder.pad_h + 20) * S, 1.2)},
		&"close": {th = 0.95, ph = 0.2, r = 3.0, tgt = vpos(Vector3(SliceBuilder.CAMP.x + 6, builder.gh(SliceBuilder.CAMP.x, SliceBuilder.CAMP.y) + 14, SliceBuilder.CAMP.y + 4))},
		# Inspection views of the cottage.
		&"front": {th = 0.3, ph = 0.14, r = 7.5, tgt = vpos(Vector3(hx + 1, builder.pad_h + 30, hb.z1))},
		&"west": {th = -PI / 2 + 0.45, ph = 0.14, r = 6.5, tgt = vpos(Vector3(hb.x0, builder.pad_h + 32, hz))},
		&"gable": {th = PI / 2 + 0.5, ph = 0.14, r = 6.5, tgt = vpos(Vector3(hb.x1, builder.pad_h + 32, hz))},
		&"villager": {th = _villager_yaw + 0.5, ph = 0.12, r = 2.0, tgt = _villager_pos + Vector3(0, 0.85, 0)},
		# The wider region.
		&"region": {th = 0.7, ph = 0.62, r = 62.0, tgt = _at(400, 360, 0)},
		&"lake": {th = PI - 0.35, ph = 0.4, r = 22.0, tgt = vpos(Vector3(505, SliceBuilder.WL, 560))},
		&"dock": {th = -1.15, ph = 0.16, r = 6.5, tgt = vpos(Vector3(builder.anchors[&"dock"]) + Vector3(0, 0.5, 0))},
		&"forest": {th = -0.6, ph = 0.12, r = 9.0, tgt = _at(470, 205, 28)},
		&"falls": {th = 0.15, ph = 0.12, r = 4.5, tgt = vpos(Vector3(builder.anchors[&"fall_top"]) + Vector3(0, -1.0, 0.2))},
		&"plunge": {th = -0.25, ph = 0.18, r = 4.5, tgt = (vpos(Vector3(builder.anchors[&"fall_top"])) + vpos(Vector3(builder.anchors[&"fall_base"]))) * 0.5},
		&"farm": {th = 0.9, ph = 0.35, r = 13.0, tgt = _at(170, 400, 6)},
		&"bridge": {th = 1.1, ph = 0.18, r = 6.5, tgt = vpos(Vector3(builder.anchors[&"bridge"]) + Vector3(0, -2, 0))},
		&"stones": {th = 0.5, ph = 0.25, r = 7.0, tgt = _at(690, 40, 16)},
		&"camp": {th = 0.8, ph = 0.25, r = 7.0, tgt = _at(420, 175, 10)},
		&"vista": {th = -0.25, ph = 0.1, r = 7.0, tgt = vpos(Vector3(470, SliceBuilder.WL + 44, 520))},
		&"sky": {th = 0.6, ph = -0.45, r = 10.0, tgt = vpos(Vector3(300, 320, 300))},
		&"sunward": {th = 2.5, ph = -0.62, r = 10.0, tgt = vpos(Vector3(300, 320, 300))},
		&"deepwood": {th = 0.9, ph = 0.05, r = 2.0, tgt = _at(420, 172, 28)},
		&"sunbeams": {th = 4.04, ph = 0.1, r = 2.0, tgt = _at(420, 172, 28)},
		&"underwater": {th = 0.5, ph = -0.18, r = 2.2, tgt = vpos(Vector3(480, SliceBuilder.WL - 16, 560))},
		&"underwater_up": {th = 0.5, ph = -0.85, r = 1.6, tgt = vpos(Vector3(480, SliceBuilder.WL - 18, 560))},
		&"duck": {th = 0.4, ph = 0.35, r = 6.0, tgt = vpos(Vector3(470, SliceBuilder.WL + 2, 540))},
		&"laketop": {th = 0.3, ph = 1.05, r = 14.0, tgt = vpos(Vector3(480, SliceBuilder.WL, 540))},
		&"eaves": {th = -0.35, ph = -0.12, r = 3.2, tgt = vpos(Vector3(hx + 4, builder.pad_h + 44, hb.z1 + 2))},
	}
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.near = 0.05
	_cam.far = 400.0
	add_child(_cam)
	var start := &"overview"
	for a in OS.get_cmdline_user_args():
		if _views.has(StringName(a)):
			start = StringName(a)
	set_view(start)


func set_view(view: StringName) -> void:
	var v: Dictionary = _views[view]
	_orbit = v.duplicate()


static func _ensure_slice_actions() -> void:
	var missing_canonical := false
	for act: StringName in _SLICE_CANONICAL_ACTIONS:
		if not InputMap.has_action(act):
			missing_canonical = true
			break
	if missing_canonical:
		var ib := InputBinder.new(true)
		for act: StringName in _SLICE_CANONICAL_ACTIONS:
			if InputMap.has_action(act):
				continue
			var def := ib.get_action_def(String(act))
			if def.is_empty():
				continue
			InputMap.add_action(act, InputBinder.DEFAULT_DEADZONE)
			for kt_v in (def.get("default_keys", []) as Array):
				var ev := InputBinder.key_token_to_event(String(kt_v))
				if ev != null:
					InputMap.action_add_event(act, ev)
			var gp_ev := InputBinder.gamepad_token_to_event(def.get("gamepad", null))
			if gp_ev != null:
				InputMap.action_add_event(act, gp_ev)
	for act_name: StringName in _SLICE_LOCAL_ACTIONS.keys():
		if not InputMap.has_action(act_name):
			InputMap.add_action(act_name)
			var ev := InputBinder.key_token_to_event(String(_SLICE_LOCAL_ACTIONS[act_name]))
			if ev != null:
				InputMap.action_add_event(act_name, ev)
	for entry: Array in _SLICE_VIEW_BINDINGS:
		var act_name: StringName = entry[0]
		if not InputMap.has_action(act_name):
			InputMap.add_action(act_name)
			var ev := InputBinder.key_token_to_event(String(entry[1]))
			if ev != null:
				InputMap.action_add_event(act_name, ev)


func _unhandled_input(event: InputEvent) -> void:
	if event == null:
		return
	if event is InputEventMouseMotion and _drag != 0:
		if _drag == 1:
			_orbit.th -= event.relative.x * 0.006
			# Under water the camera may look right up (Snell's window); above it, not below the horizon much.
			var low := -1.25 if water_height(_cam.global_position.x, _cam.global_position.z) > _cam.global_position.y else -0.3
			_orbit.ph = clampf(_orbit.ph + event.relative.y * 0.005, low, 1.45)
		else:
			var k: float = _orbit.r * 0.0015
			_orbit.tgt -= _cam.global_basis.x * event.relative.x * k
			_orbit.tgt += Vector3.UP * event.relative.y * k
		return
	if InputMap.has_action(&"slice_camera_orbit"):
		if event.is_action_pressed(&"slice_camera_orbit"):
			_drag = 1
			return
		if event.is_action_released(&"slice_camera_orbit"):
			_drag = 0
			return
	if InputMap.has_action(&"slice_camera_pan"):
		if event.is_action_pressed(&"slice_camera_pan"):
			_drag = 2
			return
		if event.is_action_released(&"slice_camera_pan"):
			_drag = 0
			return
	if InputMap.has_action(&"camera_zoom_in") and event.is_action_pressed(&"camera_zoom_in"):
		_orbit.r = clampf(_orbit.r * 0.9, 1.2, 140.0)
	elif InputMap.has_action(&"camera_zoom_out") and event.is_action_pressed(&"camera_zoom_out"):
		_orbit.r = clampf(_orbit.r * 1.1, 1.2, 140.0)
	elif InputMap.has_action(&"debug_cycle_time") and event.is_action_pressed(&"debug_cycle_time"):
		atmosphere.run_clock = not atmosphere.run_clock
	elif InputMap.has_action(&"debug_wind_cycle") and event.is_action_pressed(&"debug_wind_cycle"):
		_wind_mul = {0.0: 1.0, 1.0: 1.8}.get(_wind_mul, 0.0)  # calm, breeze, gale
	elif InputMap.has_action(&"debug_weather_cycle") and event.is_action_pressed(&"debug_weather_cycle"):
		weather.cycle()  # clear -> cloudy -> drizzle -> rain -> downpour (holds; fronts stop drifting)
	elif InputMap.has_action(&"debug_time_step_back") and event.is_action_pressed(&"debug_time_step_back"):
		atmosphere.tod = fposmod(atmosphere.tod - 0.5, 24.0)
	elif InputMap.has_action(&"debug_time_step_forward") and event.is_action_pressed(&"debug_time_step_forward"):
		atmosphere.tod = fposmod(atmosphere.tod + 0.5, 24.0)
	else:
		for entry: Array in _SLICE_VIEW_BINDINGS:
			var act_name: StringName = entry[0]
			if InputMap.has_action(act_name) and event.is_action_pressed(act_name):
				set_view(entry[2] as StringName)
				return


func _process(delta: float) -> void:
	_time += delta
	_update_wildlife(delta)
	_update_falls(delta)
	_apply_lights()
	var wind := atmosphere.wind_strength
	# The weather drives the sky, the wind, the wetness simulation, the rain and the water.
	atmosphere.overcast = weather.overcast
	atmosphere.rain = weather.rain
	atmosphere.cloud_coverage = weather.clouds
	atmosphere.wind_strength = weather.wind * weather.gust * _wind_mul
	# Wet ground steams once the sun is back on it (the wetness grid decides where).
	atmosphere.steam = atmosphere.sun_strength * (1.0 - weather.overcast) * (1.0 - weather.rain)
	lightning.storm = weather.storm
	atmosphere.flash = lightning.flash if lightning.visible else 0.0
	atmosphere.flash_dir = lightning.flash_dir
	wind = atmosphere.wind_now
	conditions.rain = weather.rain
	rain_fx.intensity = weather.rain
	rain_fx.drip = weather.drip
	rain_fx.wind = atmosphere.wind_dir.normalized() * wind * 1.6
	_water_mat.set_shader_parameter(&"rain", weather.rain)
	if conditions:  # drying: sun height, clouds and night slow it; wind speeds it
		conditions.sun = atmosphere.sun_strength * (1.0 - 0.6 * atmosphere.cloud_coverage)
		conditions.wind = wind

	var o := _orbit
	var tgt: Vector3 = o.tgt
	_cam.position = tgt + Vector3(cos(o.ph) * sin(o.th), sin(o.ph), cos(o.ph) * cos(o.th)) * float(o.r)
	_cam.look_at(tgt)

	for i in _flames.size():
		var a := i * 2.4 + _time * 9.0
		var up := (i % 5) * 1.3 + (sin(a) * 0.5 + 0.5) * 3.0
		_flames[i].position = Vector3(sin(i * 1.7) * 2.2 * S + wind * up * 0.15 * S, up * S, cos(i * 2.3) * 2.2 * S)
		_flames[i].scale = Vector3.ONE * maxf(0.2, 1.6 - up * 0.22 + sin(a * 1.3) * 0.3)


# ---------- HUD ----------

func _build_hud() -> void:
	if not ClassDB.class_exists("WebView"):
		return
	var layer := CanvasLayer.new()
	add_child(layer)
	var web: Control = ClassDB.instantiate("WebView")
	web.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	web.mouse_filter = Control.MOUSE_FILTER_IGNORE
	web.set("url", "res://ui/slice_hud.html")
	layer.add_child(web)
