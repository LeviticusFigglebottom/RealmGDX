extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The Guilds and the Knife", two ways through (checks P0 to P11: story_play_line.gd).
##   commune: from a cutpurse's wrist to the ledger, read out on the green at noon
##   knife: he pays the child, skips the guild, does the Knife's job, and sells him the book
##   godot --headless --path game --script res://tests/stories/test_story_play_guilds.gd [-- path=<name>]   (exit = failures)


func _init() -> void:
	line_id = "guilds"
	paths = {
		"commune": {"want": ["ask", "look", "press", "job", "pay_pip", "crack", "run", "bribe", "green", "commune"],
			"avoid": ["no", "later", "watch", "fight", "story:leave", "close"], "endings": ["commune"]},
		"knife": {"want": ["pay", "knife", "job", "crack", "run", "bribe", "boss", "deal"],
			"avoid": ["no", "later", "watch", "fight", "story:leave", "close"], "endings": ["knife_rules"]},
	}
