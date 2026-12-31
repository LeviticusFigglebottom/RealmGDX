extends SceneTree
## Before a package is made: is every creature baked from its present data? One that is not would be built while the game is played, up to
## many seconds long. tools/release_pkg/build_windows_release.ps1 runs this and makes no package when it is red.
##   godot --headless --path game --script res://tools/creatures/check_bakes.gd

func _initialize() -> void:
	var stale := CreatureLibrary.stale_bakes()
	print("BAKES: %d kinds, %d stale %s" % [CreatureSpec.species_ids().size(), stale.size(), stale])
	if not stale.is_empty():
		print("BAKES: bake them with res://tools/creatures/bake_creatures.gd -- only=<the names before any +, by commas>")
	quit(0 if stale.is_empty() else 1)
