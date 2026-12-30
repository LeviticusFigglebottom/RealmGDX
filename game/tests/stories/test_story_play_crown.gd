extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The Crown", two ways through (checks P0 to P11: story_play_line.gd).
##   claimant: he carries the pardon to the hills, joins the claimant, and holds the back door on the night of the feast; the king dies and the claimant the ending names sits on the realm's seat (Chronicle OP_P_SEAT)
##   hand: he takes the petition to the king's hard hand, counts the tents for him, lets the boy hang, and stands with him in the yard
##   godot --headless --path game --script res://tests/stories/test_story_play_crown.gd [-- path=<name>]   (exit = failures)


func _init() -> void:
	line_id = "crown"
	paths = {
		"claimant": {"want": ["carry", "pardon", "sit", "join", "agree", "open"],
			"avoid": ["no", "later", "story:leave", "close", "alms"], "endings": ["crowned"]},
		"hand": {"want": ["hand", "map", "hear", "spy", "allow", "serve"],
			"avoid": ["no", "later", "story:leave", "close", "alms"], "endings": ["iron"]},
	}


func world_check(p: Object, run: Dictionary) -> Array:
	var cast: Dictionary = run.get("cast", {})
	var king: Dictionary = cast.get("king", {})
	var claimant: Dictionary = cast.get("claimant", {})
	var snap := ValleyStories.snapshot(p.v.session)
	var rules := []
	for r: Dictionary in snap["realms"]:
		if int(r.get("leader", 0)) == int((claimant if path == "claimant" else king).get("ref", 0)):
			rules.append(String(r.get("name", "")))
	var dead := not StoryCast.alive(snap, int(king.get("ref", 0)))
	return [dead == (path == "claimant") and not rules.is_empty(), "%s dead %s; %s rules %s" % [king.get("name", ""), str(dead), (claimant if path == "claimant" else king).get("name", ""), str(rules)]]
