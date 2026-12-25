extends SceneTree
func _initialize() -> void:
	for p in ["res://scenes/inn/inn_bubble.gd", "res://scenes/inn/inn_npc.gd", "res://scenes/inn/inn_hud.gd", "res://scenes/inn/pause_menu.gd", "res://scenes/inn/player_prefs.gd", "res://scenes/inn/inn_matter_view.gd", "res://scenes/inn/inn_evening.gd"]:
		var s: GDScript = load(p)
		print(p, " ok=", s != null and s.can_instantiate())
	quit()
