extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The Wild", two ways through (checks P0 to P11: story_play_line.gd).
##   covenant: he follows the stag, spares the wolves, and brings the woodfolk's rules to the green
##   axe: he takes the farmer's side and the buyer's coin, and lets them cut
##   godot --headless --path game --script res://tests/stories/test_story_play_wild.gd [-- path=<name>]   (exit = failures)


func _init() -> void:
	line_id = "wild"
	paths = {
		"covenant": {"want": ["talk", "show", "follow", "spare", "pay", "make", "dig", "terms", "covenant", "rules"],
			"avoid": ["no", "later", "story:leave", "close", "go"], "endings": ["covenant"]},
		"axe": {"want": ["talk", "eat", "coin", "pay", "make", "dig", "plough", "cut"],
			"avoid": ["no", "later", "story:leave", "close", "go"], "endings": ["plough"]},
	}
