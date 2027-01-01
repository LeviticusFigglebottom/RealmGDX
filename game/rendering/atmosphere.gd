class_name Atmosphere
extends Node3D
## Realm's sky and air in one node: time of day, sun and moon, the voxel-cloud sky, fog that takes
## its colour from the sky (aerial perspective), low height mist, volumetric light shafts, and the
## global wind that drifts the clouds. Shared values go to shader globals (wind, cloud_*), so terrain,
## foliage, water and weather all read the same wind and the same clouds.

## Hour (0-24) -> look. Colours are sRGB. Interpolated between keys.
const KEYS := [
	{h = 0.0, zenith = "#081226", horizon = "#16223c", glow = 0.0, glow_col = "#6a4a7a", sun = "#8fa8ff", sun_e = 0.22, amb = 0.28, cloud = "#3c4862", shade = "#161e2e", ground = "#0e141e"},
	{h = 5.2, zenith = "#1a2850", horizon = "#5a5a78", glow = 0.4, glow_col = "#c07a6a", sun = "#8fa8ff", sun_e = 0.2, amb = 0.3, cloud = "#7a7a96", shade = "#2a3048", ground = "#2a3040"},
	{h = 6.4, zenith = "#3e5c98", horizon = "#f2b488", glow = 1.0, glow_col = "#ff9a58", sun = "#ff9a5a", sun_e = 0.9, amb = 0.5, cloud = "#ffd0a8", shade = "#6a6a8a", ground = "#8a8a90"},
	{h = 8.0, zenith = "#2864cc", horizon = "#9cc4e4", glow = 0.3, glow_col = "#ffc480", sun = "#ffcf8a", sun_e = 1.6, amb = 0.75, cloud = "#fff6e8", shade = "#7f92b8", ground = "#9aaab4"},
	{h = 12.0, zenith = "#1a5ad0", horizon = "#8abae8", glow = 0.0, glow_col = "#ffd8a0", sun = "#fff0d8", sun_e = 1.9, amb = 0.85, cloud = "#ffffff", shade = "#8e9ec0", ground = "#a2b2bc"},
	{h = 16.0, zenith = "#2260c4", horizon = "#a6c2dc", glow = 0.2, glow_col = "#ffc07a", sun = "#ffcc86", sun_e = 1.75, amb = 0.8, cloud = "#fff0dc", shade = "#8a94b0", ground = "#a0aeb8"},
	{h = 18.0, zenith = "#4a68ac", horizon = "#f4c28c", glow = 0.7, glow_col = "#ffa860", sun = "#ffb070", sun_e = 1.2, amb = 0.62, cloud = "#ffdcb0", shade = "#7a7a96", ground = "#9a9294"},
	{h = 19.0, zenith = "#32467c", horizon = "#f08c58", glow = 1.0, glow_col = "#ff7a40", sun = "#ff7a40", sun_e = 0.6, amb = 0.45, cloud = "#ffa878", shade = "#5a5072", ground = "#6a5a64"},
	{h = 20.2, zenith = "#162044", horizon = "#4a3c5e", glow = 0.3, glow_col = "#8a4a6a", sun = "#8fa8ff", sun_e = 0.2, amb = 0.3, cloud = "#4a4a66", shade = "#1a2034", ground = "#1a1e2c"},
	{h = 24.0, zenith = "#081226", horizon = "#16223c", glow = 0.0, glow_col = "#6a4a7a", sun = "#8fa8ff", sun_e = 0.22, amb = 0.28, cloud = "#3c4862", shade = "#161e2e", ground = "#0e141e"},
]

@export var tod := 16.0
@export var run_clock := false
@export var clock_speed := 0.4             # game hours per real second
@export var wind_dir := Vector2(0.8, 0.6)
@export var wind_strength := 1.0
@export var cloud_coverage := 0.45
@export var cloud_speed := 2.5
## Aurora activity 0..1. Later this comes from the region (latitude, season) and space weather.
@export var aurora_activity := 0.8
@export var moon_phase := 0.38             # metres per second at strength 1

var key := {}                              # current interpolated KEYS entry (for voxel GI)
var daylight := 1.0                        # 0 night .. 1 full day (for lamps, fires, glow)
var features := RenderFeatures.new()
var environment: Environment
var camera_attributes: CameraAttributesPractical
var sun: DirectionalLight3D
var overcast := 0.0       # 0..1 from the weather: soft, cool, hazy light under a thick sky
var rain := 0.0           # 0..1 from the weather: rain-tinted air, curtains, thicker mist
var steam := 0.0          # 0..1: wet ground steaming in the sun (set by the owner)
var flash := 0.0          # lightning, 0 .. ~1.5: lights the clouds, the air and the land for an instant
var flash_dir := Vector3.UP
var _curtain_drift := Vector2.ZERO
var sun_strength := 1.0   # 0..1: how strongly the sun is shining now (height, night); read by the world sim

var air: FogVolume
var air_fx: AirFX
var air_material: ShaderMaterial
var _sky_mat: ShaderMaterial
var _drift := Vector2.ZERO
var _gust := 0.0           # distance (m) the gust bands have travelled: they roll across the land
var _scroll := Vector2.ZERO  # distance the wind has carried things (water ripples scroll by this)
var wind_now := 1.0        # wind_strength smoothed: what everything actually reads (no snapping)
var _clouds_on := true
var _aurora_on := true


func _ready() -> void:
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_exposure = 1.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.5
	environment.ssao_intensity = 1.4
	environment.ssil_enabled = true
	environment.ssil_radius = 2.0
	# Fog takes its colour from the sky in each view direction, plus a low mist that pools in hollows.
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_density = 0.0022
	environment.fog_aerial_perspective = 0.75
	environment.fog_sky_affect = 0.0
	environment.fog_height = 3.2
	environment.fog_height_density = 0.1
	# Volumetric fog: light shafts through the canopy and the sunset haze.
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.0   # the air itself is the FogVolume below (shaders/air.gdshader)
	environment.volumetric_fog_anisotropy = 0.7
	environment.volumetric_fog_length = 90.0
	environment.volumetric_fog_ambient_inject = 0.25
	environment.volumetric_fog_sky_affect = 0.0
	camera_attributes = CameraAttributesPractical.new()
	camera_attributes.auto_exposure_speed = 0.8
	camera_attributes.auto_exposure_scale = 0.38
	camera_attributes.auto_exposure_min_sensitivity = 60.0
	camera_attributes.auto_exposure_max_sensitivity = 420.0  # caps how far night is lifted: nights stay dark
	var we := WorldEnvironment.new()
	we.environment = environment
	we.camera_attributes = camera_attributes
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 60.0
	sun.light_angular_distance = 0.6
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.light_volumetric_fog_energy = 1.4
	add_child(sun)
	air = FogVolume.new()
	air.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	air_material = ShaderMaterial.new()
	air_material.shader = load("res://shaders/air.gdshader")
	air.material = air_material
	add_child(air)
	air_fx = AirFX.new()
	air_fx.atmosphere = self
	add_child(air_fx)
	_register_features()
	apply()


# ---------- switchable features (A/B) ----------

func _register_features() -> void:
	features.register(&"agx", func(on: bool) -> void:
		# AgX keeps highlight colour (sunsets, fire) where ACES skews it; contrast and saturation
		# are raised so it is never flatter than the ACES look it replaces.
		environment.tonemap_mode = Environment.TONE_MAPPER_AGX if on else Environment.TONE_MAPPER_ACES
		environment.tonemap_exposure = 1.3 if on else 0.92
		environment.tonemap_agx_contrast = 1.6
		environment.tonemap_agx_white = 10.0
		environment.adjustment_enabled = on
		environment.adjustment_saturation = 1.22
		environment.adjustment_contrast = 1.04)
	features.register(&"auto_exposure", func(on: bool) -> void:
		camera_attributes.auto_exposure_enabled = on)
	features.register(&"bloom", _set_bloom)
	features.register(&"taa", func(on: bool) -> void:
		var vp := get_viewport()
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if on else Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 1.0
		vp.fsr_sharpness = 0.35
		GraphicsQuality.set_msaa(vp, Viewport.MSAA_DISABLED if on else Viewport.MSAA_2X))
	features.register(&"volumetric_fog", func(on: bool) -> void: environment.volumetric_fog_enabled = on)
	features.register(&"air_mist", func(on: bool) -> void:
		air_material.set_shader_parameter(&"mist", 0.03 if on else 0.0))
	features.register(&"motes_fireflies", func(on: bool) -> void: air_fx.visible = on)
	features.register(&"fog", func(on: bool) -> void: environment.fog_enabled = on)
	features.register(&"ssao", func(on: bool) -> void: environment.ssao_enabled = on)
	features.register(&"ssil", func(on: bool) -> void: environment.ssil_enabled = on)
	# Screen-space reflections for smooth surfaces (puddles, wet stone, metal, glass). Water has its own.
	environment.ssr_enabled = false
	environment.ssr_max_steps = 48
	environment.ssr_fade_in = 0.15
	environment.ssr_fade_out = 2.0
	environment.ssr_depth_tolerance = 0.3
	features.register(&"ssr", func(on: bool) -> void: environment.ssr_enabled = on)
	features.register(&"aurora", func(on: bool) -> void:
		_aurora_on = on
		apply())
	features.register(&"clouds_quarter_res", func(on: bool) -> void:
		_sky_mat.set_shader_parameter("quarter_res_clouds", on))
	features.register(&"clouds", func(on: bool) -> void:
		_clouds_on = on
		apply())


## Physically based bloom: every pixel contributes a little (no threshold), spread over a wide mip
## chain and mixed in, so bright things bloom in proportion to their energy. Off = the old glow.
func _set_bloom(on: bool) -> void:
	environment.glow_enabled = true
	if on:
		environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_MIX
		environment.glow_mix = 0.05
		environment.glow_hdr_threshold = 0.0
		environment.glow_intensity = 1.0
		environment.glow_strength = 1.0
		environment.glow_bloom = 0.0
		for i in 7:
			environment.set_glow_level(i, [0.0, 0.55, 0.8, 1.0, 1.0, 0.9, 0.75][i])
	else:
		environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
		environment.glow_hdr_threshold = 1.0
		environment.glow_intensity = 0.7
		environment.glow_bloom = 0.04
		for i in 7:
			environment.set_glow_level(i, [0.0, 1.0, 0.0, 1.0, 0.0, 1.0, 0.0][i])


func _process(delta: float) -> void:
	if run_clock:
		tod = fposmod(tod + delta * clock_speed, 24.0)
	# Wind eases toward its target (about a second and a half), and everything that moves with it
	# integrates distance, so a change in strength changes speed, never position: nothing jumps.
	wind_now = lerpf(wind_now, wind_strength, 1.0 - exp(-delta / 1.5))
	var wd := wind_dir.normalized()
	_gust += delta * (2.0 + 3.0 * wind_now)
	_scroll += wd * (0.4 + 0.6 * wind_now) * delta
	_drift += wd * cloud_speed * maxf(wind_now, 0.15) * delta
	_curtain_drift += wd * (1.5 + 3.0 * wind_now) * delta
	apply()


## Pushes the current time of day, wind and clouds to the sun, sky, fog and shader globals.
func apply() -> void:
	var k := _sample(tod)
	if overcast > 0.001:
		k = _overcast(k, overcast)
	key = k
	var e := sin((tod - 6.0) / 12.0 * PI)
	daylight = clampf((e + 0.08) / 0.35, 0.0, 1.0)
	var az := (tod - 12.0) / 12.0 * PI
	var el := maxf(absf(e), 0.12)
	var dir := Vector3(sin(az) * cos(el), sin(el), 0.45 + cos(az) * 0.3).normalized()
	if e < -0.05:
		dir = Vector3(-dir.x, dir.y, -dir.z)        # the moon takes over, opposite the sun
	sun.look_at_from_position(dir * 40.0, Vector3.ZERO, Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD)
	sun.light_color = k.sun
	sun.light_energy = k.sun_e
	sun.shadow_opacity = 1.0 - 0.85 * overcast   # soft, faint shadows under a thick sky

	var night := 1.0 - clampf((e + 0.12) / 0.2, 0.0, 1.0)
	_sky_mat.set_shader_parameter("zenith_color", k.zenith)
	_sky_mat.set_shader_parameter("horizon_color", k.horizon)
	_sky_mat.set_shader_parameter("ground_color", k.ground)
	_sky_mat.set_shader_parameter("glow_color", k.glow_col)
	_sky_mat.set_shader_parameter("glow_strength", k.glow)
	_sky_mat.set_shader_parameter("sun_color", k.sun)
	_sky_mat.set_shader_parameter("sun_energy", k.sun_e * (1.0 - night))
	_sky_mat.set_shader_parameter("cloud_lit", k.cloud)
	_sky_mat.set_shader_parameter("cloud_shade", k.shade)
	_sky_mat.set_shader_parameter("night", night)
	_sky_mat.set_shader_parameter("moon_dir", dir)
	_sky_mat.set_shader_parameter("aurora", night * aurora_activity * (1.0 if _aurora_on else 0.0))
	_sky_mat.set_shader_parameter("star_turn", tod / 24.0 * TAU)
	_sky_mat.set_shader_parameter("moon_phase", moon_phase)
	environment.fog_density = 0.0022 * (1.0 + 0.7 * overcast)       # rain curtains soften the distance
	air_material.set_shader_parameter(&"haze", 0.009 * (1.0 + 0.35 * overcast))
	# Rain grade: the air and the distance take a cool teal tint (deep indigo at night), so warm
	# windows, lamps and fires stand out against it.
	var tint := Color(0.3, 0.42, 0.48).lerp(Color(0.1, 0.13, 0.24), night)   # mid-tone teal: tints, never whitens
	environment.fog_light_color = (k.horizon as Color).lerp(tint, overcast * 0.85)
	environment.fog_aerial_perspective = 0.75 * (1.0 - 0.55 * overcast)
	air_material.set_shader_parameter(&"rain", rain)
	air_material.set_shader_parameter(&"rain_tint", tint.lightened(0.35))
	air_material.set_shader_parameter(&"curtain_drift", _curtain_drift)
	air_material.set_shader_parameter(&"steam", steam)
	# Lightning: clouds glow from inside, the land flashes cold white.
	_sky_mat.set_shader_parameter(&"cirrus", 0.6 * (1.0 - overcast) * (1.0 if _clouds_on else 0.0))
	_sky_mat.set_shader_parameter(&"flash", flash)
	_sky_mat.set_shader_parameter(&"flash_dir", flash_dir)
	environment.ambient_light_energy = (k.amb as float) * (1.0 + flash * 2.5)
	# Let a rainy day actually be darker: auto exposure would otherwise brighten it straight back.
	camera_attributes.exposure_multiplier = 1.0 - 0.45 * overcast
	environment.volumetric_fog_albedo = (k.sun as Color).lerp(k.horizon as Color, 0.35)  # shafts carry the sun's warmth
	if overcast > 0.01:
		environment.volumetric_fog_albedo = (environment.volumetric_fog_albedo as Color).lerp(tint.lightened(0.3), overcast)
	if not features.is_enabled(&"bloom"):
		environment.glow_intensity = lerpf(0.9, 0.6, daylight)

	var w := wind_dir.normalized()
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(w.x, w.y, wind_now, _gust))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", _scroll)
	RenderingServer.global_shader_parameter_set(&"cloud_offset", _drift)
	RenderingServer.global_shader_parameter_set(&"sun_dir", dir)
	# Sky colours for anything that reflects the sky (water, wet surfaces), linear like the sky renders.
	var zl := (k.zenith as Color).srgb_to_linear()
	var hl := (k.horizon as Color).srgb_to_linear()
	var sl := (k.sun as Color).srgb_to_linear() * (k.sun_e as float) * (1.0 - night)
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(zl.r, zl.g, zl.b))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(hl.r, hl.g, hl.b))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(sl.r, sl.g, sl.b, 1.0 - night))
	RenderingServer.global_shader_parameter_set(&"sky_night", night)
	sun_strength = clampf(dir.y * 2.0, 0.0, 1.0) * (1.0 - night)
	air_material.set_shader_parameter(&"mist_color", (k.horizon as Color).lerp(Color(0.85, 0.88, 0.95), 0.5))
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", cloud_coverage if _clouds_on else 0.0)


## The time-of-day key under a thick sky: the sun dims and softens, the sky greys toward a cool
## blue-grey (never flat grey: it keeps a hint of the hour's colour), clouds darken underneath, and the
## sky's fill light rises a little so shade opens up the way it does on an overcast day.
func _overcast(k: Dictionary, o: float) -> Dictionary:
	var c := k.duplicate()
	var grey_hi := Color(0.56, 0.66, 0.7)    # cool teal-grey, never flat grey
	var grey_lo := Color(0.34, 0.45, 0.52)
	c.zenith = (k.zenith as Color).lerp(grey_lo * (k.zenith as Color).get_luminance() * 1.6, o)
	c.horizon = (k.horizon as Color).lerp(grey_hi * maxf((k.horizon as Color).get_luminance() * 1.2, 0.2), o * 0.9)
	c.sun_e = (k.sun_e as float) * (1.0 - 0.93 * o)
	c.sun = (k.sun as Color).lerp(Color(0.85, 0.88, 0.95), o * 0.6)
	c.glow = (k.glow as float) * (1.0 - 0.7 * o)
	c.cloud = (k.cloud as Color).lerp((k.cloud as Color) * 0.62 + grey_hi * 0.2, o)
	c.shade = (k.shade as Color).lerp((k.shade as Color) * 0.75, o)
	c.amb = (k.amb as float) * (1.0 - 0.15 * o)
	return c


func bind_wetness(texture: Texture3D, origin: Vector3, extent: Vector3) -> void:
	air_material.set_shader_parameter(&"wetness_grid", texture)
	air_material.set_shader_parameter(&"grid_origin", origin)
	air_material.set_shader_parameter(&"grid_extent", extent)


func _sample(hour: float) -> Dictionary:
	var i := 0
	while i < KEYS.size() - 2 and hour >= KEYS[i + 1].h:
		i += 1
	var a: Dictionary = KEYS[i]
	var b: Dictionary = KEYS[i + 1]
	var t := clampf((hour - a.h) / (b.h - a.h), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var out := {}
	for key in a:
		if key == "h":
			continue
		if a[key] is String:
			out[key] = Color(a[key]).srgb_to_linear().lerp(Color(b[key]).srgb_to_linear(), t).linear_to_srgb()
		else:
			out[key] = lerpf(a[key], b[key], t)
	return out
