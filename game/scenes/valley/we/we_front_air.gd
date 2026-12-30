class_name WeFrontAir
extends Node3D
## One body of weather that stands in the land, drawn (docs/cloud/we/afar.md): a front that comes on, one that has gone by, or the weather
## over another land. ValleyFront says where; this one only builds it, fades it and hands its numbers to we_front_air.gdshader. One box, one
## draw; nothing of it when it is not seen. The snow that falls out of it is pale and soft, rain hangs in strands, sand rolls on the ground.

const FADE_S := 4.0
const OVER_M := 60.0
const OVER_FADE_S := 11.0
const PALE_M := 450.0                     # from here on it takes on the paler grey one stands in when it is here
const NOISE_PX := 256
## state -> colour, underside and top over the ground (m), how solid, how much falls, its slant, how streaked, how it rolls, how pale it gets
## over his head
const LOOK := {
	"rain": {"c": Color("#8d99a6"), "low": 150.0, "top": 460.0, "solid": 0.95, "fall": 0.88, "slant": 0.25, "streak": 1.0, "roll": 0.0, "pale": 0.42},
	"storm": {"c": Color("#5b6475"), "low": 140.0, "top": 640.0, "solid": 0.98, "fall": 0.97, "slant": 0.38, "streak": 1.0, "roll": 0.0, "pale": 0.38},
	"snow": {"c": Color("#a7b2c1"), "low": 130.0, "top": 420.0, "solid": 0.94, "fall": 0.9, "slant": 0.45, "streak": 0.15, "roll": 0.0, "pale": 0.8},
	"blizzard": {"c": Color("#a4b1c2"), "low": 0.0, "top": 440.0, "solid": 0.95, "fall": 0.0, "slant": 0.8, "streak": 0.0, "roll": 1.0, "pale": 0.6},
	"sandstorm": {"c": Color("#c0965a"), "low": 0.0, "top": 330.0, "solid": 0.97, "fall": 0.0, "slant": 0.8, "streak": 0.0, "roll": 1.0, "pale": 0.1},
	"fog": {"c": Color("#e4e8e8"), "low": 0.0, "top": 34.0, "solid": 0.86, "fall": 0.0, "slant": 0.0, "streak": 0.0, "roll": 0.1, "pale": 0.0},
	"heatwave": {"c": Color("#f0e2c0"), "low": 0.0, "top": 16.0, "solid": 0.16, "fall": 0.0, "slant": 0.0, "streak": 0.0, "roll": 0.0, "pale": 0.0}}
const DUST := Color("#b89a6a")

static var _noise: ImageTexture = null

var state := ""
var shown := 0.0
var wanted := false                       # false: it fades out and is then free to be used again
var far := 0.0                            # m from the eye to its face, as last put (tests)
var into := Vector3(0.0, 0.0, 1.0)
var wide := 1400.0
var deep := 900.0
var base := Vector3.ZERO
var dry := 0.0
var solid := 1.0
var pale := 0.0

var _air: MeshInstance3D = null
var _mat: ShaderMaterial = null


## The one small tiling noise all of them read: made once, while the journey loads.
static func noise() -> ImageTexture:
	if _noise == null:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_PERLIN
		f.frequency = 4.0 / float(NOISE_PX)
		f.fractal_octaves = 4
		f.seed = 20                                   # a drawing's own number: no rule reads it
		var im := f.get_seamless_image(NOISE_PX, NOISE_PX)
		im.generate_mipmaps()
		_noise = ImageTexture.create_from_image(im)
	return _noise


## It stands with its face at `p_face` (y: the ground there) and reaches from there along `p_into`, `p_wide` m to each side. `p_dry`: it comes
## over dry land and drives dust before it. `p_solid`: 0..1 besides its own fade (how much of it can be seen from so far). `p_pale`: 1 for the one that
## comes over him.
func put(p_state: String, p_face: Vector3, p_into: Vector3, p_wide: float, p_deep: float, p_dry := 0.0, p_solid := 1.0, p_pale := 0.0) -> void:
	var l: Dictionary = LOOK.get(p_state, LOOK["rain"])
	if _air == null:
		_build()
	state = p_state
	dry = p_dry
	solid = p_solid
	pale = p_pale
	base = p_face
	into = p_into
	wide = p_wide
	deep = p_deep
	var tall := float(l["top"]) * 1.35 + 90.0
	(_air.mesh as BoxMesh).size = Vector3(p_wide * 2.0, tall + 90.0, p_deep + 120.0)
	_air.global_transform = Transform3D(Basis.looking_at(p_into, Vector3.UP), p_face + p_into * p_deep * 0.5 + Vector3(0.0, (tall - 90.0) * 0.5, 0.0))
	var near := p_pale * (1.0 - smoothstep(0.0, PALE_M, far))
	_mat.set_shader_parameter(&"tint", Color((l["c"] as Color).lightened(float(l["pale"]) * near), float(l["solid"]) * p_solid * smoothstep(0.0, 1.0, shown)))
	_mat.set_shader_parameter(&"foot_tint", Color(DUST, p_dry * (0.8 if p_state == "storm" else (0.5 if p_state == "rain" else 0.0))))
	_mat.set_shader_parameter(&"flicker", 1.0 if p_state == "storm" else 0.0)
	_mat.set_shader_parameter(&"into", Vector2(p_into.x, p_into.z))
	_mat.set_shader_parameter(&"face", p_face)
	_mat.set_shader_parameter(&"body", Vector4(float(l["low"]), float(l["top"]), p_deep, p_wide))
	_mat.set_shader_parameter(&"fall", Vector4(float(l["fall"]), float(l["slant"]), float(l["streak"]), float(l["roll"])))


func _build() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scenes/valley/we/we_front_air.gdshader")
	_mat.set_shader_parameter(&"noise_tex", noise())
	var box := BoxMesh.new()
	box.material = _mat
	_air = MeshInstance3D.new()
	_air.name = "Air"
	_air.mesh = box
	_air.top_level = true
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_air.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_air)


## Its fade over `dt` seconds: true while something of it is seen. What was over his head goes as slowly as the sky's light goes over.
func fade(dt: float) -> bool:
	shown = move_toward(shown, 1.0 if wanted else 0.0, dt / (FADE_S if wanted or far > OVER_M else OVER_FADE_S))
	if _air != null:
		_air.visible = shown > 0.0
	if shown <= 0.0 and not wanted:
		state = ""
	return shown > 0.0


## Gone at once (a load, a cellar, a leap of the clock).
func clear() -> void:
	wanted = false
	shown = 0.0
	state = ""
	if _air != null:
		_air.visible = false
