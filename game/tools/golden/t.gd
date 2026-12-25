extends SceneTree
func _initialize() -> void:
	var b := CottageBuilder
	print("ORACLE OK ", b, " ", ProjectSettings.globalize_path("res://"))
	quit()
