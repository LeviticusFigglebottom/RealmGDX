class_name RenderFeatures
extends RefCounted
## Registry of switchable render features, for A/B checks (debug by ablation): every effect can be
## turned off on its own, in the same scene and camera, with its frame cost measured.
## Systems register a feature with a setter; the dev overlay and tools/ablate.gd flip them.

var _order: Array[StringName] = []
var _set: Dictionary = {}       # name -> Callable(bool)
var _state: Dictionary = {}     # name -> bool


func register(feature: StringName, setter: Callable, enabled := true) -> void:
	if not _set.has(feature):
		_order.append(feature)
	_set[feature] = setter
	_state[feature] = enabled
	setter.call(enabled)


func names() -> Array[StringName]:
	return _order


func is_enabled(feature: StringName) -> bool:
	return _state.get(feature, false)


func set_enabled(feature: StringName, enabled: bool) -> void:
	if _set.has(feature):
		_state[feature] = enabled
		(_set[feature] as Callable).call(enabled)


func toggle(feature: StringName) -> void:
	set_enabled(feature, not is_enabled(feature))
