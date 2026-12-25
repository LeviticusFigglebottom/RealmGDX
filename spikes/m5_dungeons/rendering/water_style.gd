class_name WaterStyle
extends RefCounted
## Presets for the one Realm water shader (shaders/water.gdshader): puddle, pond, lake, river, ocean.
## A chunk that contains water asks for the preset of its body type; everything else (sky colour,
## wind, flow, foam around objects) comes from the shared globals and the scene itself.

const SHADER := preload("res://shaders/water.gdshader")

const PRESETS := {
	&"puddle": {absorption = Vector3(0.9, 0.6, 0.5), scatter_color = Color("#3a4a50"), scatter = 0.15, clarity = 2.0,
		refraction = 0.015, ripple_strength = 0.25, foam_width = 0.0, shore_foam = 0.0, churn = 0.0, caustics = 0.0, edge_fade = 0.01},
	&"cave": {absorption = Vector3(16.0, 11.0, 9.0), scatter_color = Color("#1a2420"), scatter = 0.5, clarity = 0.5,
		refraction = 0.02, ripple_strength = 0.12, ripple_scale = 1.4, reflection_strength = 0.55, foam_width = 0.0, shore_foam = 0.0, churn = 0.0, caustics = 0.0, edge_fade = 0.03},
	&"reliquary": {absorption = Vector3(1.8, 0.58, 0.42), scatter_color = Color("#0c5c64"), scatter = 0.72, clarity = 1.05,
		refraction = 0.03, ripple_strength = 0.36, ripple_scale = 1.3, reflection_strength = 0.65, foam_width = 0.12, shore_foam = 0.0, churn = 0.1, caustics = 0.65, edge_fade = 0.025},
	&"pond": {absorption = Vector3(0.7, 0.28, 0.2), scatter_color = Color("#2c5a48"), scatter = 0.8, clarity = 0.6,
		refraction = 0.03, ripple_strength = 0.4, foam_width = 0.18, shore_foam = 0.0, churn = 0.6, caustics = 0.5},
	&"lake": {absorption = Vector3(0.95, 0.30, 0.18), scatter_color = Color("#0b5262"), scatter = 0.62, clarity = 1.05,
		refraction = 0.04, ripple_strength = 0.55, foam_width = 0.24, shore_foam = 0.0, churn = 0.4, caustics = 1.0},
	&"river": {absorption = Vector3(0.5, 0.16, 0.1), scatter_color = Color("#2a6a6a"), scatter = 0.7, clarity = 0.9,
		refraction = 0.05, ripple_strength = 0.7, foam_width = 0.36, shore_foam = 0.22, churn = 1.3, caustics = 0.9},
	&"ocean": {absorption = Vector3(0.38, 0.09, 0.05), scatter_color = Color("#0f5a78"), scatter = 0.9, clarity = 1.3,
		refraction = 0.05, ripple_strength = 0.85, ripple_scale = 0.55, foam_width = 0.5, shore_foam = 0.22, churn = 1.0, caustics = 1.0},
}

static var _ripples: Texture2D


static func material(preset: StringName) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"ripples", ripples())
	# Without a live WaterRipples wake_tex bound, Vulkan defaults unbound sampler2D to white (wk.b = 1.0 -> full foam!).
	# Disable wake foam/normal by default until a caller explicitly binds wake_tex.
	m.set_shader_parameter(&"wake_foam", 0.0)
	m.set_shader_parameter(&"wake_normal", 0.0)
	for k: String in PRESETS[preset]:
		m.set_shader_parameter(StringName(k), PRESETS[preset][k])
	return m


## Shared tiling ripple normal map (generated synchronously & deterministically so capture scripts never grab blank normals).
static func ripples() -> Texture2D:
	if _ripples == null:
		var n := FastNoiseLite.new()
		n.seed = 4041
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.024
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 4
		var img := n.get_seamless_image(256, 256, false, false, 0.1, false)
		img.bump_map_to_normal_map(5.0)
		img.generate_mipmaps()
		_ripples = ImageTexture.create_from_image(img)
	return _ripples
