extends "res://tests/pr/test_town_riot.gd"
## Cloud PR gate: his own town has risen for bread (TR6 to TR8 of test_town_riot.gd): fourteen of its people by name before the granary, three
## of them in the watch's coat; he takes the crowd's side, by the key.
##   godot --headless --path game --script res://tests/pr/test_town_riot_home.gd [-- way=bread|stand|clear]   (exit = failures; 4 min)


func _init() -> void:
	opt.merge({"only": "home", "way": "stand", "preset": "daggerfall_classic", "seed": "44"}, true)
