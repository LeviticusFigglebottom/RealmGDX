class_name OrganicPropMaterials
extends RefCounted
## Cached, shared PBR ShaderMaterial factory built on RealmGDX's organic triplanar PBR,
## terrain splat, foliage blade, and river water shaders.
##
## Ensures medieval buildings, bridges, props, and flora share a tiny pool of cached
## ShaderMaterial instances (< 20 total) for minimal GPU pipeline state changes, while
## supporting vertex-color-tinted merged ArrayMeshes in a single draw call.

const SHADER_TRIPLANAR_PATH := "res://shaders/pbr_surface_triplanar.gdshader"
const SHADER_TERRAIN_PATH := "res://shaders/terrain_splat_organic.gdshader"
const SHADER_FOLIAGE_PATH := "res://shaders/foliage_blade.gdshader"
const SHADER_WATER_PATH := "res://shaders/river_water_organic.gdshader"

const KIND_STONE := 0
const KIND_TIMBER := 1
const KIND_PLASTER := 2
const KIND_THATCH := 3
const KIND_SLATE := 4
const KIND_METAL := 5
const KIND_CLOTH := 6
const KIND_CARVED_WOOD := 7

const PRESET_NAMES: PackedStringArray = [
	"cobble_stone",
	"dressed_ashlar",
	"weathered_ruin_stone",
	"oak_timber",
	"dark_beam",
	"plaster_cream",
	"plaster_ochre",
	"roof_thatch",
	"roof_slate",
	"forged_iron",
	"tempered_steel",
	"polished_brass",
	"aged_bronze",
	"leather_brown",
	"banner_crimson",
	"banner_royal_blue",
	"banner_forest_green",
	"wheat_gold",
	"river_water",
]

static var _cache: Dictionary = {}      # op_lint: static ok, the main thread's: a worker's get_material() is SgData's
static var _foliage_cache: Dictionary = {}
static var _shader_cache: Dictionary = {}      # op_lint: static ok, the main thread's: a worker's get_material() is SgData's


static func _load_shader(path: String) -> Shader:
	if _shader_cache.has(path):
		var cached: Shader = _shader_cache[path]
		if is_instance_valid(cached):
			return cached
	var sh := ResourceLoader.load(path) as Shader
	if not is_instance_valid(sh):
		push_error("OrganicPropMaterials: failed to load shader at %s" % path)
		return null
	_shader_cache[path] = sh
	return sh


## Returns a cached PBR ShaderMaterial for the given named preset.
## Repeated calls with the same preset_name return the exact same Material instance.
static func get_material(preset_name: String) -> Material:
	if _cache.has(preset_name):
		return _cache[preset_name] as Material

	var mat: ShaderMaterial = null
	if preset_name == "river_water":
		mat = _build_river_water_material()
	else:
		var spec := _preset_spec(preset_name)
		if spec.is_empty():
			push_warning("OrganicPropMaterials: unknown preset '%s', falling back to 'cobble_stone'" % preset_name)
			return get_material("cobble_stone")
		mat = _build_triplanar_material(spec)

	_cache[preset_name] = mat
	return mat


## Returns whether preset_name is a recognized named material preset.
static func has_preset(preset_name: String) -> bool:
	return preset_name in PRESET_NAMES


## Creates a vertex-color-tinted PBR ShaderMaterial for merged multi-colored building ArrayMeshes.
## Base albedo_color is white so mesh vertex colors drive per-piece variation in a single draw call.
static func create_vertex_tinted_material(
	material_kind: int,
	roughness: float = 0.78,
	metallic: float = 0.0
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _load_shader(SHADER_TRIPLANAR_PATH)
	mat.set_shader_parameter(&"material_kind", clampi(material_kind, 0, 7))
	mat.set_shader_parameter(&"albedo_color", Color(1.0, 1.0, 1.0, 1.0))
	mat.set_shader_parameter(&"vertex_color_blend", 1.0)
	mat.set_shader_parameter(&"use_vertex_ao", 0.65)
	mat.set_shader_parameter(&"roughness_base", clampf(roughness, 0.05, 1.0))
	mat.set_shader_parameter(&"metallic_base", clampf(metallic, 0.0, 1.0))
	mat.set_shader_parameter(&"detail_scale", 1.0)
	mat.set_shader_parameter(&"bump_strength", 0.72)
	mat.set_shader_parameter(&"moss_strength", 0.25 if material_kind == KIND_STONE else 0.08)
	mat.set_shader_parameter(&"water_level", -100.0)
	return mat


## Creates a configured organic terrain splat ShaderMaterial for sculpted heightfield landscapes.
static func create_terrain_material(water_level: float = 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _load_shader(SHADER_TERRAIN_PATH)
	mat.set_shader_parameter(&"water_level", water_level)
	return mat


## Returns a cached foliage ShaderMaterial preset for MultiMeshInstance3D flora batches.
## Supported presets: meadow_grass, wildflowers, woodland_fern, river_reeds,
## canopy_oak, canopy_willow, canopy_pine, canopy_spruce.
static func get_foliage_material(preset_name: String) -> ShaderMaterial:
	if _foliage_cache.has(preset_name):
		return _foliage_cache[preset_name] as ShaderMaterial

	var mat := ShaderMaterial.new()
	mat.shader = _load_shader(SHADER_FOLIAGE_PATH)

	match preset_name:
		"meadow_grass":
			mat.set_shader_parameter(&"root_color", Color(0.16, 0.29, 0.10))
			mat.set_shader_parameter(&"tip_color", Color(0.46, 0.64, 0.22))
			mat.set_shader_parameter(&"warm_tint", Color(0.66, 0.59, 0.22))
			mat.set_shader_parameter(&"cool_tint", Color(0.18, 0.42, 0.19))
			mat.set_shader_parameter(&"color_variation", 0.28)
			mat.set_shader_parameter(&"root_ao", 0.40)
			mat.set_shader_parameter(&"backlight_strength", 0.72)
			mat.set_shader_parameter(&"sway_amplitude", 0.16)
			mat.set_shader_parameter(&"flutter_amplitude", 0.04)
			mat.set_shader_parameter(&"normal_up_bias", 0.58)
			mat.set_shader_parameter(&"fade_start", 52.0)
			mat.set_shader_parameter(&"fade_end", 78.0)
		"wildflowers":
			mat.set_shader_parameter(&"root_color", Color(0.20, 0.36, 0.13))
			mat.set_shader_parameter(&"tip_color", Color(0.48, 0.64, 0.24))
			mat.set_shader_parameter(&"color_variation", 0.18)
			mat.set_shader_parameter(&"root_ao", 0.48)
			mat.set_shader_parameter(&"backlight_strength", 0.68)
			mat.set_shader_parameter(&"enable_blossom_palette", 1.0)
			mat.set_shader_parameter(&"sway_amplitude", 0.18)
			mat.set_shader_parameter(&"flutter_amplitude", 0.045)
			mat.set_shader_parameter(&"normal_up_bias", 0.48)
			mat.set_shader_parameter(&"fade_start", 48.0)
			mat.set_shader_parameter(&"fade_end", 72.0)
		"woodland_fern":
			mat.set_shader_parameter(&"root_color", Color(0.11, 0.23, 0.09))
			mat.set_shader_parameter(&"tip_color", Color(0.30, 0.50, 0.18))
			mat.set_shader_parameter(&"warm_tint", Color(0.38, 0.54, 0.19))
			mat.set_shader_parameter(&"cool_tint", Color(0.12, 0.31, 0.15))
			mat.set_shader_parameter(&"color_variation", 0.20)
			mat.set_shader_parameter(&"root_ao", 0.36)
			mat.set_shader_parameter(&"backlight_strength", 0.62)
			mat.set_shader_parameter(&"sway_amplitude", 0.11)
			mat.set_shader_parameter(&"flutter_amplitude", 0.025)
			mat.set_shader_parameter(&"normal_up_bias", 0.42)
			mat.set_shader_parameter(&"fade_start", 58.0)
			mat.set_shader_parameter(&"fade_end", 85.0)
		"river_reeds":
			mat.set_shader_parameter(&"root_color", Color(0.18, 0.26, 0.11))
			mat.set_shader_parameter(&"tip_color", Color(0.49, 0.56, 0.24))
			mat.set_shader_parameter(&"warm_tint", Color(0.64, 0.56, 0.24))
			mat.set_shader_parameter(&"cool_tint", Color(0.22, 0.38, 0.18))
			mat.set_shader_parameter(&"color_variation", 0.22)
			mat.set_shader_parameter(&"root_ao", 0.44)
			mat.set_shader_parameter(&"backlight_strength", 0.58)
			mat.set_shader_parameter(&"sway_amplitude", 0.22)
			mat.set_shader_parameter(&"flutter_amplitude", 0.05)
			mat.set_shader_parameter(&"normal_up_bias", 0.36)
			mat.set_shader_parameter(&"fade_start", 68.0)
			mat.set_shader_parameter(&"fade_end", 95.0)
		"canopy_oak":
			mat.set_shader_parameter(&"root_color", Color(0.15, 0.27, 0.10))
			mat.set_shader_parameter(&"tip_color", Color(0.39, 0.54, 0.19))
			mat.set_shader_parameter(&"warm_tint", Color(0.56, 0.50, 0.18))
			mat.set_shader_parameter(&"cool_tint", Color(0.16, 0.35, 0.15))
			mat.set_shader_parameter(&"color_variation", 0.30)
			mat.set_shader_parameter(&"root_ao", 0.46)
			mat.set_shader_parameter(&"backlight_strength", 0.78)
			mat.set_shader_parameter(&"sway_amplitude", 0.12)
			mat.set_shader_parameter(&"flutter_amplitude", 0.045)
			mat.set_shader_parameter(&"normal_up_bias", 0.34)
			mat.set_shader_parameter(&"fade_start", 0.0)
			mat.set_shader_parameter(&"fade_end", 0.0)
		"canopy_willow":
			mat.set_shader_parameter(&"root_color", Color(0.18, 0.31, 0.16))
			mat.set_shader_parameter(&"tip_color", Color(0.45, 0.58, 0.30))
			mat.set_shader_parameter(&"warm_tint", Color(0.54, 0.58, 0.28))
			mat.set_shader_parameter(&"cool_tint", Color(0.22, 0.40, 0.25))
			mat.set_shader_parameter(&"color_variation", 0.24)
			mat.set_shader_parameter(&"root_ao", 0.50)
			mat.set_shader_parameter(&"backlight_strength", 0.82)
			mat.set_shader_parameter(&"sway_amplitude", 0.26)
			mat.set_shader_parameter(&"flutter_amplitude", 0.065)
			mat.set_shader_parameter(&"normal_up_bias", 0.30)
			mat.set_shader_parameter(&"fade_start", 0.0)
			mat.set_shader_parameter(&"fade_end", 0.0)
		"canopy_pine":
			mat.set_shader_parameter(&"root_color", Color(0.10, 0.21, 0.13))
			mat.set_shader_parameter(&"tip_color", Color(0.24, 0.39, 0.21))
			mat.set_shader_parameter(&"warm_tint", Color(0.32, 0.43, 0.20))
			mat.set_shader_parameter(&"cool_tint", Color(0.11, 0.27, 0.20))
			mat.set_shader_parameter(&"color_variation", 0.22)
			mat.set_shader_parameter(&"root_ao", 0.42)
			mat.set_shader_parameter(&"backlight_strength", 0.52)
			mat.set_shader_parameter(&"sway_amplitude", 0.09)
			mat.set_shader_parameter(&"flutter_amplitude", 0.025)
			mat.set_shader_parameter(&"normal_up_bias", 0.28)
			mat.set_shader_parameter(&"fade_start", 0.0)
			mat.set_shader_parameter(&"fade_end", 0.0)
		"canopy_spruce":
			mat.set_shader_parameter(&"root_color", Color(0.08, 0.18, 0.12))
			mat.set_shader_parameter(&"tip_color", Color(0.19, 0.34, 0.20))
			mat.set_shader_parameter(&"warm_tint", Color(0.24, 0.36, 0.19))
			mat.set_shader_parameter(&"cool_tint", Color(0.08, 0.23, 0.18))
			mat.set_shader_parameter(&"color_variation", 0.20)
			mat.set_shader_parameter(&"root_ao", 0.38)
			mat.set_shader_parameter(&"backlight_strength", 0.46)
			mat.set_shader_parameter(&"sway_amplitude", 0.08)
			mat.set_shader_parameter(&"flutter_amplitude", 0.022)
			mat.set_shader_parameter(&"normal_up_bias", 0.26)
			mat.set_shader_parameter(&"fade_start", 0.0)
			mat.set_shader_parameter(&"fade_end", 0.0)
		_:
			push_warning("OrganicPropMaterials: unknown foliage preset '%s', using 'meadow_grass'" % preset_name)
			return get_foliage_material("meadow_grass")

	_foliage_cache[preset_name] = mat
	return mat


## Returns total cached Material instances (prop + foliage presets).
static func get_cache_size() -> int:
	return _cache.size() + _foliage_cache.size()


## Releases all cached Material and Shader references for clean zero-orphan test teardown.
static func clear_cache() -> void:
	_cache.clear()
	_foliage_cache.clear()
	_shader_cache.clear()


static func _build_triplanar_material(spec: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _load_shader(SHADER_TRIPLANAR_PATH)
	mat.set_shader_parameter(&"material_kind", int(spec["kind"]))
	mat.set_shader_parameter(&"albedo_color", spec["albedo"] as Color)
	mat.set_shader_parameter(&"vertex_color_blend", float(spec.get("vcolor_blend", 0.55)))
	mat.set_shader_parameter(&"roughness_base", float(spec["roughness"]))
	mat.set_shader_parameter(&"metallic_base", float(spec.get("metallic", 0.0)))
	mat.set_shader_parameter(&"specular_base", float(spec.get("specular", 0.45)))
	mat.set_shader_parameter(&"detail_scale", float(spec.get("scale", 1.0)))
	mat.set_shader_parameter(&"bump_strength", float(spec.get("bump", 0.72)))
	mat.set_shader_parameter(&"moss_strength", float(spec.get("moss", 0.0)))
	mat.set_shader_parameter(&"wear_strength", float(spec.get("wear", 0.25)))
	mat.set_shader_parameter(&"ao_strength", float(spec.get("ao", 0.42)))
	mat.set_shader_parameter(&"sheen_strength", float(spec.get("sheen", 0.20)))
	mat.set_shader_parameter(&"water_level", float(spec.get("water_level", -100.0)))
	mat.set_shader_parameter(&"wetness_height", float(spec.get("wetness_height", 0.85)))
	return mat


static func _build_river_water_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _load_shader(SHADER_WATER_PATH)
	mat.set_shader_parameter(&"deep_color", Color(0.07, 0.21, 0.28))
	mat.set_shader_parameter(&"shallow_color", Color(0.18, 0.45, 0.44))
	mat.set_shader_parameter(&"amber_edge_tint", Color(0.44, 0.39, 0.24))
	mat.set_shader_parameter(&"sky_reflect_color", Color(0.48, 0.70, 0.90))
	mat.set_shader_parameter(&"golden_horizon_color", Color(0.96, 0.79, 0.52))
	mat.set_shader_parameter(&"flow_speed", 1.15)
	mat.set_shader_parameter(&"ripple_scale", 1.45)
	mat.set_shader_parameter(&"ripple_strength", 0.42)
	mat.set_shader_parameter(&"foam_intensity", 0.88)
	mat.set_shader_parameter(&"glint_strength", 0.85)
	return mat


static func _preset_spec(preset_name: String) -> Dictionary:
	match preset_name:
		"cobble_stone":
			return {
				"kind": KIND_STONE,
				"albedo": Color(0.49, 0.47, 0.43),
				"roughness": 0.84,
				"scale": 1.15,
				"bump": 0.82,
				"moss": 0.34,
				"wear": 0.30,
				"ao": 0.48,
			}
		"dressed_ashlar":
			return {
				"kind": KIND_STONE,
				"albedo": Color(0.67, 0.64, 0.58),
				"roughness": 0.78,
				"scale": 0.85,
				"bump": 0.68,
				"moss": 0.18,
				"wear": 0.20,
				"ao": 0.42,
			}
		"weathered_ruin_stone":
			return {
				"kind": KIND_STONE,
				"albedo": Color(0.39, 0.39, 0.37),
				"roughness": 0.89,
				"scale": 0.95,
				"bump": 0.92,
				"moss": 0.64,
				"wear": 0.55,
				"ao": 0.56,
			}
		"oak_timber":
			return {
				"kind": KIND_TIMBER,
				"albedo": Color(0.45, 0.31, 0.19),
				"roughness": 0.79,
				"scale": 1.10,
				"bump": 0.76,
				"moss": 0.12,
				"wear": 0.28,
				"ao": 0.44,
			}
		"dark_beam":
			return {
				"kind": KIND_TIMBER,
				"albedo": Color(0.24, 0.17, 0.12),
				"roughness": 0.83,
				"scale": 1.00,
				"bump": 0.80,
				"moss": 0.08,
				"wear": 0.32,
				"ao": 0.48,
			}
		"plaster_cream":
			return {
				"kind": KIND_PLASTER,
				"albedo": Color(0.84, 0.79, 0.69),
				"roughness": 0.91,
				"scale": 1.00,
				"bump": 0.52,
				"moss": 0.04,
				"wear": 0.26,
				"ao": 0.34,
			}
		"plaster_ochre":
			return {
				"kind": KIND_PLASTER,
				"albedo": Color(0.76, 0.59, 0.36),
				"roughness": 0.90,
				"scale": 1.00,
				"bump": 0.56,
				"moss": 0.05,
				"wear": 0.30,
				"ao": 0.36,
			}
		"roof_thatch":
			return {
				"kind": KIND_THATCH,
				"albedo": Color(0.64, 0.52, 0.28),
				"roughness": 0.93,
				"scale": 1.25,
				"bump": 0.95,
				"moss": 0.22,
				"wear": 0.35,
				"ao": 0.54,
			}
		"roof_slate":
			return {
				"kind": KIND_SLATE,
				"albedo": Color(0.31, 0.35, 0.40),
				"roughness": 0.62,
				"specular": 0.52,
				"scale": 1.20,
				"bump": 0.84,
				"moss": 0.16,
				"wear": 0.24,
				"ao": 0.48,
			}
		"forged_iron":
			return {
				"kind": KIND_METAL,
				"albedo": Color(0.28, 0.29, 0.31),
				"roughness": 0.38,
				"metallic": 0.88,
				"specular": 0.65,
				"scale": 1.80,
				"bump": 0.56,
				"wear": 0.36,
				"ao": 0.38,
			}
		"tempered_steel":
			return {
				"kind": KIND_METAL,
				"albedo": Color(0.68, 0.71, 0.75),
				"roughness": 0.26,
				"metallic": 0.92,
				"specular": 0.72,
				"scale": 2.00,
				"bump": 0.42,
				"wear": 0.20,
				"ao": 0.30,
			}
		"polished_brass":
			return {
				"kind": KIND_METAL,
				"albedo": Color(0.84, 0.67, 0.29),
				"roughness": 0.28,
				"metallic": 0.90,
				"specular": 0.72,
				"scale": 1.90,
				"bump": 0.38,
				"wear": 0.18,
				"ao": 0.28,
			}
		"aged_bronze":
			return {
				"kind": KIND_METAL,
				"albedo": Color(0.55, 0.44, 0.26),
				"roughness": 0.42,
				"metallic": 0.84,
				"specular": 0.62,
				"scale": 1.70,
				"bump": 0.58,
				"wear": 0.48,
				"ao": 0.42,
			}
		"leather_brown":
			return {
				"kind": KIND_CLOTH,
				"albedo": Color(0.36, 0.22, 0.13),
				"roughness": 0.68,
				"scale": 1.80,
				"bump": 0.48,
				"wear": 0.30,
				"ao": 0.36,
				"sheen": 0.18,
			}
		"banner_crimson":
			return {
				"kind": KIND_CLOTH,
				"albedo": Color(0.62, 0.14, 0.15),
				"roughness": 0.86,
				"scale": 1.60,
				"bump": 0.44,
				"wear": 0.22,
				"ao": 0.32,
				"sheen": 0.30,
			}
		"banner_royal_blue":
			return {
				"kind": KIND_CLOTH,
				"albedo": Color(0.16, 0.29, 0.58),
				"roughness": 0.86,
				"scale": 1.60,
				"bump": 0.44,
				"wear": 0.22,
				"ao": 0.32,
				"sheen": 0.30,
			}
		"banner_forest_green":
			return {
				"kind": KIND_CLOTH,
				"albedo": Color(0.16, 0.39, 0.21),
				"roughness": 0.86,
				"scale": 1.60,
				"bump": 0.44,
				"wear": 0.22,
				"ao": 0.32,
				"sheen": 0.30,
			}
		"wheat_gold":
			return {
				"kind": KIND_THATCH,
				"albedo": Color(0.78, 0.64, 0.27),
				"roughness": 0.88,
				"scale": 1.50,
				"bump": 0.85,
				"moss": 0.0,
				"wear": 0.20,
				"ao": 0.42,
			}
	return {}
