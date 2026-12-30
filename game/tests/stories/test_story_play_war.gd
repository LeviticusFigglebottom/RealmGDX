extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The War", two ways through (checks P0 to P11: story_play_line.gd).
##   turncoat: he signs the roll, drills, marches, holds the line, and at a siege (outside their wall, or behind our granary) sells the hour or the gate
##   peace: he reads the letter, leaves the farm its seed corn, lets the prisoners walk, carries the terms home, and speaks for the peace
##   godot --headless --path game --script res://tests/stories/test_story_play_war.gd [-- path=<name>]   (exit = failures)


func _init() -> void:
	line_id = "war"
	experience = "war"
	paths = {
		"turncoat": {"want": ["sign", "drill", "watch", "strip", "twice", "hold", "obey", "dig", "sell", "carry", "gate"],
			"avoid": ["run", "no", "later", "wreck", "yield", "storm", "story:leave", "close", "kit", "pay", "hire", "letter", "sally", "talk", "terms"], "endings": ["turncoat"]},
		# the ruler hears the truth: a throw of the dice, and it moves with the world's history; both ends are this way's
		"peace": {"want": ["sign", "letter", "pack", "half", "keep", "hold", "spare", "salt", "terms", "carry", "talk", "copy", "back", "truth"],
			"avoid": ["run", "no", "later", "wreck", "yield", "storm", "story:leave", "close", "kit", "pay", "hire", "drill", "sell", "gate", "sally", "strip", "obey", "ransom"], "endings": ["peace_made", "endless"]},
	}


func path_checks(stages: Array) -> Array:
	return [["W1", stages.has("muster:sign"), "he signs the roll", stages],
		["W2", stages.any(func(x: String) -> bool: return x.begins_with("wall:") or x.begins_with("siege:")), "a siege is met (outside their wall, or behind our granary)", stages]]


## What he did at the farm is still known in the village the levy went out to: its houses think so of him, and there is a word for him.
func world_check(p: Object, run_v: Dictionary) -> Array:
	var did := ""
	for h: Array in run_v.get("history", []):
		if String(h[1]) == "march":
			did = String(h[2])
	if not (did in ["strip", "half", "pay"]) or ValleyStories._out.is_empty():
		return [true, "no farm of any village met"]
	var kept: Dictionary = (ValleyHamlets.book(p.v).posts(p.v.local_slot).get("minds", {}) as Dictionary).get(String(ValleyStories._out["rec"]), {})
	var fame := TownLifeLog.of(p.v.session).fame(p.v.local_slot, "s" + str(int(ValleyHamlets.town(p.v, String(ValleyStories._out["rec"])).rec.get("settlement_id", 0))))
	return [not kept.is_empty() and (fame > 0) == (did == "pay") and fame != 0, "%s keeps in mind: %s (%d)" % [ValleyStories._out["name"], kept.get("text", ""), fame]]
