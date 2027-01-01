extends SceneTree
## Cloud SK: what the top of the skills page is to say (SkillTreeModel.now): two or three things open to him at this moment, each with what
## he will feel, and when nothing is open the one that comes next. No valley.
##   NW1  a newcomer: nothing open, and the next choice of what he does most, both perks in words
##   NW2  practice brings a choice and points: at most three rows, each with its words and an act that works when it is done
##   NW3  more than three open: three are shown, the others are counted
## Planted (-- planted): nothing is said of what comes next -> NW1 fails.
##   godot --headless --path game --script res://tests/sk/test_sk_now.gd

class Ses extends RefCounted:
	var progression: Object = null
	var game_session: Object = null

var fails := 0


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	fails += int(not ok)
	print("  [%s] %s %s%s" % ["PASS" if ok else "FAIL", id, what, "" if ok else " -- " + str(detail).left(900)])


class Model extends SkillTreeModel:
	var b: SkillBook
	func _book() -> SkillBook:
		return b


func _init() -> void:
	SkillTreeModel.planted_empty = OS.get_cmdline_user_args().has("planted")
	var b := SkillBook.new()
	b.load_data()
	b.register_slot(0)
	b.seed_slot(0, {"levels": {"blade": 12}})
	var m := Model.new(null, 0)
	m.b = b
	var n := m.now()
	var nx: Dictionary = n["next"]
	_ok("NW1", (n["open"] as Array).is_empty() and String(nx.get("skill", "")) == "blade" and int(nx.get("at", 0)) == b.tier_step() and String((nx.get("a", {}) as Dictionary).get("doc", "")) != ""
		and String((nx.get("b", {}) as Dictionary).get("doc", "")) != "" and not String(nx.get("title", "{")).contains("{"), "what comes next, in words", n)
	while int(b.free_points(0)["focus"]) == 0 or int(b.free_points(0)["attr"]) == 0 or b.pending(0).is_empty():
		b.practise(0, "blade", 4000.0)
		b.practise(0, "athletics", 3000.0)
		if b.char_level(0) > 40:
			break
	n = m.now(99)
	var kinds := {}
	var said := true
	for r: Dictionary in n["open"]:
		kinds[r["kind"]] = true
		said = said and String(r["title"]) != "" and not String(r["title"]).contains("{") and (String(r["feel"]) != "" or String(((r.get("a", {}) as Dictionary)).get("doc", "")) != "")
	_ok("NW2", kinds.size() == 3 and said, "a choice, a focus and an attribute, each in words", n)
	_ok("NW3", (m.now(3)["open"] as Array).size() == 3 and int(m.now(3)["more"]) == (n["open"] as Array).size() - 3 and (m.now(3)["next"] as Dictionary).is_empty(), "three, and the rest counted", m.now(3))
	for r: Dictionary in n["open"]:
		var a: Array = r["act"]
		var did: Dictionary = m.callv(StringName(a[0]), [a[1], a[2], "a"] if a[0] == "choose" else [a[1]])
		_ok("NW2", bool(did.get("ok", false)), "%s %s can be done" % [r["kind"], a[1]], did)
	print("TEST sk_now %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(fails)
