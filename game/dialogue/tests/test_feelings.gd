extends SceneTree
## The faces answer the words: every line the service sends may say how it is meant (`feel`), and the speaker's face plays it
## (ResidentTalk.play_lines). In the Flagon's cast: Odile, who loves Harl in secret, denies him to a stranger and lies with
## her face; whoever gives way to a threat is afraid and whoever defies it angry or stern; a charm that works makes glad;
## the word of a killing is not told with a smile. A feeling no face knows is found out.
##   godot --headless --path game --script res://dialogue/tests/test_feelings.gd

const Seed := preload("res://people/inn_seed.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const U := preload("res://people/tests/t_util.gd")


func _init() -> void:
	var u = U.new("feelings")
	var s = Seed.build()
	var me: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue, "look_phrase": "a red hood"})
	var svc = Svc.new(s)
	s.advance_to(s.tick + 60)
	var odile: int = s.person_by_key(&"odile")
	var harl: int = s.person_by_key(&"harl")
	var felt := {}
	var strange: Array = []
	var meant := 0
	var wrong: Array = []
	for key: StringName in [&"odile", &"marta", &"brannoc", &"wendel", &"pip", &"harl", &"mags", &"tobble", &"rusk"]:
		var who: int = s.person_by_key(key)
		for choice: String in ["open", "topic:rumours", "people:%d" % harl, "people:%d" % odile, "attitude:charm", "attitude:bribe", "attitude:threaten"]:
			if choice == "people:%d" % who:
				continue
			var r: Dictionary = svc.choose(me, who, choice)
			for l: Dictionary in r.get("lines", []):
				var feel := String(l.get("feel", ""))
				if feel == "":
					continue
				meant += 1
				felt[feel] = true
				if not FacePlay.MOODS.has(StringName(feel)):
					strange.append(feel)
				if choice == "attitude:threaten" and String(l.kind) == "attitude" and feel not in ["afraid", "angry", "stern"]:
					wrong.append([key, l.text, feel])
			if key == &"odile" and choice == "people:%d" % harl:
				var f := String((r.lines[0] as Dictionary).get("feel", ""))
				u.check(f == "lying", "Odile speaks of Harl to a stranger, and her face knows better", [r.lines[0].text, f])
			if bool(r.get("closed", false)):
				break
	u.check(strange.is_empty(), "every feeling is one a face can show", strange)
	u.check(wrong.is_empty(), "a threat is met with fear, anger or sternness", wrong)
	u.check(meant >= 15 and felt.has("lying") and felt.has("angry") and (felt.has("afraid") or felt.has("joy")), "the cast's talk is felt", [meant, felt.keys()])
	u.check(not FacePlay.MOODS.has(&"smug"), "(planted) a feeling no face knows would be found", "")
	# and the face plays them in turn
	var rig := VoxelRig.new()
	rig.say([["Good day to you, stranger.", "pleased"], ["They hanged him at Gallows Hill.", "sad"]])
	u.check(rig._saying.size() == 3 and rig._saying[1][1] == &"sad" and int(rig._saying[1][0]) > int(rig._saying[0][0]) and rig._saying[2][1] == &"rest", "one face after another, and then its own", rig._saying)
	rig.free()
	quit(u.finish())
