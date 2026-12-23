extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The Crown": he carries the pardon to the hills, joins the claimant, and holds the back door on the night of the feast.
## The king dies and the claimant the ending names sits on the realm's seat (Chronicle OP_P_SEAT).
##   godot --headless --path game --script res://tests/stories/test_story_play_crown.gd   (exit = failures; checks P0 to P7: story_play_line.gd)


func _init() -> void:
	line_id = "crown"
	want = ["carry", "pardon", "join", "agree", "open"]
	avoid = ["no", "later", "story:leave", "close", "alms"]
	endings = ["crowned"]


func world_check(p: Object, run: Dictionary) -> Array:
	var cast: Dictionary = run.get("cast", {})
	var king: Dictionary = cast.get("king", {})
	var claimant: Dictionary = cast.get("claimant", {})
	var snap := ValleyStories.snapshot(p.v.session)
	var rules := []
	for r: Dictionary in snap["realms"]:
		if int(r.get("leader", 0)) == int(claimant.get("ref", 0)):
			rules.append(String(r.get("name", "")))
	return [not StoryCast.alive(snap, int(king.get("ref", 0))) and not rules.is_empty(),
		"%s dead %s; %s rules %s" % [king.get("name", ""), str(not StoryCast.alive(snap, int(king.get("ref", 0)))), claimant.get("name", ""), str(rules)]]
