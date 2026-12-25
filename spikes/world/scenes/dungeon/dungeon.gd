extends Node3D
## Dungeon test scene (phase 1): the look of Realm underground. Torchlight and braziers in dusty
## air, glowing fungus in the damp corners, one shaft of daylight through a crack in the roof.
## Controls: right-drag look, WASD move, Q/E down/up, Shift fast, number keys for views.
## Tab: walk mode, at the height of the villager figure (26 voxels, ~1.6 m), with collision, Space jumps,
## mouse looks. Villager figures stand about as a scale reference.

const S := 1.0 / 16.0
const CHUNK := 64
const OFF := Vector3(-DungeonBuilder.NX / 2.0, 0.0, -DungeonBuilder.NZ / 2.0)

var builder := DungeonBuilder.new()
var lights := LightPool.new()
var environment: Environment
var sun: SpotLight3D
var _mat_voxel: ShaderMaterial
var _mat_glow: ShaderMaterial
var _cam: Camera3D
var _views := {}
var _look := false
var _yaw := 0.0
var _pitch := 0.0
var _walker: CharacterBody3D
var _walking := false
var _doors: Array[DungeonDoor] = []
var _audio: DungeonAudio
var _stride := 0.0
var _was_floor := true
var _fall := 0.0
var _silt: Array = []
const EYE := 24.0 * S          # eye height of a 26-voxel figure
const EYE_CROUCH := 12.0 * S
const JUMP := 3.6              # m/s: clears about 0.65 m (10 voxels)
const CACHE := "user://dungeon_cache.bin"
var _capsule: CapsuleShape3D
var _capsule_node: CollisionShape3D
var _crouched := false
var _eye := EYE
var _cam_y := 0.0


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	_generate()
	var t1 := Time.get_ticks_msec()
	builder.volume.bake_sky()
	var t2 := Time.get_ticks_msec()
	_make_materials()
	_build_meshes()
	print("Dungeon: generated in %d ms, sky baked in %d ms, meshed in %d ms" % [t1 - t0, t2 - t1, Time.get_ticks_msec() - t2])
	_build_environment()
	_build_audio()
	_build_lights()
	_build_dust()
	_build_figures()
	_build_trader()
	_build_doors()
	_build_steam()
	_build_camera()
	_build_walker()
	_build_life()
	_build_patrons()
	_build_sound_sources()


## The generated dungeon is cached on disk under a fingerprint of the generator's scripts: unchanged
## code reloads the voxels in a moment, any edit to a builder regenerates once and re-caches.
func _generate() -> void:
	var key := _generator_key()
	if FileAccess.file_exists(CACHE):
		var f := FileAccess.open(CACHE, FileAccess.READ)
		var head: Variant = f.get_var()
		if head is Dictionary and head.get("key", "") == key:
			var raw := f.get_buffer(f.get_64())
			builder.volume.create(Vector3i(DungeonBuilder.NX, DungeonBuilder.NY, DungeonBuilder.NZ))
			builder.pal.apply_to(builder.volume)
			builder.volume.set_data(raw.decompress(head.size, FileAccess.COMPRESSION_ZSTD))
			builder.anchors = head.anchors
			print("Dungeon: loaded from cache")
			return
	builder.build()
	var data := builder.volume.get_data()
	var packed := data.compress(FileAccess.COMPRESSION_ZSTD)
	var w := FileAccess.open(CACHE, FileAccess.WRITE)
	if w:
		w.store_var({key = key, size = data.size(), anchors = builder.anchors})
		w.store_64(packed.size())
		w.store_buffer(packed)


func _generator_key() -> String:
	var text := "%d,%d,%d|" % [DungeonBuilder.NX, DungeonBuilder.NY, DungeonBuilder.NZ]
	for dir: String in ["res://world/", "res://scenes/dungeon/"]:
		var files := Array(DirAccess.get_files_at(dir))
		files.sort()
		for f: String in files:
			if f.ends_with(".gd"):
				text += FileAccess.get_file_as_string(dir + f)
	return text.md5_text()


func vpos(v: Vector3) -> Vector3:
	return (v + OFF) * S


# ---------- world ----------

func _make_materials() -> void:
	_mat_voxel = ShaderMaterial.new()
	_mat_voxel.shader = load("res://shaders/voxel.gdshader")
	_mat_voxel.set_shader_parameter(&"conditions", 0.0)
	_mat_voxel.set_shader_parameter(&"sky_floor", 0.5)
	_mat_glow = ShaderMaterial.new()
	_mat_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_mat_glow.set_shader_parameter(&"energy", 2.4)


var world: VoxelWorld   # VoxelWorld path (spikes/world): vw=1 on the command line


func _build_meshes() -> void:
	var root := Node3D.new()
	root.name = "Voxels"
	add_child(root)
	if "vw=1" in OS.get_cmdline_user_args():
		_build_meshes_vw(root)
		return
	if "vw=2" in OS.get_cmdline_user_args():   # diagnostic: VoxelWorld section meshes merged per 64-column
		_build_meshes_vw_merged(root)
		return
	# All chunks mesh in parallel in the engine; collision comes back already merged into large
	# rectangles, so the physics shapes are small and quick to build.
	for c: Dictionary in builder.volume.build_chunks(CHUNK, S, OFF, true):
		var mesh: ArrayMesh = c.mesh
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, _mat_glow if mesh.surface_get_name(i) == "glow" else _mat_voxel)
		var faces: PackedVector3Array = c.faces
		if not faces.is_empty():
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(faces)
			var body := StaticBody3D.new()   # walk-mode collision
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body.add_child(cs)
			mi.add_child(body)
		root.add_child(mi)


## The same voxels through VoxelWorld: 64^3 section meshes + bitmask greedy collision per section.
func _build_meshes_vw(root: Node3D) -> void:
	var t0 := Time.get_ticks_usec()
	world = VoxelWorld.new()
	world.import_volume(builder.volume, Vector3i.ZERO, world.register_volume_palette(builder.volume, false))
	world.set_mesh_params(S, OFF)
	world.bake_all_sky()
	var n := 0
	for e: Dictionary in world.build_all_meshes(8):
		var mesh: ArrayMesh = e.mesh
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, _mat_glow if mesh.surface_get_name(i) == "glow" else _mat_voxel)
		if "aabb=col" in OS.get_cmdline_user_args():   # diagnostic: cull bounds of the whole 64-column (old partition)
			var sec: Vector3i = e.section
			mi.custom_aabb = AABB(Vector3(sec.x * 64 + OFF.x, OFF.y, sec.z * 64 + OFF.z) * S, Vector3(64, DungeonBuilder.NY, 64) * S)
		var faces := world.build_section_collision(e.section)
		if not faces.is_empty():
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(faces)
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body.add_child(cs)
			mi.add_child(body)
		root.add_child(mi)
		n += 1
	print("VoxelWorld: %d sections meshed + collided in %d ms" % [n, (Time.get_ticks_usec() - t0) / 1000])


func _build_meshes_vw_merged(root: Node3D) -> void:
	world = VoxelWorld.new()
	world.import_volume(builder.volume, Vector3i.ZERO, world.register_volume_palette(builder.volume, false))
	world.set_mesh_params(S, OFF)
	world.bake_all_sky()
	var cols := {}
	for e: Dictionary in world.build_all_meshes(8):
		var k := Vector2i(e.section.x, e.section.z)
		if not cols.has(k):
			cols[k] = []
		cols[k].append(e.mesh)
	for k in cols:
		var merged := {}
		for m: ArrayMesh in cols[k]:
			for i in m.get_surface_count():
				var nm := m.surface_get_name(i)
				var a := m.surface_get_arrays(i)
				if not merged.has(nm):
					merged[nm] = a
					continue
				var b: Array = merged[nm]
				var base: int = (b[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				for t in Mesh.ARRAY_MAX:
					if t == Mesh.ARRAY_INDEX or a[t] == null:
						continue
					var arr = b[t]          # packed arrays are values: append to a copy, store it back
					arr.append_array(a[t])
					b[t] = arr
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for j in idx.size():
					idx[j] += base
				var all: PackedInt32Array = b[Mesh.ARRAY_INDEX]
				all.append_array(idx)
				b[Mesh.ARRAY_INDEX] = all
		var mesh := ArrayMesh.new()
		for nm in ["solid", "sway", "glow"]:
			if merged.has(nm):
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, merged[nm])
				mesh.surface_set_name(mesh.get_surface_count() - 1, nm)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, _mat_glow if mesh.surface_get_name(i) == "glow" else _mat_voxel)
		root.add_child(mi)


# ---------- air and light ----------

## Underground there is no sky: a dim cool fill stands in for light bounced about the stone, the
## air is dusty (volumetric fog) so every flame wears a halo, and the daylight crack throws a beam.
func _build_environment() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#040509")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#2c3a56")
	environment.ambient_light_energy = 0.4
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.ssao_enabled = true
	environment.ssao_radius = 0.6
	environment.ssao_intensity = 1.6
	environment.ssil_enabled = true
	environment.ssil_radius = 3.0
	environment.ssil_intensity = 0.8
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.008
	environment.volumetric_fog_albedo = Color(0.62, 0.66, 0.72)
	environment.volumetric_fog_anisotropy = 0.55
	environment.volumetric_fog_length = 48.0
	environment.volumetric_fog_ambient_inject = 0.12
	environment.volumetric_fog_sky_affect = 0.0
	environment.glow_enabled = true
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_MIX
	environment.glow_mix = 0.06
	environment.glow_hdr_threshold = 0.0
	for i in 7:
		environment.set_glow_level(i, [0.0, 0.55, 0.8, 1.0, 1.0, 0.9, 0.75][i])
	var we := WorldEnvironment.new()
	we.environment = environment
	add_child(we)

	# Daylight through the roof crack: a local spot light aimed down the shaft (not a world sun), so
	# every shaft a generated dungeon has is its own self-contained piece.
	var dir := DungeonBuilder.LIGHT_DIR.normalized()
	var land := vpos(Vector3(builder.anchors.shaft) + Vector3(0.5, 0.0, 0.5))
	sun = SpotLight3D.new()
	sun.name = "Daylight"
	sun.light_color = Color("#ffe6c4")
	sun.light_energy = 8.0
	sun.light_volumetric_fog_energy = 5.0
	sun.spot_range = 18.0
	sun.spot_angle = 9.0
	sun.spot_angle_attenuation = 0.6
	sun.spot_attenuation = 0.0
	sun.shadow_enabled = true
	sun.shadow_bias = 0.02
	sun.shadow_normal_bias = 0.8
	sun.position = land - dir * 16.0
	sun.basis = Basis.looking_at(dir, Vector3.FORWARD)
	add_child(sun)
	# What you see looking up the shaft: a patch of bright sky.
	var sky := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(6.0, 6.0)
	q.flip_faces = true
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.78, 0.88, 1.0) * 4.0
	q.material = m
	sky.mesh = q
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.position = vpos(builder.anchors.sky) + Vector3(0, 0.05, 0)
	add_child(sky)


func _build_lights() -> void:
	lights.shadow_slots = 0 if "noshadow" in OS.get_cmdline_user_args() else 4   # noshadow: diagnostic
	lights.pool_size = 72
	lights.night = 1.0
	add_child(lights)
	for p: Vector3 in builder.anchors.torches:
		lights.add(LightPool.Kind.TORCH, vpos(p + Vector3(0, 1.5, 0)))
		_flame(p, 0.6, 10)
	for p: Vector3 in builder.anchors.braziers:
		lights.add(LightPool.Kind.FIRE, vpos(p + Vector3(0, 6, 0)), 1.3)
		_flame(p, 1.7, 22)
		_embers(vpos(p))
	for p: Vector3 in builder.anchors.fungus:
		lights.add(LightPool.Kind.FUNGUS, vpos(p))
	# The shop: the hearth, hanging lanterns, candles everywhere.
	for p: Vector3 in builder.anchors.hearth:
		lights.add(LightPool.Kind.FIRE, vpos(p + Vector3(0, 6, 4)), 1.15)
		_flame(p, 1.5, 24)
		_embers(vpos(p))
	for p: Vector3 in builder.anchors.lamps:
		lights.add(LightPool.Kind.LAMP, vpos(p), 0.9)
	for p: Vector3 in builder.anchors.get("cold", []):
		lights.add(LightPool.Kind.COLD, vpos(p), 1.0)
	for g: Dictionary in builder.anchors.get("stained", []):
		lights.add(LightPool.Kind.STAINED, vpos(g.pos), 1.0, g.tint)
	for i in builder.anchors.candles.size():
		var p: Vector3 = builder.anchors.candles[i]
		_flame(p, 0.22, 4)
		lights.add(LightPool.Kind.LAMP, vpos(p + Vector3(0, 1, 0)), 0.22)


func _flame(p: Vector3, size: float, cubes: int) -> void:
	var f := VoxelFlame.new()
	f.size = size
	f.cubes = cubes
	f.voxel = S
	f.position = vpos(p)
	add_child(f)


func _embers(at: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = 24
	p.lifetime = 2.2
	p.preprocess = 2.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.0
	pm.gravity = Vector3(0, 0.1, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(3.0, 1.4, 0.4, 1.0))
	ramp.set_color(1, Color(1.5, 0.3, 0.05, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * S * 0.6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cube.material = m
	p.draw_pass_1 = cube
	p.position = at + Vector3(0, 0.3, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


## Dust hanging in the hall: single lit voxels drifting slowly; they glitter in the daylight beam
## and in the torchlight, and vanish in the dark between.
func _build_dust() -> void:
	var p := GPUParticles3D.new()
	p.amount = 500
	p.lifetime = 14.0
	p.preprocess = 14.0
	var lo := vpos(Vector3(DungeonBuilder.HALL.lo))
	var hi := vpos(Vector3(DungeonBuilder.HALL.hi))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = (hi - lo) * 0.5
	pm.direction = Vector3(0.3, -0.2, 0.1)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.01
	pm.initial_velocity_max = 0.05
	pm.gravity = Vector3(0, -0.004, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.15
	pm.turbulence_noise_scale = 4.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.9, 0.85, 0.75, 0.0))
	ramp.add_point(0.2, Color(0.9, 0.85, 0.75, 0.8))
	ramp.add_point(0.8, Color(0.9, 0.85, 0.75, 0.8))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.9, 0.85, 0.75, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * S * 0.35
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	cube.material = m
	p.draw_pass_1 = cube
	p.position = (lo + hi) * 0.5
	p.visibility_aabb = AABB(-(hi - lo) * 0.5, hi - lo)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


# ---------- scale ----------

## Villager figures (the overworld's Barony-proportioned person) placed about the rooms.
func _build_figures() -> void:
	var vol := VillagerBuilder.new(builder.pal).build()
	var size := vol.get_size()
	var mesh := vol.build_mesh(Vector2i(0, 0), Vector2i(size.x, size.z), S, Vector3(-size.x / 2.0, 0, -size.z / 2.0))
	var fy := DungeonBuilder.FY
	for spot: Array in [
			[Vector3(250, fy, 252), 2.6], [Vector3(186, fy, 214), 3.4],      # hall floor, foot of the stair
			[Vector3(300, DungeonBuilder.GALLERY_Y, 120), 0.0],               # on the gallery
			[Vector3(90, fy, 258), -1.6], [Vector3(276, fy, 322), 3.1]]:      # entrance tunnel, cave-in
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, _mat_voxel)
		mi.position = vpos(spot[0])
		mi.rotation.y = spot[1]
		add_child(mi)


## The bespoke NPCs: the shopkeeper on his crate, the innkeeper behind the bar.
func _build_trader() -> void:
	var t := TraderBuilder.new(builder.pal)
	t.build()
	var tp := t.parts()
	tp.cues = [[&"trader_hum", 12.0, 26.0]]
	_place_npc(tp, builder.anchors.trader)
	var k := InnkeeperBuilder.new(builder.pal)
	k.build()
	_place_npc(k.parts(), builder.anchors.innkeeper)
	var pr := PrisonerBuilder.new(builder.pal)
	pr.build()
	var pp := pr.parts()
	pp.voice = &"prisoner_mutter"
	pp.cues = [[&"bars_rattle", 18.0, 40.0], [&"cough", 12.0, 30.0]]
	_place_npc(pp, builder.anchors.prisoner)
	var gp := GoblinPriestBuilder.new(builder.pal)
	gp.build()
	var gpp := gp.parts()
	gpp.voice = &"goblin_prayer"
	gpp.cues = [[&"page_turn", 7.0, 15.0], [&"goblin_grumble", 14.0, 30.0]]
	_place_npc(gpp, builder.anchors.priest)


## Every door in the dungeon swings: E opens or shuts the one you're facing within reach.
func _build_doors() -> void:
	var db := DoorBuilder.new(builder.pal)
	for spot: Dictionary in builder.anchors.doors:
		var door := DungeonDoor.new()
		door.setup(spot, db, _mat_voxel, vpos(spot.hinge))
		add_child(door)
		door.swung.connect(func(open: bool, locked: bool) -> void:
			_audio.play(&"door_locked" if locked else (&"door_open" if open else &"door_close"), door.handle_position(), -2.0))
		_doors.append(door)


func _use_door() -> void:
	var eye := _cam.global_position
	var fwd := -_cam.global_basis.z
	var best: DungeonDoor = null
	var best_score := 0.0
	for door in _doors:
		var to := door.handle_position() - eye
		var dist := to.length()
		if dist > 2.6:
			continue
		var facing := fwd.dot(to / maxf(dist, 0.01))
		var score := facing - dist * 0.15
		if facing > 0.35 and score > best_score:
			best_score = score
			best = door
	if best:
		best.toggle()


## Steam curling off the bath water.
func _build_steam() -> void:
	for at: Vector3 in builder.anchors.steam:
		var p := GPUParticles3D.new()
		p.amount = 28
		p.lifetime = 5.0
		p.preprocess = 5.0
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(0.6, 0.02, 0.35)
		pm.direction = Vector3.UP
		pm.spread = 12.0
		pm.initial_velocity_min = 0.05
		pm.initial_velocity_max = 0.1
		pm.gravity = Vector3(0, 0.02, 0)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.25
		pm.turbulence_noise_scale = 1.5
		var grow := Curve.new()
		grow.max_value = 5.0
		grow.add_point(Vector2(0, 1.0))
		grow.add_point(Vector2(1, 5.0))
		var gt := CurveTexture.new()
		gt.curve = grow
		pm.scale_curve = gt
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.95, 0.93, 0.9, 0.0))
		ramp.add_point(0.2, Color(0.95, 0.93, 0.9, 0.16))
		ramp.set_color(ramp.get_point_count() - 1, Color(0.9, 0.9, 0.9, 0.0))
		var rt := GradientTexture1D.new()
		rt.gradient = ramp
		pm.color_ramp = rt
		p.process_material = pm
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * S
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		cube.material = m
		p.draw_pass_1 = cube
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = vpos(at)
		add_child(p)


## The living dungeon: water in the channels and puddles, drips, and every small creature.
func _build_life() -> void:
	# Underground there is no sky for water to mirror: rays that leave the screen find darkness.
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.006, 0.007, 0.009))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.012, 0.012, 0.014))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0, 0, 0, 0))
	var water := WaterBodies.new()
	water.name = "Water"
	add_child(water)
	water.setup(builder.anchors.get("water", []), S, OFF)
	var drips := Drips.new()
	drips.name = "Drips"
	add_child(drips)
	drips.setup(builder.anchors.get("drips", []), S, OFF, player_position)
	drips.landed.connect(func(at: Vector3) -> void: _audio.play(&"drip", at, -6.0, 14.0, 0.0))
	var critters := Critters.new()
	critters.name = "Critters"
	add_child(critters)
	critters.setup(CritterWorld.new(builder.volume, S, OFF, _mat_voxel, player_position), builder.anchors)
	critters.noise.connect(func(kind: StringName, at: Vector3) -> void:
		_audio.play(kind, at, SMALL_SOUNDS.get(kind, -6.0), 10.0, 0.25))


# ---------- sound ----------

## How loud the critters' noises play (dB): little things are quiet, a roost taking off is not.
const SMALL_SOUNDS := {&"bugs_scatter": -10.0, &"bug_crawl": -16.0, &"spider_scuttle": -12.0, &"moth_flutter": -12.0,
		&"moth_tap": -10.0, &"rat_sniff": -12.0, &"rat_skitter": -6.0, &"rat_squeak": -6.0, &"bats_takeoff": 0.0, &"bat_flap": -6.0}


## Music and ambience by area: the first box the listener is in wins, so small rooms come first.
func _build_audio() -> void:
	var U := DungeonUndercroft
	var C := DungeonChapel
	var P := DungeonPrison
	var B := DungeonBuilder
	var everything := {lo = Vector3i.ZERO, hi = Vector3i(B.NX, B.NY, B.NZ)}
	var areas: Array = [
		[[U.CELLAR, U.HATCH], &"amb_cellar", &"inn_theme"],
		[[C.CRYPT, C.POOL, C.STAIRWELL, C.COLLAPSE], &"amb_crypt", &"chapel_theme"],
		[[C.CHANNEL_N, C.CHANNEL_W, U.DRAIN_A, U.DRAIN_B, U.SERVICE, B.FLOOR_HOLE], &"amb_drains", &"dungeon_theme"],
		[[C.NAVE, C.CELL], &"amb_chapel", &"chapel_theme"],
		[[{lo = DungeonInn.LO, hi = DungeonInn.HI}, U.PASSAGE], &"amb_inn", &"inn_theme"],
		[[{lo = DungeonShop.LO, hi = DungeonShop.HI}], &"amb_shop", &"shop_theme"],
		[[{lo = DungeonShop.PASSAGE_LO, hi = DungeonShop.PASSAGE_HI}], &"amb_tunnel", &"shop_theme"],
		[[P.GUARD, P.UPPER, P.CORR, P.BAY, P.INTERRO, B.APPROACH, B.CRAWL], &"amb_gaol", &"dungeon_theme"],
		[[B.HALL, B.HIGH], &"amb_hall", &"dungeon_theme"],
		[[everything], &"amb_tunnel", &"dungeon_theme"]]
	var zones: Array = []
	for a: Array in areas:
		for box: Dictionary in a[0]:
			zones.append({lo = vpos(Vector3(box.lo)) - Vector3(0.1, 0.1, 0.1), hi = vpos(Vector3(box.hi)) + Vector3(0.1, 0.1, 0.1), amb = a[1], music = a[2]})
	_audio = DungeonAudio.new()
	_audio.name = "Audio"
	add_child(_audio)
	_audio.setup(zones, player_position)
	_silt = builder.pal.groups.get(&"silt", [])


## The things that sound all the time: fires, water, seeps, flies, rats in the walls.
func _build_sound_sources() -> void:
	for p: Vector3 in builder.anchors.torches:
		_audio.loop(&"fire_torch", vpos(p + Vector3(0, 2, 0)), -10.0, 6.0)
	for p: Vector3 in builder.anchors.braziers:
		_audio.loop(&"fire_brazier", vpos(p + Vector3(0, 6, 0)), -4.0, 12.0)
	for p: Vector3 in builder.anchors.hearth:
		_audio.loop(&"fire_hearth", vpos(p + Vector3(0, 6, 4)), -4.0, 12.0)
	for p: Vector3 in builder.anchors.get("seeps", []):
		_audio.loop(&"water_seep", vpos(p), -10.0, 5.0)
	for p in builder.anchors.get("flies", []):
		_audio.loop(&"flies_buzz", vpos(Vector3(p) + Vector3(0, 6, 0)), -12.0, 5.0)
	var rats: Array = builder.anchors.get("rats", [])
	for i in range(0, rats.size(), 3):
		_audio.loop(&"rat_nest", vpos(rats[i].pos), -16.0, 5.0)
	# Water: one source per patch of 24 voxels that holds a fair bit of it; running in the drains.
	var cells := {}
	for c: Vector3i in builder.anchors.get("water", []):
		var k := Vector3i(c.x / 24, c.y / 8, c.z / 24)
		if not cells.has(k):
			cells[k] = [Vector3.ZERO, 0]
		cells[k][0] += Vector3(c)
		cells[k][1] += 1
	var drains := [DungeonChapel.CHANNEL_N, DungeonChapel.CHANNEL_W, DungeonUndercroft.DRAIN_A, DungeonUndercroft.DRAIN_B]
	for k: Vector3i in cells:
		var n: int = cells[k][1]
		if n < 40:
			continue
		var at: Vector3 = cells[k][0] / n
		var running := false
		for d: Dictionary in drains:
			if at.x >= d.lo.x and at.x <= d.hi.x and at.z >= d.lo.z and at.z <= d.hi.z and at.y <= d.hi.y:
				running = true
		_audio.loop(&"water_stream" if running else &"water_lap", vpos(at + Vector3(0, 1, 0)), -8.0, 9.0)


## Footsteps from what is underfoot: a stride's length of walking on the floor is one step.
func _footsteps(delta: float) -> void:
	var on_floor := _walker.is_on_floor()
	var surface := _underfoot()
	if on_floor and not _was_floor and _fall < -2.5:
		_audio.land(surface)
		_stride = 0.0
	_was_floor = on_floor
	_fall = _walker.velocity.y
	if not on_floor:
		return
	var speed := Vector2(_walker.velocity.x, _walker.velocity.z).length()
	if speed < 0.2:
		_stride = 0.45            # the next step comes soon after setting off
		return
	_stride += speed * delta
	var length := 0.5 if _crouched else (0.85 if speed > 4.0 else 0.62)
	if _stride >= length:
		_stride = 0.0
		_audio.step(surface, -12.0 if _crouched else (1.5 if speed > 4.0 else -2.0))


func _underfoot() -> StringName:
	var v := Vector3i(((_walker.global_position / S) - OFF + Vector3(0, -0.5, 0)).floor())
	var id := builder.volume.get_voxel(v.x, v.y, v.z)
	if id == 0:
		id = builder.volume.get_voxel(v.x, v.y - 1, v.z)
	if id in _silt:
		return &"water"
	match builder.pal.surface_of(id):
		VoxelPalette.Surface.WOOD, VoxelPalette.Surface.CLOTH:
			return &"wood"
		VoxelPalette.Surface.SOIL, VoxelPalette.Surface.MUD, VoxelPalette.Surface.GRASS, VoxelPalette.Surface.LEAF:
			return &"dirt"
	return &"stone"


## Where the player's eye is (the free camera, or the walker's head).
func player_position() -> Vector3:
	return _cam.global_position


## The inn's patrons (DungeonInn._patrons).
func _build_patrons() -> void:
	for spot: Dictionary in builder.anchors.get("patrons", []):
		var pb := PatronBuilder.new(spot.recipe)
		pb.build()
		_place_npc(pb.parts(), spot)
	for spot: Dictionary in builder.anchors.get("skeletons", []):
		var sk := SkeletonBuilder.new(spot.pose)
		sk.build()
		_place_npc(sk.parts(), spot)


func _place_npc(parts: Dictionary, spot: Dictionary) -> void:
	var npc := VoxelNpc.new()
	npc.setup(parts, _mat_voxel, _mat_glow)
	npc.position = vpos(spot.pos)
	npc.rotation.y = spot.yaw
	add_child(npc)
	npc.noise.connect(_audio.play)
	if npc.voice != &"":
		_audio.loop(npc.voice, npc.position + Vector3(0, 1.1, 0), -4.0, 9.0)


func _build_walker() -> void:
	_walker = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 5.0 * S
	cap.height = 26.0 * S
	cs.shape = cap
	cs.position.y = 13.0 * S
	_capsule = cap
	_capsule_node = cs
	_walker.add_child(cs)
	_walker.floor_snap_length = 7.0 * S        # follows stair treads down
	_walker.floor_max_angle = deg_to_rad(50.0)
	add_child(_walker)


func _toggle_walk() -> void:
	_walking = not _walking
	if _walking:
		var q := PhysicsRayQueryParameters3D.create(_cam.global_position, _cam.global_position + Vector3.DOWN * 20.0)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		_walker.global_position = hit.position if hit else _cam.global_position - Vector3(0, EYE, 0)
		_walker.velocity = Vector3.ZERO
		_cam_y = _walker.global_position.y + _eye
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _walk(delta: float) -> void:
	var dir := Vector3(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), 0.0,
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	dir = (Basis(Vector3.UP, _yaw) * dir).normalized()
	_crouch(Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C))
	var speed := 1.6 if _crouched else (5.5 if Input.is_key_pressed(KEY_SHIFT) else 3.0)
	_walker.velocity.x = dir.x * speed
	_walker.velocity.z = dir.z * speed
	if _walker.is_on_floor():
		if Input.is_key_pressed(KEY_SPACE) and not _crouched:
			_walker.velocity.y = JUMP
	else:
		_walker.velocity.y -= 9.8 * delta
	# Step up onto stair treads and kerbs (up to 7 voxels) instead of stopping dead.
	var before := _walker.global_position
	_walker.move_and_slide()
	if _walker.is_on_wall() and dir != Vector3.ZERO:
		var reach := 7 if _walker.is_on_floor() else 22    # in the air: mantle up onto a ledge
		for h in range(4 if _walker.is_on_floor() else 8, reach + 1, 3 if _walker.is_on_floor() else 2):
			var up := Vector3(0, h * S, 0)
			if _walker.test_move(Transform3D(Basis(), before), up):
				break
			if not _walker.test_move(Transform3D(Basis(), before + up), dir * maxf(speed * delta, 4.0 * S)):
				_walker.global_position = before + up + dir * speed * delta
				if not _walker.is_on_floor():
					_walker.velocity.y = 0.0
				break
	# The eye glides over steps and mantles instead of snapping.
	var target := _walker.global_position.y + _eye
	_cam_y = target if absf(_cam_y - target) > 1.0 else lerpf(_cam_y, target, 1.0 - exp(-18.0 * delta))
	_cam.global_position = Vector3(_walker.global_position.x, _cam_y, _walker.global_position.z)
	_footsteps(delta)


## Crouch (Ctrl or C): the capsule halves and the eye drops; standing back up waits for headroom.
func _crouch(want: bool) -> void:
	if want and not _crouched:
		_crouched = true
		_capsule.height = 14.0 * S
		_capsule_node.position.y = 7.0 * S
	elif not want and _crouched:
		if _walker.test_move(_walker.global_transform, Vector3(0, 12.0 * S, 0)):
			return
		_crouched = false
		_capsule.height = 26.0 * S
		_capsule_node.position.y = 13.0 * S
	_eye = EYE_CROUCH if _crouched else EYE


# ---------- camera ----------

func _build_camera() -> void:
	var fy := DungeonBuilder.FY
	var gy := DungeonBuilder.GALLERY_Y
	var sh := builder.anchors.shaft as Vector3i
	_views = {
		&"hall": [Vector3(392, fy + 56, 292), Vector3(250, fy + 30, 160)],
		&"entrance": [Vector3(24, fy + 30, 264), Vector3(160, fy + 26, 264)],
		&"shaft": [Vector3(278, fy + 18, 290), Vector3(sh.x, fy + 110, sh.z)],
		&"gallery": [Vector3(388, gy + 26, 112), Vector3(260, fy + 12, 240)],
		&"cavein": [Vector3(276, fy + 34, 302), Vector3(276, fy + 18, 362)],
		&"tunnel": [Vector3(150, fy + 34, 266), Vector3(20, fy + 24, 262)],
		&"stairs": [Vector3(232, fy + 40, 250), Vector3(176, fy + 50, 150)],
		&"shopsign": [Vector3(352, fy + 40, 300), Vector3(398, fy + 48, 236)],
		&"room1": [Vector3(192, fy + 86, 579), Vector3(150, fy + 66, 640)],
		&"room2": [Vector3(213, fy + 96, 580), Vector3(246, fy + 64, 640)],
		&"room3": [Vector3(340, fy + 94, 580), Vector3(300, fy + 64, 640)],
		&"prison": [Vector3(514, fy + 30, 400), Vector3(514, fy + 18, 560)],
		&"prisoner": [Vector3(520, fy + 26, 550), Vector3(480, fy + 22, 558)],
		&"cellar": [Vector3(342, 38, 410), Vector3(326, 14, 470)],
		&"highroute": [Vector3(392, fy + 100, 118), Vector3(330, fy + 84, 250)],
		&"drain": [Vector3(516, 30, 420), Vector3(516, 16, 560)],
		&"interrogation": [Vector3(476, fy + 40, 610), Vector3(530, fy + 8, 650)],
		&"crawl": [Vector3(290, fy + 40, 312), Vector3(293, fy + 8, 340)],
		&"servants": [Vector3(372, 130, 676), Vector3(372, 88, 612)],
		&"shopdoor": [Vector3(372, fy + 34, 252), Vector3(430, fy + 14, 270)],
		&"approach": [Vector3(366, fy + 34, 262), Vector3(365, fy + 20, 300)],
		&"highstair": [Vector3(448, fy + 118, 334), Vector3(448, fy + 66, 396)],
		&"b2east": [Vector3(360, fy + 30, 352), Vector3(392, fy + 8, 378)],
		&"burrow": [Vector3(391, fy + 12, 384), Vector3(389, fy + 8, 430)],
		&"caveburrow": [Vector3(292, fy + 26, 302), Vector3(294, fy + 6, 322)],
		&"interro2": [Vector3(514, fy + 40, 608), Vector3(514, fy + 4, 640)],
		&"highmouth": [Vector3(340, fy + 104, 250), Vector3(400, fy + 108, 276)],
		&"gwindow": [Vector3(250, fy + 96, 128), Vector3(242, fy + 84, 92)],
		&"priest": [Vector3(341, fy + 29, 41), Vector3(355, fy + 26, 37.5)],
		&"apsewide": [Vector3(300, fy + 30, 53), Vector3(380, fy + 50, 53)],
		&"ratcell": [Vector3(566, 70, 466), Vector3(592, 48, 466)],
		&"bugcrypt": [Vector3(250, 22, 40), Vector3(262, 8, 30)],
		&"roost": [Vector3(262, 150, 70), Vector3(232, 186, 44)],
		&"drip": [Vector3(282, 22, 54), Vector3(295, 10, 40)],
		&"bones": [Vector3(282, 26, 52), Vector3(276, 14, 34)],
		&"tavern": [Vector3(300, 84, 400), Vector3(220, 52, 470)],
		&"dice": [Vector3(282, 74, 418), Vector3(262, 60, 430)],
		&"hearthside": [Vector3(196, 74, 470), Vector3(158, 60, 458)],
		&"cellar2": [Vector3(314, 30, 524), Vector3(340, 12, 450)],
		&"hatchtop": [Vector3(327, fy + 30, 526), Vector3(327, fy - 6, 486)],
		&"servants2": [Vector3(372, 100, 618), Vector3(372, 50, 562)],
		&"chapel": [Vector3(208, fy + 44, 53), Vector3(370, fy + 22, 53)],
		&"altar": [Vector3(328, fy + 36, 66), Vector3(376, fy + 26, 53)],
		&"chapelside": [Vector3(275, fy + 30, 138), Vector3(275, fy + 14, 92)],
		&"triforium": [Vector3(300, fy + 22, 46), Vector3(262, fy + 74, 82)],
		&"crypt": [Vector3(352, 34, 53), Vector3(212, 14, 53)],
		&"anchorite": [Vector3(334, fy + 128, 9), Vector3(356, fy + 110, 22)],
		&"channel": [Vector3(300, 30, 200), Vector3(300, 12, 100)],
		&"guard": [Vector3(414, fy + 38, 342), Vector3(540, fy + 6, 372)],
		&"inn": [Vector3(300, fy + 66, 410), Vector3(200, fy + 30, 520)],
		&"bar": [Vector3(270, fy + 28, 470), Vector3(324, fy + 26, 460)],
		&"innhearth": [Vector3(196, fy + 32, 448), Vector3(124, fy + 22, 470)],
		&"balcony": [Vector3(196, fy + 84, 552), Vector3(250, fy + 72, 572)],
		&"shop": [Vector3(452, fy + 50, 290), Vector3(590, fy + 22, 214)],
		&"counter": [Vector3(522, fy + 30, 232), Vector3(557, fy + 30, 226)],
		&"hearth": [Vector3(530, fy + 34, 236), Vector3(484, fy + 16, 160)],
		&"hoard": [Vector3(536, fy + 40, 176), Vector3(596, fy + 20, 270)],
	}
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.03
	add_child(_cam)
	_cam.make_current()
	var view := &"hall"
	for a in OS.get_cmdline_user_args():
		if _views.has(StringName(a)):
			view = StringName(a)
	set_view(view)


func set_view(view: StringName) -> void:
	var v: Array = _views[view]
	var from := vpos(v[0])
	var to := vpos(v[1])
	var d := (to - from).normalized()
	_yaw = atan2(-d.x, -d.z)
	_pitch = asin(clampf(d.y, -1.0, 1.0))
	_cam.position = from
	_apply_look()


func _apply_look() -> void:
	_cam.basis = Basis.from_euler(Vector3(_pitch, _yaw, 0.0))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_look = event.pressed
	elif event is InputEventMouseMotion and (_look or _walking):
		_yaw -= event.relative.x * 0.004
		_pitch = clampf(_pitch - event.relative.y * 0.004, -1.5, 1.5)
		_apply_look()
	elif event is InputEventKey and event.pressed and not event.echo:
		var keys := {KEY_1: &"hall", KEY_2: &"entrance", KEY_3: &"shaft", KEY_4: &"gallery", KEY_5: &"cavein", KEY_6: &"tunnel", KEY_7: &"stairs", KEY_8: &"shop", KEY_9: &"counter", KEY_0: &"hearth", KEY_MINUS: &"hoard", KEY_EQUAL: &"shopsign", KEY_F1: &"inn", KEY_F2: &"bar", KEY_F3: &"innhearth", KEY_F4: &"balcony", KEY_F5: &"room1", KEY_F6: &"room2", KEY_F7: &"room3", KEY_F8: &"prison", KEY_F9: &"prisoner", KEY_F10: &"cellar", KEY_F11: &"highroute", KEY_F12: &"drain", KEY_BRACKETLEFT: &"interrogation", KEY_BRACKETRIGHT: &"crawl", KEY_BACKSLASH: &"servants", KEY_SEMICOLON: &"chapel", KEY_APOSTROPHE: &"crypt", KEY_COMMA: &"triforium", KEY_PERIOD: &"anchorite", KEY_SLASH: &"altar"}
		if event.keycode == KEY_E and _walking:
			_use_door()
		elif event.keycode == KEY_F and not _walking:
			_use_door()
		elif event.keycode == KEY_TAB:
			_toggle_walk()
		elif event.keycode == KEY_ESCAPE and _walking:
			_toggle_walk()
		elif keys.has(event.keycode):
			if _walking:
				_toggle_walk()
			set_view(keys[event.keycode])


func _process(delta: float) -> void:
	if _walking:
		_walk(delta)
		return
	var move := Vector3(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_E)) - float(Input.is_key_pressed(KEY_Q)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	if move != Vector3.ZERO:
		var speed := 6.0 if Input.is_key_pressed(KEY_SHIFT) else 2.0
		_cam.position += _cam.basis * move.normalized() * speed * delta
