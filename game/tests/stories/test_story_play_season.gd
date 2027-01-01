extends "res://tests/stories/story_play_line.gd"
## Cloud PR play: MQ's four short matters of the second month, by keys and clicks from their first word to an ending and the week after
## (checks P0 to P11: story_play_line.gd). The matter is put into his journey on the day after he arrives, as the engine begins it on a day after the
## twentieth; everything after that is the player's own.
##   P12  why it begins now is said: in the journal, and the words need no name that is missing
##   godot --headless --path game --script res://tests/stories/test_story_play_season.gd [-- line=<line> path=<name>]   (exit = failures)

const WAYS := {
	"eleven_names": {
		"carried": {"want": ["take", "carry", "give", "kettle"], "avoid": ["no", "later"], "endings": ["carried"]},
		"kind_lie": {"want": ["tell", "lie"], "avoid": ["no", "later"], "endings": ["kind_lie"]},
		"sold": {"want": ["take", "sell"], "avoid": ["no", "later"], "endings": ["sold"]},
		"ash": {"want": ["burn"], "avoid": ["no", "later"], "endings": ["ash"]}},
	"guests": {
		"late": {"want": ["bread", "find", "back"], "avoid": ["no", "later"], "endings": ["late"]},
		"honest": {"want": ["steward", "say"], "avoid": ["no", "later"], "endings": ["honest"]},
		"free": {"want": ["come", "find", "go"], "avoid": ["no", "later"], "endings": ["free"]}},
	"one_street": {
		"open": {"want": ["lane", "hand", "work"], "avoid": ["no", "later"], "endings": ["open"]},
		"thin": {"want": ["all", "sorry", "half"], "avoid": ["no", "later"], "endings": ["thin"]},
		"barred": {"want": ["all", "ask", "watch"], "avoid": ["no", "later"], "endings": ["barred"]}},
	"owed": {
		"quits": {"want": ["sit", "work", "build"], "avoid": ["no", "later"], "endings": ["quits"]},
		"said": {"want": ["sorry", "say"], "avoid": ["no", "later"], "endings": ["said"]},
		"worse": {"want": ["sit", "eat"], "avoid": ["no", "later"], "endings": ["worse"]}},
}
const CAUSE := {"eleven_names": "long_reign", "guests": "their_war", "one_street": "food_short", "owed": "own_lost"}

var why := ""


func _init() -> void:
	line_id = "eleven_names"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("line="):
			line_id = a.trim_prefix("line=")
	paths = WAYS[line_id]
	asked = false
	save_after = 1


func before(p: Object) -> void:
	var s: ValleySession = p.v.session
	var e := StoryEngine.of(s)
	var snap := ValleyStories.snapshot(s)
	var c := StoryCauses._row(String(CAUSE[line_id]))
	var rr := StoryCast.realm_row(snap, int(snap["realm"]))
	match line_id:
		"owed":                                    # somebody of the town he has crossed, as his notices would have it
			for n: Dictionary in snap["notables"]:
				if int(c["who"]) == 0 and int(n.get("residence", 0)) == int(snap["home"]) and int(n.get("id", 0)) != int(rr.get("leader", 0)) and not int(n.get("id", 0)) in (snap.get("players", []) as Array):
					c["who"] = int(n["id"])
			c["own"] = {"key": "t|lost", "id": c["who"], "how": "lost", "sum": "You swore the strip by the wall was somebody else's.", "day": e.day}
		"guests":
			c.merge(StoryCauses.find(snap, "their_war"), true)
			if int(c["realm"]) == 0:                # nobody is at war in this world today: two of the others are, for the play
				var two: Array = (snap["realms"] as Array).filter(func(r: Dictionary) -> bool: return bool(r["alive"]) and int(r["id"]) != int(snap["realm"]) and int(r.get("settlements", 0)) > 0)
				c.merge({"realm": int(two[0]["id"]), "other_realm": int(two[1]["id"]), "place": int(two[0]["capital"])}, true)
		_:
			c.merge({"who": int(rr.get("leader", 0)), "realm": int(snap["realm"]), "place": int(snap["home"])}, true)
	var sl := e._slot(p.v.local_slot)
	var cur := String(sl.get("lead", ""))
	if cur != "":
		e.runs(p.v.local_slot).erase(cur)
	e._begin_run(snap, p.v.local_slot, line_id, e.day, c)
	sl["lead"] = line_id
	sl["quiet_until"] = 0
	why = String(e.run_of(p.v.local_slot, line_id).get("cause_text", ""))
	(ValleyLife.of(p.v).provider(ValleyStories.NAME) as ValleyStories).sync(p.v)
	await p.idle(1.5)


func path_checks(_stages: Array) -> Array:
	return [["P12", why != "" and not why.contains("{") and String(last_run.get("cause_text", "")) == why, "why it begins now is said", why]]
