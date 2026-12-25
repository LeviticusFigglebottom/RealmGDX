extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The Guilds and the Knife": from a cutpurse's wrist to the ledger, read out on the green at noon.
##   godot --headless --path game --script res://tests/stories/test_story_play_guilds.gd   (exit = failures; checks P0 to P7: story_play_line.gd)


func _init() -> void:
	line_id = "guilds"
	want = ["ask", "look", "press", "job", "pay_pip", "crack", "run", "bribe", "green", "commune"]
	avoid = ["no", "later", "watch", "fight", "story:leave", "close"]
	endings = ["commune"]
