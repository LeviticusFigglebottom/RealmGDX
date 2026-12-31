extends SceneTree
## StoryScene, the hand every quest runs its scenes with, without a valley built.
##   SS1 opened is heard, once, before he has answered anything; his answer is heard as one
##   SS2 a kept row is written once, comes back after a load, and goes when it no longer holds
##   SS3 what is overtaken no longer runs; another quest's scene is not this one's to hear
##   SS4 a card with no valley, no words or no such kind is refused and says so
##   godot --headless --path game --script res://tests/prod_quest/test_story_scene.gd   (exit = failures)

class Ses extends RefCounted:
	var game_session: Object = null

class Val extends Node:
	var session: Object = Ses.new()

class Own extends TalkScenes.Owner:
	func talk_fact(_s: int, _n: StringName, _p: String) -> Variant:
		return true

const TALK := {"id": "t_wheel", "who": "ulf", "owner": "mill", "starts_when": ["dry"], "nodes": {"start": {"says": ["The wheel stands still."],
	"rows": [{"id": "why", "say": "Since when?", "answer": ["Since Tuesday."]}, {"id": "go", "say": "I'll look at the weir.", "ends": true}]}}}
var bad := 0


func _init() -> void:
	var v := Val.new()
	var st := StoryScene.new(v, "mill", Own.new())
	var ts := st.scenes()
	var other := TALK.duplicate(true)
	other["id"] = "t_other"
	other["owner"] = "smith"
	other["who"] = "bea"
	_ok("SS1", ts.add_doc(TALK) == "" and ts.add_doc(other) == "", "the talks are whole", "")
	ts.own("smith", Own.new())
	var got: Array = []
	st.heard.connect(func(scene: String, answered: bool) -> void: got.append([scene, answered]))
	st.tick(["ulf", "bea"])
	var before := got.duplicate()
	ts.open(0, "ulf", 1, 2, "Ulf")
	for _i in 3:
		st.tick(["ulf", "bea"])
	var opened := got.duplicate()
	ts.choose(0, "ulf", 1, 2, "Ulf", TalkScenes.ROW + "why")
	_ok("SS1", before.is_empty() and opened == [["t_wheel", false]] and got == [["t_wheel", false], ["t_wheel", true]], "opened is heard, and his answer", got)

	ts.open(0, "bea", 3, 2, "Bea")
	st.tick(["bea"])
	ts.choose(0, "bea", 3, 2, "Bea", TalkScenes.ROW + "why")
	_ok("SS3", got.size() == 2, "another quest's scene is not heard here", got)
	st.overtaken(["t_wheel"])
	_ok("SS3", ts.running(0, "ulf") == "" and ts.running(0, "bea") == "t_other", "overtaken, and only that one", [ts.running(0, "ulf"), ts.running(0, "bea")])

	for _i in 3:
		st.keep("ask", true, "ulf", "What ails your wheel?", "t_wheel")
	var kept := ts.kept(0, "ulf").size()
	ts.drop_row(0, "ask")
	st.fresh()
	st.keep("ask", true, "ulf", "What ails your wheel?", "t_wheel")
	var again := ts.kept(0, "ulf").size()
	st.keep("ask", false, "ulf", "What ails your wheel?", "t_wheel")
	_ok("SS2", kept == 1 and again == 1 and ts.kept(0, "ulf").is_empty(), "a row stands once, comes back, and goes", [kept, again, ts.kept(0, "ulf")])
	_ok("SS4", not StoryScene.tell(null, "The Dry Wheel", "It turns.") and not StoryScene.tell(v, "The Dry Wheel", "It turns.", "", &"won"), "refused, and says so", "")
	v.free()
	print("TEST story_scene %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
	quit(bad)


func _ok(id: String, good: bool, what: String, saw: Variant) -> void:
	bad += int(not good)
	print("  [%s] %s :: %s%s" % ["PASS" if good else "FAIL", id, what, "" if good else " -- %s" % str(saw)])
