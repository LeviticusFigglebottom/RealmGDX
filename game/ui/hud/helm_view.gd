class_name HelmView
extends CanvasLayer
## The world through a closed helm in first person (combat.helmet_vision, on by default): the sight slit across the view,
## the breaths under it, dark steel round them with a faint lit rim. Only while the wearer's own eyes are the camera
## and only for a helm that shuts over the face (CLOSED); PlayerController makes it the first time it is needed, so a
## player who never wears one never has it. Under the HUD, never over it; no motion, so it needs no reduced-motion form.

const CLOSED: Array[StringName] = [&"bascinet", &"great_helm"]      # theme-lint: ok (headgear ids of the figure builder)
const LAYER_BELOW_HUD := -1

var _rect: ColorRect = null


## Whether the figure `desc` (RigActor.rig.desc) wears a helm that shuts over the face.
static func closed(desc: Dictionary) -> bool:
	var look: Variant = desc.get("look")
	if look is Object and (look as Object).has_method(&"acc"):
		return StringName(String((look as Object).call(&"acc", &"hat", &""))) in CLOSED
	return false


func _init() -> void:
	name = "HelmView"
	layer = LAYER_BELOW_HUD


func _ready() -> void:
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: the dark round a closed helm's sight slit is the whole view, under the HUD
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://ui/hud/helm_view.gdshader") as Shader
	_rect.material = sm
	add_child(_rect)
